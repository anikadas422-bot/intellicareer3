import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intellicareer/core/constants/app_constants.dart';
import 'package:intellicareer/main.dart';
import 'package:intellicareer/models/account_status.dart';
import 'package:intellicareer/models/user_profile.dart';
import 'package:intellicareer/models/user_role.dart';
import 'package:intellicareer/routing/app_routes.dart';
import 'package:intellicareer/services/auth_controller.dart';
import 'package:intellicareer/services/auth_service.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    List<UserProfile>? initialUsers,
  }) {
    for (final user in initialUsers ?? const <UserProfile>[]) {
      usersByUid[user.uid] = user;
      usersByEmail[user.email.toLowerCase()] = user;
      passwordsByEmail[user.email.toLowerCase()] = 'Pass@1234';
    }
  }

  final Map<String, UserProfile> usersByUid = {};
  final Map<String, UserProfile> usersByEmail = {};
  final Map<String, String> passwordsByEmail = {};
  final List<RegistrationRequest> submittedRequests = [];
  UserProfile? activeUser;
  bool rememberMePref = false;
  String? rememberedEmailPref;
  String? lastPasswordResetEmail;

  @override
  bool get isFirebaseReady => true;

  @override
  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors() async {
    return usersByUid.values
        .where(
          (u) =>
              u.role == UserRole.staffAdvisor &&
              u.accountStatus == AccountStatus.approved,
        )
        .map(StaffAdvisorOption.fromUserProfile)
        .toList();
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async => activeUser;

  @override
  Future<bool> getRememberMePreference() async => rememberMePref;

  @override
  Future<String?> getRememberedEmail() async => rememberedEmailPref;

  @override
  Future<AuthActionResult> registerUser(
    RegistrationRequest request, {
    UserProfile? actingAdmin,
  }) async {
    final isAdminSession = actingAdmin != null &&
        actingAdmin.role == UserRole.administrator &&
        actingAdmin.accountStatus == AccountStatus.approved;

    if (request.role == UserRole.administrator && !isAdminSession) {
      return const AuthActionResult(
        success: false,
        message: 'Public Administrator registration is prohibited.',
      );
    }

    if (usersByEmail.containsKey(request.email.toLowerCase())) {
      return const AuthActionResult(
        success: false,
        message: 'An account already exists with this email address.',
      );
    }

    if (request.role == UserRole.student ||
        request.role == UserRole.studentCoordinator) {
      final advisor = usersByUid[request.assignedStaffAdvisorUid ?? ''];
      if (advisor == null ||
          advisor.role != UserRole.staffAdvisor ||
          advisor.accountStatus != AccountStatus.approved) {
        return const AuthActionResult(
          success: false,
          message:
              'Selected Staff Advisor must be an approved Staff Advisor account.',
        );
      }
    }

    submittedRequests.add(request);
    final isAdminProvisioned = isAdminSession &&
        (request.role == UserRole.administrator ||
            request.role == UserRole.placementCoordinator);
    final status =
        isAdminProvisioned ? AccountStatus.approved : AccountStatus.pending;

    final uid = 'uid-${submittedRequests.length + 100}';
    final profile = UserProfile(
      uid: uid,
      name: request.name,
      email: request.email.toLowerCase(),
      role: request.role,
      accountStatus: status,
      approvalStatus: status.firestoreValue,
      approvedByUid: isAdminProvisioned ? actingAdmin.uid : null,
      phoneNumber: request.phoneNumber,
      dateOfBirth: request.dateOfBirth,
      department: request.department,
      batch: request.batch,
      currentSemester: request.currentSemester,
      cgpa: request.cgpa,
      skills: request.skills,
      interests: request.interests,
      assignedStaffAdvisorUid: request.assignedStaffAdvisorUid,
      assignedClass: request.assignedClass,
    );

    usersByUid[uid] = profile;
    usersByEmail[profile.email] = profile;
    passwordsByEmail[profile.email] = request.password;

    if (!isAdminSession) {
      activeUser = null;
    }

    final pendingMessage = request.role == UserRole.staffAdvisor
        ? 'Awaiting Placement Coordinator approval.'
        : 'Your registration is awaiting Staff Advisor approval.';

    return AuthActionResult(
      success: true,
      isPendingApproval: status == AccountStatus.pending,
      profile: profile,
      message: status == AccountStatus.pending
          ? pendingMessage
          : '${request.role.displayName} account created.',
    );
  }

  @override
  Future<List<UserProfile>> fetchPendingApprovalsForApprover(
    UserProfile approver,
  ) async {
    if (approver.accountStatus != AccountStatus.approved) return const [];
    if (approver.role == UserRole.staffAdvisor) {
      return usersByUid.values
          .where(
            (u) =>
                u.accountStatus == AccountStatus.pending &&
                u.assignedStaffAdvisorUid == approver.uid &&
                (u.role == UserRole.student ||
                    u.role == UserRole.studentCoordinator),
          )
          .toList();
    }
    if (approver.role == UserRole.placementCoordinator) {
      return usersByUid.values
          .where(
            (u) =>
                u.accountStatus == AccountStatus.pending &&
                u.role == UserRole.staffAdvisor,
          )
          .toList();
    }
    return const [];
  }

  @override
  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile approver,
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  }) async {
    final err = FirebaseAuthRepository.validateApprovalPermission(
      approver: approver,
      targetUser: targetUser,
    );
    if (err != null) {
      return AuthActionResult(success: false, message: err);
    }

    final newStatus =
        approve ? AccountStatus.approved : AccountStatus.rejected;
    final updated = targetUser.copyWith(
      accountStatus: newStatus,
      approvalStatus: newStatus.firestoreValue,
      approvedByUid: approver.uid,
      approvedAt: DateTime.now().toUtc(),
      rejectionReason: approve ? null : rejectionReason,
    );
    usersByUid[targetUser.uid] = updated;
    usersByEmail[updated.email] = updated;

    return AuthActionResult(
      success: true,
      profile: updated,
      message: approve
          ? '${updated.name} has been approved.'
          : '${updated.name} registration was rejected.',
    );
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail(String email) async {
    lastPasswordResetEmail = email.trim();
    return const AuthActionResult(
      success: true,
      message: 'Password reset instructions sent.',
    );
  }

  @override
  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final normalized = email.trim().toLowerCase();
    final profile = usersByEmail[normalized];
    if (profile == null || passwordsByEmail[normalized] != password) {
      return const AuthActionResult(
        success: false,
        message: 'Invalid email or password.',
      );
    }
    if (profile.accountStatus == AccountStatus.pending) {
      return AuthActionResult(
        success: false,
        isPendingApproval: true,
        message: profile.role == UserRole.staffAdvisor
            ? 'Awaiting Placement Coordinator approval.'
            : 'Your registration is awaiting Staff Advisor approval.',
      );
    }
    if (profile.accountStatus == AccountStatus.rejected) {
      return AuthActionResult(
        success: false,
        message: profile.role == UserRole.staffAdvisor
            ? 'Your registration has been rejected. Please contact your Placement Coordinator.'
            : 'Your registration has been rejected. Please contact your Staff Advisor.',
      );
    }
    rememberMePref = rememberMe;
    rememberedEmailPref = rememberMe ? normalized : null;
    activeUser = profile;
    return AuthActionResult(
      success: true,
      message: 'Signed in.',
      profile: profile,
    );
  }

  @override
  Future<void> signOut() async {
    activeUser = null;
  }
}

void main() {
  Widget buildTestApp(FakeAuthRepository repo) {
    final controller = AuthController(repository: repo);
    return IntelliCareerApp(
      authController: controller,
      useGoogleFonts: false,
    );
  }

  const approvedAdvisor = UserProfile(
    uid: 'advisor-uid-42',
    name: 'Dr. Meera Menon',
    email: 'meera@college.edu',
    role: UserRole.staffAdvisor,
    accountStatus: AccountStatus.approved,
    department: 'Robotics & Artificial Intelligence',
    assignedClass: 'RAI - Semester 6',
  );

  const placementCoordinator = UserProfile(
    uid: 'placement-uid-1',
    name: 'Prof. Arjun Rao',
    email: 'arjun.placement@college.edu',
    role: UserRole.placementCoordinator,
    accountStatus: AccountStatus.approved,
    department: 'Computer Science',
  );

  const approvedAdmin = UserProfile(
    uid: 'admin-uid-1',
    name: 'System Admin',
    email: 'admin@college.edu',
    role: UserRole.administrator,
    accountStatus: AccountStatus.approved,
  );

  testWidgets(
      'Login screen shows official logo, updated subtitle, forgot password, and routes approved user',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = FakeAuthRepository(
      initialUsers: const [
        UserProfile(
          uid: 'stu-1',
          name: 'Ananya',
          email: 'student@gmail.com',
          role: UserRole.student,
          accountStatus: AccountStatus.approved,
          department: 'Robotics & Artificial Intelligence',
          assignedStaffAdvisorUid: 'advisor-uid-42',
        ),
      ],
    );

    await tester.pumpWidget(buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to IntelliCareer'), findsOneWidget);
    expect(find.text(AppConstants.projectSubtitle), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.byKey(const Key('login_forgot_password_link')));
    await tester.pumpAndSettle();
    // Forgot Password uses role-header branding (no login tagline).
    expect(find.text(AppConstants.projectSubtitle), findsNothing);
    expect(find.byKey(const Key('role_branding_subtitle')), findsOneWidget);
    expect(find.text('Password Recovery'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('forgot_password_email_field')),
      'student@gmail.com',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('forgot_password_submit_button')));
    await tester.pumpAndSettle();
    expect(repo.lastPasswordResetEmail, equals('student@gmail.com'));
    await tester.tap(find.byKey(const Key('forgot_password_back_to_login')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'student@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.tap(find.byKey(const Key('login_remember_me_checkbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dashboard_title_student')), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets(
      'Student registration creates pending account, blocks pre-approval login, and Staff Advisor approves Student',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = FakeAuthRepository(initialUsers: const [approvedAdvisor]);

    await tester.pumpWidget(buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('login_create_account_link')),
    );
    await tester.tap(find.byKey(const Key('login_create_account_link')));
    await tester.pumpAndSettle();
    // Role selection uses role-header branding (no login tagline).
    expect(find.text(AppConstants.projectSubtitle), findsNothing);
    expect(find.text('Account Registration'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('role_card_student')));
    await tester.tap(find.byKey(const Key('role_card_student')));
    await tester.pumpAndSettle();
    // Student registration displays logo + role-specific subtitle without login tagline.
    expect(find.text(AppConstants.projectSubtitle), findsNothing);
    expect(find.byKey(const Key('role_branding_subtitle')), findsOneWidget);
    expect(find.text('Student Registration'), findsWidgets);
    expect(find.text('Fields marked * are mandatory'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('student_full_name_field')),
      'Karthik S',
    );
    await tester.enterText(
      find.byKey(const Key('student_email_field')),
      'karthik@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('registration_password_field')),
      'Pass@1234',
    );
    await tester.enterText(
      find.byKey(const Key('registration_confirm_password_field')),
      'Pass@1234',
    );

    await tester.tap(find.byKey(const Key('dob_picker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('indian_phone_field')),
      '9876543210',
    );

    // Select Robotics & Artificial Intelligence department
    await tester.ensureVisible(
      find.byKey(const Key('student_department_dropdown')),
    );
    await tester.tap(find.byKey(const Key('student_department_dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Robotics & Artificial Intelligence'), findsWidgets);
    await tester.tap(find.text('Robotics & Artificial Intelligence').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('student_batch_dropdown')));
    await tester.tap(find.byKey(const Key('student_batch_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2023–2027').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('student_semester_dropdown')),
    );
    await tester.tap(find.byKey(const Key('student_semester_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semester 6').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('student_cgpa_field')), '8.9');

    // Select approved Staff Advisor dynamically
    await tester.ensureVisible(
      find.byKey(const Key('student_staff_advisor_dropdown')),
    );
    await tester.tap(find.byKey(const Key('student_staff_advisor_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .text(
            'Dr. Meera Menon (Robotics & Artificial Intelligence • RAI - Semester 6)',
          )
          .last,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('student_submit_button')));
    await tester.tap(find.byKey(const Key('student_submit_button')));
    await tester.pumpAndSettle();

    // Verify pending status & UID stored
    final createdStudent = repo.usersByEmail['karthik@gmail.com']!;
    expect(createdStudent.accountStatus, equals(AccountStatus.pending));
    expect(createdStudent.assignedStaffAdvisorUid, equals('advisor-uid-42'));
    expect(
      find.text('Your registration is awaiting Staff Advisor approval.'),
      findsOneWidget,
    );

    // Return to login and verify pending student cannot sign in
    await tester.tap(find.byKey(const Key('registration_return_login_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'karthik@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Your registration is awaiting Staff Advisor approval.'),
      findsOneWidget,
    );

    // Staff Advisor signs in, sees pending student, and approves
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      approvedAdvisor.email,
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('dashboard_title_staff_advisor')),
      findsOneWidget,
    );
    expect(
      find.byKey(Key('pending_request_card_${createdStudent.uid}')),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(Key('approve_request_${createdStudent.uid}')),
    );
    await tester.tap(find.byKey(Key('approve_request_${createdStudent.uid}')));
    await tester.pumpAndSettle();

    expect(
      repo.usersByUid[createdStudent.uid]!.accountStatus,
      equals(AccountStatus.approved),
    );
    expect(
      repo.usersByUid[createdStudent.uid]!.approvedByUid,
      equals('advisor-uid-42'),
    );

    // Sign out Staff Advisor and verify approved Student can log in
    await tester.tap(find.byKey(const Key('dashboard_sign_out_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'karthik@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dashboard_title_student')), findsOneWidget);
  });

  testWidgets(
      'Student Coordinator registers as pending and Staff Advisor rejects with reason',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = FakeAuthRepository(initialUsers: const [approvedAdvisor]);
    await tester.pumpWidget(buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_create_account_link')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('role_card_student_coordinator')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('coordinator_full_name_field')),
      'Rahul Varma',
    );
    await tester.enterText(
      find.byKey(const Key('coordinator_email_field')),
      'rahul.coord@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('registration_password_field')),
      'Coord@1234',
    );
    await tester.enterText(
      find.byKey(const Key('registration_confirm_password_field')),
      'Coord@1234',
    );
    await tester.enterText(
      find.byKey(const Key('indian_phone_field')),
      '9876543210',
    );
    await tester.tap(find.byKey(const Key('dob_picker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('coordinator_department_dropdown')),
    );
    await tester.tap(find.byKey(const Key('coordinator_department_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Robotics & Artificial Intelligence').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('coordinator_semester_dropdown')),
    );
    await tester.tap(find.byKey(const Key('coordinator_semester_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semester 6').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('coordinator_staff_advisor_dropdown')),
    );
    await tester.tap(find.byKey(const Key('coordinator_staff_advisor_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .text(
            'Dr. Meera Menon (Robotics & Artificial Intelligence • RAI - Semester 6)',
          )
          .last,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('coordinator_submit_button')));
    await tester.tap(find.byKey(const Key('coordinator_submit_button')));
    await tester.pumpAndSettle();

    final coord = repo.usersByEmail['rahul.coord@gmail.com']!;
    expect(coord.accountStatus, equals(AccountStatus.pending));
    expect(coord.assignedStaffAdvisorUid, equals('advisor-uid-42'));

    await tester.tap(find.byKey(const Key('registration_return_login_button')));
    await tester.pumpAndSettle();

    // Staff Advisor rejects Student Coordinator
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      approvedAdvisor.email,
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(Key('reject_request_${coord.uid}')));
    await tester.tap(find.byKey(Key('reject_request_${coord.uid}')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('rejection_reason_input')),
      'Not assigned to RAI batch',
    );
    await tester.tap(find.byKey(const Key('confirm_reject_button')));
    await tester.pumpAndSettle();

    expect(
      repo.usersByUid[coord.uid]!.accountStatus,
      equals(AccountStatus.rejected),
    );
  });

  testWidgets(
      'Staff Advisor registers as pending and Placement Coordinator approves Staff Advisor',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = FakeAuthRepository(initialUsers: const [placementCoordinator]);
    await tester.pumpWidget(buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_create_account_link')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('role_card_staff_advisor')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('advisor_full_name_field')),
      'Prof. Kavya Menon',
    );
    await tester.enterText(
      find.byKey(const Key('advisor_email_field')),
      'kavya@college.edu',
    );
    await tester.enterText(
      find.byKey(const Key('registration_password_field')),
      'Advisor@123',
    );
    await tester.enterText(
      find.byKey(const Key('registration_confirm_password_field')),
      'Advisor@123',
    );
    await tester.tap(find.byKey(const Key('dob_picker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('indian_phone_field')),
      '9876543210',
    );

    await tester.ensureVisible(
      find.byKey(const Key('advisor_department_dropdown')),
    );
    await tester.tap(find.byKey(const Key('advisor_department_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Robotics & Artificial Intelligence').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('advisor_assigned_class_dropdown')),
    );
    await tester.tap(find.byKey(const Key('advisor_assigned_class_dropdown')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('RAI - Semester 6'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('RAI - Semester 6').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('advisor_submit_button')));
    await tester.tap(find.byKey(const Key('advisor_submit_button')));
    await tester.pumpAndSettle();

    final pendingAdvisor = repo.usersByEmail['kavya@college.edu']!;
    expect(pendingAdvisor.accountStatus, equals(AccountStatus.pending));
    expect(find.text('Awaiting Placement Coordinator approval.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('registration_return_login_button')));
    await tester.pumpAndSettle();

    // Placement Coordinator logs in and approves Staff Advisor
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      placementCoordinator.email,
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Pass@1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('dashboard_title_placement_coordinator')),
      findsOneWidget,
    );
    expect(
      find.byKey(Key('pending_request_card_${pendingAdvisor.uid}')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(Key('approve_request_${pendingAdvisor.uid}')),
    );
    await tester.tap(find.byKey(Key('approve_request_${pendingAdvisor.uid}')));
    await tester.pumpAndSettle();

    expect(
      repo.usersByUid[pendingAdvisor.uid]!.accountStatus,
      equals(AccountStatus.approved),
    );

    // Approved Staff Advisor can now log in
    await tester.tap(find.byKey(const Key('dashboard_sign_out_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'kavya@college.edu',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Advisor@123',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('dashboard_title_staff_advisor')),
      findsOneWidget,
    );
  });

  test('Unauthorized approval attempts are rejected by role permissions', () {
    const pendingStudent = UserProfile(
      uid: 'stu-p1',
      name: 'Pending Student',
      email: 'pstu@college.edu',
      role: UserRole.student,
      accountStatus: AccountStatus.pending,
      assignedStaffAdvisorUid: 'advisor-uid-42',
    );
    const otherAdvisor = UserProfile(
      uid: 'advisor-uid-99',
      name: 'Other Advisor',
      email: 'other@college.edu',
      role: UserRole.staffAdvisor,
      accountStatus: AccountStatus.approved,
    );
    const pendingAdvisor = UserProfile(
      uid: 'advisor-p1',
      name: 'Pending Advisor',
      email: 'padv@college.edu',
      role: UserRole.staffAdvisor,
      accountStatus: AccountStatus.pending,
    );

    // Administrator cannot approve Students or Staff Advisors
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: approvedAdmin,
        targetUser: pendingStudent,
      ),
      isNotNull,
    );
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: approvedAdmin,
        targetUser: pendingAdvisor,
      ),
      isNotNull,
    );
    // Unassigned Staff Advisor cannot approve another advisor's student
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: otherAdvisor,
        targetUser: pendingStudent,
      ),
      isNotNull,
    );
    // Self-approval blocked
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: pendingStudent.copyWith(accountStatus: AccountStatus.approved),
        targetUser: pendingStudent,
      ),
      isNotNull,
    );
    // Assigned Staff Advisor CAN approve Student
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: approvedAdvisor,
        targetUser: pendingStudent,
      ),
      isNull,
    );
    // Placement Coordinator CAN approve Staff Advisor
    expect(
      FirebaseAuthRepository.validateApprovalPermission(
        approver: placementCoordinator,
        targetUser: pendingAdvisor,
      ),
      isNull,
    );
  });

  testWidgets(
      'Placement Coordinator contains Robotics & AI and Administrator public registration stays disabled on mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = FakeAuthRepository();
    await tester.pumpWidget(buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('login_create_account_link')),
    );
    await tester.tap(find.byKey(const Key('login_create_account_link')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('role_card_administrator')),
    );
    await tester.tap(find.byKey(const Key('role_card_administrator')));
    await tester.pumpAndSettle();
    expect(
      find.text('Public Administrator Registration Disabled'),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(const Key('registration_change_role_button')),
    );
    await tester.tap(find.byKey(const Key('registration_change_role_button')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('role_card_placement_coordinator')),
    );
    await tester.tap(find.byKey(const Key('role_card_placement_coordinator')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('placement_department_dropdown')),
    );
    await tester.tap(find.byKey(const Key('placement_department_dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Robotics & Artificial Intelligence'), findsWidgets);
  });

  testWidgets('Route guard blocks unauthorized role dashboard access',
      (tester) async {
    final repo = FakeAuthRepository(
      initialUsers: const [
        UserProfile(
          uid: 'stu-99',
          name: 'Stu',
          email: 'stu@gmail.com',
          role: UserRole.student,
          accountStatus: AccountStatus.approved,
        ),
      ],
    );
    final controller = AuthController(repository: repo);
    await controller.signIn(
      email: 'stu@gmail.com',
      password: 'Pass@1234',
      rememberMe: false,
    );

    await tester.pumpWidget(
      IntelliCareerApp(authController: controller, useGoogleFonts: false),
    );
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed(AppRoutes.administratorDashboard);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('unauthorized_access_banner')), findsOneWidget);
  });
}
