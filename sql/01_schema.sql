-- 1. Schema
DROP DATABASE IF EXISTS se2230_mcq;
DROP DATABASE IF EXISTS se2230_mcq_normalization;
CREATE DATABASE se2230_mcq;
CREATE DATABASE se2230_mcq_normalization;
USE se2230_mcq;

CREATE TABLE users (
    user_id       INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL, last_name VARCHAR(100) NOT NULL,
    email         VARCHAR(254) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    CONSTRAINT uq_users_email UNIQUE (email)
) ENGINE=InnoDB;

CREATE TABLE instructor (
    user_id        INT PRIMARY KEY,
    academic_title VARCHAR(100) NOT NULL,
    CONSTRAINT fk_instructor_user FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB;

CREATE TABLE student (
    user_id        INT PRIMARY KEY,
    student_number VARCHAR(30) NOT NULL,
    CONSTRAINT uq_student_number UNIQUE (student_number),
    CONSTRAINT fk_student_user FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB;

CREATE TABLE course (
    course_id     INT AUTO_INCREMENT PRIMARY KEY,
    course_code   VARCHAR(30) NOT NULL,
    course_name   VARCHAR(150) NOT NULL,
    description   TEXT,
    instructor_id INT NOT NULL,
    CONSTRAINT uq_course_code UNIQUE (course_code),
    CONSTRAINT fk_course_teacher FOREIGN KEY (instructor_id) REFERENCES instructor (user_id)
) ENGINE=InnoDB;

CREATE TABLE enrollment (
    student_id INT NOT NULL, course_id INT NOT NULL,
    enroll_date DATE NOT NULL,
    PRIMARY KEY (student_id, course_id),
    CONSTRAINT fk_enrollment_student FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT fk_enrollment_course FOREIGN KEY (course_id) REFERENCES course (course_id)
) ENGINE=InnoDB;

CREATE TABLE question_pool (
    pool_id       INT AUTO_INCREMENT PRIMARY KEY,
    pool_name     VARCHAR(150) NOT NULL,
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    instructor_id INT NOT NULL,
    CONSTRAINT fk_pool_owner FOREIGN KEY (instructor_id) REFERENCES instructor (user_id)
) ENGINE=InnoDB;

CREATE TABLE topic (
    topic_id    INT AUTO_INCREMENT PRIMARY KEY,
    topic_name  VARCHAR(150) NOT NULL,
    description TEXT
) ENGINE=InnoDB;

CREATE TABLE question (
    question_id      INT AUTO_INCREMENT PRIMARY KEY,
    question_text    TEXT NOT NULL,
    difficulty_level VARCHAR(10) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    pool_id          INT NOT NULL,
    CONSTRAINT fk_question_pool FOREIGN KEY (pool_id) REFERENCES question_pool (pool_id),
    CONSTRAINT ck_question_difficulty CHECK (difficulty_level IN ('easy', 'medium', 'hard'))
) ENGINE=InnoDB;

CREATE TABLE question_topic (
    question_id INT NOT NULL, topic_id INT NOT NULL,
    PRIMARY KEY (question_id, topic_id),
    CONSTRAINT fk_coverage_question FOREIGN KEY (question_id) REFERENCES question (question_id),
    CONSTRAINT fk_coverage_topic FOREIGN KEY (topic_id) REFERENCES topic (topic_id)
) ENGINE=InnoDB;

CREATE TABLE choice (
    question_id INT NOT NULL,
    choice_no   INT NOT NULL CONSTRAINT ck_choice_no CHECK (choice_no BETWEEN 1 AND 6),
    choice_text TEXT NOT NULL,
    is_correct  BOOLEAN NOT NULL CONSTRAINT ck_choice_boolean CHECK (is_correct IN (0, 1)),
    PRIMARY KEY (question_id, choice_no),
    CONSTRAINT fk_choice_question FOREIGN KEY (question_id) REFERENCES question (question_id)
) ENGINE=InnoDB;

CREATE UNIQUE INDEX uq_one_correct_per_question
    ON choice ((CASE WHEN is_correct = 1 THEN question_id ELSE NULL END));

CREATE TABLE test (
    test_id          INT AUTO_INCREMENT PRIMARY KEY,
    course_id        INT NOT NULL,
    title            VARCHAR(150) NOT NULL,
    duration_minutes INT NOT NULL CONSTRAINT ck_test_duration CHECK (duration_minutes > 0),
    start_date DATETIME NOT NULL, end_date DATETIME NOT NULL,
    status           VARCHAR(15) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'draft',
    CONSTRAINT fk_test_course FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT ck_test_dates CHECK (end_date > start_date),
    CONSTRAINT ck_test_status CHECK (status IN ('draft', 'published', 'closed'))
) ENGINE=InnoDB;

CREATE TABLE test_question (
    test_id INT NOT NULL, question_id INT NOT NULL,
    points      DECIMAL(8,2) NOT NULL CONSTRAINT ck_inclusion_points CHECK (points > 0),
    `position`  INT NOT NULL CONSTRAINT ck_inclusion_position CHECK (`position` > 0),
    PRIMARY KEY (test_id, question_id),
    CONSTRAINT uq_test_position UNIQUE (test_id, `position`),
    CONSTRAINT fk_inclusion_test FOREIGN KEY (test_id) REFERENCES test (test_id),
    CONSTRAINT fk_inclusion_question FOREIGN KEY (question_id) REFERENCES question (question_id)
) ENGINE=InnoDB;

CREATE TABLE attempt (
    attempt_id  INT AUTO_INCREMENT PRIMARY KEY,
    student_id  INT NOT NULL,
    test_id     INT NOT NULL,
    start_time  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    submit_time DATETIME NULL,
    status      VARCHAR(15) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'in progress',
    CONSTRAINT uq_student_test UNIQUE (student_id, test_id),
    CONSTRAINT fk_attempt_student FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT fk_attempt_test FOREIGN KEY (test_id) REFERENCES test (test_id),
    CONSTRAINT ck_attempt_status CHECK (status IN ('in progress', 'submitted', 'expired')),
    CONSTRAINT ck_attempt_state_time CHECK (
        (status = 'in progress' AND submit_time IS NULL) OR
        (status IN ('submitted', 'expired') AND submit_time IS NOT NULL AND submit_time >= start_time)
    )
) ENGINE=InnoDB;

CREATE TABLE attempt_answer (
    attempt_id INT NOT NULL, question_id INT NOT NULL,
    choice_no   INT NOT NULL,
    answered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (attempt_id, question_id),
    CONSTRAINT fk_answer_attempt FOREIGN KEY (attempt_id) REFERENCES attempt (attempt_id),
    CONSTRAINT fk_answer_choice FOREIGN KEY (question_id, choice_no) REFERENCES choice (question_id, choice_no)
) ENGINE=InnoDB;

CREATE TABLE se2230_mcq_normalization.enrollment_flat (
    student_id     INT NOT NULL,
    student_number VARCHAR(30) NOT NULL,
    course_id      INT NOT NULL,
    course_code    VARCHAR(30) NOT NULL,
    course_name    VARCHAR(150) NOT NULL,
    description    TEXT,
    instructor_id  INT NOT NULL,
    academic_title VARCHAR(100) NOT NULL,
    enroll_date    DATE NOT NULL,
    PRIMARY KEY (student_id, course_id)
) ENGINE=InnoDB;

-- 2. Views
CREATE VIEW v_question_readiness AS
SELECT q.question_id,
       (SELECT COUNT(*) FROM question_topic AS qt WHERE qt.question_id = q.question_id) AS topic_count,
       (SELECT COUNT(*) FROM choice AS ch WHERE ch.question_id = q.question_id) AS choice_count,
       (SELECT COUNT(*) FROM choice AS ch WHERE ch.question_id = q.question_id AND ch.is_correct = 1) AS correct_count
FROM question AS q;

CREATE VIEW v_attempt_window AS
SELECT a.attempt_id, a.test_id, a.student_id, a.status, a.start_time, a.submit_time,
       LEAST(TIMESTAMPADD(MINUTE, t.duration_minutes, a.start_time), t.end_date) AS deadline
FROM attempt AS a
JOIN test AS t ON t.test_id = a.test_id;

CREATE VIEW v_attempt_score AS
SELECT a.attempt_id, a.student_id, a.test_id,
       SUM(CASE WHEN ch.is_correct = 1 THEN tq.points ELSE 0 END) AS score,
       SUM(tq.points) AS total_points
FROM attempt AS a
JOIN test_question AS tq ON tq.test_id = a.test_id
LEFT JOIN attempt_answer AS aa ON aa.attempt_id = a.attempt_id AND aa.question_id = tq.question_id
LEFT JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
GROUP BY a.attempt_id, a.student_id, a.test_id;

CREATE VIEW v_phase2_audit AS
SELECT 'user has exactly one subtype' AS rule_name, COUNT(*) AS violations
FROM users AS u
LEFT JOIN student AS s ON s.user_id = u.user_id
LEFT JOIN instructor AS i ON i.user_id = u.user_id
WHERE (s.user_id IS NOT NULL) + (i.user_id IS NOT NULL) <> 1
UNION ALL SELECT 'question has at least one topic', COUNT(*) FROM v_question_readiness WHERE topic_count = 0
UNION ALL SELECT 'question has two to six choices and one correct', COUNT(*) FROM v_question_readiness
WHERE choice_count NOT BETWEEN 2 AND 6 OR correct_count <> 1
UNION ALL SELECT 'test has at least one question', COUNT(*) FROM test AS t
WHERE NOT EXISTS (SELECT 1 FROM test_question AS tq WHERE tq.test_id = t.test_id)
UNION ALL SELECT 'included question belongs to course instructor', COUNT(*) FROM test_question AS tq
JOIN test AS t ON t.test_id = tq.test_id
JOIN course AS c ON c.course_id = t.course_id
JOIN question AS q ON q.question_id = tq.question_id
JOIN question_pool AS p ON p.pool_id = q.pool_id
WHERE c.instructor_id <> p.instructor_id
UNION ALL SELECT 'student was enrolled by the attempt date', COUNT(*) FROM attempt AS a
JOIN test AS t ON t.test_id = a.test_id
WHERE NOT EXISTS (
    SELECT 1 FROM enrollment AS e
    WHERE e.student_id = a.student_id AND e.course_id = t.course_id AND e.enroll_date <= DATE(a.start_time)
)
UNION ALL SELECT 'attempt starts inside test window and test is not draft', COUNT(*) FROM attempt AS a
JOIN test AS t ON t.test_id = a.test_id
WHERE a.start_time < t.start_date OR a.start_time >= t.end_date OR t.status = 'draft'
UNION ALL SELECT 'submission respects effective deadline', COUNT(*) FROM v_attempt_window
WHERE submit_time > deadline OR (status = 'expired' AND submit_time <> deadline)
UNION ALL SELECT 'answered question is included in attempted test', COUNT(*) FROM attempt_answer AS aa
JOIN attempt AS a ON a.attempt_id = aa.attempt_id
WHERE NOT EXISTS (
    SELECT 1 FROM test_question AS tq WHERE tq.test_id = a.test_id AND tq.question_id = aa.question_id
)
UNION ALL SELECT 'answer is within the open attempt interval', COUNT(*) FROM attempt_answer AS aa
JOIN v_attempt_window AS w ON w.attempt_id = aa.attempt_id
WHERE aa.answered_at < w.start_time OR aa.answered_at > COALESCE(w.submit_time, w.deadline)
UNION ALL SELECT 'derived score is within test total', COUNT(*) FROM v_attempt_score
WHERE score < 0 OR score > total_points;

CREATE VIEW se2230_mcq_normalization.enrollment_rebuilt AS
SELECT s.user_id AS student_id, s.student_number, c.course_id, c.course_code,
       c.course_name, c.description, i.user_id AS instructor_id, i.academic_title, e.enroll_date
FROM se2230_mcq.enrollment AS e
JOIN se2230_mcq.student AS s ON s.user_id = e.student_id
JOIN se2230_mcq.course AS c ON c.course_id = e.course_id
JOIN se2230_mcq.instructor AS i ON i.user_id = c.instructor_id;

CREATE VIEW se2230_mcq_normalization.matching_enrollments AS
SELECT f.student_id, f.course_id
FROM se2230_mcq_normalization.enrollment_flat AS f
JOIN se2230_mcq_normalization.enrollment_rebuilt AS r USING (student_id, course_id)
WHERE CAST(f.student_number AS BINARY) = CAST(r.student_number AS BINARY)
  AND CAST(f.course_code AS BINARY) = CAST(r.course_code AS BINARY)
  AND CAST(f.course_name AS BINARY) = CAST(r.course_name AS BINARY)
  AND (CAST(f.description AS BINARY) <=> CAST(r.description AS BINARY))
  AND f.instructor_id = r.instructor_id
  AND CAST(f.academic_title AS BINARY) = CAST(r.academic_title AS BINARY)
  AND f.enroll_date = r.enroll_date;

CREATE VIEW se2230_mcq_normalization.round_trip AS
SELECT (SELECT COUNT(*) FROM se2230_mcq_normalization.enrollment_flat) AS flat_rows,
       (SELECT COUNT(*) FROM se2230_mcq_normalization.enrollment_rebuilt) AS rebuilt_rows,
       (SELECT COUNT(*) FROM se2230_mcq_normalization.enrollment_flat AS f
        LEFT JOIN se2230_mcq_normalization.matching_enrollments AS m USING (student_id, course_id)
        WHERE m.student_id IS NULL) AS flat_minus_rebuilt,
       (SELECT COUNT(*) FROM se2230_mcq_normalization.enrollment_rebuilt AS r
        LEFT JOIN se2230_mcq_normalization.matching_enrollments AS m USING (student_id, course_id)
        WHERE m.student_id IS NULL) AS rebuilt_minus_flat;

CREATE VIEW v_table_counts AS
SELECT 'users' AS table_name, COUNT(*) AS row_count FROM users
UNION ALL SELECT 'instructor', COUNT(*) FROM instructor
UNION ALL SELECT 'student', COUNT(*) FROM student
UNION ALL SELECT 'course', COUNT(*) FROM course
UNION ALL SELECT 'enrollment', COUNT(*) FROM enrollment
UNION ALL SELECT 'question_pool', COUNT(*) FROM question_pool
UNION ALL SELECT 'topic', COUNT(*) FROM topic
UNION ALL SELECT 'question', COUNT(*) FROM question
UNION ALL SELECT 'question_topic', COUNT(*) FROM question_topic
UNION ALL SELECT 'choice', COUNT(*) FROM choice
UNION ALL SELECT 'test', COUNT(*) FROM test
UNION ALL SELECT 'test_question', COUNT(*) FROM test_question
UNION ALL SELECT 'attempt', COUNT(*) FROM attempt
UNION ALL SELECT 'attempt_answer', COUNT(*) FROM attempt_answer;

-- 3. Procedures and triggers
DELIMITER //

CREATE PROCEDURE assert_phase2_integrity() READS SQL DATA
IF EXISTS (SELECT 1 FROM v_phase2_audit WHERE violations > 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 integrity failure. Inspect v_phase2_audit.';
END IF//

CREATE PROCEDURE require_editable_questions(IN p_old INT, IN p_new INT) READS SQL DATA
IF EXISTS (
    SELECT 1 FROM test_question AS tq JOIN test AS t ON t.test_id = tq.test_id
    WHERE tq.question_id IN (p_old, p_new)
      AND (t.status = 'published' OR EXISTS (SELECT 1 FROM attempt AS a WHERE a.test_id = t.test_id))
) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A published or attempted test protects this question.';
END IF//

CREATE PROCEDURE require_editable_question(IN p_question INT) READS SQL DATA
    CALL require_editable_questions(p_question, p_question)//

CREATE PROCEDURE require_editable_test(IN p_test INT) READS SQL DATA
IF EXISTS (
    SELECT 1 FROM test AS t WHERE t.test_id = p_test
      AND (t.status = 'published' OR EXISTS (SELECT 1 FROM attempt AS a WHERE a.test_id = t.test_id))
) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The question list of a published or attempted test is frozen.';
END IF//

CREATE PROCEDURE require_own_question(IN p_test INT, IN p_question INT) READS SQL DATA
IF NOT EXISTS (
    SELECT 1 FROM test AS t JOIN course AS c ON c.course_id = t.course_id
    JOIN question AS q ON q.question_id = p_question
    JOIN question_pool AS p ON p.pool_id = q.pool_id
    WHERE t.test_id = p_test AND p.instructor_id = c.instructor_id
) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Test and question must belong to the same instructor.';
END IF//

CREATE TRIGGER test_create_draft BEFORE INSERT ON test FOR EACH ROW
IF NEW.status = 'published' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Add the test questions before publishing.';
END IF//

CREATE TRIGGER test_before_change BEFORE UPDATE ON test FOR EACH ROW
BEGIN
    IF (OLD.status = 'published' OR EXISTS (SELECT 1 FROM attempt WHERE test_id = OLD.test_id))
       AND (NEW.course_id <> OLD.course_id OR NEW.duration_minutes <> OLD.duration_minutes
            OR NEW.start_date <> OLD.start_date OR NEW.end_date <> OLD.end_date) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A published or attempted test has a fixed course and timing.';
    END IF;
    IF NEW.status = 'draft' AND EXISTS (SELECT 1 FROM attempt WHERE test_id = OLD.test_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A test with attempts cannot return to draft.';
    END IF;
    IF NEW.status = 'published' AND OLD.status <> 'published' THEN
        IF NOT EXISTS (SELECT 1 FROM test_question WHERE test_id = OLD.test_id)
           OR EXISTS (
               SELECT 1 FROM test_question AS tq
               JOIN v_question_readiness AS ready ON ready.question_id = tq.question_id
               JOIN question AS q ON q.question_id = tq.question_id
               JOIN question_pool AS p ON p.pool_id = q.pool_id
               JOIN course AS c ON c.course_id = NEW.course_id
               WHERE tq.test_id = OLD.test_id
                 AND (ready.topic_count = 0 OR ready.choice_count NOT BETWEEN 2 AND 6
                      OR ready.correct_count <> 1 OR p.instructor_id <> c.instructor_id)
           ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Publishing requires complete, instructor-owned questions.';
        END IF;
    END IF;
END//

CREATE TRIGGER inclusion_before_insert BEFORE INSERT ON test_question FOR EACH ROW
BEGIN
    CALL require_editable_test(NEW.test_id);
    CALL require_own_question(NEW.test_id, NEW.question_id);
END//

CREATE TRIGGER inclusion_before_update BEFORE UPDATE ON test_question FOR EACH ROW
BEGIN
    CALL require_editable_test(OLD.test_id);
    IF NEW.test_id <> OLD.test_id THEN
        CALL require_editable_test(NEW.test_id);
    END IF;
    CALL require_own_question(NEW.test_id, NEW.question_id);
END//

CREATE TRIGGER inclusion_before_delete BEFORE DELETE ON test_question FOR EACH ROW
    CALL require_editable_test(OLD.test_id)//

CREATE TRIGGER question_before_update BEFORE UPDATE ON question FOR EACH ROW
    CALL require_editable_questions(OLD.question_id, NEW.question_id)//
CREATE TRIGGER question_before_delete BEFORE DELETE ON question FOR EACH ROW
    CALL require_editable_question(OLD.question_id)
    //

CREATE TRIGGER choice_before_insert BEFORE INSERT ON choice FOR EACH ROW
    CALL require_editable_question(NEW.question_id)//
CREATE TRIGGER choice_before_update BEFORE UPDATE ON choice FOR EACH ROW
    CALL require_editable_questions(OLD.question_id, NEW.question_id)//
CREATE TRIGGER choice_before_delete BEFORE DELETE ON choice FOR EACH ROW
    CALL require_editable_question(OLD.question_id)//

CREATE TRIGGER question_topic_before_insert BEFORE INSERT ON question_topic FOR EACH ROW
    CALL require_editable_question(NEW.question_id)//
CREATE TRIGGER question_topic_before_update BEFORE UPDATE ON question_topic FOR EACH ROW
    CALL require_editable_questions(OLD.question_id, NEW.question_id)//
CREATE TRIGGER question_topic_before_delete BEFORE DELETE ON question_topic FOR EACH ROW
    CALL require_editable_question(OLD.question_id)//

CREATE TRIGGER attempt_before_insert BEFORE INSERT ON attempt FOR EACH ROW
IF NEW.status <> 'in progress' OR NOT EXISTS (
    SELECT 1 FROM test AS t JOIN enrollment AS e ON e.course_id = t.course_id
    WHERE t.test_id = NEW.test_id AND e.student_id = NEW.student_id
      AND e.enroll_date <= DATE(NEW.start_time) AND t.status = 'published'
      AND NEW.start_time >= t.start_date AND NEW.start_time < t.end_date
) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Start an open attempt as an enrolled student inside the published test window.';
END IF//

CREATE TRIGGER attempt_before_update BEFORE UPDATE ON attempt FOR EACH ROW
BEGIN
    DECLARE v_deadline DATETIME;
    IF NEW.attempt_id <> OLD.attempt_id OR NEW.student_id <> OLD.student_id
       OR NEW.test_id <> OLD.test_id OR NEW.start_time <> OLD.start_time THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The identity and start time of an attempt are fixed.';
    END IF;
    IF OLD.status <> 'in progress'
       AND (NEW.status <> OLD.status OR NOT (NEW.submit_time <=> OLD.submit_time)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A completed attempt is final.';
    END IF;
    IF NEW.status IN ('submitted', 'expired') THEN
        SELECT LEAST(TIMESTAMPADD(MINUTE, t.duration_minutes, OLD.start_time), t.end_date)
          INTO v_deadline FROM test AS t WHERE t.test_id = OLD.test_id;
        IF NEW.submit_time > v_deadline OR (NEW.status = 'expired' AND NEW.submit_time <> v_deadline)
           OR EXISTS (SELECT 1 FROM attempt_answer AS aa
                      WHERE aa.attempt_id = OLD.attempt_id AND aa.answered_at > NEW.submit_time) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid submission time for this attempt.';
        END IF;
    END IF;
END//

CREATE PROCEDURE require_open_answer(IN p_attempt INT, IN p_question INT, IN p_time DATETIME) READS SQL DATA
IF NOT EXISTS (
    SELECT 1 FROM v_attempt_window AS w
    JOIN test_question AS tq ON tq.test_id = w.test_id
    WHERE w.attempt_id = p_attempt AND tq.question_id = p_question
      AND w.status = 'in progress' AND p_time BETWEEN w.start_time AND w.deadline
) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Answer must fit this open attempt, its test and its deadline.';
END IF//

CREATE TRIGGER answer_before_insert BEFORE INSERT ON attempt_answer FOR EACH ROW
    CALL require_open_answer(NEW.attempt_id, NEW.question_id, NEW.answered_at)//

CREATE TRIGGER answer_before_update BEFORE UPDATE ON attempt_answer FOR EACH ROW
BEGIN
    IF NEW.attempt_id <> OLD.attempt_id OR NEW.question_id <> OLD.question_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An answer belongs to one attempt and question.';
    END IF;
    CALL require_open_answer(NEW.attempt_id, NEW.question_id, NEW.answered_at);
END//

CREATE TRIGGER answer_before_delete BEFORE DELETE ON attempt_answer FOR EACH ROW
IF EXISTS (SELECT 1 FROM attempt WHERE attempt_id = OLD.attempt_id AND status <> 'in progress') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A completed attempt protects its answers.';
END IF//

CREATE PROCEDURE expire_due_attempts(IN p_as_of DATETIME) MODIFIES SQL DATA
    UPDATE attempt AS a JOIN test AS t ON t.test_id = a.test_id
    SET a.status = 'expired',
        a.submit_time = LEAST(TIMESTAMPADD(MINUTE, t.duration_minutes, a.start_time), t.end_date)
    WHERE a.status = 'in progress'
      AND LEAST(TIMESTAMPADD(MINUTE, t.duration_minutes, a.start_time), t.end_date) <= p_as_of//

DELIMITER ;
