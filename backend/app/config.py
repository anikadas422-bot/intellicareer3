"""Application configuration for IntelliCareer backend services."""

from __future__ import annotations

import os
from dataclasses import dataclass
from dotenv import load_dotenv

load_dotenv()


@dataclass(frozen=True)
class Settings:
    firebase_credentials_path: str
    firebase_project_id: str
    allowed_origins: list[str]


def get_settings() -> Settings:
    raw_origins = os.getenv(
        "ALLOWED_ORIGINS",
        "http://localhost:3000,http://localhost:8080,http://127.0.0.1:8080",
    )
    origins = [origin.strip() for origin in raw_origins.split(",") if origin.strip()]
    return Settings(
        firebase_credentials_path=os.getenv("FIREBASE_CREDENTIALS_PATH", "").strip(),
        firebase_project_id=os.getenv("FIREBASE_PROJECT_ID", "").strip(),
        allowed_origins=origins or ["*"],
    )
