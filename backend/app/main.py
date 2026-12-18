"""FastAPI application for IntelliCareer trusted authentication & role-based approvals."""

from __future__ import annotations

from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .config import get_settings
from .firebase_service import FirebaseService, FirebaseServiceError
from .models import (
    AccountStatus,
    PrivilegedApprovalRequest,
    ProvisionUserRequest,
    StaffAdvisorSummary,
    UserRole,
)


def create_app(service: FirebaseService | None = None) -> FastAPI:
    settings = get_settings()
    firebase_service = service or FirebaseService(settings)

    app = FastAPI(
        title="IntelliCareer Authentication & Approval API",
        version="0.2.0",
        description=(
            "Trusted backend for IntelliCareer role-based approvals, "
            "privileged user provisioning, and Staff Advisor directory lookup."
        ),
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.allowed_origins,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    def extract_bearer_token(authorization: str | None = Header(default=None)) -> str:
        if not authorization or not authorization.startswith("Bearer "):
            raise HTTPException(
                status_code=401,
                detail="Missing or invalid Bearer authorization header.",
            )
        token = authorization.removeprefix("Bearer ").strip()
        if not token:
            raise HTTPException(status_code=401, detail="Empty Bearer token.")
        return token

    def get_current_approved_user(
        token: str = Depends(extract_bearer_token),
    ) -> dict:
        try:
            return firebase_service.require_approved_user(token)
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    def get_current_admin(token: str = Depends(extract_bearer_token)) -> dict:
        try:
            return firebase_service.require_approved_admin(token)
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.get("/health")
    def health() -> dict[str, str]:
        return {"status": "ok", "service": "intellicareer-auth-backend"}

    @app.get("/api/staff-advisors", response_model=list[StaffAdvisorSummary])
    def list_approved_staff_advisors() -> list[StaffAdvisorSummary]:
        try:
            return firebase_service.list_approved_staff_advisors()
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.get("/api/auth/me")
    def get_me(token: str = Depends(extract_bearer_token)) -> dict:
        try:
            decoded = firebase_service.verify_token(token)
            return firebase_service.get_user_profile(decoded["uid"])
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.post("/api/auth/register-privileged-request", status_code=201)
    def submit_pending_registration_request(payload: ProvisionUserRequest) -> dict:
        """Accept public registration requests strictly as pending.

        Public Administrator creation is unconditionally blocked.
        """
        if payload.role == UserRole.ADMINISTRATOR:
            raise HTTPException(
                status_code=403,
                detail=(
                    "Administrator accounts cannot be registered publicly. "
                    "Use an authorized Administrator provisioning endpoint or CLI."
                ),
            )
        try:
            return firebase_service.provision_user(
                payload,
                account_status=AccountStatus.PENDING,
            )
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.get("/api/approvals/pending")
    def list_pending_approvals(
        current_user: dict = Depends(get_current_approved_user),
    ) -> list[dict]:
        try:
            return firebase_service.list_pending_users_for_approver(current_user)
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.post("/api/approvals/review")
    def review_pending_registration(
        payload: PrivilegedApprovalRequest,
        current_user: dict = Depends(get_current_approved_user),
    ) -> dict:
        try:
            return firebase_service.review_registration(
                approver=current_user,
                target_uid=payload.uid,
                approve=payload.approve,
                rejection_reason=payload.reason,
            )
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.post("/api/admin/provision-user", status_code=201)
    def admin_provision_user(
        payload: ProvisionUserRequest,
        admin: dict = Depends(get_current_admin),
    ) -> dict:
        """Admin provisioning endpoint restricted to Placement Coordinator & Administrator roles."""
        if payload.role not in (
            UserRole.ADMINISTRATOR,
            UserRole.PLACEMENT_COORDINATOR,
        ):
            raise HTTPException(
                status_code=403,
                detail=(
                    "Administrators cannot bypass Staff Advisor or Placement Coordinator approval "
                    f"for {payload.role.value} accounts."
                ),
            )
        try:
            return firebase_service.provision_user(
                payload,
                account_status=AccountStatus.APPROVED,
                approved_by_uid=admin.get("uid"),
            )
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.get("/api/admin/pending-users")
    def admin_list_pending_users(admin: dict = Depends(get_current_admin)) -> list[dict]:
        try:
            return firebase_service.list_pending_users_for_approver(admin)
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    @app.post("/api/admin/approve-user")
    def admin_approve_user(
        payload: PrivilegedApprovalRequest,
        admin: dict = Depends(get_current_admin),
    ) -> dict:
        try:
            return firebase_service.review_registration(
                approver=admin,
                target_uid=payload.uid,
                approve=payload.approve,
                rejection_reason=payload.reason,
            )
        except FirebaseServiceError as exc:
            raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc

    return app


app = create_app()
