# WingLabs — AI-Powered Learning Management System

<p align="center">
  **Learn Smarter. Think Deeper. Explore Beyond Boundaries.**
</p>

WingLabs is an AI-powered Learning Management System (LMS) designed to transform traditional education into an interactive, personalized, and intelligent learning experience.

Unlike conventional learning platforms that primarily provide static notes, recorded lectures, and traditional assessments, WingLabs combines Artificial Intelligence, interactive learning tools, hands-on project challenges, and gamification to help students understand concepts, evaluate their knowledge, and develop practical skills.

The platform integrates AI-powered study assistance, personalized learning experiences, interactive quizzes, reverse teaching, concept mapping, and an immersive AI Simulation environment into one unified educational ecosystem.

WingLabs aims to make learning more engaging, accessible, practical, and student-centered.

---

## Table of Contents

- [Project Overview](#-project-overview)
- [Objectives](#-project-objectives)
- [Core Features](#-core-features)
- [AI-Powered Learning](#-ai-powered-learning-experience)
- [Technology Stack](#️-technology-stack)
- [System Architecture](#️-system-architecture)
- [Project Structure](#-project-structure)
- [How WingLabs Works](#-how-winglabs-works)
- [Getting Started](#-getting-started)
- [Backend Configuration](#-backend-configuration)
- [Running the Application](#-running-the-application)
- [Building the APK](#-building-the-apk)
- [Environment & Security](#-environment-and-security)
- [Current Limitations](#-current-limitations)
- [Future Improvements](#-future-improvements)
- [Contributing](#-contributing)

---

## Project Overview

WingLabs is built around a simple idea:

**Every student learns differently, so education should adapt to the student.**

The platform provides a learning environment where students can:

- Access organized courses and educational lessons.
- Understand difficult topics with AI assistance.
- Generate learning resources using AI.
- Practice concepts through quizzes and daily challenges.
- Evaluate their understanding through interactive activities.
- Develop practical knowledge through project-based learning.
- Track their learning activities, achievements, and progress.
- Explore educational concepts through interactive simulations.

By combining traditional educational resources with AI-driven functionality, WingLabs provides students with multiple ways to learn, practice, and understand a subject.

## Project Objectives

1. **Personalized Education:** Make learning more adaptable to individual student needs.
2. **AI Integration:** Use artificial intelligence to support explanations, learning assistance, and knowledge development.
3. **Active Learning:** Encourage students to participate rather than simply read educational material.
4. **Practical Experience:** Introduce hands-on project challenges alongside theoretical concepts.
5. **Knowledge Evaluation:** Help students assess their understanding through quizzes and interactive exercises.
6. **Student Engagement:** Introduce achievements, points, streaks, and gamified learning activities.
7. **Accessible Learning:** Provide multiple learning approaches, including text-based and voice-based interactions.

---

## Core Features

### 1. Authentication & User Management
- User registration and login.
- Email and password authentication.
- Forgot password functionality.
- Onboarding experience.
- User profile management.
- Optional Google Sign-In integration.

### 2. Interactive Course Management
- Organized course listings.
- Individual course details.
- Structured educational lessons.
- Text-to-speech support for listening to lessons.
- Course completion tracking.
- Downloadable course certificates.

### 3. AI Study Lab
An AI-powered learning environment that provides additional assistance while studying.

Available tools include:
- AI Study Assistant.
- AI Flashcard Generator.
- AI Concept Mapping.

### 4. Reverse Teaching
A different approach to learning where students teach concepts to an AI assistant.

Students explain what they have learned, while the AI interaction helps them reflect on their understanding.

Features include:
- Voice-based input.
- Roman Urdu support.
- Interactive learning conversations.

### 5. Interactive Quizzes
- Knowledge assessment.
- Practice questions.
- Interactive quiz experience.
- Daily learning puzzles.

### 6. Project-Based Learning
Project Labs provide practical challenges associated with different courses.

Students can explore concepts through hands-on activities rather than relying exclusively on theoretical learning.

### 7. AI Simulation
WingLabs includes an interactive AI Simulation game that provides an additional experiential learning environment.

The simulation is hosted externally and integrated into the Flutter application using WebView.

### 8. Gamification & Achievements
- Learning points.
- Daily streaks.
- Leaderboards.
- Achievements.
- Progress-related activities.

### 9. Certificates
Students can generate downloadable certificates after completing courses.

The application supports downloading and opening generated certificates.

### 10. Time Travel — History of Flight
An interactive educational experience that allows students to explore the history and development of aviation.

---

## AI-Powered Learning Experience

Artificial Intelligence is an important part of the WingLabs ecosystem.

The application integrates Google Gemini through its backend to support AI-powered learning functionality.

The AI Study Lab currently includes:

| AI Tool | Purpose |
|---|---|
| AI Study Assistant | Provides interactive study assistance. |
| AI Flashcards | Supports revision through flashcard-based learning. |
| AI Concept Mapper | Helps represent concepts through visual maps. |
| Reverse Teaching | Encourages students to explain concepts and reflect on their understanding. |

AI functionality is handled through backend services rather than exposing AI credentials directly in the Flutter application.

---

## Technology Stack

WingLabs uses a combination of modern mobile development, backend engineering, database management, and artificial intelligence technologies.

### Frontend — Mobile Application

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application development framework. |
| Dart | Primary programming language. |
| Material Design | Mobile application interface components. |
| HTTP | Communication with backend REST APIs. |
| Shared Preferences | Local application data storage. |
| WebView Flutter | Embedding the AI Simulation experience. |
| Flutter TTS | Text-to-speech functionality. |
| Speech to Text | Voice-based user input. |
| Google Fonts | Application typography. |
| Path Provider | Accessing application file directories. |
| Open Filex | Opening downloaded certificates. |

### Backend

| Technology | Purpose |
|---|---|
| Python | Backend programming language. |
| FastAPI | REST API development and request handling. |
| PostgreSQL | Relational database management. |
| Uvicorn | ASGI application server. |

### Artificial Intelligence

| Technology | Purpose |
|---|---|
| Google Gemini | AI-powered study assistance and learning tools. |
| Gemini API | Communication between backend services and the AI model. |

### Development & Tools

- Visual Studio Code / Android Studio
- Git and GitHub
- Flutter SDK
- Python
- Postman (API testing)
- Android Emulator / Physical Android Device

---

## System Architecture

WingLabs follows a client-server architecture in which the Flutter mobile application communicates with a centralized backend through REST APIs.

The backend handles application requests, database operations, and AI service integration.

### Architecture Overview

```text
             STUDENT
                |
                |
                v
       FLUTTER MOBILE APP
           (Dart)
                |
                |
          HTTP / REST API
                |
                v
       FASTAPI BACKEND
           (Python)
          /         \
         /           \
        v             v
  PostgreSQL      Google Gemini
   Database        AI Services
        |             |
        |             |
        v             v
  User Data       AI Responses
  Courses         AI Study Tools
  Progress        Concept Mapping
  Activities      Flashcards
        |             |
        +------+------+
               |
               v
       RESPONSE TO FLUTTER
               |
               v
       STUDENT INTERFACE
```

### Architecture Explanation

**1. Presentation Layer — Flutter**

The mobile application provides the user interface and handles student interactions, navigation, local preferences, and API communication.

**2. Communication Layer — REST APIs**

The application sends HTTP requests to the backend to retrieve information, authenticate users, and access learning functionality.

**3. Backend Layer — FastAPI**

FastAPI processes incoming requests, applies application logic, communicates with the database, and integrates AI functionality.

**4. Database Layer — PostgreSQL**

PostgreSQL stores application information and provides persistent data management.

**5. AI Integration Layer — Google Gemini**

The backend communicates with Google Gemini to process supported AI-powered learning requests and return generated responses to the application.

---

## Project Structure

The following is a high-level overview of the Flutter application's documented source structure.

```text
WingLabsAI-Simulation-frontend/
│
├── android/
├── ios/
├── linux/
├── macos/
├── windows/
├── web/
│
├── lib/
│   │
│   ├── main.dart
│   ├── app.dart
│   │
│   ├── core/
│   │   ├── api/
│   │   │   ├── api_config.dart
│   │   │   ├── api_client.dart
│   │   │   └── local_store.dart
│   │   │
│   │   ├── constants/
│   │   ├── routes/
│   │   ├── theme/
│   │   └── widgets/
│   │
│   └── features/
│       ├── auth/
│       ├── courses/
│       ├── home/
│       ├── quiz/
│       ├── puzzle/
│       ├── projects/
│       ├── time_travel/
│       ├── simulation/
│       ├── certificates/
│       ├── profile/
│       ├── activity/
│       ├── onboarding/
│       └── splash/
│
├── backend/
├── WingLabsAI-Simulation-backend/
├── test/
│
├── web/
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
├── .gitignore
└── README.md
```

### Understanding the Structure

| Directory/File | Responsibility |
|---|---|
| `main.dart` | Application entry point. |
| `app.dart` | Root application configuration. |
| `core/api/` | API configuration and communication utilities. |
| `core/constants/` | Application constants, colors, and strings. |
| `core/routes/` | Application navigation and route configuration. |
| `core/theme/` | Light and dark theme configuration. |
| `core/widgets/` | Reusable UI components. |
| `features/auth/` | Authentication functionality. |
| `features/courses/` | Courses and educational lessons. |
| `features/quiz/` | Quiz functionality. |
| `features/projects/` | Project-based learning. |
| `features/simulation/` | AI Simulation integration. |
| `features/certificates/` | Certificate generation and downloads. |
| `features/profile/` | User profile and settings. |
| `features/time_travel/` | Interactive history of flight. |

The project uses a feature-oriented organization, keeping related functionality grouped together to improve code readability, maintainability, and future development.

---

## How WingLabs Works

A typical student journey through WingLabs follows this process:

**Step 1 — Access the Application**

The student opens WingLabs and completes the onboarding experience.

**Step 2 — Create an Account**

The student registers or logs in to access the learning environment.

**Step 3 — Explore Courses**

The student explores available educational courses and their lessons.

**Step 4 — Learn and Understand**

The student studies course material and can use the AI Study Lab for additional learning assistance.

**Step 5 — Practice Knowledge**

Students can attempt quizzes, solve daily puzzles, and participate in learning activities.

**Step 6 — Explore Practical Learning**

Students can access Project Labs and interactive educational experiences.

**Step 7 — Track Achievements**

Students can view achievements, points, streaks, and learning-related activities.

**Step 8 — Complete Courses**

After completing a course, students can generate and download their certificates.

---

## Getting Started

Follow these instructions to set up the WingLabs mobile application on your local machine.

### Prerequisites

Make sure you have installed:

- Flutter SDK
- Dart SDK (included with Flutter)
- Android Studio or Android SDK
- Visual Studio Code (optional)
- Git
- A physical Android device or Android emulator

Verify your Flutter installation:

```bash
flutter doctor
```

### 1. Clone the Repository

```bash
git clone https://github.com/Muhammad-Asher-Sajid-Sheikh/WingLabsAI-Simulation-frontend.git
```

Navigate to the project directory:

```bash
cd WingLabsAI-Simulation-frontend
```

### 2. Install Dependencies

Download the required Flutter packages:

```bash
flutter pub get
```

### 3. Configure Backend Connection

The application uses the deployed FastAPI backend by default.

For a local backend, configure the API URL using the runtime environment variable described below.

### 4. Run the Application

Start the Flutter application:

```bash
flutter run
```

Make sure your emulator or physical device is connected.

---

## 🔌 Backend Configuration

WingLabs communicates with its FastAPI backend through REST APIs.

### Default Backend

The currently documented backend configuration is:

| Configuration | URL |
|---|---|
| Backend Base URL | https://ryze-repo.onrender.com |
| API Base URL | https://ryze-repo.onrender.com/api/v1 |
| API Documentation | https://ryze-repo.onrender.com/docs |

The API documentation can be used to explore available endpoints and understand backend functionality.

### Connecting to a Local Backend

If you want to connect the Flutter application to your own local backend:

```bash
flutter run --dart-define=API_BASE=http://YOUR_PC_IP:8000/api/v1
```

Replace `YOUR_PC_IP` with the local IP address of your development machine.

Make sure your mobile device and development machine can communicate over the same network.

### Running with Mock Data

To run the application without connecting to the live backend:

```bash
flutter run --dart-define=USE_MOCK=true
```

This option is useful for testing the application's interface and supported mock-data workflows.

---

## Building the Android APK

To generate a release APK, execute:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

After successful compilation, the APK will be available at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

You can transfer the generated APK to a compatible Android device for installation.

---

## Environment and Security

Security is important when developing applications that communicate with external services.

WingLabs follows these basic practices:

- Keep API credentials outside the mobile application.
- Store Gemini API keys in backend environment variables.
- Keep database connection strings on the backend.
- Never commit passwords, tokens, or private credentials to GitHub.
- Use environment configuration for sensitive deployment settings.
- Keep frontend and backend responsibilities separated.

**Important:** A Flutter application's compiled code can be inspected. Therefore, sensitive backend credentials should never be embedded in the application.

---

## Current Limitations

Some deployment and integration limitations are documented:

- The backend uses a free hosting plan and may experience a cold start after inactivity.
- AI requests may be affected by Gemini API rate limits.
- Google Sign-In requires the appropriate Google Cloud OAuth configuration.
- Android is the currently tested platform.

These limitations may change as the project evolves.

---

## Future Improvements

Potential areas for further development include:

- More personalized AI learning recommendations.
- Advanced student progress analytics.
- Additional interactive AI learning experiences.
- Expanded course and assessment functionality.
- More practical project-based challenges.
- Improved learning performance insights.
- Additional platform support.
- Enhanced AI-driven educational assistance.

---

## Contributing

Contributions, suggestions, and improvements are welcome.

If you want to contribute:

1. Fork the repository.
2. Create a new feature branch.
3. Implement your changes.
4. Test your changes locally.
5. Commit your changes with a meaningful message.
6. Open a Pull Request describing your contribution.

Example:

```bash
git checkout -b feature/your-feature-name

git add .

git commit -m "Add: your feature description"

git push origin feature/your-feature-name
```

---

##  Project Information

**Project Name:** WingLabs

**Project Type:** AI-Powered Learning Management System

**Primary Platform:** Flutter Mobile Application

**Frontend:** Flutter & Dart

**Backend:** Python & FastAPI

**Database:** PostgreSQL

**AI Integration:** Google Gemini

**Repository:** [WingLabsAI-Simulation-frontend](https://github.com/Muhammad-Asher-Sajid-Sheikh/WingLabsAI-Simulation-frontend)

---

## Our Vision

We believe education should go beyond reading notes and memorizing information.

WingLabs aims to create an environment where students can explore, question, practice, teach, experiment, and develop a deeper understanding of what they learn.

By combining Artificial Intelligence with interactive education and practical learning, WingLabs takes a step toward making education more intelligent, engaging, and accessible.

**WingLabs — Where Learning Meets Intelligence.**
