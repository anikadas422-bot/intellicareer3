"""Firebase Admin SDK integration for IntelliCareer authentication & role-based approvals."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

import firebase_admin
from firebase_admin import auth, credentials, firestore

from .config import Settings
from .models import AccountStatus, ProvisionUserRequest, StaffAdvisorSummary, UserRole


class FirebaseServiceError(Exception):
    """Domain error raised for Firebase service failures."""

    def __init__(self, message: str, status_code: int = 400) -> None:
        super().__init__(message)
        self.message = message
        self.status_code = status_code


class FirebaseService:
    """Trusted server-side Firebase Authentication & Firestore service."""

    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._initialized = False

    def ensure_initialized(self) -> None:
        if self._initialized:
            return
        if not firebase_admin._apps:
            if self._settings.firebase_credentials_path:
                cred = credentials.Certificate(self._settings.firebase_credentials_path)
                firebase_admin.initialize_app(cred)
            elif self._settings.firebase_project_id:
                firebase_admin.initialize_app(
                    options={"projectId": self._settings.firebase_project_id}
                )
            else:
                firebase_admin.initialize_app()
        self._initialized = True

    def _db(self) -> firestore.Client:
        self.ensure_initialized()
        return firestore.client()

    def verify_token(self, id_token: str) -> dict[str, Any]:
        self.ensure_initialized()
        try:
            return auth.verify_id_token(id_token)
        except Exception as exc:  # pragma: no cover - delegated to Firebase SDK
            raise FirebaseServiceError("Invalid or expired authentication token.", 401) from exc

    def get_user_profile(self, uid: str) -> dict[str, Any]:
        doc = self._db().collection("users").document(uid).get()
        if not doc.exists:
            raise FirebaseServiceError("User profile not found.", 404)
        return doc.to_dict() or {}

    def require_approved_user(self, id_token: str) -> dict[str, Any]:
        decoded = self.verify_token(id_token)
        uid = decoded.get("uid")
        if not uid:
            raise FirebaseServiceError("Missing UID in authentication token.", 401)
        profile = self.get_user_profile(uid)
        if profile.get("accountStatus") != AccountStatus.APPROVED.value:
            raise FirebaseServiceError("Approved account status is required.", 403)
        return profile

    def require_approved_admin(self, id_token: str) -> dict[str, Any]:
        profile = self.require_approved_user(id_token)
        if profile.get("role") != UserRole.ADMINISTRATOR.value:
            raise FirebaseServiceError(
                "Administrator privileges and approved status are required.", 403
            )
        return profile

    def list_approved_staff_advisors(self) -> list[StaffAdvisorSummary]:
        query = (
            self._db()
            .collection("users")
            .where("role", "==", UserRole.STAFF_ADVISOR.value)
            .where("accountStatus", "==", AccountStatus.APPROVED.value)
        )
        advisors: list[StaffAdvisorSummary] = []
        for snap in query.stream():
            data = snap.to_dict() or {}
            advisors.append(
                StaffAdvisorSummary(
                    uid=data.get("uid", snap.id),
                    name=data.get("name", ""),
                    email=data.get("email", ""),
                    department=data.get("department", ""),
                    assignedClass=data.get("assignedClass"),
                )
            )
        advisors.sort(key=lambda item: item.name.lower())
        return advisors

    def verify_approved_staff_advisor(self, staff_advisor_uid: str) -> dict[str, Any]:
        doc = self._db().collection("users").document(staff_advisor_uid).get()
        if not doc.exists:
            raise FirebaseServiceError("Selected Staff Advisor does not exist.", 400)
        data = doc.to_dict() or {}
        if (
            data.get("role") != UserRole.STAFF_ADVISOR.value
            or data.get("accountStatus") != AccountStatus.APPROVED.value
        ):
            raise FirebaseServiceError(
                "Selected Staff Advisor must be an approved Staff Advisor account.", 400
            )
        return data

    def provision_user(
        self,
        payload: ProvisionUserRequest,
        account_status: AccountStatus = AccountStatus.APPROVED,
        approved_by_uid: str | None = None,
    ) -> dict[str, Any]:
        self.ensure_initialized()

        if payload.role in (UserRole.STUDENT, UserRole.STUDENT_COORDINATOR):
            assert payload.assignedStaffAdvisorUid is not None
            self.verify_approved_staff_advisor(payload.assignedStaffAdvisorUid)

        try:
            user_record = auth.create_user(
                email=str(payload.email),
                password=payload.password,
                display_name=payload.name.strip(),
            )
        except auth.EmailAlreadyExistsError as exc:
            raise FirebaseServiceError(
                "An account with this email address already exists.", 409
            ) from exc

        uid = user_record.uid
        auth.set_custom_user_claims(
            uid,
            {
                "role": payload.role.value,
                "accountStatus": account_status.value,
            },
        )

        profile = build_firestore_user_document(
            uid=uid,
            payload=payload,
            account_status=account_status,
            approved_by_uid=approved_by_uid,
        )
        self._db().collection("users").document(uid).set(profile)
        return profile

    def list_pending_users_for_approver(self, approver: dict[str, Any]) -> list[dict[str, Any]]:
        approver_role = approver.get("role")
        approver_uid = approver.get("uid")

        if approver_role == UserRole.STAFF_ADVISOR.value:
            query = (
                self._db()
                .collection("users")
                .where("assignedStaffAdvisorUid", "==", approver_uid)
                .where("accountStatus", "==", AccountStatus.PENDING.value)
            )
            return [
                snap.to_dict() or {}
                for snap in query.stream()
                if (snap.to_dict() or {}).get("role")
                in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value)
            ]

        if approver_role == UserRole.PLACEMENT_COORDINATOR.value:
            query = (
                self._db()
                .collection("users")
                .where("role", "==", UserRole.STAFF_ADVISOR.value)
                .where("accountStatus", "==", AccountStatus.PENDING.value)
            )
            return [snap.to_dict() or {} for snap in query.stream()]

        if approver_role == UserRole.ADMINISTRATOR.value:
            query = (
                self._db()
                .collection("users")
                .where("role", "==", UserRole.PLACEMENT_COORDINATOR.value)
                .where("accountStatus", "==", AccountStatus.PENDING.value)
            )
            return [snap.to_dict() or {} for snap in query.stream()]

        return []

    def review_registration(
        self,
        approver: dict[str, Any],
        target_uid: str,
        approve: bool,
        rejection_reason: str | None = None,
    ) -> dict[str, Any]:
        self.ensure_initialized()
        doc_ref = self._db().collection("users").document(target_uid)
        snap = doc_ref.get()
        if not snap.exists:
            raise FirebaseServiceError("User profile not found.", 404)

        data = snap.to_dict() or {}
        approver_uid = approver.get("uid")
        approver_role = approver.get("role")

        if approver.get("accountStatus") != AccountStatus.APPROVED.value:
            raise FirebaseServiceError("Approver account is not approved.", 403)
        if approver_uid == target_uid:
            raise FirebaseServiceError(
                "A user cannot approve or reject their own registration.", 403
            )
        if data.get("accountStatus") != AccountStatus.PENDING.value:
            raise FirebaseServiceError(
                "Only pending registrations can be approved or rejected.", 400
            )

        target_role = data.get("role")
        if target_role in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value):
            if (
                approver_role != UserRole.STAFF_ADVISOR.value
                or data.get("assignedStaffAdvisorUid") != approver_uid
            ):
                raise FirebaseServiceError(
                    "Only the assigned approved Staff Advisor can approve or reject this registration.",
                    403,
                )
        elif target_role == UserRole.STAFF_ADVISOR.value:
            if approver_role != UserRole.PLACEMENT_COORDINATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Placement Coordinator can approve or reject Staff Advisor registrations.",
                    403,
                )
        elif target_role == UserRole.PLACEMENT_COORDINATOR.value:
            if approver_role != UserRole.ADMINISTRATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Administrator can approve or reject Placement Coordinator registrations.",
                    403,
                )
        else:
            raise FirebaseServiceError(
                "Administrator accounts cannot be modified via approval endpoints.",
                403,
            )

        new_status = (
            AccountStatus.APPROVED.value if approve else AccountStatus.REJECTED.value
        )
        now_iso = datetime.now(timezone.utc).isoformat()
        clean_reason = (
            None
            if approve
            else (rejection_reason.strip() if rejection_reason and rejection_reason.strip() else None)
        )

        updates = {
            "accountStatus": new_status,
            "approvalStatus": new_status,
            "approvedByUid": approver_uid,
            "approvedAt": now_iso,
            "rejectionReason": clean_reason,
        }
        doc_ref.update(updates)
        auth.set_custom_user_claims(
            target_uid,
            {
                "role": target_role,
                "accountStatus": new_status,
            },
        )
        data.update(updates)
        return data


def build_firestore_user_document(
    uid: str,
    payload: ProvisionUserRequest,
    account_status: AccountStatus,
    approved_by_uid: str | None = None,
) -> dict[str, Any]:
    """Construct Firestore `users/{uid}` payload without storing passwords."""

    now_iso = datetime.now(timezone.utc).isoformat()
    is_approved = account_status == AccountStatus.APPROVED
    doc: dict[str, Any] = {
        "uid": uid,
        "name": payload.name.strip(),
        "email": str(payload.email).strip().lower(),
        "role": payload.role.value,
        "accountStatus": account_status.value,
        "approvalStatus": account_status.value,
        "approvedByUid": approved_by_uid if is_approved else None,
        "approvedAt": now_iso if (is_approved and approved_by_uid) else None,
        "rejectionReason": None,
        "createdAt": now_iso,
    }

    if payload.role == UserRole.ADMINISTRATOR:
        return doc

    doc["phoneNumber"] = payload.phoneNumber
    doc["dateOfBirth"] = payload.dateOfBirth
    doc["department"] = payload.department

    if payload.role == UserRole.STUDENT:
        doc["batch"] = payload.batch
        doc["currentSemester"] = payload.currentSemester
        doc["cgpa"] = payload.cgpa
        doc["assignedStaffAdvisorUid"] = payload.assignedStaffAdvisorUid
        doc["skills"] = payload.skills or []
        doc["interests"] = payload.interests or []
    elif payload.role == UserRole.STUDENT_COORDINATOR:
        doc["currentSemester"] = payload.currentSemester
        doc["assignedStaffAdvisorUid"] = payload.assignedStaffAdvisorUid
    elif payload.role == UserRole.STAFF_ADVISOR:
        doc["assignedClass"] = payload.assignedClass

    return doc
