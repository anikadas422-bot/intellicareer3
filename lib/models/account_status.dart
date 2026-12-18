/// Account lifecycle statuses enforced by IntelliCareer authentication & security rules.
enum AccountStatus {
  approved('approved', 'Approved'),
  pending('pending', 'Pending Approval'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  const AccountStatus(this.firestoreValue, this.displayLabel);

  final String firestoreValue;
  final String displayLabel;

  bool get canAccessDashboard => this == AccountStatus.approved;

  static AccountStatus fromString(String? value) {
    if (value == 'pending_approval') {
      return AccountStatus.pending;
    }
    for (final status in AccountStatus.values) {
      if (status.firestoreValue == value) {
        return status;
      }
    }
    return AccountStatus.pending;
  }
}
