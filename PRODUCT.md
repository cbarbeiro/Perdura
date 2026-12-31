# Perdura: product guide

Read this before any work on the app. It holds what the app is for, what was decided and what must not break. What it does and how it is built is in `README.md`, why it looks as it does in `design/brief.md`, and what has to work in `qa/test-plan.md`. Update this page in the same change that makes it wrong.

## What it is for

Perdura tells someone what is still under warranty and what runs out next, and hands them the receipt when the shop asks for it. It keeps private papers for years, so losing one or showing it to somebody else is the worst thing it can do.

## Where it stands (2026-12-31)

- Design, QA and the security check were finished in the Simulator on 2026-12-27. No install on an iPhone had been tried by 2026-12-28.
- **No real receipt is trusted to it yet.** Steps Q-41 to Q-46 and Q-51 of the test plan come first, on a real iPhone; then a trial with 10 real receipts (`README.md` → *Not done yet*).
- European Portuguese and English.
- Called Talao until 2026-12-26. Its history from before is in the Developer-iOS repository.

## Decided, and why

| Decision | Why |
|---|---|
| No network, account, analytics or package | The receipts are private, and nothing in the app needs any of them |
| 3 years of warranty as the starting point, always changeable | The legal warranty of new goods in Portugal; used goods can have less |
| A backup opens only with a recovery code the app makes | A copy of the file alone must be worthless. Whoever loses the code cannot open the backup, on purpose |
| The code stays in this iPhone's keychain, also after the app is removed | It must not travel beside the backup, and a new installation on the same iPhone finds it |
| A backup stops when a photo that is there cannot be read | A backup without it would look complete. A photo the iPhone no longer has is left out, and the app says how many |
| The slip at the top is the purchase that ends next, not a summary | It is the one thing to act on, and it opens that purchase |
| Time left is rounded down | The app never promises more than there is |

## What must not break

- **Saved lists from earlier versions still open.** `LibraryContents`, `Purchase` and `Area` are read by Swift's automatic decoding, so a new field that is not optional makes every earlier list unreadable, even when the field has a default value. Make it optional or decode it by hand, and add a test that reads a list saved in the old form. There is no such test yet: the first change to the stored form adds it. The case names of `Warranty` and the way `Day` is written are part of the saved form too. An older app ignores a field it does not know and drops it at its next save: raise `LibraryContents.currentVersion` when that loss or a misreading would matter.
- **Editing a purchase keeps every field.** The form takes a purchase apart in the `init` of `PurchaseDraft` and builds it again in its `purchase`. A new optional field that is missing in either place still compiles, and is lost each time a purchase is edited. Give the new field a value in `editingChangesOnlyWhatWasChanged` (`PurchaseDraftTests.swift`): that test does not notice a field it does not set.
- **The shop's name comes back for the next invoice.** `Library.shopName(taxID:)` offers the last name saved under an invoice's tax number, so a marketplace typed there is offered for that seller's next invoice too.
- **Earlier backups still open.** They hold the same list. The mark `PERDBKP1`, the key purpose and the layout in `BackupFile.swift` change only together with a new version that still reads the old one.
- **A list that cannot be read is never written over,** and a failed save or restore leaves the earlier one whole.
- **Every file keeps complete protection,** and the contents stay covered in the app switcher.
- **Reminders never name the purchase:** they show on the lock screen.
- **What comes from outside is untrusted:** invoice codes, photos and backup files. The buyer's tax number is dropped while reading, and links are never opened.
- **These names stay:** the bundle identifier `com.cbarbeiro.perdura` (another one installs as an empty app), the keychain name in `RecoveryCodeStore.swift` (another one loses the code) and the folder in `LibraryFiles.live`.

A change to storage, backup, lock, import or reminders needs `ios-cybersec` as well as `ios-qa`.

## Read first

| For a change to | Start with |
|---|---|
| What is stored | `Perdura/Model/Purchase.swift` (the fields there are, and what the search looks at), `Perdura/Storage/LibraryContents.swift`, `LibraryFiles.swift`, then `Perdura/Views/Form/PurchaseDraft.swift` and `PurchaseForm.swift`, and `Perdura/Views/Detail/PurchaseLines.swift`, which shows it. Tests: `LibraryTests.swift`, `PurchaseDraftTests.swift`, `PurchaseGroupsTests.swift` (search), `ScreenTests.swift` |
| Backup and recovery code | `Perdura/Backup/BackupFile.swift`, `BackupModel.swift`, `RecoveryCodeStore.swift` |
| Lock | `Perdura/Lock/AppLock.swift`, `ShieldView.swift` |
| Reading invoices and photos | `Perdura/Capture/FiscalCode.swift`, `ReceiptImage.swift` |
| Warranty dates and reminders | `Perdura/Model/Day.swift`, `Warranty.swift`, `Perdura/Reminders/ReminderPlan.swift` |
| Screens | `design/brief.md`, then `Perdura/Views/` and `Theme.swift` |
| Texts | `Perdura/*.xcstrings`: every text in both languages |
