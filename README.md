# College Planner

## [Download for Windows](https://github.com/GO-S-TY/college-planner/releases/latest/download/College-Planner-Setup.exe)

Open the downloaded file and the app installs itself, with a desktop shortcut. It needs 64-bit Windows 10 or 11 and works without internet. Windows may say the publisher is unknown, because the app is not signed: choose **More info**, then **Run anyway**.

You can also use it in a browser: https://go-s-ty.github.io/college-planner/

A study planner that keeps a college year in one place: classes, exams, homework, grades and lesson files. It is a Windows desktop app, and also runs in a browser on any computer or phone. Built with Flutter and Dart. There is no account, and your data stays on your own device.

![Home](docs/home.png)

## What it does

- **Home**: today's three class sessions with live countdowns, the next exam, and what is due.
- **Schedule**: a weekly timetable, Sunday to Thursday.
- **To-Do and Exams**: tasks with due dates, and quizzes, midterms and finals that are colored by type and can be checked off.
- **Grades**: decide which quizzes, homework, midterms and labs count and how many marks each is worth, for all subjects or one by one. Enter your marks and pick your final grade, and the app calculates the lowest final exam mark that gives you that grade.
- **Average**: the cumulative average for each stage on the Bologna scale, weighted by units.
- **Lessons**: notes with attached files.
- **Calendar**: open any day to see its classes, exams and tasks.
- **Courses**: keep each term separate and switch between them.
- **Guide**: the Iraqi Bologna system explained in English.
- **Settings**: themes, fonts, backup and restore.

## Build it

For the Windows app you need Windows, the [Flutter SDK](https://docs.flutter.dev/get-started/install/windows) and Visual Studio with the "Desktop development with C++" workload.

```
flutter pub get
flutter run -d windows
flutter run -d chrome
flutter build windows --release
```

Publish the website with `powershell -File tool\publish_website.ps1`.

The finished Windows app is in `build\windows\x64\runner\Release`. Keep the whole folder together, because the `.exe` needs the files next to it.

### Desktop app with Electron

The `desktop` folder packs the website into a Windows app that works offline. You need the Flutter SDK and [Node.js](https://nodejs.org).

```
cd desktop
npm install
npm run site
npm start
npm run build
```

`npm run site` builds the website into the app, `npm start` opens it, and `npm run build` makes the installer in `desktop/dist`. Its data is kept separately from the website and the Flutter Windows app; move it with a backup.

Run the tests with `flutter test`.

## Your data

The website saves in your browser, on that device only. Nothing is uploaded, and clearing the browser data deletes it, so download a backup from **Settings** now and then. The Windows app saves to `%APPDATA%\College Planner`. A backup from one opens in the other.

It starts empty: add your subjects, then set up their marks on the Grades page.

## Fonts

Pixelify Sans, Silkscreen, Gelasio and Atkinson Hyperlegible Next are included under the SIL Open Font License. The license texts are in `assets/fonts`.
