"""Database settings and connection for the MCQ test system.

The password is never written in the source code. It is read from an
environment variable or from config.ini (which is not committed).
"""
import configparser
import os

import pymysql
from pymysql.cursors import DictCursor

APP_DIR = os.path.dirname(os.path.abspath(__file__))


def load_settings():
    cfg = configparser.ConfigParser()
    cfg.read(os.path.join(APP_DIR, "config.ini"), encoding="utf-8")
    db_section = cfg["database"] if cfg.has_section("database") else {}
    app_section = cfg["app"] if cfg.has_section("app") else {}

    def get(section, key, env_name, default=None):
        return os.environ.get(env_name) or section.get(key) or default

    settings = {
        "host": get(db_section, "host", "MCQ_DB_HOST", "localhost"),
        "port": int(get(db_section, "port", "MCQ_DB_PORT", "3306")),
        "user": get(db_section, "user", "MCQ_DB_USER", "mcq_app"),
        "password": get(db_section, "password", "MCQ_DB_PASSWORD"),
        "database": get(db_section, "database", "MCQ_DB_NAME", "se2230_mcq"),
        "secret_key": get(app_section, "secret_key", "MCQ_SECRET_KEY"),
        "demo_mode": str(get(app_section, "demo_mode", "MCQ_DEMO_MODE", "false")).lower() in ("1", "true", "yes"),
    }

    if settings["user"].lower() == "root":
        raise RuntimeError("Refusing to connect as root. Use the limited user mcq_app.")
    if not settings["password"]:
        raise RuntimeError("No database password. Set MCQ_DB_PASSWORD or fill in config.ini (see config.example.ini).")
    if not settings["secret_key"]:
        raise RuntimeError("No secret key. Set MCQ_SECRET_KEY or fill in config.ini (see config.example.ini).")
    return settings


def connect(settings):
    # autocommit=True: every single statement commits on its own.
    # Multi-step operations call conn.begin() and then commit() or rollback().
    return pymysql.connect(
        host=settings["host"],
        port=settings["port"],
        user=settings["user"],
        password=settings["password"],
        database=settings["database"],
        charset="utf8mb4",
        cursorclass=DictCursor,
        autocommit=True,
    )


def error_text(exc):
    """Short message for a MySQL error: trigger messages (SIGNAL 45000) are shown as written."""
    if len(exc.args) >= 2:
        code, message = exc.args[0], exc.args[1]
        if code == 1644:
            return message
        return f"MySQL error {code}: {message}"
    return str(exc)
