import os
from typing import Any

import psycopg2
from psycopg2.extras import Json

def get_connection():
    return psycopg2.connect(
        host=os.getenv("POSTGRES_HOST", "localhost"),
        port=os.getenv("POSTGRES_PORT", "5432"),
        database=os.getenv("POSTGRES_DB", "retro_app"),
        user=os.getenv("POSTGRES_USER", "postgres"),
        password=os.getenv("POSTGRES_PASSWORD", "123456"),
    )


def init_postgres():
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute(
        """
        CREATE TABLE IF NOT EXISTS users (
            id SERIAL PRIMARY KEY,
            email VARCHAR(255) UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            name VARCHAR(120) NOT NULL DEFAULT '',
            country VARCHAR(2) NOT NULL DEFAULT 'US',
            delivery_country VARCHAR(2) NOT NULL DEFAULT 'US',
            created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        )
        """
    )
    cursor.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS name VARCHAR(120) NOT NULL DEFAULT ''")
    cursor.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS country VARCHAR(2) NOT NULL DEFAULT 'US'")
    cursor.execute(
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS delivery_country VARCHAR(2) NOT NULL DEFAULT 'US'"
    )
    cursor.execute(
        """
        CREATE TABLE IF NOT EXISTS app_logs (
            id BIGSERIAL PRIMARY KEY,
            user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
            event_type VARCHAR(80) NOT NULL,
            details JSONB NOT NULL DEFAULT '{}'::jsonb,
            created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        )
        """
    )

    conn.commit()
    cursor.close()
    conn.close()


def log_event(
    event_type: str,
    user_id: int | None = None,
    details: dict[str, Any] | None = None,
):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute(
        """
        INSERT INTO app_logs (user_id, event_type, details)
        VALUES (%s, %s, %s)
        """,
        (user_id, event_type, Json(details or {})),
    )
    conn.commit()
    cursor.close()
    conn.close()
