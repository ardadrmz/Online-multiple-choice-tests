-- 1. Schema 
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

-- 4. Sample inputs
CREATE TEMPORARY TABLE seed_course_input (
    course_id INT PRIMARY KEY, course_code VARCHAR(30), course_name VARCHAR(150),
    description TEXT, instructor_id INT, academic_title VARCHAR(100), topic_name VARCHAR(150)
) ENGINE=InnoDB;
INSERT INTO seed_course_input
    (course_id, course_code, course_name, description, instructor_id, academic_title, topic_name) VALUES
    (1, 'DB201', 'Relational Database Design', 'Keys, dependencies and relational design.', 1, 'Professor', 'Relational databases'),
    (2, 'NET201', 'Computer Networks', 'Transport, addressing and subnetting.', 2, 'Associate Professor', 'Computer networks'),
    (3, 'ARC201', 'Computer Architecture', 'Processor datapaths and memory behavior.', 3, 'Assistant Professor', 'Computer architecture'),
    (4, 'OS201', 'Operating Systems', 'Processes, scheduling and virtual memory.', 4, 'Lecturer', 'Operating systems'),
    (5, 'DS201', 'Data Structures', 'Linear structures and search trees.', 5, 'Professor', 'Data structures'),
    (6, 'ALG201', 'Algorithms', 'Complexity, graphs and problem solving.', 6, 'Associate Professor', 'Algorithms'),
    (7, 'DIG201', 'Digital Logic', 'Boolean logic and sequential circuits.', 7, 'Assistant Professor', 'Digital logic'),
    (8, 'EMB201', 'Embedded Systems', 'Microcontroller peripherals and interrupts.', 8, 'Lecturer', 'Embedded systems'),
    (9, 'C201', 'Systems Programming in C', 'Pointers, storage and types.', 9, 'Professor', 'C programming'),
    (10, 'SWE201', 'Software Engineering', 'Requirements, interfaces and version control.', 10, 'Associate Professor', 'Software engineering'),
    (11, 'MEM201', 'Memory Systems', 'Caches, main memory and locality.', 11, 'Assistant Professor', 'Memory systems'),
    (12, 'MAT201', 'Discrete Mathematics', 'Sets, graphs and counting.', 12, 'Lecturer', 'Discrete mathematics'),
    (13, 'STA201', 'Probability for Engineers', 'Random variables and expectation.', 13, 'Professor', 'Probability'),
    (14, 'NUM201', 'Numerical Methods', 'Approximation and iterative solvers.', 14, 'Associate Professor', 'Numerical methods'),
    (15, 'LA201', 'Linear Algebra', 'Matrices, rank and vector spaces.', 15, 'Assistant Professor', 'Linear algebra'),
    (16, 'CMP201', 'Compiler Design', 'Tokens, parsing and intermediate code.', 16, 'Lecturer', 'Compilers'),
    (17, 'CON201', 'Concurrent Programming', 'Threads and synchronization.', 17, 'Professor', 'Concurrency'),
    (18, 'TST201', 'Software Testing', 'Test design and coverage.', 18, 'Associate Professor', 'Software testing'),
    (19, 'IR201', 'Information Retrieval', 'Indexes and retrieval evaluation.', 19, 'Assistant Professor', 'Information retrieval'),
    (20, 'DST201', 'Distributed Systems', 'Communication, replication and clocks.', 20, 'Lecturer', 'Distributed systems'),
    (21, 'DB301', 'Applied Database Design', 'Schema design workshop.', 1, 'Professor', NULL),
    (22, 'NET301', 'Network Protocols', NULL, 2, 'Associate Professor', NULL),
    (23, 'ARC301', 'Processor Design', 'Datapath and control design.', 3, 'Assistant Professor', NULL),
    (24, 'OS301', 'Systems Laboratory', NULL, 4, 'Lecturer', NULL);

CREATE TEMPORARY TABLE seed_question_input (
    question_id INT PRIMARY KEY,
    pool_id INT NOT NULL,
    topic_id INT NOT NULL,
    second_topic INT,
    difficulty_level VARCHAR(10) NOT NULL,
    question_text TEXT NOT NULL,
    correct_no INT NOT NULL,
    option_1 TEXT NOT NULL, option_2 TEXT NOT NULL,
    option_3 TEXT NOT NULL, option_4 TEXT NOT NULL
) ENGINE=InnoDB;

INSERT INTO seed_question_input (question_id, pool_id, topic_id, second_topic, difficulty_level, question_text, correct_no, option_1, option_2, option_3, option_4) VALUES
    (1, 1, 1, NULL, 'easy', 'Which constraint identifies each row of a relation?', 1, 'Primary key', 'Column default', 'Foreign key alone', 'Sort order'),
    (2, 1, 1, NULL, 'medium', 'A student may enroll in many courses and a course may have many students. Which design records the enrollment date?', 2, 'One date on each student', 'A junction table keyed by student and course', 'One date on each course', 'One column per student in Course'),
    (3, 21, 1, NULL, 'hard', 'A nontrivial dependency X -> Y holds. What must be true of X for the relation to satisfy BCNF?', 3, 'X contains exactly one attribute', 'Y is a prime attribute', 'X is a superkey', 'X is always a foreign key'),
    (4, 2, 2, NULL, 'easy', 'Which transport protocol provides an ordered byte stream?', 4, 'UDP', 'IP', 'ARP', 'TCP'),
    (5, 2, 2, NULL, 'medium', 'How many IPv4 addresses are in a /27 subnet, including reserved addresses?', 1, '32', '16', '30', '64'),
    (6, 22, 2, 20, 'hard', 'Which field lets a receiving host deliver a UDP datagram to an application socket?', 2, 'Time to live', 'Destination port', 'Header checksum alone', 'Source MAC address'),
    (7, 3, 3, NULL, 'easy', 'Which register normally holds the address of the next instruction to fetch?', 3, 'Status register', 'Stack top value', 'Program counter', 'Instruction opcode'),
    (8, 3, 3, NULL, 'medium', 'In a five-stage pipeline, a load followed by an instruction that needs its result creates which dependency?', 4, 'Write after write', 'Write after read', 'No data dependency', 'Read after write'),
    (9, 23, 3, 11, 'hard', 'A byte-addressed cache has 32-byte blocks. How many address bits select a byte within a block?', 1, '5', '4', '6', '32'),
    (10, 4, 4, NULL, 'easy', 'What does a scheduler select from the ready queue?', 2, 'A virtual page size', 'A process or thread to run', 'A disk sector number', 'A source file to compile'),
    (11, 4, 4, NULL, 'medium', 'Which event occurs when a process accesses a virtual page that is valid but has no resident frame?', 3, 'An arithmetic overflow', 'An unconditional context switch to the same process', 'A page fault', 'A cache write hit'),
    (12, 24, 4, 17, 'hard', 'Two threads update a shared counter. What does a mutex provide around the update?', 4, 'A larger time slice', 'Automatic page replacement', 'A private copy of every file', 'Mutual exclusion'),
    (13, 5, 5, NULL, 'easy', 'Which operation removes the newest element from a stack?', 1, 'Pop', 'Enqueue', 'Peek', 'Append'),
    (14, 5, 5, NULL, 'medium', 'Which traversal lists keys of a binary search tree in ascending order?', 2, 'Pre-order', 'In-order', 'Post-order', 'Level-order'),
    (15, 25, 5, 6, 'hard', 'Which property makes a queue suitable for breadth-first search?', 3, 'Sorted by key', 'Last in, first out', 'First in, first out', 'Random access by weight'),
    (16, 6, 6, NULL, 'easy', 'What is the worst-case search time of binary search on a sorted array of n elements?', 4, 'O(1)', 'O(n log n)', 'O(n squared)', 'O(log n)'),
    (17, 6, 6, NULL, 'medium', 'Which algorithm finds shortest paths from one source when all edge weights are nonnegative?', 1, 'Dijkstra', 'Kruskal', 'Depth-first search in all cases', 'Merge sort'),
    (18, 26, 6, NULL, 'hard', 'Which design technique stores solutions to overlapping subproblems?', 2, 'Linear probing', 'Dynamic programming', 'Round-robin scheduling', 'Lexical analysis'),
    (19, 7, 7, NULL, 'easy', 'Which two-input gate outputs 1 exactly when its inputs differ?', 3, 'AND', 'NOR', 'XOR', 'XNOR'),
    (20, 7, 7, NULL, 'medium', 'How many select bits are required by an 8-to-1 multiplexer?', 4, '2', '4', '8', '3'),
    (21, 27, 7, 3, 'hard', 'What does an edge-triggered D flip-flop capture at its active clock edge?', 1, 'The D input', 'The inverse of Q in all cases', 'The clock frequency', 'The previous two inputs'),
    (22, 8, 8, NULL, 'easy', 'Which peripheral can periodically interrupt a microcontroller without software delay loops?', 2, 'GPIO output latch alone', 'Hardware timer', 'A constant in flash', 'The linker'),
    (23, 8, 8, NULL, 'medium', 'Which interface uses SCL and SDA?', 3, 'UART', 'SPI', 'I2C', 'Parallel RGB'),
    (24, 28, 8, 9, 'hard', 'For memory-mapped I/O in C, which qualifier makes each specified register access observable to the compiler?', 4, 'static', 'inline', 'restrict', 'volatile'),
    (25, 9, 9, NULL, 'easy', 'What does the C operator & return when applied to a variable with an address?', 1, 'Its address', 'Its stored byte count', 'Its alignment only', 'Its bitwise complement'),
    (26, 9, 9, NULL, 'medium', 'Which C library function returns zero-initialized allocated storage?', 2, 'malloc', 'calloc', 'realloc in every case', 'free'),
    (27, 29, 9, NULL, 'hard', 'For int a[10], which expression points one element past the end?', 3, 'a + 9', '&a[0] + 1', 'a + 10', 'a - 1'),
    (28, 10, 10, NULL, 'easy', 'Which artifact records a change to a requirement together with its reason?', 4, 'A machine opcode', 'A cache line', 'A thread ID', 'A change log'),
    (29, 10, 10, NULL, 'medium', 'What is a merge conflict in version control?', 1, 'Changes that the merge tool cannot reconcile automatically', 'Any commit that creates a branch', 'A missing executable permission', 'A failed DNS lookup'),
    (30, 30, 10, 18, 'hard', 'Which test checks that cooperating modules obey their interface contracts?', 2, 'An instruction decode test only', 'An integration test', 'A typography review', 'A compiler token count'),
    (31, 11, 11, NULL, 'easy', 'Which storage typically holds recently accessed main-memory blocks close to the CPU?', 3, 'Boot firmware only', 'An I/O cable', 'Cache', 'A source file'),
    (32, 11, 11, NULL, 'medium', 'Accessing nearby array elements illustrates which property?', 4, 'Mutual exclusion', 'Priority inversion', 'Lexical scope', 'Spatial locality'),
    (33, 31, 11, 3, 'hard', 'A cache has 64 lines and 32 bytes per line. What is its data capacity?', 1, '2048 bytes', '1024 bytes', '4096 bytes', '96 bytes'),
    (34, 12, 12, NULL, 'easy', 'What is the number of subsets of a set with four elements?', 2, '8', '16', '4', '24'),
    (35, 12, 12, NULL, 'medium', 'In an undirected graph, what does the sum of vertex degrees equal?', 3, 'The number of vertices', 'The number of components', 'Twice the number of edges', 'Half the number of edges'),
    (36, 32, 12, NULL, 'hard', 'Which property requires a relation to contain (x, x) for every x in its underlying set?', 4, 'Symmetry', 'Antisymmetry', 'Transitivity', 'Reflexivity'),
    (37, 13, 13, NULL, 'easy', 'What is the probability of tails on a fair coin toss?', 1, '1/2', '1/4', '1', '0'),
    (38, 13, 13, NULL, 'medium', 'For independent events of probabilities 0.2 and 0.5, what is the probability both occur?', 2, '0.7', '0.1', '0.3', '0.4'),
    (39, 33, 13, 12, 'hard', 'What is the expected value of a fair six-sided die with faces 1 through 6?', 3, '3', '4', '3.5', '6'),
    (40, 14, 14, NULL, 'easy', 'Which method repeatedly halves a sign-changing interval for a continuous function?', 4, 'Gaussian elimination', 'Trapezoidal integration', 'Forward difference', 'Bisection'),
    (41, 14, 14, NULL, 'medium', 'What information does Newton iteration for one variable ordinarily use in addition to the function value?', 1, 'The derivative', 'The data type of the root', 'The period of the function', 'The integral over all real numbers'),
    (42, 34, 14, NULL, 'hard', 'For y prime = 2 and step size 0.1, what increase in y does one explicit Euler step give?', 2, '0.05', '0.2', '2.1', '20'),
    (43, 15, 15, NULL, 'easy', 'Which matrix leaves every compatible vector unchanged under multiplication?', 3, 'The zero matrix', 'Every diagonal matrix', 'The identity matrix', 'Every symmetric matrix'),
    (44, 15, 15, NULL, 'medium', 'What is the determinant of a diagonal matrix with diagonal entries 2, 3 and 4?', 4, '9', '14', '12', '24'),
    (45, 35, 15, NULL, 'hard', 'What is the rank of a matrix whose columns are all zero?', 1, '0', '1', 'Its number of rows', 'Its number of columns'),
    (46, 16, 16, NULL, 'easy', 'Which compiler phase groups characters into tokens?', 2, 'Register allocation', 'Lexical analysis', 'Linking', 'Instruction scheduling'),
    (47, 16, 16, NULL, 'medium', 'What does a parser typically construct from a sequence of tokens?', 3, 'A page table', 'A network route', 'A syntax tree', 'A process queue'),
    (48, 36, 16, 6, 'hard', 'Replacing a literal expression 3 * 4 with 12 at compile time is called what?', 4, 'Loop unrolling', 'Deadlock avoidance', 'Dynamic dispatch', 'Constant folding'),
    (49, 17, 17, NULL, 'easy', 'Which primitive lets one thread wait until another signals that work is available?', 1, 'A semaphore', 'A clock divider alone', 'An instruction mnemonic', 'A type alias'),
    (50, 17, 17, NULL, 'medium', 'Two threads each hold a lock and wait forever for the other lock. What has happened?', 2, 'Successful preemption', 'Deadlock', 'A compulsory cache miss', 'Tail recursion'),
    (51, 37, 17, 4, 'hard', 'Which operation can perform a read, an addition and a write as one indivisible step?', 3, 'An ordinary three-statement sequence', 'A compiler comment', 'Atomic fetch-and-add', 'A nonblocking socket read'),
    (52, 18, 18, NULL, 'easy', 'Which testing technique selects values at and near the limits of an input range?', 4, 'Loop interchange', 'Register renaming', 'Packet switching', 'Boundary value analysis'),
    (53, 18, 18, NULL, 'medium', 'A test passes, a change is made, and the same test now fails. What kind of fault may it reveal?', 1, 'A regression', 'A guaranteed hardware failure', 'A new requirement by definition', 'A type of index'),
    (54, 38, 18, 10, 'hard', 'For the condition n > 0, which pair exercises both outcomes?', 2, '1 and 2', '0 and 1', '-2 and -1', '0 and -1'),
    (55, 19, 19, NULL, 'easy', 'Which index maps terms to lists of matching documents?', 3, 'A page table', 'A stack frame', 'An inverted index', 'An export table'),
    (56, 19, 19, NULL, 'medium', 'A search returns 10 documents, of which 8 are relevant. What is its precision?', 4, '0.2', '1.25', '8.0', '0.8'),
    (57, 39, 19, 13, 'hard', 'A collection has 20 relevant documents and a query retrieves 5 of them. What is recall?', 1, '0.25', '0.75', '4.0', '0.05'),
    (58, 20, 20, NULL, 'easy', 'What is replication in a distributed storage system?', 2, 'Running every request on one thread', 'Keeping copies of data on multiple nodes', 'Using a single file descriptor', 'Sorting a log alphabetically'),
    (59, 20, 20, NULL, 'medium', 'Which concept concerns whether a service can keep responding when a component fails?', 3, 'Lexical scoping', 'Instruction encoding', 'Fault tolerance', 'Static linking'),
    (60, 40, 20, 2, 'hard', 'What does idempotence mean for a request?', 4, 'Every response has identical latency', 'It always uses UDP', 'It can only execute once', 'Repeating it has the same intended effect as applying it once');

-- 5. Sample data
DELIMITER //
CREATE PROCEDURE load_phase2_sample() MODIFIES SQL DATA
BEGIN
    DECLARE v_safe_updates INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET SESSION sql_safe_updates = v_safe_updates;
        RESIGNAL;
    END;
    SET v_safe_updates = @@SESSION.sql_safe_updates;
    SET SESSION sql_safe_updates = 0;
    START TRANSACTION;

    INSERT INTO se2230_mcq_normalization.enrollment_flat
        (student_id, student_number, course_id, course_code, course_name, description, instructor_id, academic_title, enroll_date)
    WITH RECURSIVE students(n) AS (
        SELECT 0 UNION ALL SELECT n + 1 FROM students WHERE n < 39
    ), slots(course_offset, day_offset) AS (
        SELECT 0, 0 UNION ALL SELECT 1, 2 UNION ALL SELECT 9, 4
    )
    SELECT 101 + s.n, CONCAT('S', 26001 + s.n), c.course_id, c.course_code, c.course_name,
           c.description, c.instructor_id, c.academic_title, ADDDATE('2026-09-07', MOD(3 * s.n + slot.day_offset, 17))
    FROM students AS s CROSS JOIN slots AS slot
    JOIN seed_course_input AS c ON c.course_id = 1 + MOD(5 * s.n + slot.course_offset, 24);

    INSERT INTO users (user_id, first_name, last_name, email, password_hash) VALUES
        (1, 'Ada', 'Acar', 'demo001@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$UC0dWU7Van8Kxu2dODnaVA$X95sLgYUACDZAfTUzenQNsOA7dHiDQPUTcfRqZjdm7E'),
        (2, 'Mert', 'Ekin', 'demo002@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$CAm6TWJl2EaKPXe7l+zkAQ$7pm42/sk+ftjJGxZEio9vGiy1SRqo/5VTdLBdtvqaiA'),
        (3, 'Ela', 'Kurt', 'demo003@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$4Clx3bOGo2HHW7wPkcl8ww$MV1OzFn72tfuk51qf50gwVm9Nfeyy5hC9KSyblb4lJY'),
        (4, 'Deniz', 'Aksoy', 'demo004@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$5WA0Lt6tkeUfdT/r2oJkRQ$dGMXi0q27xtubJSAwLPjKAqtAWZoXa23eoJVN3YkRt8'),
        (5, 'Selin', 'Ergin', 'demo005@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$K3ieCytHTpPM9VzdaJPHug$imzotwZHg6uzMQNgd4sluMx7MuN4BuXDCM9+EoKGHEQ'),
        (6, 'Eren', 'Onat', 'demo006@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$ml+QlBxAl6ccclXJDlNijQ$8P/wSsHiKWzrJpvjYpEpB233by46K0oz20wM0oqQEWY'),
        (7, 'Duru', 'Alkan', 'demo007@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$qPG0qQiX7O+aRgSdBtxzPQ$v/PZIaJa5iN2VQ5ko5C7FsCJo25G3sXE4zQ63HN2DSM'),
        (8, 'Can', 'Erol', 'demo008@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$wGIzSshpQheII5H2sQ0kEQ$xfxQlD2DVrmt/5pd+z23cVLeBNEMI+Tvs5WEoLhJLTo'),
        (9, 'Mina', 'Ozen', 'demo009@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$VhBUEu0IsU8Tb1HgLdoWBw$IL1p3+BQ+Zl/24MPajN6G/OJLRXjNq03RLBxeQbNOXQ'),
        (10, 'Efe', 'Aydin', 'demo010@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$4FZ6r0YWKYEv6Z4b1A4ZJw$x5/H2zdn+IGySBUavj/GBS8pRRFmoWY0+nKClBl6I44'),
        (11, 'Lina', 'Guler', 'demo011@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$bPsgrMWIyIeSvcKfCpTXdA$dFsFcSMaKH7rpNKdIEEa53fbL4ur9TeuDG5JxO/X+14'),
        (12, 'Bora', 'Sari', 'demo012@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$7oEGTds6aowf2o+Rzkbwkw$Rc6DpSl+06rH9HRbNJLwYTvL3CQ2HnKFCbvKEJtd88w'),
        (13, 'Aylin', 'Bayar', 'demo013@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$hCsr1s5lgYDCY9OScgwWqA$wpAW3oRWlAjoqqAKq/tmPT4mZuJfh37PqIrRXl2oAkg'),
        (14, 'Kerem', 'Inan', 'demo014@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$O/LVzqZvbKgSe6akjnKX3g$Q0UU79+2NozjuVo+lRLkvkq0QLp11WbhS1hvdMx63EI'),
        (15, 'Ipek', 'Tekin', 'demo015@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$88KfFxbmWDrsLQnPw44nXw$R+RJfDfPrI+mdSAOtQxs/NKUsTyTn2W3BMbMXYkO2Fc'),
        (16, 'Emir', 'Demir', 'demo016@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$1tgJXh5yABos03wfE/j85w$9c+rF0Dft6J36MF5MrvVzGmdBtg54sjHKW5uc8ahFU4'),
        (17, 'Ceren', 'Kaya', 'demo017@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$KpzO8yZqyWReObMlXI2LYw$8pJnHFiGR7R7Z6n/77J5aFvFu50JQ+o3M5qDgvQHHS8'),
        (18, 'Aras', 'Yilmaz', 'demo018@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$e9ZWqHWlF3V+zzJ0d+y2UQ$NJnXLKnZuvItArYFIDwWKmEZdJ3vsc57B8j12rFZ78k'),
        (19, 'Ece', 'Deniz', 'demo019@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$1kSGQ1lWv3JGSueSCEirWg$kfNlqI/U6qys5YyFPCo9IM4hP/r3qwBvMQzZ9eSqUAo'),
        (20, 'Onur', 'Kilic', 'demo020@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$RN7I2uD57wzAr9EwxXEicg$9/o1GSLXXt3qvnups5l7JALeUf1Q/Snopk20dzSJY1M'),
        (101, 'Ada', 'Aydin', 'demo101@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$UMC7iDIN7wU6/A7ZAUG/Fw$8s/s/ggx6cauLiykos2un5Vgoi45Os3IHSXjp3TmSI0'),
        (102, 'Mert', 'Guler', 'demo102@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$s0tcARiN9N7r/kOALw5UOg$qa1lYyxtSNTQ0c+m7wD4QiMdDfiGzQB+ZUvKK4JJJ+0'),
        (103, 'Ela', 'Sari', 'demo103@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$1HakaF/fnJIbS58Qf+xUAQ$sNuW64uJa9xplrb0e6dZ3CKMx2TakTgtWSXSJI6M/mA'),
        (104, 'Deniz', 'Bayar', 'demo104@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$pOZr9W0VcjzvQEJz/Wz/fQ$YAiyLkXmBB1eE7Uq2jkeJrO3MAuusLpJsDG1goT7Z+s'),
        (105, 'Selin', 'Inan', 'demo105@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$4Rwl3lvCpQFf3zUYj97rRA$UySXysQt5JKY/yPIIiZwa0hZAtEZUtOEMXkFZ2PZ0mY'),
        (106, 'Eren', 'Tekin', 'demo106@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$HgONcmJdlVpQNT5lES9HrA$Xt2A5Y6LAqzCZNAIbB5QwGkgLbhaMwRiS60VGoKlJV0'),
        (107, 'Duru', 'Demir', 'demo107@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$OiATrTDSFckMiERAMY4lvw$KiBb9HZKUOJb61/Iyji8hE/vsubk/4KEHQS6c9hP/hg'),
        (108, 'Can', 'Kaya', 'demo108@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$GEsizERAk+qCQl0eUQWzgw$iBxgU66JKmXBN8Xq5NbtMgcZJi4RUa0Zs1LYMiZ3wVo'),
        (109, 'Mina', 'Yilmaz', 'demo109@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$yVhS9aSDM9aN1Qtuj+Tg7w$7u3vAyX2YPai7eXzFtU+/2UAbFccXzrCCjNE7fF3hfQ'),
        (110, 'Efe', 'Deniz', 'demo110@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$Ou4DD7SnG0IkQ7Ha2lD0IQ$2QKFWaB/FPTBeyFVP+W8bpd1++FExSBYsfo/ltliTq4'),
        (111, 'Lina', 'Kilic', 'demo111@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$vGoO5CJ/f0k8jAfohlSE/g$dyH0yKGMdtspRk8v3LQME0tLFz0p0TYjtyH1RmwTfrc'),
        (112, 'Bora', 'Acar', 'demo112@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$nU+ClOsEjCyRk6TppwNfkg$q6txFgmReWAJoqcKdV3NKI0cOYlk1K98I0THhvuIaS8'),
        (113, 'Aylin', 'Ekin', 'demo113@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$C/AYqmz0pqGkKuijXicNmQ$t5pH+yo5/U9ptnXqUsARZO35P5TGcoOOdyhOqbo14GQ'),
        (114, 'Kerem', 'Kurt', 'demo114@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$wLySSdn9mQk+jSsqJUM1kg$EDMqCKBGyzykeBABhl1Z2OLTjUTyuvfEhb+H1AZmG4U'),
        (115, 'Ipek', 'Aksoy', 'demo115@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$TJyhmCkFwPWrs9Nf1yeM+g$egt89aO2DbuEvkkZAjtX0zOpv0xXRPmsP0KnFXCtRQ8'),
        (116, 'Emir', 'Ergin', 'demo116@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$CmaRRltHSMWKgwBF5eO0mg$uRW6n/Ux8XV3B6+GBpS9Byykk+xADexrBt1wa0RKQG0'),
        (117, 'Ceren', 'Onat', 'demo117@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$S0NFdD9gCDCTIxbw3szoHg$HgHvdT1bEvTste4yyJpXFcN0DKFGTLHOsTNnJT5QnBs'),
        (118, 'Aras', 'Alkan', 'demo118@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$wYdfMqi8lbaBLYv/HNnwNA$3NKuVhRUYu1nUoVjOJHMw+3jOCwbPIeux1Tyi3WgbMo'),
        (119, 'Ece', 'Erol', 'demo119@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$eAWUpgSGQho8r+pEwWV7vA$tssDYwUxgM/IHxKaloDSEPnOndeMvqlkgxmTiLIVYUs'),
        (120, 'Onur', 'Ozen', 'demo120@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$jXbUQhU6bInSlGqe7Bpm2Q$boOUKfjCZhAQbvbh0o2AJ6jmNrI9e2ICFp0u9mIf8qM'),
        (121, 'Ada', 'Deniz', 'demo121@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$e9EJbc9wdvhgfcH6HuASPw$3/PQbxcg6VZeFHw0imj3mH9AqqYPAdDf69HVufM5Byk'),
        (122, 'Mert', 'Kilic', 'demo122@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$ASoChjTOjJaL0af4iwTXVA$Il4nZgIngCONFLQMuXhNhpvwCodUSfCgVCDR1C4BxqM'),
        (123, 'Ela', 'Acar', 'demo123@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$+E9Sp56m6oZ0/P1KtAUHsw$1OQc4mD6On8CUYIIxILT84SaqTMz64TeNC0X/ICjcDs'),
        (124, 'Deniz', 'Ekin', 'demo124@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$fR56eZsTGfo02sbXOh2fHQ$bxttLga0oec/A4u0XEJl28reim4CF16UBNpMO073mmY'),
        (125, 'Selin', 'Kurt', 'demo125@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$LEqbrXeBZe2hjh1iOkQMAA$7D+RdeaaG2/lXwatycKcvF5CgxbKCQZ5KXplJCE8uSE'),
        (126, 'Eren', 'Aksoy', 'demo126@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$tX5F3bPVtHnt9U1n7TqHuQ$3l0GxmCK7vs99MosNwDyLKTYVq6oBJVBChAJSqb3SOs'),
        (127, 'Duru', 'Ergin', 'demo127@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$CJW24gqzy5p4Md+6TibfKw$7YT7eCXN0GIRGWLynU9NMN7Grkg5vK0Yw3tnw+lzTFQ'),
        (128, 'Can', 'Onat', 'demo128@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$D37lVUbjdAgKP/+7cBTQJw$0oZ0IvjJcmCuzbN8h1XUPDxYVO17zOekifjnjK+QyPQ'),
        (129, 'Mina', 'Alkan', 'demo129@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$sYErkMHFa+K0kgrg+reYaA$dbow4ZtrTLgb5fNzNceBZJlLytsvLYosorS5vq3HjNg'),
        (130, 'Efe', 'Erol', 'demo130@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$p/mok9VOzaLHJDWAoj3s4g$VEKLFkYi5X24jE3AoprqyfmJHGLX/rj2PjKQOwpiPwE'),
        (131, 'Lina', 'Ozen', 'demo131@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$oP1jhpKve5oK50f4L/lULw$SNHi4emokjjGbvt5Rnt562Y7lOdyLZIZuWckMNPq8vA'),
        (132, 'Bora', 'Aydin', 'demo132@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$J0s4WmrmXOkM1vSuBSLtHA$DSYhHaoQpP1VjsgFm+wYi87iZ2+hwYXFj/QDhHbs4nA'),
        (133, 'Aylin', 'Guler', 'demo133@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$fnk60X3+3n7DPDt6lF9ZcA$GCanJ7PzlRe5JuydueS+Js+d36772tUzlXt8AYoKeJA'),
        (134, 'Kerem', 'Sari', 'demo134@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$m27xVPMV9sxGtZObMStuDA$o63dOrSLgO1IJw2mzMrbc3ZYwS+MNRp0XY16F5FLmeo'),
        (135, 'Ipek', 'Bayar', 'demo135@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$J/WoFyts+83o0PEPweel3g$D4Y9Gye9GTT1O/B4LEG31OnjI/KwIhNceDlgK7i7r5o'),
        (136, 'Emir', 'Inan', 'demo136@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$TeXpNIv1FVaaELWdEBEgbA$dje4tgrhBPdTtnzf+Qxw5b1k9Gf/5WoTri9lRNBH/fY'),
        (137, 'Ceren', 'Tekin', 'demo137@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$UMn2w1GcXQjsTC9bvtCm1g$0wX3xOqQS4oSumfnz7hcSC0wQRDMV31YID549J+MOGo'),
        (138, 'Aras', 'Demir', 'demo138@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$C09xIS7+PTO37s9hIXzgpQ$QPESkzMLbzb2XR5Z1zY14BQkFOI5/M6Ok2HvPtCP/T0'),
        (139, 'Ece', 'Kaya', 'demo139@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$l8H8K89JUBzhneEwRCcBKA$glfGmlk2fR1BZgTHjpzA9eu/KKkBybQRqbdiTMXSLpU'),
        (140, 'Onur', 'Yilmaz', 'demo140@example.invalid', '$argon2id$v=19$m=19456,t=2,p=1$f0bgqMBBwXjzm4zlWr3gwg$bWc4en2U5SK8tmsle2bOx6BjkP4UR3VTRYB+A66F0QA');

    INSERT INTO instructor (user_id, academic_title)
    SELECT DISTINCT instructor_id, academic_title FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO student (user_id, student_number)
    SELECT DISTINCT student_id, student_number FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO course (course_id, course_code, course_name, description, instructor_id)
    SELECT DISTINCT course_id, course_code, course_name, description, instructor_id
    FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO enrollment (student_id, course_id, enroll_date)
    SELECT DISTINCT student_id, course_id, enroll_date FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO topic (topic_id, topic_name, description)
    SELECT course_id, topic_name, description FROM seed_course_input WHERE topic_name IS NOT NULL;

    INSERT INTO question_pool (pool_id, pool_name, creation_date, instructor_id)
    SELECT t.topic_id, CONCAT(t.topic_name, ' foundations'), '2026-08-18 09:00:00', t.topic_id
    FROM topic AS t
    UNION ALL
    SELECT 20 + t.topic_id, CONCAT(t.topic_name, ' applications'), '2026-09-03 10:00:00', t.topic_id
    FROM topic AS t;

    INSERT INTO question (question_id, question_text, difficulty_level, pool_id)
    SELECT question_id, question_text, difficulty_level, pool_id FROM seed_question_input;

    INSERT INTO question_topic (question_id, topic_id)
    SELECT question_id, topic_id FROM seed_question_input;

    INSERT INTO question_topic (question_id, topic_id)
    SELECT question_id, second_topic FROM seed_question_input WHERE second_topic IS NOT NULL;

    INSERT INTO choice (question_id, choice_no, choice_text, is_correct)
    WITH RECURSIVE slot (n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM slot WHERE n < 4
    )
    SELECT q.question_id, slot.n,
           CASE slot.n WHEN 1 THEN q.option_1 WHEN 2 THEN q.option_2
                       WHEN 3 THEN q.option_3 ELSE q.option_4 END,
           (slot.n = q.correct_no)
    FROM seed_question_input AS q CROSS JOIN slot;

    INSERT INTO test (test_id, course_id, title, duration_minutes, start_date, end_date)
    SELECT course_id, course_id, CONCAT(course_code, ' skills quiz'), 30 + 5 * MOD(course_id, 4),
           '2026-12-01 09:00:00', '2026-12-03 12:00:00'
    FROM course
    UNION ALL
    SELECT 100 + course_id, course_id, CONCAT(course_code, ' practice quiz'), 20,
           CASE WHEN MOD(course_id, 2) = 0 THEN '2026-11-24 09:00:00' ELSE '2026-12-08 09:00:00' END,
           CASE WHEN MOD(course_id, 2) = 0 THEN '2026-11-25 17:00:00' ELSE '2026-12-09 17:00:00' END
    FROM course;

    INSERT INTO test_question (test_id, question_id, points, `position`)
    WITH items(test_offset, question_slot, points, item_position) AS (
        SELECT 0, 1, 2.50, 1 UNION ALL
        SELECT 0, 2, 3.50, 2 UNION ALL
        SELECT 0, 3, 4.00, 3 UNION ALL
        SELECT 100, 1, 4.00, 1 UNION ALL
        SELECT 100, 3, 6.00, 2
    )
    SELECT c.course_id + i.test_offset, q.question_id, i.points, i.item_position
    FROM course AS c JOIN question_pool AS p ON p.instructor_id = c.instructor_id
    JOIN question AS q ON q.pool_id = p.pool_id
    JOIN items AS i ON i.question_slot = 1 + MOD(q.question_id - 1, 3);

    UPDATE test SET status = 'published'
    WHERE test_id BETWEEN 1 AND 24 OR (test_id BETWEEN 101 AND 124 AND MOD(course_id, 2) = 0);
    UPDATE test SET status = 'closed' WHERE test_id BETWEEN 101 AND 124 AND MOD(course_id, 2) = 0;

    INSERT INTO attempt (attempt_id, student_id, test_id, start_time)
    SELECT n, student_id, course_id,
           CASE WHEN MOD(n, 10) = 0 THEN '2026-12-03 11:53:00'
                ELSE TIMESTAMPADD(MINUTE, MOD(n, 45), '2026-12-02 09:00:00') END
    FROM (
        SELECT ROW_NUMBER() OVER (ORDER BY student_id, course_id) AS n, student_id, course_id
        FROM enrollment
    ) AS numbered;

    INSERT INTO attempt_answer (attempt_id, question_id, choice_no, answered_at)
    SELECT a.attempt_id, tq.question_id,
           CASE WHEN MOD(a.attempt_id, 7) = 0 THEN MOD(ch.choice_no, 4) + 1
                WHEN MOD(a.attempt_id, 7) = 1 THEN ch.choice_no
                WHEN MOD(a.attempt_id + tq.`position`, 3) = 0 THEN MOD(ch.choice_no, 4) + 1
                ELSE ch.choice_no END,
           TIMESTAMPADD(MINUTE, tq.`position`, a.start_time)
    FROM attempt AS a JOIN test_question AS tq ON tq.test_id = a.test_id
    JOIN choice AS ch ON ch.question_id = tq.question_id AND ch.is_correct = 1
    WHERE MOD(a.attempt_id, 13) <> 0 AND (MOD(a.attempt_id, 4) <> 0 OR tq.`position` < 3);

    UPDATE attempt SET submit_time = TIMESTAMPADD(MINUTE, 5, start_time), status = 'submitted'
    WHERE attempt_id BETWEEN 1 AND 120 AND MOD(attempt_id, 5) <> 0;
    CALL expire_due_attempts('2026-12-04 00:00:00');

    -- 6. Pre-commit checks
    CALL assert_phase2_integrity();
    IF EXISTS (SELECT 1 FROM v_table_counts WHERE row_count < 20)
       OR NOT EXISTS (SELECT 1 FROM v_table_counts WHERE row_count >= 200) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sample row thresholds were not met.';
    END IF;
    IF EXISTS (SELECT 1 FROM se2230_mcq_normalization.round_trip
               WHERE flat_rows <> 120 OR rebuilt_rows <> 120 OR flat_minus_rebuilt <> 0 OR rebuilt_minus_flat <> 0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Normalization round trip failed.';
    END IF;
    COMMIT;
    SET SESSION sql_safe_updates = v_safe_updates;
END//
DELIMITER ;

CALL load_phase2_sample();

-- 7. Verification queries
SELECT table_name, row_count FROM se2230_mcq.v_table_counts ORDER BY table_name;

SELECT COUNT(*) AS final_tables, SUM(row_count >= 20) AS tables_at_least_20,
       SUM(row_count >= 200) AS tables_at_least_200 FROM se2230_mcq.v_table_counts;

SELECT * FROM se2230_mcq_normalization.round_trip;

SELECT rule_name, violations FROM se2230_mcq.v_phase2_audit ORDER BY rule_name;

SELECT a.attempt_id, a.status, a.start_time, a.submit_time, w.deadline,
       s.score, s.total_points
FROM se2230_mcq.attempt AS a
JOIN se2230_mcq.v_attempt_window AS w ON w.attempt_id = a.attempt_id
JOIN se2230_mcq.v_attempt_score AS s ON s.attempt_id = a.attempt_id
WHERE a.attempt_id IN (1, 2, 7, 10, 13)
ORDER BY a.attempt_id;

SELECT * FROM se2230_mcq_normalization.enrollment_flat ORDER BY student_id, course_id LIMIT 20;
