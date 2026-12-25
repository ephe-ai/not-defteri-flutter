<img src="assets/icon/icon.png" width="96" alt="Not Defteri icon">

# Not Defteri

An offline notes app for Android and iOS, built with Flutter. Notes stay on the phone, and there is no account.

I built it with AI coding tools in a YouTube series, in Turkish. [The final episode](https://www.youtube.com/watch?v=K82I1G_OeMs) walks through the finished app.

[Türkçe README](README.tr.md)

## Features

- Rich text notes with photos, search, pinning and reminders
- Folders with their own color and emoji
- A graph view that shows notes grouped by folder
- 4-digit PIN lock
- Backup and restore as a ZIP file
- Archive and trash
- Light and dark themes, Turkish and English

The PIN locks the app screen. It does not encrypt the notes or the backup file.

## Run it

You need a Flutter version with Dart 3.10.4 or newer, plus Android Studio or Xcode.

```bash
git clone https://github.com/ephe-ai/not-defteri-flutter.git
cd not-defteri-flutter
flutter pub get
flutter run
```

## Code layout

| Folder | What is in it |
| --- | --- |
| `lib/core` | Theme, language, PIN lock, backup and notifications |
| `lib/features/notes/data` | SQLite storage |
| `lib/features/notes/domain` | Note and folder models |
| `lib/features/notes/presentation` | Screens, widgets and BLoC state |
| `lib/l10n` | Turkish and English texts |

## License

[MIT](LICENSE)
