# College Planner

A Windows desktop app for keeping a college year in one place: classes, exams, homework, grades and lesson files. Built with Flutter and Dart, with no plugins and no account. Everything is stored on your own computer.

![Home](docs/home.png)

## What it does

- **Home**: today's three class sessions with live countdowns, the next exam, and what is due.
- **Schedule**: a weekly timetable, Sunday to Thursday.
- **To-Do and Exams**: tasks with due dates, and quizzes, midterms and finals that are colored by type and can be checked off.
- **Grades**: enter your coursework marks out of 50 and pick your final grade. The app calculates the lowest final exam mark that gives you that grade.
- **Average**: the cumulative average for each stage on the Bologna scale, weighted by units.
- **Lessons**: notes with attached files.
- **Calendar**: open any day to see its classes, exams and tasks.
- **Courses**: keep each term separate and switch between them.
- **Guide**: the Iraqi Bologna system explained in English.
- **Settings**: themes, fonts, backup and restore.

## Build it

You need Windows, the [Flutter SDK](https://docs.flutter.dev/get-started/install/windows) and Visual Studio with the "Desktop development with C++" workload.

```
flutter pub get
flutter run -d windows
flutter build windows --release
```

The finished app is in `build\windows\x64\runner\Release`. Keep the whole folder together, because the `.exe` needs the files next to it.

Run the tests with `flutter test`.

## Your data

The app saves to `%APPDATA%\College Planner`. The first start fills it with sample subjects so you can look around. Use **Settings → Clear everything** to start empty.

## Fonts

Pixelify Sans and Silkscreen are included under the SIL Open Font License. The license texts are in `assets/fonts`.
