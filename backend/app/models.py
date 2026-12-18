"""Pydantic schemas and domain validation rules for IntelliCareer authentication."""

from __future__ import annotations

import re
from enum import Enum
from typing import Optional

from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator


ALLOWED_DEPARTMENTS: tuple[str, ...] = (
    "Information Technology",
    "Computer Science",
    "Electrical and Electronics",
    "Electrical and Communication",
    "Mechanical",
    "Robotics & Artificial Intelligence",
)

PHONE_REGEX = re.compile(r"^\+91[0-9]{10}$")
PASSWORD_STARTS_UPPER_REGEX = re.compile(r"^[A-Z]")
PASSWORD_DIGIT_REGEX = re.compile(r"[0-9]")
PASSWORD_SPECIAL_REGEX = re.compile(r"[!@#$%^&*(),.?\":{}|<>_\-\[\]\\\/~`+=;']")


class UserRole(str, Enum):
    STUDENT = "student"
    STUDENT_COORDINATOR = "student_coordinator"
    STAFF_ADVISOR = "staff_advisor"
    PLACEMENT_COORDINATOR = "placement_coordinator"
    ADMINISTRATOR = "administrator"


class AccountStatus(str, Enum):
    APPROVED = "approved"
    PENDING = "pending"
    REJECTED = "rejected"
    SUSPENDED = "suspended"


def validate_password_strength(password: str) -> str:
    if not PASSWORD_STARTS_UPPER_REGEX.search(password):
        raise ValueError("Password must start with an uppercase letter.")
    if len(password) < 8:
        raise ValueError("Password must contain at least 8 characters.")
    if not PASSWORD_DIGIT_REGEX.search(password):
        raise ValueError("Password must contain at least one number.")
    if not PASSWORD_SPECIAL_REGEX.search(password):
        raise ValueError("Password must contain at least one special character.")
    return password


def validate_indian_phone(phone: str) -> str:
    if not PHONE_REGEX.match(phone):
        raise ValueError("Phone number must be +91 followed by exactly 10 digits.")
    return phone


def validate_department_name(department: str) -> str:
    if department not in ALLOWED_DEPARTMENTS:
        raise ValueError(
            f"Invalid department. Allowed values: {', '.join(ALLOWED_DEPARTMENTS)}"
        )
    return department


class ProvisionUserRequest(BaseModel):
    """Payload used for IntelliCareer registration and provisioning."""

    name: str = Field(..., min_length=2, max_length=120)
    email: EmailStr
    password: str = Field(..., min_length=8, max_length=128)
    role: UserRole
    phoneNumber: Optional[str] = None
    dateOfBirth: Optional[str] = None
    department: Optional[str] = None
    batch: Optional[str] = None
    currentSemester: Optional[int] = Field(default=None, ge=1, le=8)
    cgpa: Optional[float] = Field(default=None, ge=0.0, le=10.0)
    skills: Optional[list[str]] = None
    interests: Optional[list[str]] = None
    assignedStaffAdvisorUid: Optional[str] = None
    assignedClass: Optional[str] = None

    @field_validator("password")
    @classmethod
    def check_password(cls, value: str) -> str:
        return validate_password_strength(value)

    @field_validator("phoneNumber")
    @classmethod
    def check_phone(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        return validate_indian_phone(value)

    @field_validator("department")
    @classmethod
    def check_department(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        return validate_department_name(value)

    @model_validator(mode="after")
    def validate_role_requirements(self) -> "ProvisionUserRequest":
        if self.role == UserRole.ADMINISTRATOR:
            return self

        if not self.phoneNumber:
            raise ValueError("phoneNumber is required for non-administrator roles.")
        if not self.dateOfBirth:
            raise ValueError("dateOfBirth is required for non-administrator roles.")
        if not self.department:
            raise ValueError("department is required for non-administrator roles.")

        if self.role == UserRole.STUDENT:
            if not self.batch:
                raise ValueError("batch is required for students.")
            if self.currentSemester is None:
                raise ValueError("currentSemester is required for students.")
            if self.cgpa is None:
                raise ValueError("cgpa is required for students.")
            if not self.assignedStaffAdvisorUid:
                raise ValueError(
                    "assignedStaffAdvisorUid is required for students."
                )
        elif self.role == UserRole.STUDENT_COORDINATOR:
            if self.currentSemester is None:
                raise ValueError("currentSemester is required for student coordinators.")
            if not self.assignedStaffAdvisorUid:
                raise ValueError(
                    "assignedStaffAdvisorUid is required for student coordinators."
                )
        elif self.role == UserRole.STAFF_ADVISOR:
            if not self.assignedClass:
                raise ValueError("assignedClass is required for staff advisors.")

        return self


class PrivilegedApprovalRequest(BaseModel):
    """Payload for approving or rejecting a pending registration."""

    uid: str = Field(..., min_length=1)
    approve: bool = True
    reason: Optional[str] = None


class StaffAdvisorSummary(BaseModel):
    uid: str
    name: str
    email: EmailStr
    department: str
    assignedClass: Optional[str] = None
