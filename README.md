# LifeHub - Personal Life Management App

LifeHub is a comprehensive Flutter mobile application designed to help individuals manage their daily life activities in one centralized place. The app provides features for task management, habit tracking, journaling, financial tracking, and self-reflection.

## Features

### 🎯 Tasks & Habits Management

- **Task Management**: Create, edit, and delete tasks with priorities and due dates
- **Habit Tracking**: Set up daily habits and track completion streaks
- **Smart Filtering**: Filter tasks by today, upcoming, or all tasks
- **Priority System**: Organize tasks with Low, Medium, and High priorities

### 📝 Journal & Mood Tracking

- **Daily Journal Entries**: Write and organize your thoughts
- **Mood Tracking**: Track your daily mood with emoji indicators
- **Tagging System**: Categorize entries with tags (Work, Personal, Gratitude, etc.)
- **Timeline View**: Browse through past journal entries

### 💰 Finance Tracker

- **Income & Expense Tracking**: Log all financial transactions
- **Category Management**: Organize expenses by categories
- **Visual Analytics**: View spending patterns with charts
- **Monthly Summaries**: Track your financial progress

### 📊 Dashboard

- **Daily Overview**: See today's tasks, habits, and activities at a glance
- **Quick Actions**: Fast access to add new entries
- **Progress Tracking**: Monitor your daily productivity
- **Smart Insights**: Get personalized recommendations

### 📅 Calendar Integration

- **Monthly View**: See all activities in a calendar format
- **Activity Summary**: Click on dates to see detailed activity
- **Visual Indicators**: Different icons for tasks, mood, and habits

## Tech Stack

- **Framework**: Flutter 3.x
- **State Management**: Riverpod
- **Local Database**: Hive (NoSQL)
- **Notifications**: flutter_local_notifications
- **Charts**: fl_chart
- **Calendar**: table_calendar
- **Architecture**: Clean Architecture with Feature-based modules

## Project Structure

```
lib/
├── core/
│   ├── constants/          # App constants and configurations
│   ├── theme/             # App theming and styling
│   └── utils/             # Utility functions and services
├── features/
│   ├── dashboard/         # Dashboard screen and components
│   ├── tasks/            # Task management feature
│   ├── journal/          # Journal and mood tracking
│   ├── finance/          # Financial tracking
│   └── profile/          # User profile and settings
└── shared/
    ├── models/           # Data models with Hive annotations
    ├── providers/        # Riverpod state providers
    └── widgets/          # Reusable UI components
```

## Getting Started

### Prerequisites

- Flutter SDK (3.x or higher)
- Dart SDK
- Android Studio / VS Code
- iOS Simulator (for iOS development)

### Installation

1. **Clone the repository**

   ```bash
   git clone <repository-url>
   cd lifehub
   ```

2. **Install dependencies**

   ```bash
   flutter pub get
   ```

3. **Generate Hive adapters**

   ```bash
   flutter packages pub run build_runner build
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

## Data Models

### Task Model

```dart
class Task {
  String id;
  String title;
  String description;
  DateTime? dueDate;
  String priority; // 'Low', 'Medium', 'High'
  bool isCompleted;
  DateTime createdAt;
  DateTime updatedAt;
}
```

### Habit Model

```dart
class Habit {
  String id;
  String title;
  List<DateTime> completedDates;
  int streak;
  DateTime createdAt;
  DateTime updatedAt;
}
```

### Journal Entry Model

```dart
class JournalEntry {
  String id;
  String title;
  String content;
  String moodEmoji; // 😄 😐 😢 😡 😴
  DateTime date;
  List<String> tags;
  DateTime createdAt;
  DateTime updatedAt;
}
```

### Finance Entry Model

```dart
class FinanceEntry {
  String id;
  String title;
  double amount;
  String type; // 'income' or 'expense'
  String category;
  DateTime date;
  DateTime createdAt;
  DateTime updatedAt;
}
```

## State Management

The app uses Riverpod for state management with the following providers:

- `taskProvider`: Manages task CRUD operations and filtering
- `habitProvider`: Handles habit tracking and streak calculations
- `journalProvider`: Manages journal entries and mood tracking
- `financeProvider`: Handles financial data and analytics

## Local Storage

All data is stored locally using Hive, a lightweight NoSQL database:

- **Tasks Box**: Stores all task data
- **Habits Box**: Stores habit information and completion dates
- **Journal Box**: Stores journal entries and mood data
- **Finance Box**: Stores financial transactions
- **Settings Box**: Stores user preferences and app settings

## Theme & Design

The app features a modern, minimalist design with:

- **Material You Design**: Following the latest Material Design guidelines
- **Dark/Light Theme**: Automatic theme switching based on system preferences
- **Poppins Font**: Clean, readable typography
- **Calming Colors**: Green and blue color palette for productivity focus
- **Responsive Layout**: Adapts to different screen sizes

## Future Enhancements

- [ ] Cloud synchronization
- [ ] Export/Import functionality
- [ ] Advanced analytics and insights
- [ ] Goal setting and tracking
- [ ] Social features and sharing
- [ ] Customizable themes
- [ ] Widget support
- [ ] Voice input for journal entries
- [ ] Integration with calendar apps
- [ ] Budget planning features

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

If you encounter any issues or have questions, please:

1. Check the [Issues](https://github.com/your-repo/lifehub/issues) page
2. Create a new issue with detailed information
3. Contact the development team

---

**LifeHub** - Organize your life, one day at a time! 🚀
