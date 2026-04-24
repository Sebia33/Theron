# ♟️ Theron Chess AI

An AI-powered chess learning platform that analyzes player games, detects weaknesses, and generates personalized training plans. Built with FastAPI backend, Flutter frontend, Stockfish engine, and Lichess integration.

---

## 🏗️ Architecture

```
Theron/
├── backend/          # FastAPI REST API
│   ├── app/
│   │   ├── main.py              # App entry point
│   │   ├── config.py            # Settings & env vars
│   │   ├── models.py            # Pydantic data models
│   │   ├── dependencies.py      # Auth & DI
│   │   ├── routers/             # API endpoints
│   │   │   ├── auth.py
│   │   │   ├── games.py
│   │   │   ├── analysis.py
│   │   │   ├── puzzles.py
│   │   │   ├── study.py
│   │   │   ├── coaching.py
│   │   │   └── progress.py
│   │   ├── services/            # Business logic
│   │   │   ├── firebase_service.py
│   │   │   ├── stockfish_service.py
│   │   │   ├── lichess_service.py
│   │   │   └── analysis_engine.py
│   │   └── middleware/
│   ├── requirements.txt
│   ├── run.py
│   └── Dockerfile
├── frontend/         # Flutter cross-platform app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/
│   │   │   ├── theme.dart       # Dark futuristic design system
│   │   │   └── constants.dart
│   │   ├── models/
│   │   │   ├── user_model.dart
│   │   │   ├── game_model.dart
│   │   │   └── analysis_model.dart
│   │   └── screens/
│   │       ├── splash_screen.dart
│   │       ├── login_screen.dart
│   │       ├── register_screen.dart
│   │       ├── home_screen.dart
│   │       ├── dashboard_screen.dart
│   │       ├── game_analysis_screen.dart
│   │       ├── puzzle_trainer_screen.dart
│   │       ├── study_plan_screen.dart
│   │       └── profile_screen.dart
│   └── pubspec.yaml
└── TODO.md
```

---

## 🚀 Quick Start

### Backend

```bash
cd backend
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
python run.py
```

API docs available at `http://localhost:8000/docs`

### Frontend

```bash
cd frontend
flutter pub get
flutter run
```

---

## 🔧 Configuration

Create a `.env` file in `backend/`:

```env
SECRET_KEY=your-secret-key
FIREBASE_PROJECT_ID=your-project
FIREBASE_PRIVATE_KEY=your-key
FIREBASE_CLIENT_EMAIL=your-email
STOCKFISH_PATH=/usr/local/bin/stockfish
```

---

## 🎯 Features Implemented

### Backend (Phase 1-2)
- ✅ JWT Authentication (register/login/me)
- ✅ Firebase Firestore integration
- ✅ Stockfish UCI engine wrapper
- ✅ Lichess API game fetching
- ✅ PGN parsing with python-chess
- ✅ Move-by-move analysis engine
- ✅ Blunder/inaccuracy detection
- ✅ Game storage & retrieval APIs
- ✅ Async analysis pipeline

### Frontend (Phase 3-4)
- ✅ Dark futuristic theme (Deep Black, Gold, Neon Blue)
- ✅ Splash screen with logo animation
- ✅ Login & Register screens
- ✅ Bottom navigation shell (5 tabs)
- ✅ Dashboard with stats & recent games
- ✅ Game analysis with move list & evaluation bar
- ✅ Puzzle trainer with difficulty ratings
- ✅ Study plan with focus areas
- ✅ Profile with stats & settings

---

## 📡 API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/v1/auth/register` | User registration |
| POST | `/api/v1/auth/login` | User login |
| GET | `/api/v1/auth/me` | Current user profile |
| POST | `/api/v1/games/import/lichess` | Import from Lichess |
| POST | `/api/v1/games/import/pgn` | Import PGN |
| GET | `/api/v1/games` | List user games |
| GET | `/api/v1/games/{id}` | Get game details |
| POST | `/api/v1/analysis/{game_id}` | Analyze game |
| GET | `/api/v1/analysis/{game_id}/status` | Analysis status |
| GET | `/api/v1/puzzles` | Get puzzles for user |
| POST | `/api/v1/puzzles/{id}/solve` | Mark puzzle solved |
| GET | `/api/v1/study/plan` | Get study plan |
| POST | `/api/v1/coaching/ask` | AI coaching query |
| GET | `/api/v1/progress` | Progress stats |

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter, Riverpod |
| Backend | FastAPI, Python 3.11+ |
| Database | Firebase Firestore |
| Auth | Firebase Auth + JWT |
| Chess Engine | Stockfish (UCI) |
| External API | Lichess API |
| PGN Parsing | python-chess |

---

## 🎨 Design System

- **Primary**: Deep Black `#0B0F1A`
- **Secondary**: Dark Blue `#121826`
- **Accent**: Gold `#D4AF37`
- **Highlight**: Neon Blue `#3A86FF`
- **Error**: Red `#FF4D4D`

---

## 📈 Roadmap

### Phase 5: Intelligence Layer
- Pattern detection (openings, tactics, endgame)
- Puzzle generator from mistakes
- Study plan generator algorithm
- AI coaching integration (LLM)

### Phase 6: Polish
- Progress tracking charts
- Animations & glassmorphism
- Unit/widget tests
- CI/CD pipeline

---

Built with ❤️ by BLACKBOXAI

