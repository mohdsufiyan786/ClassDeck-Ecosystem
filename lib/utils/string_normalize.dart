/// Stable comparison for Firestore subject / unit fields.
String normalizeSubjectKey(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

String normalizeUnitKey(String s) => s.trim();
