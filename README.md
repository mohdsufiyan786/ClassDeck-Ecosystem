<div align="center">

  <img src="assets/images/logo_classdeck.png" alt="ClassDeck Logo" width="120" />

  # ClassDeck
  ### The Academic Intelligence & Diagnostic Learning OS
  *Beyond normal LMS: Powered by Cognexa Adaptive Probing, PYQ Exam Prediction, and Contextual RAG.*

  [![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
  [![Firebase](https://img.shields.io/badge/Firebase-%23FFCA28.svg?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
  [![Supabase](https://img.shields.io/badge/Supabase-%233ECF8E.svg?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
  [![Google Gemini](https://img.shields.io/badge/Google%20Gemini-8E75C2?style=for-the-badge&logo=google&logoColor=white)](https://ai.google.dev)
  [![License](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](LICENSE)

  <p align="center">
    <strong>ClassDeck</strong> is a full-stack, enterprise-grade academic operating system engineered to transform higher education. Going far beyond traditional LMS apps that merely host PDFs, ClassDeck features <strong>Cognexa Active Misconception Verification</strong>, <strong>Historical PYQ Exam Prediction Radar</strong>, and <strong>Contextual RAG AI Study Assistance</strong> grounded strictly in verified university syllabi.
  </p>

</div>

---

## 📌 Table of Contents

- [Core Innovations (The Hackathon USPs)](#-core-innovations-the-hackathon-usps)
  - [1. Cognexa Adaptive Diagnostic Engine](#1-cognexa-adaptive-diagnostic-engine)
  - [2. PYQ Probability & Exam Predictor](#2-pyq-probability--exam-predictor)
  - [3. Contextual RAG AI Study Lab](#3-contextual-rag-ai-study-lab)
  - [4. Dual-App Ecosystem (Side-by-Side)](#4-dual-app-ecosystem-side-by-side)
- [Module Breakdown](#-module-breakdown)
  - [Student Workspace](#student-workspace)
  - [Faculty & Educator Workspace](#faculty--educator-workspace)
  - [Administration & Campus Moderation](#administration--campus-moderation)
- [Tech Stack & Architecture](#-tech-stack--architecture)
- [Project Directory Structure](#-project-directory-structure)
- [Prerequisites & Requirements](#-prerequisites--requirements)
- [Step-by-Step Setup Guide](#-step-by-step-setup-guide)
  - [1. Clone Repository](#1-clone-repository)
  - [2. Install Dependencies](#2-install-dependencies)
  - [3. Environment & Cloud Configuration](#3-environment--cloud-configuration)
  - [4. Run in Development Mode](#4-run-in-development-mode)
  - [5. Build Production Release APK](#5-build-production-release-apk)
  - [6. Side-by-Side Android Installation](#6-side-by-side-android-installation)
- [Pitch Deck & Presentation Material](#-pitch-deck--presentation-material)
- [License & Authors](#-license--authors)

---

## 🚀 Core Innovations (The Hackathon USPs)

### 1. Cognexa Adaptive Diagnostic Engine
Traditional quiz applications only give arbitrary test scores (e.g. *9/15 - Pass*), masking foundational student weaknesses. Cognexa operates on a radically different principle: **"Diagnostic, not a score."**

```
                     [Student Answers Question on Skill (e.g. Loops)]
                                            │
                       ┌────────────────────┴────────────────────┐
                       ▼                                         ▼
                 [Correct Answer]                        [Wrong Answer ❌]
                       │                                         │
                       │                       ┌─────────────────┴─────────────────┐
                       │                       ▼                                   ▼
                       │             [Adaptive Probe Triggered]                    │
                       │             "Misclick vs Conceptual Blocker?"             │
                       │             [Level-2 Follow-up Question on Loops]         │
                       │                       │                                   │
                       │             ┌─────────┴─────────┐                         │
                       │             ▼                   ▼                         │
                       │      [Probe Correct ✅]    [Probe Wrong ❌]               │
                       │      (Accidental Slip      (Confirmed Major Gap!          │
                       │       Resolved: 🟡)         🔴 Conceptual Blocker)        │
                       │             │                   │                         │
                       └─────────────┼───────────────────┘                         │
                                     ▼                                             │
                      [Advance to Next Concept]                                    │
```

* **Active Misconception Verification (AMV)**: If a student selects a wrong answer, the system does not prematurely penalize them. It dynamically activates an **Adaptive Follow-up Probe** on the exact same micro-skill to isolate whether it was an accidental slip/misclick or a genuine conceptual blocker.
* **Cognexa Learning Gap Map**: Students receive an interactive concept dependency graph classifying micro-skills into **Mastered (🟢)**, **Needs Practice (🟡)**, and **Major Gap (🔴)**.
* **Semester Exam Risk Alert**: Every identified Major Gap is instantly mapped to university semester exam weightage (e.g. *"⚠️ Threatens ~16 Marks in Unit 2 Examination"*).

---

### 2. PYQ Probability & Exam Predictor
Instead of leaving students to manually sift through hundreds of past year exam papers, our empirical AI engine calculates a **Composite Exam Probability Score ($P_{\text{exam}}$)**:

$$P_{\text{exam}} = (0.40 \times F) + (0.35 \times W) + (0.25 \times C)$$

* **$F$ (Historical Recurrence Frequency - 40%)**: Ratio of paper occurrences across 5-year archives.
* **$W$ (Unit Weightage Blueprint - 35%)**: University marking scheme allocation (Section A, B, and C distributions).
* **$C$ (Mandatory Core Concepts - 25%)**: Foundational questions that paper setters must include by university curriculum regulations.
* **Examiner Model Answer Blueprints**: Generates marking breakdowns, required key points checklist, and explicit diagram hints for maximum scoring in university evaluations.
* **Zero-Paper Safeguard**: If 0 past papers are available for a subject, the app switches to **Curriculum Blueprint Mode** rather than generating hallucinated guesses.

---

### 3. Contextual RAG AI Study Lab
* **Multimodal Syllabus Ingestion**: Automatically parses university syllabus PDFs and faculty unit notes stored on Supabase Storage using structured multimodal OCR.
* **Grounded Retrieval**: Restricts answer generation strictly to the student's registered **Course, Semester, and Subject Unit**.
* **Zero Hallucination Guardrails**: Adheres to strict university examination terminology, equations, and diagrams.
* **Cascading Fallback Engine**: `gemini-2.0-flash` ➔ `gemini-2.0-flash-lite` ➔ `gemini-1.5-flash` ➔ `gemini-1.5-pro` ensuring 100% uptime during high-concurrency campus usage.

---

### 4. Dual-App Ecosystem (Side-by-Side)
The project is built as a complete, two-sided institutional platform:
1. **ClassDeck (`com.example.noteverse`)**: The primary student mobile app with timetable, notes, PYQ predictor, e-learning lab, and Cognexa diagnostic engine.
2. **ClassDeck Admin (`com.example.noteverse.admin`)**: The educator/admin management portal for faculty identity verification, notice broadcasts, timetable scheduling, and notes moderation.
*Both apps are packaged with distinct application IDs to run side-by-side on the same Android physical device.*

---

## 📱 Module Breakdown

### Student Workspace
* **Unit-Wise Notes & Syncfusion PDF Reader**: Hardware-accelerated offline caching, page jumping, text selection, and downloads.
* **Live Weekly Timetable**: Real-time current period detection, classroom numbers, and faculty allocations.
* **E-Learning Lab**: In-app streaming of curated YouTube video playlists categorized by subject tracks.
* **Cognexa Diagnostic Hub**: Interactive skill tracks for Python, C/DSA, Web Foundations, and SQL.
* **Offline Vault**: Secure local storage preserving accessed documents without requiring active internet connectivity.

### Faculty & Educator Workspace
* **Institutional Verification**: Multi-step educator onboarding with digital university ID card submission.
* **Curriculum Resource Uploader**: Fast-upload portal storing study materials in Supabase S3 buckets.
* **Campus Broadcast System**: Direct communication channel pushing notifications to targeted classes.

### Administration & Campus Moderation
* **Verification Queue**: Review incoming faculty credential requests with in-app PDF/image proof inspector.
* **Content Moderation & Audit**: Role-based access control protecting academic data integrity.

---

## 🛠 Tech Stack & Architecture

| Layer | Technology | Purpose |
|---|---|---|
| **Mobile Framework** | [Flutter](https://flutter.dev) (Dart 3.11+) | Cross-platform 60fps native client |
| **State Management** | [Provider](https://pub.dev/packages/provider) & [Riverpod](https://pub.dev/packages/flutter_riverpod) | Reactive UI state & scoped lifecycle |
| **Primary Database** | [Cloud Firestore](https://firebase.google.com/docs/firestore) | Real-time NoSQL document store |
| **Authentication** | [Firebase Auth](https://firebase.google.com/docs/auth) | Google OAuth 2.0 & Role-Based Email/Password |
| **Document Storage** | [Supabase Storage](https://supabase.com/storage) | S3-compatible cloud bucket for high-capacity PDFs |
| **Push Notifications** | [Firebase Cloud Messaging (FCM v1)](https://firebase.google.com/docs/cloud-messaging) | Background status-bar push alerts via Service Account JWT |
| **AI & LLM Services** | [Google Generative AI](https://pub.dev/packages/google_generative_ai) | Gemini 2.0 / 1.5 Flash for RAG and Exam Predictions |
| **PDF Engine** | [Syncfusion Flutter PDF Viewer](https://pub.dev/packages/syncfusion_flutter_pdfviewer) | Hardware-accelerated smooth PDF reader |
| **Typography & UI** | Google Fonts (Outfit, Fira Code), Material 3 | Modern glassmorphic educational design system |

---

## 📂 Project Directory Structure

```text
noteverse/
├── android/                             # Android native configuration & Gradle scripts
├── assets/                              # App icons, transparent illustrations & branding
├── lib/
│   ├── app/                             # Root shell, routing, persistent navigation
│   ├── core/
│   │   ├── constants/                   # App constants, university metadata, AppSecrets
│   │   └── theme/                       # Light/Dark modern Material 3 theme data
│   ├── data/
│   │   ├── cognexa_diagnostic_data.dart # Adaptive question banks & skills
│   │   └── e_learning_catalog.dart      # Curated university video courses
│   ├── models/
│   │   ├── cognexa_diagnostic_models.dart# Adaptive probe models & gap map results
│   │   ├── note_doc.dart                # Faculty & student note document model
│   │   ├── pyq_prediction.dart          # Exam probability & weightage models
│   │   └── timetable_item.dart          # Real-time timetable schedule model
│   ├── providers/                       # Theme, Haptics, User authentication providers
│   ├── screens/
│   │   ├── cognexa/                     # Cognexa diagnostic, assessment & gap map screens
│   │   ├── faculty/                     # Faculty dashboard, timetable tab, uploads
│   │   ├── ai_lab_screen.dart           # Contextual RAG study assistant
│   │   ├── e_learning_screen.dart       # Video lectures & Cognexa Hero banner
│   │   ├── home_screen.dart             # Main student hero dashboard
│   │   ├── note_pdf_screen.dart         # Fullscreen PDF reader
│   │   ├── pyqs_screen.dart             # Empirical PYQ Predictor & Paper Vault
│   │   └── timetable_screen.dart        # Weekly schedule screen
│   ├── services/
│   │   ├── fcm_sender_service.dart      # FCM HTTP v1 Google Service Account client
│   │   ├── gemini_service.dart          # RAG text extraction & LLM fallback engine
│   │   ├── pyq_predictor_service.dart   # Exam forecasting & weightage calculation
│   │   └── supabase_storage_service.dart# Supabase PDF bucket fetch & direct listing
│   └── utils/                           # App haptics, download manager, string normalizers
├── noteverse_admin/                     # Dedicated companion Administrator app
└── tools/                               # Automated presentation generation utilities
```

---

## ⚡ Prerequisites & Requirements

Before building the project, ensure your workstation satisfies the following:
* **Flutter SDK**: `^3.22.0` (or latest stable)
* **Dart SDK**: `^3.11.0`
* **Java Development Kit**: JDK 17 (Required for Gradle 8+)
* **Android SDK**: API Level 34 / 35
* **Git**: Installed and configured
* **Physical Android Device / Emulator**: USB Debugging enabled

---

## 🚀 Step-by-Step Setup Guide

### 1. Clone Repository
```bash
git clone https://github.com/mohdsufiyan786/ClassDeck-Ecosystem.git
cd ClassDeck-Ecosystem
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Environment & Cloud Configuration

#### A. Firebase Configuration
* Ensure `google-services.json` is located in `android/app/google-services.json`.
* Enable **Email/Password** and **Google** sign-in providers in Firebase Console.
* Apply the security rules defined in `firestore.rules`.

#### B. Supabase & API Credentials
Configure your secrets in `lib/core/constants/app_secrets.dart`:
```dart
class AppSecrets {
  static const String geminiApiKey = "YOUR_GEMINI_API_KEY";
  static const String supabaseUrl = "https://your-project.supabase.co";
  static const String supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY";
  static const String supabasePdfBucket = "note-files";
}
```

### 4. Run in Development Mode
Connect your Android device via USB and run:
```bash
flutter run
```

### 5. Build Production Release APK
```bash
flutter build apk --release
```
*The resulting binary will be located at `build/app/outputs/flutter-apk/app-release.apk`.*

### 6. Side-by-Side Android Installation
To install both the Student and Admin apps on the same device without conflicts:

```bash
# 1. Install Student App (ClassDeck)
adb install -r build/app/outputs/flutter-apk/app-release.apk

# 2. Install Administrator Companion App
cd noteverse_admin
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

---

## 📊 Pitch Deck & Presentation Material

The repository includes ready-to-present hackathon pitch materials:
* **Pitch Deck (PowerPoint)**: [`ClassDeck_Hackathon_Pitch_Deck.pptx`](ClassDeck_Hackathon_Pitch_Deck.pptx)
* **Interactive Pitch HTML**: [`ClassDeck_Hackathon_Pitch.html`](ClassDeck_Hackathon_Pitch.html)

---

## 📄 License & Authors

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

<div align="center">
  <sub>Engineered with ❤️ for Next-Generation University Learning by <strong><a href="https://github.com/mohdsufiyan786">Mohd Sufiyan</a></strong> and the ClassDeck Team.</sub>
</div>
