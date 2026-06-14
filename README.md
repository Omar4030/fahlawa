# فهلوة 🦊 — Fahlawa

> **"الإجابة عليك، السؤال علينا"**  
> An Arabic Jeopardy-style group trivia game built with Flutter & Firebase.

---

## 📱 About

**Fahlawa (فهلوة)** is a real-time Arabic trivia game for two teams, inspired by Jeopardy. A host runs the app while two teams compete by answering questions verbally. The host manages scoring, power cards, and the final round.

---

## 🎮 Gameplay

### Board
- **6 categories** × **3 point values** (200 / 400 / 600) per team
- Team 1 owns the **right column** tiles, Team 2 owns the **left column** tiles
- The active team taps their tile to open a question

### Question Flow
1. Question appears → teams answer **verbally** (no multiple choice)
2. Host taps **"الإجابة"** to reveal the correct answer
3. Host selects which team answered correctly → points awarded
4. If nobody answers → the opposing team gets a **steal attempt** (السرقة 🏴‍☠️)

### Power Cards (وسائل المساعدة)
Each team picks **3 of 5** power cards at game setup. Each card is single-use:

| Card | Arabic | Effect |
|------|--------|--------|
| ✌️ | جاوب جوابين | Team gets a **second attempt** if first answer is wrong |
| 📞 | اتصال بصديق | Timer **pauses** until host resumes |
| 📟 | الحفرة | Opposing team **loses** current tile's points immediately |
| 🤚 | استريح | **Skip turn** voluntarily — tile stays available |
| 👊 | الفخ | Trap set by opposing team — wrong answer costs **2× points** |

### Final Round — كل أو لا شيء 🎯
When all tiles are used, the final round begins:
- Each team **bets** any amount of their current score
- One final question from a dedicated pool
- Both teams can win (if both answer correctly)
- Correct → earn bet | Wrong → lose bet

### Winner Screen 🏆
- Confetti + fanfare for the winner
- Score comparison bar chart
- Handles ties

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.44+ / Dart 3.12+ |
| Database | Firebase Firestore |
| Fonts | Google Fonts — Cairo (RTL optimized) |
| Audio | audioplayers |
| Animations | Flutter built-in + confetti package |

---

## 🗂️ Project Structure

```
lib/
├── main.dart                    # App entry, routes, Firebase init
├── firebase_options.dart        # FlutterFire generated config
├── theme/
│   └── app_theme.dart
├── models/
│   ├── team_model.dart          # TeamModel + PowerCard catalogue
│   ├── category_model.dart
│   └── question_model.dart
├── services/
│   ├── firebase_service.dart    # Firestore queries
│   ├── seed_service.dart        # One-time DB seeder (debug only)
│   └── sound_service.dart       # Sound effect manager
└── screens/
    ├── home/home_screen.dart
    ├── game/
    │   ├── game_setup_screen.dart
    │   ├── game_board_screen.dart
    │   ├── question_screen.dart
    │   ├── final_round_screen.dart
    │   └── winner_screen.dart
    └── placeholder_screen.dart
```

---

## 🔥 Firestore Schema

```
categories/{categoryId}
  ├── name: String          # Arabic category name
  ├── icon: String          # Emoji
  ├── order: int
  └── questions/{questionId}
        ├── text: String    # Question (Arabic)
        ├── answer: String  # Correct answer (Arabic)
        ├── points: int     # 200 | 400 | 600
        └── team: int       # 1 | 2

final_questions/{questionId}
  ├── text: String
  └── answer: String
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK ≥ 3.44
- Firebase project with Firestore enabled

### Setup

```bash
git clone https://github.com/Omar4030/fahlawa.git
cd fahlawa
flutter pub get

# Configure Firebase (generate your own firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire configure

flutter run
```

### Seed the Database
On first run (debug mode), a **"🌱 بيانات تجريبية"** button appears on the home screen.  
Tap it **once** to populate Firestore with all questions.

### Sound Effects
Add `.mp3` files to `assets/sounds/`: `correct.mp3`, `wrong.mp3`, `tick.mp3`, `powercard.mp3`, `fanfare.mp3`  
Free sounds: [freesound.org](https://freesound.org)

---

## 🎨 Color Palette

| Color | Hex | Usage |
|-------|-----|-------|
| Orange | `#FF6B00` | Primary / Team 1 |
| Teal | `#0077B6` | Team 2 |
| Dark Navy | `#1A1A2E` | Board background |

---

## 📄 License

MIT — feel free to fork and adapt.

---

Built with ❤️ using Flutter & Firebase.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
