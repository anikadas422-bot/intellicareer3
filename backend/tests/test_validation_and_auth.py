"""Unit and API tests for IntelliCareer Python authentication & role-based approval backend."""

from __future__ import annotations

from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.main import create_app
from app.models import (
    AccountStatus,
    ProvisionUserRequest,
    StaffAdvisorSummary,
    UserRole,
)


class FakeFirebaseService:
    """In-memory stub for FirebaseService used in unit/API tests."""

    def __init__(self) -> None:
        self.users: dict[str, dict[str, Any]] = {
            "admin-1": {
                "uid": "admin-1",
                "name": "System Admin",
                "email": "admin@intellicareer.edu",
                "role": UserRole.ADMINISTRATOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
            },
            "placement-1": {
                "uid": "placement-1",
                "name": "Placement Lead",
                "email": "placement@intellicareer.edu",
                "role": UserRole.PLACEMENT_COORDINATOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
                "department": "Computer Science",
            },
            "advisor-1": {
                "uid": "advisor-1",
                "name": "Dr. Priya Nair",
                "email": "priya.nair@intellicareer.edu",
                "role": UserRole.STAFF_ADVISOR.value,
                "accountStatus": AccountStatus.APPROVED.value,
                "phoneNumber": "+919876543210",
                "dateOfBirth": "1985-04-12",
                "department": "Robotics & Artificial Intelligence",
                "assignedClass": "RAI - Semester 6",
            },
            "advisor-pending": {
                "uid": "advisor-pending",
                "name": "Pending Advisor",
                "email": "pending.advisor@intellicareer.edu",
                "role": UserRole.STAFF_ADVISOR.value,
                "accountStatus": AccountStatus.PENDING.value,
                "approvalStatus": AccountStatus.PENDING.value,
                "phoneNumber": "+919876543211",
                "dateOfBirth": "1987-02-10",
                "department": "Information Technology",
                "assignedClass": "IT - Semester 4",
            },
            "student-pending": {
                "uid": "student-pending",
                "name": "Pending Student",
                "email": "student.pending@intellicareer.edu",
                "role": UserRole.STUDENT.value,
                "accountStatus": AccountStatus.PENDING.value,
                "approvalStatus": AccountStatus.PENDING.value,
                "assignedStaffAdvisorUid": "advisor-1",
                "department": "Robotics & Artificial Intelligence",
            },
        }
        self._counter = 100

    def verify_token(self, id_token: str) -> dict[str, Any]:
        token_map = {
            "valid-admin-token": "admin-1",
            "valid-advisor-token": "advisor-1",
            "valid-placement-token": "placement-1",
            "valid-student-token": "student-pending",
        }
        if id_token in token_map:
            return {"uid": token_map[id_token]}
        raise ValueError("Invalid token")

    def require_approved_user(self, id_token: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        try:
            decoded = self.verify_token(id_token)
        except ValueError as exc:
            raise FirebaseServiceError("Invalid token.", 401) from exc
        user = self.users.get(decoded["uid"])
        if not user or user.get("accountStatus") != AccountStatus.APPROVED.value:
            raise FirebaseServiceError("Approved account status is required.", 403)
        return user

    def require_approved_admin(self, id_token: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        user = self.require_approved_user(id_token)
        if user.get("role") != UserRole.ADMINISTRATOR.value:
            raise FirebaseServiceError(
                "Administrator privileges and approved status are required.", 403
            )
        return user

    def get_user_profile(self, uid: str) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        if uid not in self.users:
            raise FirebaseServiceError("User profile not found.", 404)
        return self.users[uid]

    def list_approved_staff_advisors(self) -> list[StaffAdvisorSummary]:
        return [
            StaffAdvisorSummary(
                uid=u["uid"],
                name=u["name"],
                email=u["email"],
                department=u["department"],
                assignedClass=u.get("assignedClass"),
            )
            for u in self.users.values()
            if u.get("role") == UserRole.STAFF_ADVISOR.value
            and u.get("accountStatus") == AccountStatus.APPROVED.value
        ]

    def provision_user(
        self,
        payload: ProvisionUserRequest,
        account_status: AccountStatus = AccountStatus.APPROVED,
        approved_by_uid: str | None = None,
    ) -> dict[str, Any]:
        from app.firebase_service import (
            FirebaseServiceError,
            build_firestore_user_document,
        )

        if payload.role in (UserRole.STUDENT, UserRole.STUDENT_COORDINATOR):
            advisor = self.users.get(payload.assignedStaffAdvisorUid or "")
            if (
                not advisor
                or advisor.get("role") != UserRole.STAFF_ADVISOR.value
                or advisor.get("accountStatus") != AccountStatus.APPROVED.value
            ):
                raise FirebaseServiceError(
                    "Selected Staff Advisor must be an approved Staff Advisor account.",
                    400,
                )

        self._counter += 1
        uid = f"user-{self._counter}"
        profile = build_firestore_user_document(
            uid,
            payload,
            account_status,
            approved_by_uid=approved_by_uid,
        )
        self.users[uid] = profile
        return profile

    def list_pending_users_for_approver(self, approver: dict[str, Any]) -> list[dict[str, Any]]:
        role = approver.get("role")
        uid = approver.get("uid")
        if role == UserRole.STAFF_ADVISOR.value:
            return [
                u
                for u in self.users.values()
                if u.get("accountStatus") == AccountStatus.PENDING.value
                and u.get("assignedStaffAdvisorUid") == uid
                and u.get("role")
                in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value)
            ]
        if role == UserRole.PLACEMENT_COORDINATOR.value:
            return [
                u
                for u in self.users.values()
                if u.get("accountStatus") == AccountStatus.PENDING.value
                and u.get("role") == UserRole.STAFF_ADVISOR.value
            ]
        return []

    def review_registration(
        self,
        approver: dict[str, Any],
        target_uid: str,
        approve: bool,
        rejection_reason: str | None = None,
    ) -> dict[str, Any]:
        from app.firebase_service import FirebaseServiceError

        target = self.users.get(target_uid)
        if not target:
            raise FirebaseServiceError("User profile not found.", 404)
        if approver.get("uid") == target_uid:
            raise FirebaseServiceError(
                "A user cannot approve or reject their own registration.", 403
            )
        if target.get("accountStatus") != AccountStatus.PENDING.value:
            raise FirebaseServiceError("Only pending registrations can be reviewed.", 400)

        target_role = target.get("role")
        approver_role = approver.get("role")

        if target_role in (UserRole.STUDENT.value, UserRole.STUDENT_COORDINATOR.value):
            if (
                approver_role != UserRole.STAFF_ADVISOR.value
                or target.get("assignedStaffAdvisorUid") != approver.get("uid")
            ):
                raise FirebaseServiceError(
                    "Only the assigned Staff Advisor can review this request.", 403
                )
        elif target_role == UserRole.STAFF_ADVISOR.value:
            if approver_role != UserRole.PLACEMENT_COORDINATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Placement Coordinator can review Staff Advisors.",
                    403,
                )
        elif target_role == UserRole.PLACEMENT_COORDINATOR.value:
            if approver_role != UserRole.ADMINISTRATOR.value:
                raise FirebaseServiceError(
                    "Only an approved Administrator can review Placement Coordinators.",
                    403,
                )

        new_status = (
            AccountStatus.APPROVED.value if approve else AccountStatus.REJECTED.value
        )
        target["accountStatus"] = new_status
        target["approvalStatus"] = new_status
        target["approvedByUid"] = approver.get("uid")
        target["rejectionReason"] = None if approve else rejection_reason
        return target


@pytest.fixture()
def client() -> TestClient:
    return TestClient(create_app(service=FakeFirebaseService()))  # type: ignore[arg-type]


def test_health_endpoint(client: TestClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_staff_advisors_returns_only_approved_advisors(client: TestClient) -> None:
    response = client.get("/api/staff-advisors")
    assert response.status_code == 200
    data = response.json()
    assert len(data) == 1
    assert data[0]["uid"] == "advisor-1"


def test_student_registration_requires_advisor_and_starts_pending(
    client: TestClient,
) -> None:
    response = client.post(
        "/api/auth/register-privileged-request",
        json={
            "name": "Ravi Kumar",
            "email": "ravi@example.com",
            "password": "Password@1",
            "role": "student",
            "phoneNumber": "+919876543210",
            "dateOfBirth": "2005-03-10",
            "department": "Robotics & Artificial Intelligence",
            "batch": "2023–2027",
            "currentSemester": 6,
            "cgpa": 8.8,
            "assignedStaffAdvisorUid": "advisor-1",
        },
    )
    assert response.status_code == 201
    body = response.json()
    assert body["accountStatus"] == "pending"
    assert body["approvalStatus"] == "pending"
    assert body["assignedStaffAdvisorUid"] == "advisor-1"
    assert "password" not in body


def test_public_admin_registration_is_blocked(client: TestClient) -> None:
    response = client.post(
        "/api/auth/register-privileged-request",
        json={
            "name": "Rogue Admin",
            "email": "rogue@example.com",
            "password": "Password@1",
            "role": "administrator",
        },
    )
    assert response.status_code == 403


def test_role_based_approval_matrix(client: TestClient) -> None:
    # Admin CANNOT approve Student or Staff Advisor
    admin_student = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "student-pending", "approve": True},
    )
    assert admin_student.status_code == 403

    admin_advisor = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={"uid": "advisor-pending", "approve": True},
    )
    assert admin_advisor.status_code == 403

    # Assigned Staff Advisor CAN approve Student
    advisor_student = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-advisor-token"},
        json={"uid": "student-pending", "approve": True},
    )
    assert advisor_student.status_code == 200
    assert advisor_student.json()["accountStatus"] == "approved"
    assert advisor_student.json()["approvedByUid"] == "advisor-1"

    # Placement Coordinator CAN approve Staff Advisor
    placement_advisor = client.post(
        "/api/approvals/review",
        headers={"Authorization": "Bearer valid-placement-token"},
        json={"uid": "advisor-pending", "approve": True},
    )
    assert placement_advisor.status_code == 200
    assert placement_advisor.json()["accountStatus"] == "approved"
    assert placement_advisor.json()["approvedByUid"] == "placement-1"


def test_admin_cannot_bypass_approval_via_provision_endpoint(
    client: TestClient,
) -> None:
    bypass = client.post(
        "/api/admin/provision-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={
            "name": "Coord",
            "email": "coord@example.com",
            "password": "Password@1",
            "role": "student_coordinator",
            "phoneNumber": "+919876543210",
            "dateOfBirth": "2004-05-15",
            "department": "Robotics & Artificial Intelligence",
            "currentSemester": 6,
            "assignedStaffAdvisorUid": "advisor-1",
        },
    )
    assert bypass.status_code == 403

    allowed_admin = client.post(
        "/api/admin/provision-user",
        headers={"Authorization": "Bearer valid-admin-token"},
        json={
            "name": "New Admin",
            "email": "newadmin@example.com",
            "password": "Password@1",
            "role": "administrator",
        },
    )
    assert allowed_admin.status_code == 201
    assert allowed_admin.json()["accountStatus"] == "approved"


def test_validation_rejects_bad_password_phone_and_cgpa() -> None:
    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="password@1",
            role=UserRole.STUDENT,
            phoneNumber="+919876543210",
            dateOfBirth="2005-01-01",
            department="Robotics & Artificial Intelligence",
            batch="2023–2027",
            currentSemester=5,
            cgpa=8.5,
            assignedStaffAdvisorUid="advisor-1",
        )

    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="Password@1",
            role=UserRole.STUDENT,
            phoneNumber="+9112345",
            dateOfBirth="2005-01-01",
            department="Information Technology",
            batch="2023–2027",
            currentSemester=5,
            cgpa=8.5,
            assignedStaffAdvisorUid="advisor-1",
        )

    with pytest.raises(ValueError):
        ProvisionUserRequest(
            name="Test Student",
            email="student@gmail.com",
            password="Password@1",
            role=UserRole.STUDENT,
            phoneNumber="+919876543210",
            dateOfBirth="2005-01-01",
            department="Information Technology",
            batch="2023–2027",
            currentSemester=5,
            cgpa=10.5,
            assignedStaffAdvisorUid="advisor-1",
        )
