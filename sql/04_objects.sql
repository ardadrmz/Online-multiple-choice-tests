USE se2230_mcq;

DROP TRIGGER IF EXISTS attempt_after_update_audit;
DROP TRIGGER IF EXISTS enrollment_before_delete;
DROP PROCEDURE IF EXISTS sp_test_report;
DROP VIEW IF EXISTS v_test_summary;
DROP VIEW IF EXISTS v_student_results;
DROP VIEW IF EXISTS v_test_paper;
DROP FUNCTION IF EXISTS fn_attempt_score;


-- Function: score of one attempt (sum of the points of correctly answered questions)
DELIMITER //
CREATE FUNCTION fn_attempt_score(p_attempt_id INT)
RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
    DECLARE v_score DECIMAL(8,2);

    IF NOT EXISTS (SELECT 1 FROM attempt WHERE attempt_id = p_attempt_id) THEN
        RETURN NULL;
    END IF;

    SELECT COALESCE(SUM(tq.points), 0) INTO v_score
    FROM attempt AS a
    JOIN attempt_answer AS aa ON aa.attempt_id = a.attempt_id
    JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
    JOIN test_question AS tq ON tq.test_id = a.test_id AND tq.question_id = aa.question_id
    WHERE a.attempt_id = p_attempt_id
      AND ch.is_correct = 1;

    RETURN v_score;
END//
DELIMITER ;


-- View 1 (hides sensitive columns): published tests for students, without the answer key (choice.is_correct)
CREATE VIEW v_test_paper AS
SELECT t.test_id, c.course_code, t.title, t.duration_minutes,
       t.start_date, t.end_date,
       tq.`position`, tq.points,
       q.question_id, q.question_text,
       ch.choice_no, ch.choice_text
FROM test AS t
JOIN course AS c ON c.course_id = t.course_id
JOIN test_question AS tq ON tq.test_id = t.test_id
JOIN question AS q ON q.question_id = tq.question_id
JOIN choice AS ch ON ch.question_id = q.question_id
WHERE t.status = 'published';


-- View 2: one row per attempt with score and percentage
CREATE VIEW v_student_results AS
SELECT a.attempt_id, a.student_id, s.student_number,
       u.first_name, u.last_name,
       c.course_code, t.test_id, t.title,
       a.status, a.start_time, a.submit_time,
       sc.score, sc.total_points,
       ROUND(100 * sc.score / NULLIF(sc.total_points, 0), 1) AS percentage
FROM attempt AS a
JOIN student AS s ON s.user_id = a.student_id
JOIN users AS u ON u.user_id = s.user_id
JOIN test AS t ON t.test_id = a.test_id
JOIN course AS c ON c.course_id = t.course_id
JOIN v_attempt_score AS sc ON sc.attempt_id = a.attempt_id;


-- View 3: statistics of each test
CREATE VIEW v_test_summary AS
SELECT t.test_id, c.course_code, c.instructor_id, t.title, t.status,
       (SELECT COUNT(*) FROM test_question AS tq
         WHERE tq.test_id = t.test_id) AS question_count,
       (SELECT COALESCE(SUM(tq.points), 0) FROM test_question AS tq
         WHERE tq.test_id = t.test_id) AS total_points,
       COUNT(sc.attempt_id) AS attempts,
       ROUND(AVG(sc.score), 2) AS avg_score,
       MIN(sc.score) AS min_score,
       MAX(sc.score) AS max_score
FROM test AS t
JOIN course AS c ON c.course_id = t.course_id
LEFT JOIN v_attempt_score AS sc ON sc.test_id = t.test_id
GROUP BY t.test_id, c.course_code, c.instructor_id, t.title, t.status;


-- Stored procedure with parameters: ranked results of a test, only for the instructor of its course
DELIMITER //
CREATE PROCEDURE sp_test_report(
    IN p_instructor_id INT,
    IN p_test_id INT,
    OUT p_attempts INT,
    OUT p_average DECIMAL(8,2)
)
READS SQL DATA
BEGIN
    IF NOT EXISTS (SELECT 1 FROM test WHERE test_id = p_test_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There is no test with this id.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM test AS t
        JOIN course AS c ON c.course_id = t.course_id
        WHERE t.test_id = p_test_id AND c.instructor_id = p_instructor_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the course instructor can see the scores of this test.';
    END IF;

    SELECT COUNT(*), ROUND(AVG(fn_attempt_score(attempt_id)), 2)
      INTO p_attempts, p_average
    FROM attempt
    WHERE test_id = p_test_id;

    SELECT RANK() OVER (ORDER BY fn_attempt_score(a.attempt_id) DESC) AS test_rank,
           s.student_number,
           CONCAT(u.first_name, ' ', u.last_name) AS student_name,
           a.status,
           fn_attempt_score(a.attempt_id) AS score,
           (SELECT SUM(tq.points) FROM test_question AS tq
             WHERE tq.test_id = p_test_id) AS total_points
    FROM attempt AS a
    JOIN student AS s ON s.user_id = a.student_id
    JOIN users AS u ON u.user_id = s.user_id
    WHERE a.test_id = p_test_id
    ORDER BY test_rank, s.student_number;
END//
DELIMITER ;


-- Audit log table written by trigger 1
CREATE TABLE IF NOT EXISTS attempt_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    attempt_id INT NOT NULL,
    old_status VARCHAR(15) NOT NULL,
    new_status VARCHAR(15) NOT NULL,
    old_submit_time DATETIME NULL,
    new_submit_time DATETIME NULL,
    score_at_change DECIMAL(8,2) NULL,
    changed_by VARCHAR(288) NOT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;


DELIMITER //

-- Trigger 1 (audit log): records every change of an attempt's status or submit time
CREATE TRIGGER attempt_after_update_audit
AFTER UPDATE ON attempt
FOR EACH ROW
BEGIN
    IF NOT (OLD.status <=> NEW.status)
       OR NOT (OLD.submit_time <=> NEW.submit_time) THEN
        INSERT INTO attempt_audit
            (attempt_id, old_status, new_status, old_submit_time,
             new_submit_time, score_at_change, changed_by)
        VALUES
            (NEW.attempt_id, OLD.status, NEW.status, OLD.submit_time,
             NEW.submit_time, fn_attempt_score(NEW.attempt_id), USER());
    END IF;
END//

-- Trigger 2 (business rule): a student cannot be removed from a course after attempting one of its tests.
-- A constraint cannot express this: attempt has no foreign key to enrollment, and CHECK cannot read another table.
CREATE TRIGGER enrollment_before_delete
BEFORE DELETE ON enrollment
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1
        FROM attempt AS a
        JOIN test AS t ON t.test_id = a.test_id
        WHERE a.student_id = OLD.student_id
          AND t.course_id = OLD.course_id
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The student has attempted a test of this course, so the enrollment cannot be removed.';
    END IF;
END//

DELIMITER ;


-- Bonus: an index on attempt_answer (305 rows), compared with EXPLAIN before and after
-- Query: which answers were given between 11:00 and 12:00 on 3 December 2026 (the last hour of the skills quizzes)?

ANALYZE TABLE attempt_answer;

-- Before: no index on answered_at, so MySQL reads every row (type = ALL).
EXPLAIN
SELECT attempt_id, question_id, choice_no, answered_at
FROM attempt_answer
WHERE answered_at BETWEEN '2026-12-03 11:00:00' AND '2026-12-03 12:00:00';

EXPLAIN ANALYZE
SELECT attempt_id, question_id, choice_no, answered_at
FROM attempt_answer
WHERE answered_at BETWEEN '2026-12-03 11:00:00' AND '2026-12-03 12:00:00';

CREATE INDEX idx_answer_answered_at ON attempt_answer (answered_at);
ANALYZE TABLE attempt_answer;

-- After: MySQL reads only the matching range of the index (type = range).
EXPLAIN
SELECT attempt_id, question_id, choice_no, answered_at
FROM attempt_answer
WHERE answered_at BETWEEN '2026-12-03 11:00:00' AND '2026-12-03 12:00:00';

EXPLAIN ANALYZE
SELECT attempt_id, question_id, choice_no, answered_at
FROM attempt_answer
WHERE answered_at BETWEEN '2026-12-03 11:00:00' AND '2026-12-03 12:00:00';
