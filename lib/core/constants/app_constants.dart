/// Shared copy and catalog values for NoteVerse.
class AppConstants {
  AppConstants._();

  static const String collegeName = 'SDGI Global University';

  /// Web OAuth client ID from Firebase (google-services.json, client_type 3).
  /// Required for Google Sign-In + Firebase Auth on Android.
  static const String googleWebClientId =
      '125176991791-34f5h35ceq0pheh80b1l511j29k2a6c1.apps.googleusercontent.com';

  /// Debug keystore SHA-1 on this machine — add this in Firebase Console → Project settings
  /// → Your apps → Android → Add fingerprint, then re-download google-services.json.
  static const String androidDebugSha1 =
      '62:C2:5C:21:11:6A:F6:C7:4A:69:0A:46:9E:B5:06:63:FC:A8:89:97';

  /// Courses shown in onboarding and upload/edit flows.
  static const List<String> courses = ['BCA', 'B.Tech', 'MCA'];

  static int semesterClamp(dynamic value) {
    if (value is int) return value.clamp(0, 8);
    if (value is num) return value.toInt().clamp(0, 8);
    return 0;
  }
}
