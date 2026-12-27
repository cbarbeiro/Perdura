# Perdura: test plan

What has to work, and how we know. IDs never change and are never reused. Results are in the reports, not here.

**What the user does with the app:**

- Keeps the receipt of something with a warranty, with as little typing as possible.
- Sees what is still covered and what ends next, and is reminded before it ends.
- Finds the receipt when the shop asks for it.
- Keeps a backup that nobody else can open, and gets everything back from it.

Unit tests are in `PerduraTests/`, taps in `PerduraUITests/`; pictures are drawn by `ScreenTests.swift` into `.tmp/ios-build/Perdura/screens/`.

| ID | Case | Expected | Priority | How | Where |
|---|---|---|---|---|---|
| Q-01 | First launch, nothing saved | What the app does, and one button to start | P1 | unit, picture | `startsWithAreasAndNothingElse`, `empty-*` |
| Q-02 | Add a purchase by hand | Saved with its shop and price, and found again; Save is off without a name, and the form says why | P1 | UI test, unit, picture | `testAddingAPurchase`, `needsOnlyAName`, `form-new-*` |
| Q-03 | Leave a form half filled in | Asks before anything typed is lost | P1 | UI test | `testDiscardingANewPurchase` |
| Q-04 | Edit a purchase | Only what was changed changes | P1 | UI test, unit | `testEditingAPurchase`, `editingChangesOnlyWhatWasChanged` |
| Q-05 | Delete a purchase | Asks first; it goes with its photos, and nothing else does | P1 | UI test, unit | `testDeletingAPurchase`, `deletesAPurchaseWithItsPhotos` |
| Q-06 | What ends next | On the slip, first in the list, once only; it opens that purchase | P1 | UI test, unit, picture | `testOpeningTheWarrantyThatEndsNext`, `takesTheNextToEndOutOfTheList`, `list-*` |
| Q-07 | Covered, ending, last day, expired, no warranty | Each says so in words, with the right day | P1 | unit, picture | `changesStatusOnTheRightDays`, `detail-*` |
| Q-08 | The time left | Days up to 90, then whole months, never more than there is | P1 | unit | `countsDaysToTheEndAndThenWholeMonths`, `countsWholeMonths`, `knowsWhichShareIsLeft` |
| Q-09 | Reminders | 30 and 7 days before, at 10:00; none for what has passed or has no warranty | P1 | unit | `comeThirtyAndSevenDaysBefore`, `leaveOutWhatHasPassed`, `skipPurchasesWithoutAWarranty` |
| Q-10 | An invoice's code is read | Date, total, number and shop are filled in; what the user typed stays | P1 | unit, picture | `theCodeFillsInOnlyWhatIsEmpty`, `aCodeNeverMovesADateTheUserSet`, `aPhotoOfTheInvoiceFillsInTheForm`, `form-whole-*` |
| Q-11 | The stored list is damaged, or from a newer version | Said plainly; nothing is written over; from a newer version, no button that cannot help | P1 | unit, picture | `neverWritesOverAListItCannotRead`, `refusesAListFromALaterVersion`, `failure-*` |
| Q-12 | A save fails | The earlier list is whole | P1 | unit | `aFailedSaveChangesNothing`, `neverStoresAListItCouldNotReadBack` |
| Q-13 | Make a backup and restore it | Everything comes back, on the same iPhone and on a new one | P1 | unit | `bringsEverythingBack`, `restoresOnTheSamePhoneWithoutAskingForTheCode`, `movesToANewPhoneWithTheTypedCode` |
| Q-14 | A backup before the code is saved | Not possible | P1 | UI test, unit, picture | `testBackupWaitsForTheRecoveryCode`, `needsTheCodeSavedFirst`, `backup-*` |
| Q-15 | A restore that fails or is cut off | The receipts are as they were | P1 | unit | `recoversFromARestoreCutOffHalfway`, `aRestoreThatCannotBeReadLeavesTheLibraryAlone`, `aRestoreWithoutAllItsPhotosLeavesTheLibraryAlone` |
| Q-16 | The lock | Locked at the start and after the background; opens only for the owner | P1 | unit, picture | `AppLockTests`, `locked-*` |
| Q-17 | The largest text size | Everything readable, every action reachable, by scrolling if need be | P1 | picture | `*-largest-text`; the list, the form, the settings and the backup in one tall picture each, `*-whole-largest-text` |
| Q-18 | The end of the list, the details and the form | The last line comes out from behind the bars | P1 | picture | `list-end-*`, `detail-end-*`, `form-end-*` |
| Q-19 | One area, and an area with nothing in it | Only its purchases, with its own slip; or one sentence | P2 | UI test, unit, picture | `testChoosingAnArea`, `showsOneArea`, `list-area-*` |
| Q-20 | Search | By name, shop, notes or number, without accents; every hit is a row; no result says so | P2 | UI test, unit, picture | `testSearching`, `searchesWithoutAccentsOrCapitals`, `list-search-*`, `list-no-result-*` |
| Q-21 | Nothing ends soon; nothing is covered; one purchase only | A calm slip; a grey one; no empty group | P2 | unit, picture | `takesTheFirstCoveredWhenNothingEndsSoon`, `hasNoNextWithoutAWarrantyRunning`, `list-calm-*`, `list-nothing-covered-*`, `list-one-*` |
| Q-22 | The longest realistic texts | Nothing cut without a way to read it | P2 | picture | `list-long-*`, `detail-whole-*` |
| Q-23 | 250 purchases | The list opens and scrolls to its end | P2 | picture | `list-many-light` |
| Q-24 | A price typed in any usual form, or a wrong one | Read correctly, or said to be wrong and not lost | P2 | unit, picture | `PriceTests`, `aWrongPriceIsNotLostSilently`, `form-whole-*` |
| Q-25 | Days: 29 February, end of the month, clock changes, other time zones | The warranty ends on the right day, written as in the date pickers | P2 | unit | `DayTests`, with `isWrittenAsInTheDatePickers` |
| Q-26 | Photos: large, on their side, not a picture, of an absurd size, more than 10 | Scaled, turned, refused, refused, stopped at 10 | P2 | unit | `ReceiptImageTests`, with `refusesAPictureWithTooManyPixels` and `refusesAPictureThatClaimsTooManyPixels`; `aBadPhotoIsReportedAndTheOthersStay`, `stopsAtTenPhotos` |
| Q-27 | A photo that is gone | The screen says so | P2 | picture | `photo-missing-*` |
| Q-28 | Areas: add, change, delete | Deleting one keeps its purchases | P2 | UI test, unit, picture | `testAddingAnArea`, `deletingAnAreaKeepsItsPurchases`, `areas-*`, `area-form-*` |
| Q-29 | A wrong recovery code | Said plainly, and it can be typed again | P2 | unit, picture | `movesToANewPhoneWithTheTypedCode`, `restore-code-wrong-*` |
| Q-30 | An iPhone without a passcode | Opens, with a warning, also when there is nothing in it yet | P2 | unit, picture | `opensWithAWarningWithoutAPasscode`, `empty-no-passcode-*`, `list-nothing-covered-*` |
| Q-31 | No camera | Only the ways in that the device has | P2 | picture, by reading | `form-new-photos-only-light`, `CaptureWay.swift:13` |
| Q-32 | Light and dark | Both readable; text at 4.5:1 | P2 | picture, `contrast.py` | `*-light`, `*-dark` |
| Q-33 | A small iPhone | Nothing cut | P2 | picture | `*-small` |
| Q-34 | The iPhone on its side | Everything reachable | P2 | picture | `*-landscape` |
| Q-35 | Portuguese | Every text is there, in European Portuguese, and fits | P2 | unit, picture | `everyTextHasPortuguese`, `*-portuguese` |
| Q-36 | Xcode's accessibility audit | No finding on the list, one area, each row alone, a purchase, the form, the settings and the backup. What is left out, and why, is written in the tests | P2 | UI test | `AccessibilityTests` |
| Q-37 | VoiceOver's names | The slip and each row are one sentence; decoration is silent | P2 | by reading | `NextWarrantyRow.swift:13`, `PurchaseRow.swift:35`, `MessageScreen.swift:26`, `QuietMessage.swift:21` |
| Q-38 | Reduce Motion | The list changes at once | P2 | by reading | `FilledLibraryView.swift:40` |
| Q-39 | The app stays open past midnight | The days left are counted again | P2 | by reading | `PurchaseList.swift:54` |
| Q-40 | The last purchase is deleted while an area is chosen | The empty screen, and the next purchase is seen | P2 | by reading | `PurchaseList.swift:61` |
| Q-50 | Show the recovery code | Only after the iPhone's owner is confirmed again; without a passcode, at once | P1 | unit | `showsTheCodeOnlyToTheOwner` |
| Q-52 | "I have saved this code" while the code is hidden | It cannot be changed, so nobody else can have the code replaced | P1 | UI test | `testTheSavedCodeSwitchWaitsForTheCode` |

## Only on a real iPhone

| ID | Steps for the user | Expected |
|---|---|---|
| Q-41 (P1) | Scan the QR code of a real Portuguese invoice | Date, total, invoice number and ATCUD are right. The shop's tax number is kept but never shown: a second invoice from the same shop fills in its name |
| Q-42 (P1) | Photograph a receipt; choose another from Photos | Both are in the purchase, sharp enough to read |
| Q-43 (P1) | Leave the app and come back; cancel Face ID; try again | It asks each time, stays closed when cancelled, and opens with Unlock |
| Q-44 (P1) | Open the app switcher with a purchase on the screen | Only the cover can be seen |
| Q-45 (P1) | Make a backup to Files, then restore it | "Your receipts are back", with the photos |
| Q-46 (P1) | Refuse the camera, then press the two camera buttons | The reason, and a button to the iPhone's Settings |
| Q-47 (P2) | Save a purchase whose warranty ends in 8 days, and wait for the next day at 10:00 | One notice, that does not say what was bought |
| Q-48 (P2) | Turn VoiceOver on and go through the list, a purchase and the form | Sensible names and order |
| Q-49 (P2) | Look at the slip in sunlight, and at the three ways in on a new purchase | Readable; the first way in is clearly the first |
| Q-51 (P1) | In Settings, Backup, press "Show the recovery code"; cancel Face ID; press it again and confirm | Cancelled, the code stays hidden; confirmed, it shows |

## Left out, and why

- **Choosing a photo, sharing one, and saving or picking a backup file, by taps:** those screens belong to iOS and are not reliable in an automated test. What the app does before and after them has unit tests; the rest is Q-42 and Q-45.
- **Speed and memory, measured:** the wrapper builds for debugging in the Simulator, where the figures mean little. Photos are decoded at the size shown (`ReceiptImage.swift:85`).
- **iPad:** the app is for iPhone.
