"""Secure CLI script to bootstrap the initial IntelliCareer Administrator account.

Usage:
    python -m scripts.bootstrap_admin --name "Admin Name" --email admin@example.com
"""

from __future__ import annotations

import argparse
import getpass
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config import get_settings
from app.firebase_service import FirebaseService
from app.models import AccountStatus, ProvisionUserRequest, UserRole


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Provision an approved IntelliCareer Administrator account."
    )
    parser.add_argument("--name", required=True, help="Administrator full name")
    parser.add_argument("--email", required=True, help="Administrator email address")
    parser.add_argument(
        "--password",
        required=False,
        help="Password (if omitted, prompts securely without echoing)",
    )
    args = parser.parse_args()

    password = args.password or getpass.getpass("Administrator password: ")
    payload = ProvisionUserRequest(
        name=args.name,
        email=args.email,
        password=password,
        role=UserRole.ADMINISTRATOR,
    )

    service = FirebaseService(get_settings())
    profile = service.provision_user(payload, account_status=AccountStatus.APPROVED)
    print(f"Provisioned approved administrator UID={profile['uid']} email={profile['email']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
