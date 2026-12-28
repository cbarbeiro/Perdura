# Perdura

<img src="Perdura/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Perdura's logo: a letter P torn off like a receipt, with a tick" width="96">

Keeps receipts and warranties on the iPhone, in private, and reminds you before a warranty ends. In European Portuguese or English, following the iPhone's language.

| | |
|---|---|
| Bundle identifier | `com.cbarbeiro.perdura` |
| Minimum iOS | 26.0 |
| Devices | iPhone, portrait and landscape |
| App target | `Perdura` (SwiftUI) |
| Test targets | `PerduraTests` (unit tests, Swift Testing), `PerduraUITests` (screen tests, XCTest) |
| Packages | none |
| Repository | `github.com/cbarbeiro/Perdura`, this folder only; built and tested from the Developer-iOS project it sits in |

## What it does

- **Add a purchase:** scan the QR code of a Portuguese invoice (date, total, invoice number, ATCUD and the shop's tax number), photograph the receipt or choose a photo. Everything can be typed by hand; only the name is needed.
- **Find it:** search, the user's own areas, and sections for warranties ending soon, covered and expired.
- **Warranty:** 3 years from delivery unless changed. Reminders come 30 and 7 days before the end, at 10:00.
- **Backup:** one encrypted file, saved where the user chooses, opened with a recovery code the app creates.

The 3 years are the legal warranty of new movable goods in Portugal, counted from delivery; used goods can have 18 months by agreement ([gov.pt](https://www.gov.pt/guias/garantia-de-produtos-comprados-em-portugal)). The app shows this as a starting point, and the user can always change the end.

## Layout

```
apps/Perdura/
├── Perdura.xcodeproj/   # project and shared scheme; changed only in Xcode, by the user (exceptions below)
├── Perdura/
│   ├── Model/           # days, warranties, purchases, areas, prices
│   ├── Capture/         # invoice codes and photo preparation
│   ├── Storage/         # the library: one list and its photos
│   ├── Backup/          # the encrypted file and its recovery code
│   ├── Lock/            # Face ID and the screen that covers the app
│   ├── Reminders/       # which notifications come, and when
│   ├── Views/           # the screens; Views/Slip/ holds the torn slip they share
│   ├── Theme.swift      # sizes, spacing and timings; the colours are in Assets.xcassets
│   ├── PreviewData/     # made-up purchases, in debug builds only
│   └── *.xcstrings      # the Portuguese and English texts
├── PerduraTests/        # the unit tests; ScreenTests also saves a picture of each screen
├── PerduraUITests/      # taps through the main flows, as a user would, and Xcode's accessibility audit
├── design/              # brief.md: what each screen is for, and why it looks as it does;
│                        # make-app-icon.py draws the logo: the app icon in light, dark and tinted
└── qa/                  # test-plan.md: what has to work, and how we know
```

The three source folders are kept in step with the disk by Xcode: a Swift file saved in one of them joins its target without any change to the project file.

**Exceptions for the project file:** on 2026-12-26 Jarvis changed it three times, each with the user's approval: the two permission texts (camera and Face ID), the app's new name, and the `PerduraUITests` target with its line in the scheme.

## Build and test

From the Developer-iOS project folder, through the project's wrapper (`execution/ios-build.sh`), approved by the user for each run or for a whole job in Jarvis:

| Subcommand | What it does |
|---|---|
| `build Perdura` | Builds the app for the iOS Simulator |
| `test Perdura` | Builds the app and runs its tests in the iOS Simulator |
| `run Perdura` | Builds, installs and starts the app in the iOS Simulator |
| `install Perdura` | Builds and signs a debug version, installs it on the iPhone connected by cable and starts it. The wrapper gives the signing team itself; the project names none |

`test` leaves pictures of the screens in `.tmp/ios-build/Perdura/screens/`: each in light, dark, large text and on a small iPhone, the main ones also in Portuguese and at the largest text size, and some on their side or scrolled to the end. Look at them after a change to a screen: the tests only prove that each was drawn, not that it looks right. The code scanner and the document camera are not among them, since the Simulator has no camera.

The screen tests start the app with the argument `-screen-tests`, which shows made-up purchases from a temporary folder, leaves the lock off and shows the recovery code without asking for its owner. That switch, like the one for the unit tests, is compiled only into debug builds for the Simulator: an app on an iPhone has neither, whatever its build. Not covered by them: the lock itself, the question before the recovery code, the camera, choosing a photo, and making or restoring a backup file.

## Security and privacy

- **No network:** no networking code, account, analytics or package.
- **Files:** the list and the photos use the iPhone's complete file protection, so they cannot be read while it is locked. They are part of the iPhone's own backup.
- **Lock:** the app asks for Face ID, or the passcode, each time it comes back from the background, and covers its contents in the app switcher. Without a passcode on the iPhone it opens with a warning.
- **Invoice codes:** treated as untrusted. Only the expected fields are accepted, with limits on size and form; links are never opened, and the buyer's tax number is dropped while reading.
- **Photos:** redrawn before they are saved, which removes the place, time and camera.
- **Reminders:** never name the purchase, since they show on the lock screen.
- **Backup:** AES-256-GCM, with a key made from a 125-bit random code (HKDF-SHA256). Each part is bound to its position, so a changed, missing or moved part is refused. The code stays in this iPhone's keychain and never moves to another; whoever loses it cannot open the backup. Showing it asks for Face ID or the passcode again, since it opens every backup; without a passcode on the iPhone it shows at once. "I have saved this code" can be changed only while the code is shown, because with it off a restore replaces the code with the one that opened the backup. The code stays in the keychain when the app is removed, on purpose: a new installation on the same iPhone finds it, and no other app can read it.

`Perdura/PrivacyInfo.xcprivacy` declares that the app collects nothing, and why it uses its own settings. Update it in the same change that makes the app collect data or call an API that needs a declared reason.

## Third-party material

None. The logo is our own work, drawn by `design/make-app-icon.py`; the symbols on the screens are Apple's SF Symbols, used through the system.

## Known limits

- A form left open while the app is locked stays as it was. If iOS ends the app meanwhile, what was typed and photographed but not saved is lost.
- A photo of a receipt shows whatever is printed on it, the buyer's tax number included. The app says so in its settings.
- Restoring a backup when the stored list cannot be read replaces it, photos included, after a confirmation.
- iOS holds a limited number of notices for each app, so only the 60 soonest reminders are handed to it. The rest follow when the app is opened, which matters from about 30 purchases with a warranty.
- A backup stops if a photo exists but cannot be read, on purpose: while the iPhone is locked none can be, and a backup without them would look complete.
- Credit notes are refused by the code reader. Other documents with an invoice's code are read as purchases.
- File protection, Face ID, the app switcher and the live camera can only be proven on an iPhone, not in the Simulator.

## Not done yet

The design (`design/brief.md`), the quality check (`qa/test-plan.md`) and the security check were finished in the Simulator on 2026-12-27. What is left needs an iPhone, in this order:

1. **On a real iPhone** (steps Q-41 to Q-49 and Q-51 of the test plan): the locked files, Face ID, the app switcher, the live camera and scanner, a reminder, VoiceOver, a backup saved and restored, the recovery code, and the slip in sunlight. Q-41 to Q-46 and Q-51 come before any real receipt is trusted to the app.
2. **Trial with real receipts:** the QR form comes from secondary sources, so it needs checking on real invoices. Try 10 receipts: at least 9 codes read, each purchase saved in under 15 seconds.

The build script accepts the app for the iPhone since 2026-12-26; no install had been tried by 2026-12-28.

**Before any release:** check App Store Connect and trademarks for the name.

**Ideas for later:** repairs (6 more months of warranty each), tags, PDF export, contracts with a lock-in period, the App Store.
