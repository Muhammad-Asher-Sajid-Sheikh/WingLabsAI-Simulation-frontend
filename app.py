from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr, Field

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Tighten to your WebGL origin(s) in production
    allow_credentials=False,
    allow_methods=["POST", "OPTIONS"],
    allow_headers=["Content-Type"],
)

# Dummy user store for testing
DUMMY_USERS = {
    "demo@example.com": 1,
    "ashersajid07@gmail.com": 2,
    "player@winglab.dev": 3,
}


class EmailCheckPayload(BaseModel):
    email: EmailStr


class FeedbackPayload(BaseModel):
    user_id: int = Field(default=1, ge=1, description="User ID submitting the result")
    scenario_id: str | None = Field(default=None, max_length=200)
    score: int = Field(..., ge=0, le=100, description="Score between 0 and 100")
    notes: str | None = Field(default=None, max_length=1000)


@app.post("/api/v1/auth/check-email")
def check_email(payload: EmailCheckPayload):
    normalized_email = payload.email.strip().lower()
    user_id = DUMMY_USERS.get(normalized_email)

    if user_id is not None:
        print(f"[WingLab FastAPI] Email found -> email={normalized_email} | id={user_id}")
        return {"success": True, "id": user_id}

    print(f"[WingLab FastAPI] Email NOT found -> email={normalized_email}")
    return {"success": False}


@app.post("/api/v1/submissions/scenerio-results")
def create_submission(payload: FeedbackPayload):
    print(
        f"[WingLab FastAPI] Received -> user_id={payload.user_id} | "
        f"scenario_id={payload.scenario_id} | score={payload.score} | notes={payload.notes}"
    )
    return {
        "status": "received",
        "data": {
            "user_id": payload.user_id,
            "scenario_id": payload.scenario_id,
            "score": payload.score,
            "notes": payload.notes,
        },
    }