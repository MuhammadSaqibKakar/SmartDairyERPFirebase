# Smart Dairy ERP — Firebase Edition

A Flutter-based dairy farm management and sales automation system backed by Firebase services. The project was developed to centralize operational records, user workflows, reporting, and day-to-day dairy management in a single application.

## 🚀 Core Capabilities

- Firebase-powered authentication and cloud data storage
- Administrative and operational application areas
- Structured dairy-farm records and management workflows
- Charts and dashboard-style data presentation
- Image/media handling with Firebase Storage
- Shareable slip/document generation workflows
- Responsive Flutter UI for supported platforms

## 🛠️ Tech Stack

- **Flutter / Dart**
- **Firebase Core**
- **Firebase Authentication**
- **Cloud Firestore**
- **Firebase Storage**
- **fl_chart** for visual reporting
- **Shared Preferences** for local application preferences
- **Image Picker** for media input
- **Share Plus / Screenshot / Path Provider** for generated output workflows

## 📁 Project Structure

```text
lib/
├── admin/              # Administrative functionality
├── core/               # Shared application/core logic
├── screens/            # Application screens
├── services/           # Firebase and application services
├── widgets/            # Reusable UI components
├── firebase_options.dart
└── main.dart
```

## ▶️ Run Locally

### Prerequisites

- Flutter SDK compatible with Dart 3.10+
- A configured Firebase project for the target platform

### Install dependencies

```bash
flutter pub get
```

### Run

```bash
flutter run
```

For Flutter Web:

```bash
flutter run -d chrome
```

## 🔐 Firebase Configuration

This project uses Firebase Authentication, Firestore, and Storage. When adapting the application for another environment, generate and use the appropriate Firebase configuration for that project and ensure that Firestore/Storage security rules are configured for the intended access model.

Do not commit private service-account credentials, signing keys, passwords, or other server-side secrets.

## 🎓 Project Scope

Smart Dairy ERP demonstrates practical use of Flutter and Firebase for a domain-specific management system, combining application UI, authentication, cloud persistence, media handling, reporting, and operational workflows.

---

**Academic software engineering project by Muhammad Saqib Kakar.**
