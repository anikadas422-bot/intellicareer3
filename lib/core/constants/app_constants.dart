/// Centralized constants for IntelliCareer authentication and academic fields.
class AppConstants {
  AppConstants._();

  static const String appName = 'IntelliCareer';
  static const String projectSubtitle =
      'An AI-Driven Placement and Career Guidance System';
  static const String logoAssetPath =
      'assets/branding/intellicareer_logo_mark.png';
  static const String fullLogoAssetPath =
      'assets/branding/intellicareer_logo_full.png';
  static const String phoneCountryCode = '+91';

  /// Override via `--dart-define=BACKEND_BASE_URL=https://...`
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// Exact six approved engineering departments.
  static const List<String> departments = [
    'Information Technology',
    'Computer Science',
    'Electrical and Electronics',
    'Electrical and Communication',
    'Mechanical',
    'Robotics & Artificial Intelligence',
  ];

  /// Four-year academic batch ranges; future batches are generated cleanly.
  static List<String> getBatchYearRanges({
    int startYear = 2022,
    int totalBatches = 7,
  }) {
    return List<String>.generate(totalBatches, (index) {
      final begin = startYear + index;
      final end = begin + 4;
      return '$begin–$end';
    });
  }

  static final List<String> defaultBatchYearRanges = getBatchYearRanges(
    startYear: 2022,
    totalBatches: 6,
  );

  /// Semester 1 to Semester 8.
  static const List<int> semesters = [1, 2, 3, 4, 5, 6, 7, 8];

  /// Standard class assignments for Staff Advisors.
  static const List<String> assignedClasses = [
    'IT - Semester 1',
    'IT - Semester 2',
    'IT - Semester 3',
    'IT - Semester 4',
    'IT - Semester 5',
    'IT - Semester 6',
    'IT - Semester 7',
    'IT - Semester 8',
    'CSE - Semester 1',
    'CSE - Semester 2',
    'CSE - Semester 3',
    'CSE - Semester 4',
    'CSE - Semester 5',
    'CSE - Semester 6',
    'CSE - Semester 7',
    'CSE - Semester 8',
    'EEE - Semester 1',
    'EEE - Semester 2',
    'EEE - Semester 3',
    'EEE - Semester 4',
    'EEE - Semester 5',
    'EEE - Semester 6',
    'EEE - Semester 7',
    'EEE - Semester 8',
    'ECE - Semester 1',
    'ECE - Semester 2',
    'ECE - Semester 3',
    'ECE - Semester 4',
    'ECE - Semester 5',
    'ECE - Semester 6',
    'ECE - Semester 7',
    'ECE - Semester 8',
    'MECH - Semester 1',
    'MECH - Semester 2',
    'MECH - Semester 3',
    'MECH - Semester 4',
    'MECH - Semester 5',
    'MECH - Semester 6',
    'MECH - Semester 7',
    'MECH - Semester 8',
    'RAI - Semester 1',
    'RAI - Semester 2',
    'RAI - Semester 3',
    'RAI - Semester 4',
    'RAI - Semester 5',
    'RAI - Semester 6',
    'RAI - Semester 7',
    'RAI - Semester 8',
  ];

  static const String usersCollection = 'users';
}
