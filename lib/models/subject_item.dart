/// Firestore `subjects` document surfaced in the Subject list.
class SubjectItem {
  final String id;
  final String name;
  final String course;
  final int semester;

  const SubjectItem({
    required this.id,
    required this.name,
    required this.course,
    required this.semester,
  });

  bool get isLocalFallback => id.startsWith('local_');

  /// Stable synthetic id when using offline/default subject names (no Firestore doc).
  static String localIdForName(String name) =>
      'local_${name.hashCode.abs()}';
}
