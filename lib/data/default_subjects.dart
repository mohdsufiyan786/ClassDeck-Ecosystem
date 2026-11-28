import '../core/constants/app_constants.dart';

/// SDGI Global University — BCA (Hons.) Data Science (college date sheet).
const Map<int, List<String>> bcaSemesterSubjects = {
  1: [
    'Advanced Excel',
    'Web designing Using DHTML (Minor)',
    'Professional Communication',
    'Foundation of Mathematics',
    'Principles and Practices of Management',
    'Environmental Education',
    'Computer Concepts and Programming in C',
  ],
  2: [
    'Digital Marketing',
    'Indian knowledge Systems',
    'Object-Oriented Programming Using Python',
    'Team Building and Leadership',
    'Data Structures Using C',
    'Introduction to Data Science',
  ],
  3: [
    'Operating System',
    'Artificial Intelligence',
    'Discrete Mathematics',
    'English Language Proficiency',
    'Soft Skills',
    'Statistical Method',
    'Data Analytics with Python',
  ],
  4: [
    'Research Writing Skill',
    'Introduction to Computer Networks',
    'Introduction to Java Programming',
    'Database Management System',
    'Data Visualization using Tableau',
  ],
  5: [
    'Design & Analysis of Algorithm',
    'Natural Language Processing',
    'E-Commerce',
    'Software Engineering',
    'Data Analysis using R',
    'Cloud Architecture',
  ],
  6: [
    'Data Mining & Data Warehousing',
    'Software Project Management',
    'Computer Graphics and Multimedia',
    'Big Data Analytics',
  ],
};

/// Fallback when Firestore has no `subjects` rows for this course/semester.
List<String> defaultSubjectsFor(String course, int semester) {
  final sem = semester.clamp(1, 8);
  switch (course) {
    case 'B.Tech':
      return const [
        'Mathematics',
        'Physics',
        'C Programming',
        'Data Structures',
        'Database Systems',
        'Computer Networks',
        'Operating Systems',
        'Software Engineering',
      ];
    case 'BCA':
      return List.unmodifiable(
        bcaSemesterSubjects[sem] ?? bcaSemesterSubjects[1]!,
      );
    case 'MCA':
      return const [
        'Discrete Mathematics',
        'Data Structures',
        'Design & Analysis of Algorithms',
        'Operating Systems',
        'Database Systems',
        'Computer Networks',
        'Software Engineering',
        'Cloud Computing',
      ];
    default:
      return List.generate(8, (i) => 'Subject ${i + 1}');
  }
}

bool isSupportedCourse(String course) =>
    AppConstants.courses.contains(course);
