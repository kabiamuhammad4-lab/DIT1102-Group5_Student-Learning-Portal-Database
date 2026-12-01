"""Database connection helpers for the Student Learning Portal.

Every other file talks to PostgreSQL only through the functions in this file.
The connection settings are read from a .env file, so no password is written
in the code.

Main functions
    get_cursor()          context manager for several statements in one transaction
    fetch_all(sql, params)  run a SELECT and get a list of dictionaries
    fetch_one(sql, params)  run a SELECT and get one dictionary (or None)
    execute(sql, params)    run INSERT / UPDATE / DELETE and get the row count
    execute_returning(...)  run INSERT ... RETURNING and get the returned row
    call_procedure(name, *args)  run a stored procedure with CALL

Always pass values in the params argument (%s placeholders). Never build SQL
text by joining user input, because that allows SQL injection.
"""

import os
import re
from contextlib import contextmanager

import psycopg2
import psycopg2.extras
from dotenv import load_dotenv

# Read the .env file that sits next to this file (or in the folder you run from)
load_dotenv()


class DatabaseError(Exception):
    """Raised when something goes wrong with the database.

    The message is written in plain words, so the PyQt6 screens can show it
    to the user in a message box.
    """


def _settings():
    """Collect the connection settings from the environment."""
    password = os.getenv("DB_PASSWORD")
    if not password:
        raise DatabaseError(
            "DB_PASSWORD is not set. Copy .env.example to .env and fill in your settings."
        )
    return {
        "host": os.getenv("DB_HOST", "localhost"),
        "port": os.getenv("DB_PORT", "5432"),
        "dbname": os.getenv("DB_NAME", "learning_portal_db"),
        "user": os.getenv("DB_USER", "postgres"),
        "password": password,
    }


def get_connection():
    """Open a new connection to PostgreSQL."""
    settings = _settings()
    try:
        return psycopg2.connect(connect_timeout=5, **settings)
    except psycopg2.OperationalError as error:
        raise DatabaseError(
            "Could not connect to the database. Check that PostgreSQL is running "
            "and that the settings in the .env file are correct."
        ) from error


def _friendly_message(error):
    """Turn a psycopg2 error into a short message a user can understand."""
    diag = getattr(error, "diag", None)
    message = (diag.message_primary if diag is not None else None) or str(error).strip()
    code = getattr(error, "pgcode", None)

    if code == "P0001":
        # RAISE EXCEPTION from our procedures and triggers: the text is already clear
        return message
    if code == "23505":
        return "This value already exists, so it cannot be saved twice."
    if code in ("23503", "23001"):
        return ("This record is linked to other records, or the record it points to "
                "does not exist.")
    if code == "23514":
        return "A value is not allowed by the database rules. Check the values you entered."
    if code == "23502":
        return "A required value is missing."
    return message


@contextmanager
def get_cursor():
    """Give a cursor that returns rows as dictionaries.

    All statements run inside ONE transaction. If the block finishes without
    an error the changes are committed. If an error happens everything is
    rolled back. The connection is always closed at the end.
    """
    connection = get_connection()
    try:
        with connection:  # commit on success, rollback on error
            with connection.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cursor:
                yield cursor
    except psycopg2.Error as error:
        raise DatabaseError(_friendly_message(error)) from error
    finally:
        connection.close()


def fetch_all(sql, params=None):
    """Run a SELECT and return a list of dictionaries (empty list if no rows)."""
    with get_cursor() as cursor:
        cursor.execute(sql, params)
        return [dict(row) for row in cursor.fetchall()]


def fetch_one(sql, params=None):
    """Run a SELECT and return the first row as a dictionary, or None."""
    with get_cursor() as cursor:
        cursor.execute(sql, params)
        row = cursor.fetchone()
        return dict(row) if row else None


def execute(sql, params=None):
    """Run INSERT, UPDATE or DELETE. Returns the number of rows changed."""
    with get_cursor() as cursor:
        cursor.execute(sql, params)
        return cursor.rowcount


def execute_returning(sql, params=None):
    """Run an INSERT ... RETURNING statement and return the returned row."""
    with get_cursor() as cursor:
        cursor.execute(sql, params)
        row = cursor.fetchone()
        return dict(row) if row else None


_PROCEDURE_NAME = re.compile(r"^sp_[a-z_]+$")


def call_procedure(name, *args):
    """Run a stored procedure, for example call_procedure('sp_enrol_student', 7, 3).

    Only names that start with sp_ are accepted. The arguments are always sent
    as parameters.
    """
    if not _PROCEDURE_NAME.match(name):
        raise DatabaseError(f"'{name}' is not a valid stored procedure name.")
    placeholders = ", ".join(["%s"] * len(args))
    with get_cursor() as cursor:
        cursor.execute(f"CALL {name}({placeholders})", args)


def check_connection():
    """Return the database name and server version, to prove the connection works."""
    return fetch_one("SELECT current_database() AS database_name, version() AS server_version")
