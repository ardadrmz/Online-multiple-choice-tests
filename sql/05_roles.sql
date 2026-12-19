USE se2230_mcq;

DROP USER IF EXISTS 'mcq_student_demo'@'localhost';
DROP USER IF EXISTS 'mcq_instructor_demo'@'localhost';
DROP USER IF EXISTS 'mcq_app'@'localhost';
DROP ROLE IF EXISTS 'mcq_student', 'mcq_instructor';

CREATE ROLE 'mcq_student', 'mcq_instructor';


-- Role 1: student (take tests, see results; no answer key, no user data, no deletes)
GRANT SELECT ON se2230_mcq.v_test_paper TO 'mcq_student';
GRANT SELECT ON se2230_mcq.v_student_results TO 'mcq_student';

GRANT SELECT ON se2230_mcq.attempt TO 'mcq_student';
GRANT INSERT (student_id, test_id) ON se2230_mcq.attempt TO 'mcq_student';
GRANT UPDATE (status, submit_time) ON se2230_mcq.attempt TO 'mcq_student';

GRANT SELECT ON se2230_mcq.attempt_answer TO 'mcq_student';
GRANT INSERT (attempt_id, question_id, choice_no) ON se2230_mcq.attempt_answer TO 'mcq_student';
GRANT UPDATE (choice_no, answered_at) ON se2230_mcq.attempt_answer TO 'mcq_student';

GRANT EXECUTE ON FUNCTION se2230_mcq.fn_attempt_score TO 'mcq_student';


-- Role 2: instructor (manage questions and tests, read results; no user data, no writes to attempts or enrollments)
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_mcq.question_pool TO 'mcq_instructor';
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_mcq.question TO 'mcq_instructor';
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_mcq.choice TO 'mcq_instructor';
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_mcq.question_topic TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.topic TO 'mcq_instructor';

GRANT SELECT, INSERT, UPDATE ON se2230_mcq.test TO 'mcq_instructor';
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_mcq.test_question TO 'mcq_instructor';

GRANT SELECT ON se2230_mcq.course TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.enrollment TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.student TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.attempt TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.attempt_answer TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.v_test_paper TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.v_student_results TO 'mcq_instructor';
GRANT SELECT ON se2230_mcq.v_test_summary TO 'mcq_instructor';
GRANT EXECUTE ON PROCEDURE se2230_mcq.sp_test_report TO 'mcq_instructor';
GRANT EXECUTE ON FUNCTION se2230_mcq.fn_attempt_score TO 'mcq_instructor';


-- Users for testing each role by logging in
CREATE USER 'mcq_student_demo'@'localhost' IDENTIFIED BY 'Student#Demo2026';
CREATE USER 'mcq_instructor_demo'@'localhost' IDENTIFIED BY 'Instructor#Demo2026';

GRANT 'mcq_student' TO 'mcq_student_demo'@'localhost';
GRANT 'mcq_instructor' TO 'mcq_instructor_demo'@'localhost';

SET DEFAULT ROLE 'mcq_student' TO 'mcq_student_demo'@'localhost';
SET DEFAULT ROLE 'mcq_instructor' TO 'mcq_instructor_demo'@'localhost';


-- Application user (Phase 4): the web application connects as this user, never as root.
-- It acts for both students and instructors, so it gets both roles, plus what login and the system timer need.
CREATE USER 'mcq_app'@'localhost' IDENTIFIED BY 'App#Demo2026';
GRANT 'mcq_student', 'mcq_instructor' TO 'mcq_app'@'localhost';
SET DEFAULT ROLE ALL TO 'mcq_app'@'localhost';
GRANT SELECT ON se2230_mcq.users TO 'mcq_app'@'localhost';
GRANT SELECT ON se2230_mcq.instructor TO 'mcq_app'@'localhost';
GRANT EXECUTE ON PROCEDURE se2230_mcq.expire_due_attempts TO 'mcq_app'@'localhost';
