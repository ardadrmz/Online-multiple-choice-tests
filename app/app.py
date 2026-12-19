"""SE 2230 project 9.9 - Online Multiple-Choice Test System (Flask front end).

Every SQL statement that contains user input is parameterized: the values are
passed separately as a tuple and the driver escapes them. No SQL is built by
joining strings with user input.
"""
from collections import OrderedDict
from datetime import datetime
from functools import wraps

import pymysql
from flask import Flask, abort, flash, g, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash

import db

settings = db.load_settings()
app = Flask(__name__)
app.secret_key = settings["secret_key"]


# ---------------------------------------------------------------- helpers

def get_db():
    if "db" not in g:
        g.db = db.connect(settings)
    return g.db


@app.teardown_appcontext
def close_db(_exc):
    conn = g.pop("db", None)
    if conn is not None:
        conn.close()


def query_all(sql, params=()):
    with get_db().cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


def query_one(sql, params=()):
    rows = query_all(sql, params)
    return rows[0] if rows else None


def execute(sql, params=()):
    with get_db().cursor() as cur:
        cur.execute(sql, params)
        return cur.rowcount, cur.lastrowid


def login_required(role):
    def decorator(view):
        @wraps(view)
        def wrapped(*args, **kwargs):
            if session.get("role") != role:
                flash("Please log in.", "error")
                return redirect(url_for("login"))
            return view(*args, **kwargs)
        return wrapped
    return decorator


def form_datetime(value):
    """'2026-12-20T10:30' from an <input type=datetime-local> -> '2026-12-20 10:30:00'."""
    return datetime.strptime(value, "%Y-%m-%dT%H:%M").strftime("%Y-%m-%d %H:%M:%S")


@app.context_processor
def inject_user():
    return {"user_name": session.get("name"), "user_role": session.get("role"), "demo_mode": settings["demo_mode"]}


# ---------------------------------------------------------------- UC1 log in

@app.route("/")
def index():
    if session.get("role") == "student":
        return redirect(url_for("student_home"))
    if session.get("role") == "instructor":
        return redirect(url_for("instructor_home"))
    return redirect(url_for("login"))


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        email = request.form.get("email", "").strip()
        password = request.form.get("password", "")
        user = query_one(
            "SELECT u.user_id, u.first_name, u.last_name, u.password_hash, "
            "s.user_id AS student_id, i.user_id AS instructor_id "
            "FROM users AS u "
            "LEFT JOIN student AS s ON s.user_id = u.user_id "
            "LEFT JOIN instructor AS i ON i.user_id = u.user_id "
            "WHERE u.email = %s",
            (email,),
        )
        if user and check_password_hash(user["password_hash"], password):
            session.clear()
            session["user_id"] = user["user_id"]
            session["name"] = f"{user['first_name']} {user['last_name']}"
            session["role"] = "student" if user["student_id"] else "instructor"
            return redirect(url_for("index"))
        flash("Invalid email or password.", "error")
    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))


# ---------------------------------------------------------------- student

@app.route("/student")
@login_required("student")
def student_home():
    # Requirement 11: attempts past their deadline are submitted by the system.
    execute("CALL expire_due_attempts(NOW())")
    tests = query_all(
        "SELECT t.test_id, c.course_code, t.title, t.duration_minutes, t.start_date, t.end_date, "
        "a.attempt_id, a.status AS attempt_status, "
        "(NOW() >= t.start_date AND NOW() < t.end_date) AS is_open "
        "FROM enrollment AS e "
        "JOIN course AS c ON c.course_id = e.course_id "
        "JOIN test AS t ON t.course_id = c.course_id AND t.status = 'published' "
        "LEFT JOIN attempt AS a ON a.test_id = t.test_id AND a.student_id = e.student_id "
        "WHERE e.student_id = %s "
        "ORDER BY is_open DESC, t.end_date DESC, t.test_id",
        (session["user_id"],),
    )
    return render_template("student_home.html", tests=tests)


@app.route("/student/results")
@login_required("student")
def student_results():
    results = query_all(
        "SELECT attempt_id, course_code, title, status, start_time, submit_time, score, total_points, percentage "
        "FROM v_student_results WHERE student_id = %s ORDER BY start_time DESC",
        (session["user_id"],),
    )
    return render_template("student_results.html", results=results)


@app.route("/student/tests/<int:test_id>/start", methods=["POST"])
@login_required("student")
def start_attempt(test_id):
    try:
        _, attempt_id = execute(
            "INSERT INTO attempt (student_id, test_id) VALUES (%s, %s)",
            (session["user_id"], test_id),
        )
    except pymysql.err.IntegrityError:
        flash("You have already attempted this test.", "error")
        return redirect(url_for("student_home"))
    except pymysql.MySQLError as exc:
        flash(db.error_text(exc), "error")
        return redirect(url_for("student_home"))
    return redirect(url_for("take_attempt", attempt_id=attempt_id))


def load_attempt(attempt_id):
    return query_one(
        "SELECT a.attempt_id, a.test_id, a.status, a.start_time, t.title, c.course_code, "
        "LEAST(TIMESTAMPADD(MINUTE, t.duration_minutes, a.start_time), t.end_date) AS deadline, NOW() AS db_now "
        "FROM attempt AS a "
        "JOIN test AS t ON t.test_id = a.test_id "
        "JOIN course AS c ON c.course_id = t.course_id "
        "WHERE a.attempt_id = %s AND a.student_id = %s",
        (attempt_id, session["user_id"]),
    )


@app.route("/student/attempts/<int:attempt_id>")
@login_required("student")
def take_attempt(attempt_id):
    attempt = load_attempt(attempt_id)
    if attempt is None:
        abort(404)
    if attempt["status"] != "in progress":
        return redirect(url_for("student_results"))
    rows = query_all(
        "SELECT `position`, points, question_id, question_text, choice_no, choice_text "
        "FROM v_test_paper WHERE test_id = %s ORDER BY `position`, choice_no",
        (attempt["test_id"],),
    )
    questions = OrderedDict()
    for row in rows:
        q = questions.setdefault(row["question_id"], {
            "position": row["position"], "points": row["points"],
            "text": row["question_text"], "choices": [],
        })
        q["choices"].append((row["choice_no"], row["choice_text"]))
    seconds_left = max(0, int((attempt["deadline"] - attempt["db_now"]).total_seconds()))
    return render_template("attempt.html", attempt=attempt, questions=questions, seconds_left=seconds_left)


@app.route("/student/attempts/<int:attempt_id>/submit", methods=["POST"])
@login_required("student")
def submit_attempt(attempt_id):
    """UC5: save every answer and submit the attempt as ONE transaction.

    Either all answers and the status change are committed together, or,
    if any step fails, everything is rolled back and nothing is saved.
    """
    answers = []
    for key, value in request.form.items():
        if key.startswith("q_"):
            try:
                answers.append((int(key[2:]), int(value)))
            except ValueError:
                abort(400)
    simulate_failure = settings["demo_mode"] and request.form.get("simulate_failure") == "1"

    conn = get_db()
    conn.begin()
    try:
        with conn.cursor() as cur:
            # Lock the attempt row so the same attempt cannot be submitted twice at once.
            cur.execute(
                "SELECT status FROM attempt WHERE attempt_id = %s AND student_id = %s FOR UPDATE",
                (attempt_id, session["user_id"]),
            )
            row = cur.fetchone()
            if row is None or row["status"] != "in progress":
                raise ValueError("This attempt is not open any more.")

            for question_id, choice_no in answers:
                cur.execute(
                    "INSERT INTO attempt_answer (attempt_id, question_id, choice_no) VALUES (%s, %s, %s)",
                    (attempt_id, question_id, choice_no),
                )

            if simulate_failure:
                # Demo only: an answer to a question that is not on this test.
                # The Phase 2 trigger answer_before_insert rejects it, so the whole transaction rolls back.
                cur.execute(
                    "INSERT INTO attempt_answer (attempt_id, question_id, choice_no) VALUES (%s, %s, %s)",
                    (attempt_id, 0, 1),
                )

            cur.execute(
                "UPDATE attempt SET status = 'submitted', submit_time = NOW() "
                "WHERE attempt_id = %s AND student_id = %s",
                (attempt_id, session["user_id"]),
            )
        conn.commit()
    except (pymysql.MySQLError, ValueError) as exc:
        conn.rollback()
        message = db.error_text(exc) if isinstance(exc, pymysql.MySQLError) else str(exc)
        saved = query_one("SELECT COUNT(*) AS n FROM attempt_answer WHERE attempt_id = %s", (attempt_id,))["n"]
        flash(f"ROLLBACK: the submission failed and nothing was saved ({saved} answers stored). Reason: {message}", "error")
        execute("CALL expire_due_attempts(NOW())")
        attempt = load_attempt(attempt_id)
        if attempt and attempt["status"] == "in progress":
            return redirect(url_for("take_attempt", attempt_id=attempt_id))
        return redirect(url_for("student_results"))

    score = query_one("SELECT fn_attempt_score(%s) AS score", (attempt_id,))["score"]
    flash(f"COMMIT: {len(answers)} answers saved and the attempt was submitted. Score: {score}.", "success")
    return redirect(url_for("student_results"))


# ---------------------------------------------------------------- instructor

def own_course(course_id):
    return query_one(
        "SELECT course_id FROM course WHERE course_id = %s AND instructor_id = %s",
        (course_id, session["user_id"]),
    ) is not None


def own_question(question_id):
    return query_one(
        "SELECT q.question_id, q.question_text, q.difficulty_level, q.pool_id "
        "FROM question AS q JOIN question_pool AS p ON p.pool_id = q.pool_id "
        "WHERE q.question_id = %s AND p.instructor_id = %s",
        (question_id, session["user_id"]),
    )


@app.route("/instructor")
@login_required("instructor")
def instructor_home():
    tests = query_all(
        "SELECT test_id, course_code, title, status, question_count, total_points, attempts, avg_score, min_score, max_score "
        "FROM v_test_summary WHERE instructor_id = %s ORDER BY test_id",
        (session["user_id"],),
    )
    return render_template("instructor_home.html", tests=tests)


@app.route("/instructor/tests/<int:test_id>/report")
@login_required("instructor")
def test_report(test_id):
    conn = get_db()
    try:
        with conn.cursor() as cur:
            cur.callproc("sp_test_report", (session["user_id"], test_id, None, None))
            rows = cur.fetchall()
            while cur.nextset():
                pass
            cur.execute("SELECT @_sp_test_report_2 AS attempts, @_sp_test_report_3 AS average")
            summary = cur.fetchone()
    except pymysql.MySQLError as exc:
        flash(db.error_text(exc), "error")
        return redirect(url_for("instructor_home"))
    test = query_one("SELECT title FROM test WHERE test_id = %s", (test_id,))
    return render_template("report.html", rows=rows, summary=summary, test=test)


@app.route("/instructor/tests/<int:test_id>/close", methods=["POST"])
@login_required("instructor")
def close_test(test_id):
    try:
        count, _ = execute(
            "UPDATE test SET status = 'closed' "
            "WHERE test_id = %s AND status = 'published' "
            "AND course_id IN (SELECT course_id FROM course WHERE instructor_id = %s)",
            (test_id, session["user_id"]),
        )
        flash("Test closed." if count else "Only your own published tests can be closed.", "success" if count else "error")
    except pymysql.MySQLError as exc:
        flash(db.error_text(exc), "error")
    return redirect(url_for("instructor_home"))


@app.route("/instructor/questions")
@login_required("instructor")
def question_bank():
    search = request.args.get("q", "").strip()
    questions = query_all(
        "SELECT q.question_id, q.question_text, q.difficulty_level, p.pool_name, "
        "(SELECT COUNT(*) FROM test_question AS tq WHERE tq.question_id = q.question_id) AS used_in_tests "
        "FROM question AS q JOIN question_pool AS p ON p.pool_id = q.pool_id "
        "WHERE p.instructor_id = %s AND q.question_text LIKE %s "
        "ORDER BY q.question_id",
        (session["user_id"], f"%{search}%"),
    )
    return render_template("questions.html", questions=questions, search=search)


def pools_and_topics():
    pools = query_all(
        "SELECT pool_id, pool_name FROM question_pool WHERE instructor_id = %s ORDER BY pool_id",
        (session["user_id"],),
    )
    topics = query_all("SELECT topic_id, topic_name FROM topic ORDER BY topic_name")
    return pools, topics


@app.route("/instructor/questions/new", methods=["GET", "POST"])
@login_required("instructor")
def new_question():
    """UC2 insert: a question, its choices and its topic, saved together in one transaction."""
    pools, topics = pools_and_topics()
    if request.method == "POST":
        form = request.form
        choices = [form.get(f"choice_{n}", "").strip() for n in range(1, 7)]
        choices = [text for text in choices if text]
        try:
            pool_id = int(form["pool_id"])
            topic_id = int(form["topic_id"])
            correct_no = int(form["correct_no"])
        except (KeyError, ValueError):
            abort(400)
        if pool_id not in {p["pool_id"] for p in pools}:
            abort(403)
        if not form.get("question_text", "").strip() or len(choices) < 2 or not 1 <= correct_no <= len(choices):
            flash("Write the question, at least two choices, and pick the correct one.", "error")
            return render_template("question_form.html", pools=pools, topics=topics, question=None, form=form)

        conn = get_db()
        conn.begin()
        try:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO question (question_text, difficulty_level, pool_id) VALUES (%s, %s, %s)",
                    (form["question_text"].strip(), form.get("difficulty_level"), pool_id),
                )
                question_id = cur.lastrowid
                for number, text in enumerate(choices, start=1):
                    cur.execute(
                        "INSERT INTO choice (question_id, choice_no, choice_text, is_correct) VALUES (%s, %s, %s, %s)",
                        (question_id, number, text, number == correct_no),
                    )
                cur.execute(
                    "INSERT INTO question_topic (question_id, topic_id) VALUES (%s, %s)",
                    (question_id, topic_id),
                )
            conn.commit()
        except pymysql.MySQLError as exc:
            conn.rollback()
            flash("Nothing was saved. " + db.error_text(exc), "error")
            return render_template("question_form.html", pools=pools, topics=topics, question=None, form=form)
        flash(f"Question {question_id} added with {len(choices)} choices.", "success")
        return redirect(url_for("question_bank"))
    return render_template("question_form.html", pools=pools, topics=topics, question=None, form={})


@app.route("/instructor/questions/<int:question_id>/edit", methods=["GET", "POST"])
@login_required("instructor")
def edit_question(question_id):
    """UC2 update. The Phase 2 triggers refuse changes to questions of published or attempted tests."""
    question = own_question(question_id)
    if question is None:
        abort(404)
    if request.method == "POST":
        try:
            execute(
                "UPDATE question SET question_text = %s, difficulty_level = %s WHERE question_id = %s",
                (request.form.get("question_text", "").strip(), request.form.get("difficulty_level"), question_id),
            )
            flash(f"Question {question_id} updated.", "success")
            return redirect(url_for("question_bank"))
        except pymysql.MySQLError as exc:
            flash(db.error_text(exc), "error")
    return render_template("question_form.html", question=question, pools=[], topics=[], form={})


@app.route("/instructor/questions/<int:question_id>/delete", methods=["POST"])
@login_required("instructor")
def delete_question(question_id):
    """UC2 delete: topics, choices and the question go together, or nothing is deleted."""
    if own_question(question_id) is None:
        abort(404)
    conn = get_db()
    conn.begin()
    try:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM question_topic WHERE question_id = %s", (question_id,))
            cur.execute("DELETE FROM choice WHERE question_id = %s", (question_id,))
            cur.execute("DELETE FROM question WHERE question_id = %s", (question_id,))
        conn.commit()
        flash(f"Question {question_id} deleted.", "success")
    except pymysql.MySQLError as exc:
        conn.rollback()
        if exc.args and exc.args[0] == 1451:
            flash(f"Question {question_id} is used in a test, so it cannot be deleted. Nothing was changed.", "error")
        else:
            flash("Nothing was deleted. " + db.error_text(exc), "error")
    return redirect(url_for("question_bank"))


@app.route("/instructor/tests/new", methods=["GET", "POST"])
@login_required("instructor")
def new_test():
    """UC3: create a test from own questions and publish it, in one transaction."""
    courses = query_all(
        "SELECT course_id, course_code, course_name FROM course WHERE instructor_id = %s ORDER BY course_code",
        (session["user_id"],),
    )
    questions = query_all(
        "SELECT q.question_id, q.question_text, q.difficulty_level "
        "FROM question AS q JOIN question_pool AS p ON p.pool_id = q.pool_id "
        "WHERE p.instructor_id = %s ORDER BY q.question_id",
        (session["user_id"],),
    )
    if request.method == "POST":
        form = request.form
        try:
            course_id = int(form["course_id"])
            duration = int(form["duration_minutes"])
            start = form_datetime(form["start_date"])
            end = form_datetime(form["end_date"])
            picked = [int(qid) for qid in form.getlist("question_id")]
            points = {qid: float(form.get(f"points_{qid}") or 0) for qid in picked}
        except (KeyError, ValueError):
            flash("Fill in every field with a valid value.", "error")
            return render_template("test_form.html", courses=courses, questions=questions)
        if not own_course(course_id):
            abort(403)
        if not picked:
            flash("Pick at least one question.", "error")
            return render_template("test_form.html", courses=courses, questions=questions)

        conn = get_db()
        conn.begin()
        try:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO test (course_id, title, duration_minutes, start_date, end_date) "
                    "VALUES (%s, %s, %s, %s, %s)",
                    (course_id, form.get("title", "").strip(), duration, start, end),
                )
                test_id = cur.lastrowid
                for position, qid in enumerate(picked, start=1):
                    cur.execute(
                        "INSERT INTO test_question (test_id, question_id, points, `position`) VALUES (%s, %s, %s, %s)",
                        (test_id, qid, points[qid], position),
                    )
                if form.get("publish") == "1":
                    cur.execute("UPDATE test SET status = 'published' WHERE test_id = %s", (test_id,))
            conn.commit()
        except pymysql.MySQLError as exc:
            conn.rollback()
            flash("Nothing was saved. " + db.error_text(exc), "error")
            return render_template("test_form.html", courses=courses, questions=questions)
        flash(f"Test {test_id} created" + (" and published." if form.get("publish") == "1" else " as a draft."), "success")
        return redirect(url_for("instructor_home"))
    return render_template("test_form.html", courses=courses, questions=questions)


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)
