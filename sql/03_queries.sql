USE se2230_mcq;

-- 1. Questions on the NET201 skills quiz with their points, difficulty and topics.
SELECT tq.`position`, q.question_id, q.difficulty_level, tq.points,
       tp.topic_name, q.question_text
FROM course AS c
JOIN test AS t ON t.course_id = c.course_id
JOIN test_question AS tq ON tq.test_id = t.test_id
JOIN question AS q ON q.question_id = tq.question_id
JOIN question_topic AS qt ON qt.question_id = q.question_id
JOIN topic AS tp ON tp.topic_id = qt.topic_id
WHERE c.course_code = 'NET201'
  AND t.title = 'NET201 skills quiz'
ORDER BY tq.`position`, tp.topic_name;

-- 2. Attempts the system submitted automatically (expired), with student, course and test.
SELECT a.attempt_id, s.student_number,
       CONCAT(u.first_name, ' ', u.last_name) AS student_name,
       c.course_code, t.title, a.start_time, a.submit_time
FROM attempt AS a
JOIN student AS s ON s.user_id = a.student_id
JOIN users AS u ON u.user_id = s.user_id
JOIN test AS t ON t.test_id = a.test_id
JOIN course AS c ON c.course_id = t.course_id
WHERE a.status = 'expired'
ORDER BY a.submit_time, a.attempt_id;

-- 3. Picked answer, correct answer and points earned for each question of attempt 2.
SELECT tq.`position`, q.question_text,
       picked.choice_text AS picked_answer,
       correct.choice_text AS correct_answer,
       CASE WHEN picked.is_correct = 1 THEN tq.points ELSE 0 END AS points_earned
FROM attempt AS a
JOIN test_question AS tq ON tq.test_id = a.test_id
JOIN question AS q ON q.question_id = tq.question_id
JOIN attempt_answer AS aa ON aa.attempt_id = a.attempt_id AND aa.question_id = tq.question_id
JOIN choice AS picked ON picked.question_id = aa.question_id AND picked.choice_no = aa.choice_no
JOIN choice AS correct ON correct.question_id = q.question_id AND correct.is_correct = 1
WHERE a.attempt_id = 2
ORDER BY tq.`position`;

-- 4. Number of attempts on each test, including tests with no attempts.
SELECT t.test_id, c.course_code, t.title, t.status,
       COUNT(a.attempt_id) AS attempts
FROM test AS t
JOIN course AS c ON c.course_id = t.course_id
LEFT JOIN attempt AS a ON a.test_id = t.test_id
GROUP BY t.test_id, c.course_code, t.title, t.status
ORDER BY attempts DESC, t.test_id;

-- 5. Unanswered questions in attempts on the skills quizzes of courses 1-12.
SELECT a.attempt_id, s.student_number, a.test_id, tq.`position`, tq.question_id
FROM attempt AS a
JOIN student AS s ON s.user_id = a.student_id
JOIN test_question AS tq ON tq.test_id = a.test_id
LEFT JOIN attempt_answer AS aa ON aa.attempt_id = a.attempt_id AND aa.question_id = tq.question_id
WHERE a.test_id BETWEEN 1 AND 12
  AND aa.attempt_id IS NULL
ORDER BY a.test_id, a.attempt_id, tq.`position`;

-- 6. Questions answered at least 4 times and answered correctly less than half of the time.
SELECT q.question_id, q.difficulty_level,
       COUNT(*) AS times_answered,
       SUM(ch.is_correct) AS times_correct,
       ROUND(100 * AVG(ch.is_correct), 1) AS correct_pct
FROM attempt_answer AS aa
JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
JOIN question AS q ON q.question_id = aa.question_id
GROUP BY q.question_id, q.difficulty_level
HAVING COUNT(*) >= 4 AND AVG(ch.is_correct) < 0.5
ORDER BY correct_pct, q.question_id;

-- 7. Courses with two or more expired attempts.
SELECT c.course_code, COUNT(*) AS expired_attempts
FROM course AS c
JOIN test AS t ON t.course_id = c.course_id
JOIN attempt AS a ON a.test_id = t.test_id
WHERE a.status = 'expired'
GROUP BY c.course_code
HAVING COUNT(*) >= 2
ORDER BY expired_attempts DESC, c.course_code;

-- 8. Questions answered more often than the average question.
SELECT q.question_id, q.difficulty_level, COUNT(*) AS times_answered
FROM attempt_answer AS aa
JOIN question AS q ON q.question_id = aa.question_id
GROUP BY q.question_id, q.difficulty_level
HAVING COUNT(*) > (
    SELECT AVG(per_question.answer_count)
    FROM (SELECT COUNT(*) AS answer_count
          FROM attempt_answer
          GROUP BY question_id) AS per_question
)
ORDER BY times_answered DESC, q.question_id;

-- 9. Attempts that scored above the average of their own test.
SELECT s1.attempt_id, st.student_number, t.title, s1.score, s1.total_points
FROM v_attempt_score AS s1
JOIN student AS st ON st.user_id = s1.student_id
JOIN test AS t ON t.test_id = s1.test_id
WHERE s1.score > (
    SELECT AVG(s2.score)
    FROM v_attempt_score AS s2
    WHERE s2.test_id = s1.test_id
)
ORDER BY t.test_id, s1.score DESC, s1.attempt_id;

-- 10. Attempts that answered every question of their test correctly.
SELECT a.attempt_id, st.student_number, c.course_code, t.title
FROM attempt AS a
JOIN student AS st ON st.user_id = a.student_id
JOIN test AS t ON t.test_id = a.test_id
JOIN course AS c ON c.course_id = t.course_id
WHERE NOT EXISTS (
    SELECT 1
    FROM test_question AS tq
    WHERE tq.test_id = a.test_id
      AND NOT EXISTS (
          SELECT 1
          FROM attempt_answer AS aa
          JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
          WHERE aa.attempt_id = a.attempt_id
            AND aa.question_id = tq.question_id
            AND ch.is_correct = 1
      )
)
ORDER BY a.attempt_id;

-- 11. Instructor and students of course DB201 in one list.
SELECT 'instructor' AS member_role, CONCAT(u.first_name, ' ', u.last_name) AS person,
       i.academic_title AS detail
FROM course AS c
JOIN instructor AS i ON i.user_id = c.instructor_id
JOIN users AS u ON u.user_id = i.user_id
WHERE c.course_code = 'DB201'
UNION
SELECT 'student', CONCAT(u.first_name, ' ', u.last_name), s.student_number
FROM course AS c
JOIN enrollment AS e ON e.course_id = c.course_id
JOIN student AS s ON s.user_id = e.student_id
JOIN users AS u ON u.user_id = s.user_id
WHERE c.course_code = 'DB201'
ORDER BY member_role, person;

-- 12. Top 10 students by overall percentage, with their class rank.
WITH attempt_points AS (
    SELECT a.attempt_id, a.student_id,
           SUM(CASE WHEN ch.is_correct = 1 THEN tq.points ELSE 0 END) AS earned,
           SUM(tq.points) AS possible
    FROM attempt AS a
    JOIN test_question AS tq ON tq.test_id = a.test_id
    LEFT JOIN attempt_answer AS aa ON aa.attempt_id = a.attempt_id AND aa.question_id = tq.question_id
    LEFT JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
    GROUP BY a.attempt_id, a.student_id
),
student_totals AS (
    SELECT student_id, COUNT(*) AS tests_taken,
           ROUND(100 * SUM(earned) / SUM(possible), 1) AS overall_pct
    FROM attempt_points
    GROUP BY student_id
)
SELECT RANK() OVER (ORDER BY st.overall_pct DESC) AS class_rank,
       s.student_number, CONCAT(u.first_name, ' ', u.last_name) AS student_name,
       st.tests_taken, st.overall_pct
FROM student_totals AS st
JOIN student AS s ON s.user_id = st.student_id
JOIN users AS u ON u.user_id = s.user_id
ORDER BY class_rank, s.student_number
LIMIT 10;

-- 13. Correct-answer rate for each difficulty level.
SELECT q.difficulty_level,
       COUNT(*) AS answers,
       SUM(ch.is_correct) AS correct,
       SUM(1 - ch.is_correct) AS wrong,
       ROUND(100 * AVG(ch.is_correct), 1) AS correct_pct
FROM attempt_answer AS aa
JOIN choice AS ch ON ch.question_id = aa.question_id AND ch.choice_no = aa.choice_no
JOIN question AS q ON q.question_id = aa.question_id
GROUP BY q.difficulty_level
ORDER BY CASE q.difficulty_level WHEN 'easy' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END;

-- 14. Questions reused in two tests with different points.
SELECT tq1.question_id,
       t1.title AS first_test, tq1.points AS first_points,
       t2.title AS second_test, tq2.points AS second_points
FROM test_question AS tq1
JOIN test_question AS tq2 ON tq2.question_id = tq1.question_id AND tq2.test_id > tq1.test_id
JOIN test AS t1 ON t1.test_id = tq1.test_id
JOIN test AS t2 ON t2.test_id = tq2.test_id
WHERE tq1.points <> tq2.points
ORDER BY tq1.question_id, tq1.test_id, tq2.test_id;

-- 15. Attempts started and finished on each day from 1 to 4 December 2026.
WITH RECURSIVE calendar (cal_day) AS (
    SELECT DATE('2026-12-01')
    UNION ALL
    SELECT cal_day + INTERVAL 1 DAY FROM calendar WHERE cal_day < '2026-12-04'
)
SELECT cal.cal_day,
       COALESCE(started.n, 0) AS attempts_started,
       COALESCE(finished.n, 0) AS attempts_finished
FROM calendar AS cal
LEFT JOIN (SELECT DATE(start_time) AS d, COUNT(*) AS n
           FROM attempt
           GROUP BY DATE(start_time)) AS started ON started.d = cal.cal_day
LEFT JOIN (SELECT DATE(submit_time) AS d, COUNT(*) AS n
           FROM attempt
           WHERE submit_time IS NOT NULL
           GROUP BY DATE(submit_time)) AS finished ON finished.d = cal.cal_day
ORDER BY cal.cal_day;


-- Relational algebra

-- Query 2:
-- π[attempt_id, student_number, first_name, last_name, course_code, title, start_time, submit_time] (
--     (((σ[status = 'expired'](attempt) |X|[attempt.student_id = student.user_id] student)
--     |X|[student.user_id = users.user_id] users)
--     |X|[attempt.test_id = test.test_id] test)
--     |X|[test.course_id = course.course_id] course )

-- Query 5:
-- A ← σ[test_id ≥ 1 AND test_id ≤ 12](attempt)
-- Expected ← π[attempt_id, question_id](A |X|[A.test_id = test_question.test_id] test_question)
-- Given ← π[attempt_id, question_id](attempt_answer)
-- Missing ← Expected − Given
-- Result ← π[attempt_id, student_number, test_id, position, question_id] (
--     ((Missing |X| A) |X|[A.student_id = student.user_id] student)
--     |X|[A.test_id = test_question.test_id AND Missing.question_id = test_question.question_id] test_question )

-- Query 7:
-- J ← σ[status = 'expired'](course |X|[course.course_id = test.course_id] test |X|[test.test_id = attempt.test_id] attempt)
-- G ← γ[course_code ; COUNT(attempt_id) → expired_attempts](J)
-- Result ← σ[expired_attempts ≥ 2](G)
