import 'package:flutter/material.dart';
import '../models/cognexa_diagnostic_models.dart';

class CognexaDiagnosticData {
  static final List<CognexaTrack> tracks = [
    // 1. Python Fundamentals
    const CognexaTrack(
      id: 'python',
      name: 'Python Fundamentals',
      subtitle: 'Core Syntax, Loop Termination & Functions',
      description:
          'Pinpoint exact conceptual blockers in loops, range bounds, variable mutation, and function scopes.',
      icon: Icons.code_rounded,
      accentColor: Color(0xFF38BDF8), // Sky cyan
      skills: [
        CognexaSkill(
          id: 'py-variables',
          trackId: 'python',
          name: 'Variables & Types',
          description: 'Type conversion, dynamic typing, and reassignment rules.',
          examMarksRisk: 6,
          examQuestionPattern: 'Unit 1 • Short Questions (2-3 Marks each)',
        ),
        CognexaSkill(
          id: 'py-conditions',
          trackId: 'python',
          name: 'Conditions & Logic',
          description: 'Short-circuit evaluation, compound boolean conditions (and/or/not).',
          examMarksRisk: 8,
          examQuestionPattern: 'Unit 1 • If-Else Control Flow (4 Marks)',
        ),
        CognexaSkill(
          id: 'py-loop-bounds',
          trackId: 'python',
          name: 'Loop Bounds & Range',
          description: 'Exclusive upper-bound stop in range(start, stop, step).',
          examMarksRisk: 14,
          examQuestionPattern: 'Unit 2 • Iteration Output & Tracing (7 Marks)',
        ),
        CognexaSkill(
          id: 'py-loop-logic',
          trackId: 'python',
          name: 'Basic Loop Logic',
          description: 'Accumulator patterns, while termination, and off-by-one errors.',
          examMarksRisk: 16,
          examQuestionPattern: 'Unit 2 • While vs For Exam Problem (8 Marks)',
        ),
        CognexaSkill(
          id: 'py-nested-loops',
          trackId: 'python',
          name: 'Nested Loops',
          description: 'Matrix traversal, outer vs inner loop execution order.',
          examMarksRisk: 12,
          examQuestionPattern: 'Unit 2 • Pattern Generation Question (6 Marks)',
        ),
        CognexaSkill(
          id: 'py-functions',
          trackId: 'python',
          name: 'Functions & Return',
          description: 'Return vs print, NoneType defaults, and scope isolation.',
          examMarksRisk: 15,
          examQuestionPattern: 'Unit 3 • Modular Programming Question (8 Marks)',
        ),
      ],
    ),

    // 2. C Programming & DSA
    const CognexaTrack(
      id: 'c-dsa',
      name: 'C Programming & DSA',
      subtitle: 'Pointers, Memory, Arrays & Complexity',
      description:
          'Diagnose whether memory allocation, pointer dereferencing, or data structure mechanics are blocking your exam score.',
      icon: Icons.developer_board_rounded,
      accentColor: Color(0xFF818CF8), // Indigo
      skills: [
        CognexaSkill(
          id: 'c-pointers',
          trackId: 'c-dsa',
          name: 'Pointer Mechanics',
          description: 'Address-of operator (&) vs dereference operator (*).',
          examMarksRisk: 18,
          examQuestionPattern: 'Unit 3 • Pointer Arithmetic & Parameter Passing (10 Marks)',
        ),
        CognexaSkill(
          id: 'c-arrays',
          trackId: 'c-dsa',
          name: 'Array Indexing & Bounds',
          description: 'Zero-based indexing, contiguous memory, and buffer boundaries.',
          examMarksRisk: 12,
          examQuestionPattern: 'Unit 2 • 1D/2D Array Matrix Operations (7 Marks)',
        ),
        CognexaSkill(
          id: 'c-stacks',
          trackId: 'c-dsa',
          name: 'Stacks & LIFO Order',
          description: 'Push, pop, and stack top pointer behavior.',
          examMarksRisk: 15,
          examQuestionPattern: 'Unit 4 • Stack Infix-to-Postfix Conversion (8 Marks)',
        ),
        CognexaSkill(
          id: 'c-queues',
          trackId: 'c-dsa',
          name: 'Queues & FIFO Order',
          description: 'Enqueue at rear, dequeue at front, circular queue logic.',
          examMarksRisk: 14,
          examQuestionPattern: 'Unit 4 • Circular Queue Implementation (7 Marks)',
        ),
        CognexaSkill(
          id: 'c-complexity',
          trackId: 'c-dsa',
          name: 'Time Complexity (Big-O)',
          description: 'Nested loop asymptotic growth: O(1), O(n), O(n²), O(log n).',
          examMarksRisk: 10,
          examQuestionPattern: 'Unit 1 • Algorithm Efficiency Question (5 Marks)',
        ),
      ],
    ),

    // 3. Web Foundations (HTML & CSS)
    const CognexaTrack(
      id: 'web',
      name: 'Web Foundations',
      subtitle: 'Semantics, Box Model & Responsive Flexbox',
      description:
          'Identify UI blockers: why layouts break, CSS specificity conflicts, and responsive media rules.',
      icon: Icons.web_rounded,
      accentColor: Color(0xFF34D399), // Emerald
      skills: [
        CognexaSkill(
          id: 'web-semantics',
          trackId: 'web',
          name: 'HTML Semantics',
          description: 'Accessible semantic tags (<main>, <article>, <nav>) vs generic <div>.',
          examMarksRisk: 10,
          examQuestionPattern: 'Unit 1 • Web Standards & Semantic Tags (5 Marks)',
        ),
        CognexaSkill(
          id: 'web-selectors',
          trackId: 'web',
          name: 'CSS Selectors & Specificity',
          description: 'Class (.) vs ID (#) hierarchy and pseudo-classes.',
          examMarksRisk: 12,
          examQuestionPattern: 'Unit 2 • CSS Cascade & Specificity Calculation (6 Marks)',
        ),
        CognexaSkill(
          id: 'web-box-model',
          trackId: 'web',
          name: 'CSS Box Model',
          description: 'Content, padding, border, margin and box-sizing calculation.',
          examMarksRisk: 14,
          examQuestionPattern: 'Unit 2 • Dimension Calculation & Box-Sizing (7 Marks)',
        ),
        CognexaSkill(
          id: 'web-flexbox',
          trackId: 'web',
          name: 'Flexbox Layouts',
          description: 'justify-content (main axis) vs align-items (cross axis).',
          examMarksRisk: 16,
          examQuestionPattern: 'Unit 3 • Modern Responsive Layout Design (8 Marks)',
        ),
      ],
    ),

    // 4. Database & SQL
    const CognexaTrack(
      id: 'sql',
      name: 'Database & SQL',
      subtitle: 'Queries, JOINs, Aggregates & GROUP BY',
      description:
          'Detect whether SQL syntax or relational set thinking is tripping up your database exam results.',
      icon: Icons.storage_rounded,
      accentColor: Color(0xFFFBBF24), // Amber
      skills: [
        CognexaSkill(
          id: 'sql-select-where',
          trackId: 'sql',
          name: 'SELECT & WHERE Filters',
          description: 'Record filtering, pattern matching with LIKE, and NULL handling.',
          examMarksRisk: 10,
          examQuestionPattern: 'Unit 3 • Basic DML Queries (5 Marks)',
        ),
        CognexaSkill(
          id: 'sql-joins',
          trackId: 'sql',
          name: 'JOIN Mechanics',
          description: 'INNER JOIN vs LEFT JOIN behavior with mismatched keys.',
          examMarksRisk: 18,
          examQuestionPattern: 'Unit 4 • Multi-table Relational Query (10 Marks)',
        ),
        CognexaSkill(
          id: 'sql-aggregates',
          trackId: 'sql',
          name: 'Aggregate Functions',
          description: 'COUNT(*), COUNT(col), SUM, AVG, and NULL exclusion rules.',
          examMarksRisk: 12,
          examQuestionPattern: 'Unit 3 • Summary Reporting & Math Queries (6 Marks)',
        ),
        CognexaSkill(
          id: 'sql-group-by',
          trackId: 'sql',
          name: 'GROUP BY & HAVING',
          description: 'Row filtering (WHERE) vs aggregated group filtering (HAVING).',
          examMarksRisk: 16,
          examQuestionPattern: 'Unit 4 • Grouping & Filter Order of Execution (8 Marks)',
        ),
      ],
    ),
  ];

  // Map of questions: Map<skillId, List<CognexaQuestion>>
  // index 0: Primary Question
  // index 1: Adaptive Probe Question (triggered if Primary is missed)
  static final Map<String, List<CognexaQuestion>> skillQuestions = {
    // === PYTHON TRACK ===
    'py-variables': [
      // Primary
      const CognexaQuestion(
        id: 'py-var-1',
        skillId: 'py-variables',
        trackId: 'python',
        prompt: 'What is the output of the following Python snippet?',
        codeSnippet: 'x = "5"\ny = 2\nprint(x * y)',
        options: ['10', '"55"', 'TypeError', '52'],
        correctIndex: 1,
        explanation: 'In Python, multiplying a string by an integer repeats the string. "5" * 2 produces "55", not mathematical multiplication.',
        misconception: 'Treated string "5" as numeric 5, missing dynamic type coercion behavior in string repetition.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-var-probe',
        skillId: 'py-variables',
        trackId: 'python',
        prompt: 'Adaptive Probe: What does this line evaluate to?',
        codeSnippet: 'val = "3" + "4"\nprint(type(val), val)',
        options: [
          '<class \'int\'> 7',
          '<class \'str\'> 34',
          '<class \'str\'> 7',
          'TypeError: cannot add strings'
        ],
        correctIndex: 1,
        explanation: 'Concatenating two strings results in another string "34". Types do not auto-convert to numbers unless int() is explicitly called.',
        misconception: 'Assumed automatic numeric parsing of string literals.',
        isProbe: true,
      ),
    ],

    'py-conditions': [
      // Primary
      const CognexaQuestion(
        id: 'py-cond-1',
        skillId: 'py-conditions',
        trackId: 'python',
        prompt: 'What prints when this code runs?',
        codeSnippet: 'a = True\nb = False\nif not a or not b:\n    print("Condition met")\nelse:\n    print("Fallback")',
        options: ['Condition met', 'Fallback', 'SyntaxError', 'None'],
        correctIndex: 0,
        explanation: 'not a evaluates to False. not b evaluates to True. Since False or True is True, the if-branch executes.',
        misconception: 'Misjudged logical OR precedence with inverted NOT flags.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-cond-probe',
        skillId: 'py-conditions',
        trackId: 'python',
        prompt: 'Adaptive Probe: What is the truth value of the following expression?',
        codeSnippet: 'result = (10 > 5) and (not (3 == 3))\nprint(result)',
        options: ['True', 'False', 'None', 'Error'],
        correctIndex: 1,
        explanation: '10 > 5 is True. 3 == 3 is True, so not True is False. True and False evaluates to False.',
        misconception: 'Overlooked the negation operator invert on an inner equality check.',
        isProbe: true,
      ),
    ],

    'py-loop-bounds': [
      // Primary
      const CognexaQuestion(
        id: 'py-bounds-1',
        skillId: 'py-loop-bounds',
        trackId: 'python',
        prompt: 'How many times does this loop iterate?',
        codeSnippet: 'total = 0\nfor i in range(1, 6):\n    total += i\nprint(total)',
        options: ['6 times (total: 21)', '5 times (total: 15)', '4 times (total: 10)', 'Infinite loop'],
        correctIndex: 1,
        explanation: 'range(1, 6) starts at 1 and stops before 6 (values: 1, 2, 3, 4, 5). The upper bound is strictly exclusive.',
        misconception: 'Assumed range stop argument is inclusive, resulting in an off-by-one error.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-bounds-probe',
        skillId: 'py-loop-bounds',
        trackId: 'python',
        prompt: 'Adaptive Probe: What are the exact values assigned to "x"?',
        codeSnippet: 'for x in range(3, 7, 2):\n    print(x, end=" ")',
        options: ['3 5', '3 5 7', '3 4 5 6', '3 7'],
        correctIndex: 0,
        explanation: 'range(3, 7, 2) starts at 3, steps by 2 (next is 5). The next value 7 equals the upper bound, which is excluded. Output: 3 5.',
        misconception: 'Included stop bound 7 in step calculation.',
        isProbe: true,
      ),
    ],

    'py-loop-logic': [
      // Primary
      const CognexaQuestion(
        id: 'py-logic-1',
        skillId: 'py-loop-logic',
        trackId: 'python',
        prompt: 'What is the final value of "n" printed?',
        codeSnippet: 'n = 1\nwhile n < 10:\n    n *= 2\nprint(n)',
        options: ['8', '10', '16', '32'],
        correctIndex: 2,
        explanation: 'When n is 8, the condition 8 < 10 is True, so the loop doubles n to 16. Then 16 < 10 is False and loop exits. Printed value: 16.',
        misconception: 'Assumed the loop halts the moment n reaches or exceeds 8 inside the block without completing the final multiplication.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-logic-probe',
        skillId: 'py-loop-logic',
        trackId: 'python',
        prompt: 'Adaptive Probe: What does this accumulator print?',
        codeSnippet: 'count = 0\nnum = 5\nwhile num > 0:\n    count += 1\n    num -= 2\nprint(count)',
        options: ['2', '3', '5', '4'],
        correctIndex: 1,
        explanation: 'Iteration 1: num=3, count=1. Iteration 2: num=1, count=2. Iteration 3: num=-1, count=3. num > 0 is now False. count is 3.',
        misconception: 'Early exit miscalculation before the final condition check.',
        isProbe: true,
      ),
    ],

    'py-nested-loops': [
      // Primary
      const CognexaQuestion(
        id: 'py-nested-1',
        skillId: 'py-nested-loops',
        trackId: 'python',
        prompt: 'How many total "⭐" symbols are printed?',
        codeSnippet: 'for i in range(2):\n    for j in range(3):\n        print("⭐", end="")',
        options: ['5', '6', '9', '4'],
        correctIndex: 1,
        explanation: 'Outer loop runs 2 times. For every outer iteration, the inner loop runs 3 times. Total executions = 2 × 3 = 6.',
        misconception: 'Added iteration counts (2 + 3 = 5) instead of multiplying Cartesian iterations.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-nested-probe',
        skillId: 'py-nested-loops',
        trackId: 'python',
        prompt: 'Adaptive Probe: What is the final value of "s"?',
        codeSnippet: 's = 0\nfor i in range(1, 3):\n    for j in range(1, 3):\n        s += i\nprint(s)',
        options: ['4', '6', '8', '2'],
        correctIndex: 1,
        explanation: 'When i=1: inner runs j=1,2 adding 1+1=2. When i=2: inner runs j=1,2 adding 2+2=4. Total s = 2 + 4 = 6.',
        misconception: 'Confused the variable being accumulated (i vs j) inside the inner loop.',
        isProbe: true,
      ),
    ],

    'py-functions': [
      // Primary
      const CognexaQuestion(
        id: 'py-func-1',
        skillId: 'py-functions',
        trackId: 'python',
        prompt: 'What is printed by calling print(calc(4))?',
        codeSnippet: 'def calc(x):\n    res = x * 2\n    # No return statement\n\nprint(calc(4))',
        options: ['8', 'res', 'None', 'Error: Missing return'],
        correctIndex: 2,
        explanation: 'In Python, a function without an explicit return statement automatically returns None by default.',
        misconception: 'Assumed last computed variable is implicitly returned (like in Ruby/Rust).',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'py-func-probe',
        skillId: 'py-functions',
        trackId: 'python',
        prompt: 'Adaptive Probe: What is printed?',
        codeSnippet: 'def show(val):\n    print(val + 1)\n\nans = show(10)\nprint(ans)',
        options: ['11 then None', '11 then 11', 'None only', 'Error'],
        correctIndex: 0,
        explanation: 'show(10) prints 11 inside its body. Since show does not return anything, ans receives None. The second print prints None.',
        misconception: 'Confused console output (stdout) with function return value.',
        isProbe: true,
      ),
    ],

    // === C & DSA TRACK ===
    'c-pointers': [
      // Primary
      const CognexaQuestion(
        id: 'c-ptr-1',
        skillId: 'c-pointers',
        trackId: 'c-dsa',
        prompt: 'What does *ptr print in this C program?',
        codeSnippet: 'int a = 10;\nint *ptr = &a;\n*ptr = 25;\nprintf("%d", a);',
        options: ['10', '25', 'Address of a', '0'],
        correctIndex: 1,
        explanation: '*ptr dereferences the pointer. Assigning *ptr = 25 directly overwrites the value stored in memory variable "a".',
        misconception: 'Thought modifying *ptr creates a separate shadow copy without altering original variable "a".',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'c-ptr-probe',
        skillId: 'c-pointers',
        trackId: 'c-dsa',
        prompt: 'Adaptive Probe: What is the output?',
        codeSnippet: 'int x = 5;\nint *p = &x;\nprintf("%d", *p + 2);',
        options: ['5', '7', 'Address + 2', 'Segmentation fault'],
        correctIndex: 1,
        explanation: '*p fetches the integer value 5 from x. 5 + 2 evaluates to 7.',
        misconception: 'Confused pointer arithmetic (p + 2) with value arithmetic (*p + 2).',
        isProbe: true,
      ),
    ],

    'c-arrays': [
      // Primary
      const CognexaQuestion(
        id: 'c-arr-1',
        skillId: 'c-arrays',
        trackId: 'c-dsa',
        prompt: 'For int arr[5] = {10, 20, 30, 40, 50}, what is arr[4]?',
        codeSnippet: 'int arr[5] = {10, 20, 30, 40, 50};\nprintf("%d", arr[4]);',
        options: ['40', '50', 'Undefined', 'Segmentation fault'],
        correctIndex: 1,
        explanation: 'C arrays use 0-based indexing. Indices are 0, 1, 2, 3, 4. arr[4] is the 5th element: 50.',
        misconception: '1-based indexing confusion: thought arr[4] is the 4th element (40).',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'c-arr-probe',
        skillId: 'c-arrays',
        trackId: 'c-dsa',
        prompt: 'Adaptive Probe: What is stored at *(arr + 1)?',
        codeSnippet: 'int arr[] = {100, 200, 300};\nprintf("%d", *(arr + 1));',
        options: ['100', '200', '101', '300'],
        correctIndex: 1,
        explanation: 'arr decays to a pointer to the first element (&arr[0]). arr + 1 points to arr[1]. Dereferencing gives 200.',
        misconception: 'Thought *(arr + 1) adds 1 to the first number (100 + 1 = 101).',
        isProbe: true,
      ),
    ],

    'c-stacks': [
      // Primary
      const CognexaQuestion(
        id: 'c-stk-1',
        skillId: 'c-stacks',
        trackId: 'c-dsa',
        prompt: 'After push(A), push(B), pop(), push(C), what is at the top of the stack?',
        codeSnippet: 'Stack s;\npush(s, "A");\npush(s, "B");\npop(s);\npush(s, "C");',
        options: ['A', 'B', 'C', 'Empty'],
        correctIndex: 2,
        explanation: 'push(A) -> [A]. push(B) -> [A, B]. pop() removes B -> [A]. push(C) adds C -> [A, C]. Top is C.',
        misconception: 'FIFO order confusion: popped the first item (A) instead of the latest (B).',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'c-stk-probe',
        skillId: 'c-stacks',
        trackId: 'c-dsa',
        prompt: 'Adaptive Probe: Which element is removed first when pop() is called?',
        codeSnippet: 'Elements inserted in order: 10, 20, 30 into a standard stack.',
        options: ['10 (First inserted)', '30 (Last inserted)', '20 (Middle)', 'Random'],
        correctIndex: 1,
        explanation: 'A stack is Last-In, First-Out (LIFO). The last element inserted (30) is the first to be popped.',
        misconception: 'Queue vs Stack ordering confusion.',
        isProbe: true,
      ),
    ],

    'c-queues': [
      // Primary
      const CognexaQuestion(
        id: 'c-que-1',
        skillId: 'c-queues',
        trackId: 'c-dsa',
        prompt: 'Three jobs X, Y, Z enter a queue in that order. What is the order of departure?',
        codeSnippet: 'enqueue(X);\nenqueue(Y);\nenqueue(Z);\ndequeue(); dequeue(); dequeue();',
        options: ['Z, Y, X', 'X, Y, Z', 'Y, X, Z', 'X, Z, Y'],
        correctIndex: 1,
        explanation: 'A queue operates on First-In, First-Out (FIFO). The first entered (X) leaves first, followed by Y, then Z.',
        misconception: 'Reversed order into LIFO (Stack behavior).',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'c-que-probe',
        skillId: 'c-queues',
        trackId: 'c-dsa',
        prompt: 'Adaptive Probe: At which end does deletion (dequeue) take place in a standard queue?',
        options: ['Front end', 'Rear end', 'Top end', 'Middle'],
        correctIndex: 0,
        explanation: 'In a queue, items are inserted at the REAR and removed from the FRONT.',
        misconception: 'Confused insertion end (rear) with deletion end (front).',
        isProbe: true,
      ),
    ],

    'c-complexity': [
      // Primary
      const CognexaQuestion(
        id: 'c-comp-1',
        skillId: 'c-complexity',
        trackId: 'c-dsa',
        prompt: 'What is the time complexity of this code block?',
        codeSnippet: 'for (int i = 0; i < n; i++) {\n    for (int j = 0; j < n; j++) {\n        sum += 1;\n    }\n}',
        options: ['O(n)', 'O(n²)', 'O(2n)', 'O(log n)'],
        correctIndex: 1,
        explanation: 'The outer loop runs n times. For each iteration, the inner loop runs n times. Total steps = n × n = n², so O(n²).',
        misconception: 'Added loop bounds (n + n = 2n = O(n)) instead of multiplying nested loops.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'c-comp-probe',
        skillId: 'c-complexity',
        trackId: 'c-dsa',
        prompt: 'Adaptive Probe: If loop step is i *= 2, what is the complexity?',
        codeSnippet: 'for (int i = 1; i < n; i *= 2) {\n    printf("%d", i);\n}',
        options: ['O(n)', 'O(log n)', 'O(n²)', 'O(1)'],
        correctIndex: 1,
        explanation: 'When the loop variable doubles on every iteration, the number of iterations required to reach n is log₂(n), hence O(log n).',
        misconception: 'Linear growth assumption despite geometric multiplication.',
        isProbe: true,
      ),
    ],

    // === WEB TRACK ===
    'web-semantics': [
      // Primary
      const CognexaQuestion(
        id: 'web-sem-1',
        skillId: 'web-semantics',
        trackId: 'web',
        prompt: 'Which HTML element should wrap primary page navigation links?',
        options: ['<div class="nav">', '<nav>', '<header>', '<menu>'],
        correctIndex: 1,
        explanation: '<nav> is the official HTML5 semantic element meant for major navigation blocks, enabling accessibility & SEO.',
        misconception: 'Reliance on presentational <div> styling over structural semantic elements.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'web-sem-probe',
        skillId: 'web-semantics',
        trackId: 'web',
        prompt: 'Adaptive Probe: Which tag represents independent, self-contained syndicatable content (e.g. blog post)?',
        options: ['<section>', '<article>', '<aside>', '<main>'],
        correctIndex: 1,
        explanation: '<article> is intended for self-contained items like blog posts or news stories. <section> is for thematic groupings.',
        misconception: 'Confused generic <section> with standalone <article>.',
        isProbe: true,
      ),
    ],

    'web-selectors': [
      // Primary
      const CognexaQuestion(
        id: 'web-sel-1',
        skillId: 'web-selectors',
        trackId: 'web',
        prompt: 'Which selector has the HIGHEST CSS specificity score?',
        options: ['#header', '.nav-item.active', 'header nav a', '*'],
        correctIndex: 0,
        explanation: 'ID selectors (#header) carry specificity (0,1,0,0) which overrides any combination of classes (0,0,x,0) and element tags.',
        misconception: 'Believed compound class selectors (.nav-item.active) outweigh an ID selector.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'web-sel-probe',
        skillId: 'web-selectors',
        trackId: 'web',
        prompt: 'Adaptive Probe: What prefix denotes a class selector in CSS?',
        options: ['# (hash)', '. (dot)', '@ (at)', ': (colon)'],
        correctIndex: 1,
        explanation: 'A period/dot (.) represents a class selector. A hash (#) represents an ID selector.',
        misconception: 'Dot vs Hash selector confusion.',
        isProbe: true,
      ),
    ],

    'web-box-model': [
      // Primary
      const CognexaQuestion(
        id: 'web-box-1',
        skillId: 'web-box-model',
        trackId: 'web',
        prompt: 'Under box-sizing: content-box, what is the total rendered width?',
        codeSnippet: 'width: 200px;\npadding: 20px;\nborder: 5px solid black;\nmargin: 10px;',
        options: ['200px', '250px', '270px', '240px'],
        correctIndex: 1,
        explanation: 'Total width = width (200) + left/right padding (20+20) + left/right border (5+5) = 250px. Margin is outer space.',
        misconception: 'Added external margin (10+10) to element width calculation.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'web-box-probe',
        skillId: 'web-box-model',
        trackId: 'web',
        prompt: 'Adaptive Probe: Under "box-sizing: border-box", if width is 200px and padding is 20px, what is the total element box width?',
        options: ['200px', '240px', '160px', '220px'],
        correctIndex: 0,
        explanation: 'border-box includes padding and border INSIDE the specified 200px width. Total width remains 200px.',
        misconception: 'Applied content-box expansion rules to border-box.',
        isProbe: true,
      ),
    ],

    'web-flexbox': [
      // Primary
      const CognexaQuestion(
        id: 'web-flex-1',
        skillId: 'web-flexbox',
        trackId: 'web',
        prompt: 'In a row flex container, which property centers items horizontally along the main axis?',
        options: ['align-items: center', 'justify-content: center', 'align-content: center', 'text-align: center'],
        correctIndex: 1,
        explanation: 'justify-content controls alignment along the main axis (horizontal in flex-direction: row). align-items controls cross axis.',
        misconception: 'Swapped main axis (justify-content) with cross axis (align-items).',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'web-flex-probe',
        skillId: 'web-flexbox',
        trackId: 'web',
        prompt: 'Adaptive Probe: If flex-direction is changed to "column", which axis becomes the main axis?',
        options: ['Vertical (Y-axis)', 'Horizontal (X-axis)', 'Z-axis', 'Diagonal'],
        correctIndex: 0,
        explanation: 'flex-direction: column rotates the main axis to the vertical Y-axis. Now justify-content aligns vertically.',
        misconception: 'Assumed justify-content always aligns horizontally regardless of flex-direction.',
        isProbe: true,
      ),
    ],

    // === SQL TRACK ===
    'sql-select-where': [
      // Primary
      const CognexaQuestion(
        id: 'sql-where-1',
        skillId: 'sql-select-where',
        trackId: 'sql',
        prompt: 'Which query finds all students with marks between 80 and 90 (inclusive)?',
        options: [
          'SELECT * FROM students WHERE marks BETWEEN 80 AND 90;',
          'SELECT * FROM students WHERE marks IN (80, 90);',
          'SELECT * FROM students WHERE marks > 80 AND < 90;',
          'SELECT * FROM students WHERE marks = 80 OR 90;'
        ],
        correctIndex: 0,
        explanation: 'BETWEEN x AND y checks for an inclusive numerical range. IN (80, 90) checks only the exact numbers 80 and 90.',
        misconception: 'Confused discrete list membership IN with continuous range BETWEEN.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'sql-where-probe',
        skillId: 'sql-select-where',
        trackId: 'sql',
        prompt: 'Adaptive Probe: How do you search for names starting with "A" in SQL?',
        options: [
          'WHERE name LIKE \'A%\'',
          'WHERE name = \'A*\'',
          'WHERE name LIKE \'%A\'',
          'WHERE name CONTAINS \'A\''
        ],
        correctIndex: 0,
        explanation: 'LIKE \'A%\' matches strings starting with A followed by zero or more characters. % at the start would check ending.',
        misconception: 'Wildcard placement error (suffix vs prefix).',
        isProbe: true,
      ),
    ],

    'sql-joins': [
      // Primary
      const CognexaQuestion(
        id: 'sql-join-1',
        skillId: 'sql-joins',
        trackId: 'sql',
        prompt: 'An INNER JOIN between Table A (10 rows) and Table B (5 rows) returns only rows where the join keys match. What happens to unmatched rows?',
        options: [
          'Unmatched rows appear with NULL values',
          'Unmatched rows are completely excluded from the result',
          'An error is thrown',
          'All rows from Table A appear regardless'
        ],
        correctIndex: 1,
        explanation: 'INNER JOIN returns only matching rows from both tables. Unmatched rows are excluded. (LEFT JOIN retains unmatched left rows).',
        misconception: 'Attributed LEFT OUTER JOIN behavior to INNER JOIN.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'sql-join-probe',
        skillId: 'sql-joins',
        trackId: 'sql',
        prompt: 'Adaptive Probe: Which JOIN ensures ALL records from the left table are returned even if there is no match in the right table?',
        options: ['INNER JOIN', 'LEFT JOIN', 'CROSS JOIN', 'RIGHT JOIN'],
        correctIndex: 1,
        explanation: 'LEFT JOIN (or LEFT OUTER JOIN) guarantees all rows from the left table appear in the output, filling missing right columns with NULL.',
        misconception: 'Confused INNER with OUTER JOIN rules.',
        isProbe: true,
      ),
    ],

    'sql-aggregates': [
      // Primary
      const CognexaQuestion(
        id: 'sql-agg-1',
        skillId: 'sql-aggregates',
        trackId: 'sql',
        prompt: 'What is the key difference between COUNT(*) and COUNT(col_name)?',
        options: [
          'COUNT(*) counts all rows; COUNT(col) excludes NULL values in that column',
          'They produce the exact same result always',
          'COUNT(col) is faster but does the same thing',
          'COUNT(*) only counts primary keys'
        ],
        correctIndex: 0,
        explanation: 'COUNT(*) counts every record in the table/group. COUNT(col_name) counts only records where col_name is NOT NULL.',
        misconception: 'Assumed COUNT(col) counts NULL entries.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'sql-agg-probe',
        skillId: 'sql-aggregates',
        trackId: 'sql',
        prompt: 'Adaptive Probe: What does AVG(marks) do when a row has NULL in marks?',
        options: [
          'Treats NULL as 0 and divides by total rows',
          'Completely ignores the NULL row from both sum and count',
          'Returns NULL as the average',
          'Throws a divide-by-zero error'
        ],
        correctIndex: 1,
        explanation: 'SQL aggregate functions (AVG, SUM, MIN, MAX) automatically ignore NULL values. It does not treat them as 0.',
        misconception: 'Believed NULL defaults to numeric 0 in mathematical aggregate functions.',
        isProbe: true,
      ),
    ],

    'sql-group-by': [
      // Primary
      const CognexaQuestion(
        id: 'sql-grp-1',
        skillId: 'sql-group-by',
        trackId: 'sql',
        prompt: 'To filter cities having COUNT(*) > 5 AFTER grouping by city, which clause must be used?',
        codeSnippet: 'SELECT city, COUNT(*) \nFROM customers \nGROUP BY city \n??? COUNT(*) > 5;',
        options: ['WHERE', 'HAVING', 'FILTER', 'ORDER BY'],
        correctIndex: 1,
        explanation: 'HAVING filters aggregate results after GROUP BY is formed. WHERE filters individual source rows before grouping.',
        misconception: 'Used WHERE clause on aggregated function output (e.g. WHERE COUNT(*) > 5), which is a classic SQL syntax error.',
        isProbe: false,
      ),
      // Adaptive Probe
      const CognexaQuestion(
        id: 'sql-grp-probe',
        skillId: 'sql-group-by',
        trackId: 'sql',
        prompt: 'Adaptive Probe: Can the WHERE clause contain aggregate functions like SUM() or AVG()?',
        options: [
          'No, WHERE cannot contain aggregate functions; use HAVING',
          'Yes, anytime',
          'Only if GROUP BY is omitted',
          'Only in SQLite'
        ],
        correctIndex: 0,
        explanation: 'WHERE executes before aggregation occurs in SQL logical query processing, so aggregate functions are strictly illegal in WHERE.',
        misconception: 'Order of query execution misunderstanding.',
        isProbe: true,
      ),
    ],
  };

  static CognexaTrack? getTrackById(String id) {
    try {
      return tracks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<CognexaQuestion> getQuestionsForSkill(String skillId) {
    return skillQuestions[skillId] ?? const [];
  }
}
