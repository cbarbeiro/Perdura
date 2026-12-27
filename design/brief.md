# Design brief: Perdura

Written 2026-12-26. The user handed the design decisions over; each one is here with its reason.

## The app in one sentence

Perdura tells someone what is still under warranty, what runs out next, and hands them the receipt when the shop asks for it.

## Character

- **Three words:** dependable, papery, calm.
- **It is not:** a ledger, a list of settings, or an app that raises alarms.
- **Signature element:** the slip. It is a strip of receipt paper with the torn edge of the app's own logo. A warranty is printed on it in the type of a till receipt, and the time that has passed is torn off its strip: what is left is what is still covered.

## Screens

| Screen | Its one job | Hero | Main action | What was left out, and why |
|---|---|---|---|---|
| List | Say what ends next, and when | The slip with the time left, up to twice the size of anything else | Add a purchase (bottom bar) | The app's name as the largest text: it says nothing about the day. The arrows on the rows: the whole card is pressed. A second entry for the purchase on the slip: the slip is that purchase, it opens it, and the rows below hold the others |
| List, filtered | The same for one area | The slip for that area | The same | Nothing |
| List, searching | Find one receipt | The rows found | Open one | The slip: who searches has already asked the question |
| Empty library | Explain the app and start | The logo's receipt | Add a purchase, full width, at the bottom | The search field and the areas: there is nothing to find yet |
| One purchase | Say whether the shop still has to repair it, then show the proof | The slip | Edit (top) | The start of the warranty beside its end: the day it was bought or delivered is in the details below |
| Form | Get the receipt in with the least typing | The first way in: the invoice's code, or the camera | Save (top) | Nothing. A footer now says why Save is off |
| Settings, areas, area | Change one thing and leave | None, on purpose: a quiet form | Done or Save | Nothing |
| Backup | Save the code, then make the file | The recovery code, once shown, on a slip: it is a thing to keep on paper | Make a backup | Nothing |
| Locked | Hide everything, then let the owner in | The logo's receipt | Unlock, full width, at the bottom | Nothing |
| Receipts that cannot be opened | Say that nothing is lost, and what to do | The sentence | Try again | Nothing |

The slip has three states. **Something ends within 30 days:** amber mark and strip. **Nothing does:** white on teal, and it says until when. **No warranty is running:** a grey slip, small ("Nothing under warranty"). The mark and the words say it too, never the colour alone.

## Tokens

Colours are in the asset catalogue, everything else in `Theme.swift`.

| Name | Light | Dark | Used for |
|---|---|---|---|
| Canvas | `#EDF3F1` | `#0A1211` | Behind everything. A neutral with a little of the logo's teal in it |
| Surface | `#FFFFFF` | `#16211F` | Cards and rows |
| Slip | `#0B5C58` | `#0F4F4B` | The slip, and the area or symbol that is chosen. The dark end of the logo |
| QuietSlip | `#DCE6E3` | `#1F2C2A` | The slip when no warranty is running |
| SlipWarning | `#FFC65C` | `#FFC65C` | On the slip: ends within 30 days |
| Warning | `#8F5400` | `#FFC65C` | The same outside the slip, and anything that needs attention |
| AccentColor | `#0F766E` | `#2DD4BF` | What can be pressed, and the time left in a row. Unchanged |
| AccentSoft | `#DCF0EC` | `#143330` | Behind a symbol, and the part of a strip that is gone |
| Quiet | `#52625F` | `#9DB0AC` | Second lines, the notes under a form's groups, chosen values, and the sentence when a search finds nothing. The system's grey is too faint for all of these |
| Danger | `#B3261E` | `#FF8A80` | Deleting, and a value that is wrong |
| `Theme.buttonFill` | `#0F766E` | `#0F766E` | The one filled button of a screen, in white letters. One value for both, because iOS writes in white on the buttons of its bars, and white on the light accent of dark mode has a contrast of only 1.86 |

- **Type:** the system's, so that it follows the user's text size. The slip's number, and the recovery code, are in its monospaced design: a till prints them so. At most four sizes and two weights (regular and semibold) on a screen: number, title 3, headline or body, subheadline.
- **Space:** 4, 8, 12, 16, 24. One margin of 16 at both sides, that everything lines up with. Inside a form's cards the text starts 20 further in, as iOS does, and the headers and notes start there too.
- **Corners:** 20 for cards and slips, 12 for photos in them, capsules for buttons and areas.
- **Tear:** the logo's teeth, 3 to every 4 of width, 8 high on a slip.
- **Depth:** none. Cards stand out by their colour, in light and in dark. The one exception is a thin line around the photo of a receipt, because white paper is lost on the light canvas.
- **Motion:** 0.2 s for a press, 0.35 s when the list changes. With Reduce Motion the change is immediate.
- **Haptics:** one, when a purchase is saved. The copied code keeps the one it had.

## Voice

Short, factual, never alarming: "Ends on 14 Jan 2027", not "Hurry". English and European Portuguese (1990 agreement), formal ("os seus recibos"), and "a Perdura" is feminine, as before.

## Learned from elsewhere

Principles only: money apps put the one number that matters first and let the rest be quiet; good assistants use a warm neutral and a lot of room. No colour, shape, picture, wording or layout was taken from another product.

## Decisions a reader may question

- **The slip is the purchase that ends next, not a summary of it.** It opens that purchase, and the rows below hold only the others. Two entries for one thing would make the list look longer than it is. While searching there is no slip, and every purchase found is a row.
- **The areas stay above the slip,** because choosing one changes the slip too.
- **Days up to 90, then whole months, rounded down.** "21 months" can be pictured, "647 days" cannot; rounding down never promises more than there is. The exact day is always beside it.
- **Symbols without a photo share one tint.** A colour for each area would compete with the only colour that carries news, amber.
- **Forms stay the system's forms,** on our canvas: people know how they work.
- **The shop, the price and the photo are not on the slip.** Every other row has them, and the slip had them when it was a row. They are one press away, and without them the time left is read first, also on a small iPhone.
- **A name is written out under the title bar only when the bar would cut it, or when the text is so large that the name would not fit there at that size.** The bar's own title does not grow with the text, so whoever needs large letters reads the name below it. Otherwise it would be on the screen twice.
- **Dates look like those in the date pickers** ("1 Mar 2029", "01/03/2029"), so that one day is not written in two ways on the same form.
- **On its side, the iPhone shows the logo's receipt and the words together, in the middle.** Pushed to both ends they looked like two unrelated things. On the slip the day stands beside the number, so that both are above the search bar.
- **One quiet message of our own** for a search without a result, an empty area, a photo that is gone and a camera that does not work: a symbol, what happened, what can be done. The system's ready-made screen uses a grey that is too faint on our canvas and a title heavier than ours.
- **The search bar has a firm edge under it.** With the usual soft one, large text showed through the bar and neither could be read.

## Open points

- Accepted: in the largest text a date can break over two lines. There, a long shop is cut in its field while it is edited, and whole on the purchase's screen; the chosen area stands slightly further in than the other values, as iOS draws a menu. The hint in an empty field keeps the system's grey, except for the name, which has no other title.
- When the receipts come from a newer version, the only button is "Try again", which cannot help until the app is updated. Taking it away changes what the app does, so the user decides.
- How the slip reads in sunlight, and how the three ways in look on an iPhone, where the scanner exists: only a real iPhone shows that.
