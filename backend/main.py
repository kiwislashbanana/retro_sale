from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from database import get_connection
from auth import hash_password, verify_password

app = FastAPI()

class UserRegister(BaseModel):
    email: str
    password: str

class UserLogin(BaseModel):
    email: str
    password: str


@app.post("/register")
def register(user: UserRegister):
    if len(user.password.encode("utf-8")) > 72:
        raise HTTPException(
            status_code=400,
            detail="Password is too long. Max 72 bytes."
        )

    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("SELECT id FROM users WHERE email = %s", (user.email,))
    existing_user = cursor.fetchone()

    if existing_user:
        cursor.close()
        conn.close()
        raise HTTPException(status_code=400, detail="User already exists")

    password_hash = hash_password(user.password)

    cursor.execute(
        "INSERT INTO users (email, password_hash) VALUES (%s, %s)",
        (user.email, password_hash)
    )

    conn.commit()
    cursor.close()
    conn.close()

    return {"message": "User registered successfully"}


@app.post("/login")
def login(user: UserLogin):
    if len(user.password.encode("utf-8")) > 72:
        raise HTTPException(
            status_code=400,
            detail="Password is too long. Max 72 bytes."
        )

    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute(
        "SELECT id, email, password_hash FROM users WHERE email = %s",
        (user.email,)
    )

    db_user = cursor.fetchone()

    cursor.close()
    conn.close()

    if not db_user:
        raise HTTPException(status_code=401, detail="Invalid email or password")

    user_id, email, password_hash = db_user

    if not verify_password(user.password, password_hash):
        raise HTTPException(status_code=401, detail="Invalid email or password")

    return {
        "message": "Login successful",
        "user": {
            "id": user_id,
            "email": email
        }
    }