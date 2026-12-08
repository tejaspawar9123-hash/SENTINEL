# 🛡️ SENTINEL – Smart Laptop & Mobile Security System

**SENTINEL** is a cross-platform security and monitoring application designed to connect a Windows laptop with an Android smartphone. It helps users monitor laptop security events, receive security updates, and manage supported protection actions through a centralized mobile-friendly interface.

The goal of SENTINEL is to provide users with better visibility and control over their personal devices through a secure, connected ecosystem.

---

## 🚀 Project Overview

SENTINEL consists of three main components:

- **Desktop Application:** Monitors selected Windows security events and reports them to the backend.
- **Mobile Application:** Provides a dashboard to view registered devices, security events, and protection information.
- **Backend Server:** Handles authentication, device registration, security event storage, and command management.

## ✨ Features

### ✅ Implemented

- User registration and login with password hashing.
- JWT-based authentication.
- Windows and Android device registration.
- Windows Security Event Log monitoring.
- Detection of selected Windows lock, unlock, and failed-login events.
- Automatic reporting of security events to the backend.
- Desktop security dashboard built with PySide6.
- Start and stop monitoring controls.
- Mobile login interface built with Flutter.
- Secure storage integration for authentication tokens.
- Mobile dashboard displaying registered devices and security events.
- Device details and protection information screens.
- Backend command creation, claiming, and acknowledgement.
- Basic remote Windows lock command execution through the desktop listener.

### 🔄 Planned Features

- Real-time device online/offline status.
- Mobile push notifications.
- Secure remote device locking.
- Advanced Protection Mode.
- Strong device-to-server authentication.
- Encrypted evidence storage.
- Security event history and analytics.
- Improved account and device recovery.
- Enhanced privacy and security controls.

*Note: Planned features are not yet available in the current prototype.*

---

## 🧰 Technology Stack

| Component | Technology |
|---|---|
| Desktop Application | Python |
| Desktop GUI | PySide6 |
| Windows Monitoring | Windows Event Log, pywin32 |
| Mobile Application | Flutter & Dart |
| Backend | Python, FastAPI |
| Database | PostgreSQL |
| ORM | SQLAlchemy |
| Authentication | JWT |
| Password Hashing | Argon2 |
| API Communication | REST API |
| Mobile HTTP Requests | HTTP package |

---

## 🏗️ System Architecture

```text
       ┌────────────────────────┐
       │     Android Phone      │
       │    Flutter App         │
       │                        │
       │  Login / Dashboard     │
       │  Device Details        │
       │  Security Events       │
       └───────────┬────────────┘
                   │
                   │ REST API
                   │
       ┌───────────▼────────────┐
       │     SENTINEL Backend   │
       │                        │
       │      FastAPI           │
       │      JWT Auth          │
       │      Device API        │
       │      Events API        │
       │      Commands API      │
       └───────────┬────────────┘
                   │
                   │ SQLAlchemy
                   │
       ┌───────────▼────────────┐
       │      PostgreSQL        │
       │                        │
       │  Users                 │
       │  Devices               │
       │  Security Events       │
       │  Commands              │
       └────────────────────────┘
                   ▲
                   │
                   │ REST API
                   │
       ┌───────────┴────────────┐
       │    Windows Laptop      │
       │                        │
       │  Python Desktop App    │
       │  Security Monitoring  │
       │  Command Listener      │
       │  Remote Lock           │
       └────────────────────────┘
```

---

## 📁 Project Structure

```text
SENTINEL/
│
├── backend/
│   ├── app/
│   │   ├── core/
│   │   ├── routes/
│   │   ├── main.py
│   │   ├── models.py
│   │   ├── schemas.py
│   │   └── database.py
│   │
│   ├── .env
│   └── venv/
│
├── desktop/
│   ├── main.py
│   ├── monitor.py
│   ├── command_listener.py
│   └── venv/
│
├── mobile/
│   └── sentinel_mobile/
│       ├── lib/
│       ├── android/
│       ├── pubspec.yaml
│       └── ...
│
├── database/
│
├── docs/
│
└── README.md
```

---

## ⚙️ Installation & Setup

### 1. Prerequisites

Install the following:

- Python 3.10 or later
- Flutter SDK
- Android SDK
- PostgreSQL
- Git
- Windows 10/11 for the desktop application

### 2. Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/SENTINEL.git
cd SENTINEL
```

### 3. Backend Setup

Open a terminal inside the backend folder:

```bash
cd backend
python -m venv venv
```

Activate the virtual environment:

**Windows PowerShell:**

```powershell
.\venv\Scripts\Activate.ps1
```

Install dependencies:

```bash
pip install fastapi uvicorn sqlalchemy "psycopg[binary]" pydantic-settings email-validator PyJWT "pwdlib[argon2]"
```

Create a `.env` file inside `backend/`:

```env
DATABASE_URL=postgresql+psycopg://postgres:YOUR_PASSWORD@localhost:5432/sentinel_db
SECRET_KEY=YOUR_SECRET_KEY
```

Create the PostgreSQL database named `sentinel_db`.

Start the backend:

```bash
python -m uvicorn app.main:app --reload
```

Open the API documentation:

http://127.0.0.1:8000/docs

### 4. Desktop Application Setup

Open another terminal:

```bash
cd desktop
python -m venv venv
```

Activate it:

```powershell
.\venv\Scripts\Activate.ps1
```

Install dependencies:

```bash
pip install PySide6 requests pywin32
```

Run the desktop application:

```bash
python main.py
```

**Note:** Administrator privileges may be required to read the Windows Security Event Log.

### 5. Mobile Application Setup

Open another terminal:

```bash
cd mobile/sentinel_mobile
```

Install Flutter dependencies:

```bash
flutter pub get
```

Update the backend IP address in `lib/api_config.dart`:

```dart
const String baseUrl = 'http://YOUR_LAPTOP_IP:8000';
```

Make sure the phone and laptop are connected to the same Wi-Fi network for local testing.

Connect your Android phone with USB debugging enabled and run:

```bash
flutter run
```

---

## 🔐 Security & Privacy

SENTINEL is being developed with security and user privacy as important design principles.

- Passwords are hashed using Argon2.
- API access uses JWT authentication.
- Device ownership is checked before accessing protected resources.
- Commands have expiration times and status tracking.
- Monitoring focuses on selected security events rather than continuous surveillance.
- Camera and microphone access are not secretly activated.

**Security notice:** This is an actively developing prototype. The current local testing setup is not production-ready. Before deployment over public networks, HTTPS/TLS, stronger device authentication, signed commands, replay protection, secure key storage, and encrypted evidence handling must be implemented.

---

## 🎯 Project Objectives

1. Connect Windows and Android devices through one security platform.
2. Monitor important Windows security events.
3. Provide mobile access to device security information.
4. Enable authorized remote protection actions.
5. Improve awareness of suspicious device activity.
6. Build a scalable and privacy-conscious personal device security ecosystem.

---

## 🔮 Future Scope

- AI-assisted suspicious activity analysis.
- Real-time push notifications.
- Device health and security scoring.
- Advanced Protection Mode with safe recovery.
- Multi-device management.
- Cloud-based encrypted event synchronization.
- Improved security analytics and reports.

---

## 👨‍💻 Development Status

**Project:** SENTINEL  
**Category:** Cybersecurity / Device Security  
**Platforms:** Windows & Android  
**Development Stage:** Prototype / Active Development

---

## 📜 License

This project is currently under development. A license will be added when the distribution and usage terms are finalized.

---

**SENTINEL – Your Devices. Your Security. Your Control.** 🛡️
