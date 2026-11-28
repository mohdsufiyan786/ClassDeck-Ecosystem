import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

/// Extracts 11-char YouTube ID from full URLs or returns raw string
String extractYoutubeId(String input) {
  final clean = input.trim();
  if (clean.length == 11 && !clean.contains('/') && !clean.contains('?') && !clean.contains('&')) {
    return clean;
  }
  final regExp = RegExp(
    r'(?:https?:\/\/)?(?:www\.)?(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    caseSensitive: false,
  );
  final match = regExp.firstMatch(clean);
  return match?.group(1) ?? clean;
}

/// Maps profile / Firestore course strings onto [AppConstants.courses] for matching.
String normalizeCourseForELearning(String course) {
  final t = course.trim();
  if (t.isEmpty) return AppConstants.courses.first;
  if (AppConstants.courses.contains(t)) return t;
  final lower = t.toLowerCase();
  for (final c in AppConstants.courses) {
    if (c.toLowerCase() == lower) return c;
  }
  if (lower.contains('tech') ||
      lower.contains('btech') ||
      lower.contains('b.tech') ||
      lower.contains('cs') ||
      lower.contains('it')) {
    return 'B.Tech';
  }
  if (lower.contains('mca') || lower.contains('master')) {
    return 'MCA';
  }
  if (lower.contains('bca')) {
    return 'BCA';
  }
  return t;
}

/// Curated & Faculty YouTube lab: C++, DSA, Python, Web Dev, AI/ML, Maths.
class ELearningVideo {
  final String videoId;
  final String title;
  final String track; // cpp | dsa | py | web | aiml | maths
  final int minSemester;
  final int maxSemester;
  final String? creator;
  final String duration;
  final String level;
  final String? description;
  final Set<String> courses;
  final bool isFacultyUpload;

  const ELearningVideo({
    required this.videoId,
    required this.title,
    required this.track,
    this.minSemester = 1,
    this.maxSemester = 8,
    this.creator,
    this.duration = '1h 30m',
    this.level = 'Beginner',
    this.description,
    this.courses = const {},
    this.isFacultyUpload = false,
  });

  /// Factory constructor for videos created by Admin App or Faculty in Firestore
  factory ELearningVideo.fromFirestore(String docId, Map<String, dynamic> data) {
    final rawUrl = (data['url'] ?? data['videoId'] ?? data['youtubeUrl'] ?? docId).toString();
    final vid = extractYoutubeId(rawUrl);

    Set<String> coursesSet = {};
    if (data['courses'] is List) {
      coursesSet = (data['courses'] as List).map((e) => e.toString().trim()).toSet();
    } else if (data['course'] is String && (data['course'] as String).trim().isNotEmpty) {
      final c = (data['course'] as String).trim();
      if (c.toLowerCase() != 'all') {
        coursesSet = {c};
      }
    }

    final semRaw = data['semester'] ?? data['minSemester'];
    final sem = semRaw is num ? semRaw.toInt() : (int.tryParse('$semRaw') ?? 1);

    final maxSemRaw = data['maxSemester'] ?? data['semester'];
    final maxSem = maxSemRaw is num ? maxSemRaw.toInt() : (int.tryParse('$maxSemRaw') ?? 8);

    return ELearningVideo(
      videoId: vid,
      title: (data['title'] ?? 'Lecture Video').toString(),
      track: (data['track'] ?? data['category'] ?? 'all').toString().toLowerCase(),
      creator: (data['creator'] ?? data['facultyName'] ?? data['faculty'] ?? data['author'] ?? 'SDGI Faculty').toString(),
      duration: (data['duration'] ?? '45m').toString(),
      level: (data['level'] ?? 'All Levels').toString(),
      description: data['description']?.toString(),
      minSemester: sem.clamp(1, 8),
      maxSemester: maxSem.clamp(1, 8),
      courses: coursesSet,
      isFacultyUpload: true,
    );
  }

  /// YouTube thumbnail dynamically fetched from YouTube servers
  String get thumbnailUrl => 'https://img.youtube.com/vi/$videoId/mqdefault.jpg';
  String get highResThumbnailUrl => 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

  bool visibleFor({required String course, required int semester}) {
    final s = semester.clamp(1, 8);
    if (s < minSemester || s > maxSemester) return false;
    if (courses.isEmpty) return true;
    final c = normalizeCourseForELearning(course);
    return courses.contains(c);
  }
}

/// Real-time stream listening to Firestore collection `elearning_videos`
Stream<List<ELearningVideo>> watchFirestoreELearningVideos() {
  return FirebaseFirestore.instance
      .collection('elearning_videos')
      .snapshots()
      .map((snap) {
    final list = <ELearningVideo>[];
    for (final doc in snap.docs) {
      try {
        final data = doc.data();
        list.add(ELearningVideo.fromFirestore(doc.id, data));
      } catch (_) {}
    }
    return list;
  });
}

/// Playlists & lectures with real YouTube watch IDs
const List<ELearningVideo> kCuratedVideos = [
  ELearningVideo(
    videoId: 'oW2r0r_i5Ps',
    title: 'C++ — Basic program structure (Hindi)',
    track: 'cpp',
    creator: 'CodeWithHarry',
    duration: '2h 15m',
    level: 'Beginner',
    description: 'Learn C++ syntax, header files, namespaces, input/output with cin/cout, and fundamental data types.',
  ),
  ELearningVideo(
    videoId: '1yrh60og6qc',
    title: 'DSA with C++ — Course introduction',
    track: 'dsa',
    creator: 'Apna College',
    duration: '1h 32m',
    level: 'Beginner',
    description: 'Complete roadmap for Data Structures and Algorithms with C++ by Shraddha Khapra.',
  ),
  ELearningVideo(
    videoId: 'UrsmFxEIp5k',
    title: 'Python — complete course (Hindi)',
    track: 'py',
    creator: 'CodeWithHarry',
    duration: '12h 40m',
    level: 'All Levels',
    description: 'Comprehensive Python tutorial covering basics to advanced topics with hands-on practice projects.',
  ),
  ELearningVideo(
    videoId: 'RBSGKlAvoiM',
    title: 'Data structures — MIT-style intro (overview)',
    track: 'dsa',
    creator: 'MIT OCW',
    duration: '1h 10m',
    level: 'Beginner',
    description: 'Foundational introduction to data structures, algorithm complexity, Big O notation and arrays.',
  ),
  ELearningVideo(
    videoId: '8hly31xKli0',
    title: 'Algorithms — breadth-first intuition',
    track: 'dsa',
    creator: 'Apna College',
    duration: '48m',
    level: 'Beginner',
    description: 'Intuitive graph traversal algorithms: Breadth-First Search (BFS) and queue-based level order traversal.',
  ),
  ELearningVideo(
    videoId: 'l1EssrLCA7k',
    title: 'Web Dev — HTML & CSS Full Course',
    track: 'web',
    creator: 'SuperSimpleDev',
    duration: '6h 30m',
    level: 'Beginner',
    description: 'Master HTML5 and modern CSS flexbox/grid layout systems by building real-world web projects.',
  ),
  ELearningVideo(
    videoId: 'ER9SspLe4Hg',
    title: 'JavaScript Masterclass — From Zero (Hindi)',
    track: 'web',
    creator: 'Chai aur Code',
    duration: '5h 15m',
    level: 'All Levels',
    description: 'In-depth JavaScript fundamentals: closures, promises, async/await, prototype chain and DOM manipulation.',
  ),
  ELearningVideo(
    videoId: 'i_LwzRVP7bg',
    title: 'Machine Learning for Beginners Full Course',
    track: 'aiml',
    creator: 'FreeCodeCamp',
    duration: '9h 50m',
    level: 'Beginner',
    description: 'Introduction to supervised and unsupervised learning, regression, classification, Scikit-learn and Pandas.',
  ),
  ELearningVideo(
    videoId: 'aircAruvnKk',
    title: 'Neural Networks & Deep Learning Intuition',
    track: 'aiml',
    creator: '3Blue1Brown',
    duration: '19m',
    level: 'All Levels',
    description: 'Visual essence of neural networks, activations, gradient descent and backpropagation.',
  ),
  ELearningVideo(
    videoId: 'y2RKv7c2Dw8',
    title: 'Linear algebra — visual essence (3Blue1Brown)',
    track: 'maths',
    creator: '3Blue1Brown',
    duration: '15m',
    level: 'All Levels',
    description: 'Geometric interpretation of vectors, matrices, linear transformations, determinants and dot products.',
  ),
  ELearningVideo(
    videoId: 'WUvTyaaNkzM',
    title: 'Calculus — limits (visual intro)',
    track: 'maths',
    creator: '3Blue1Brown',
    duration: '18m',
    level: 'All Levels',
    description: 'The essence of calculus: understanding derivatives, integrals, and limits through visual geometry.',
  ),
  ELearningVideo(
    videoId: 'oBt53YbR9Kk',
    title: 'Dynamic programming — patterns & memoization',
    track: 'dsa',
    creator: 'Striver',
    duration: '1h 05m',
    level: 'Intermediate',
    description: 'Master dynamic programming patterns: 1D DP, 2D grid DP, subset sum, and space optimization techniques.',
  ),
  ELearningVideo(
    videoId: 'wLYcd9aEzr8',
    title: 'C++ full course — basics to OOP (English)',
    track: 'cpp',
    creator: 'FreeCodeCamp',
    duration: '4h 00m',
    level: 'Beginner',
    description: 'Full course covering C++ fundamentals, pointers, memory management, classes, inheritance, and polymorphism.',
  ),
];
