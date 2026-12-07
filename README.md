# Final Prep

A SwiftUI iPad app (iPadOS 17+) for the 9-day Math 1510 final study plan, Mon Dec 7 to Wed Dec 16, 2026. It uses PencilKit and PDFKit and has no third-party dependencies.

## What's in it

- **Day screen** with four phases (Warm-up, Cold attempt, Triage, Error log). Each phase has its own timer you can start, pause and skip. Marking a phase done unlocks the next one, and you can jump back to finished phases.
- **Problem workspace**: the review sheet on the left, scrolled to the problem, and a large PencilKit canvas on the right. **Check against key** stays locked until you tap **Done attempting**.
- **Redo queue** built from your Wrong and Shaky marks, following the schedule's rules (Sunday redoes Mon to Thu, Mon 12/14 redoes Fri to Sun).
- **Mock final** on Tue 12/15: one part of every topic, plus everything still Wrong or Shaky, with 44 to 46 last. Then triage, the error log and the night-before checklist.
- **Exam Day** screen on Wed 12/16.
- Reference tabs: Error log, Toolkit (with flashcards), Point Traps, Calculator 44 to 46, and Exam Day.
- **Share** exports a problem as a PNG. **Share day** exports a PDF of the day's work and error-log entries.
- Everything is saved locally in the app's Documents folder: `state.json` plus one `.drawing` file per canvas.

Schedule data is in `FinalPrep/Model/Schedule.swift`. Reference text (traps, toolkit, tips, checklists) is in `FinalPrep/Model/ReferenceContent.swift`.

## Build

Requires **Xcode 16 or later**, because the project uses folder-synced groups.

```sh
open FinalPrep.xcodeproj
```

Or from the command line, for the Simulator:

```sh
xcodebuild -project FinalPrep.xcodeproj -scheme FinalPrep \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build
```

Use any iPad simulator listed by `xcrun simctl list devices available`.

In the Simulator, the canvas accepts mouse and finger input. On a real iPad, **Settings → Pencil-only drawing** is on by default, so your palm and fingers scroll instead of drawing.

## Install on your iPad with a free Apple ID

1. In Xcode, open **Settings → Accounts**, click **+**, and sign in with your Apple ID.
2. Select the **FinalPrep** target, open **Signing & Capabilities**, keep **Automatically manage signing** on, and set **Team** to *Your Name (Personal Team)*.
3. If Xcode says the bundle identifier is unavailable, change `io.finalprep.ipad` to something unique, such as `io.finalprep.<yourname>`.
4. Connect the iPad by cable and unlock it. Tap **Trust** if it asks.
5. On the iPad, turn on **Settings → Privacy & Security → Developer Mode** and restart when prompted. The option appears after Xcode has seen the device once.
6. Pick the iPad as the run destination in Xcode's toolbar and press **Run** (⌘R).
7. The first launch is blocked until you trust the developer: **Settings → General → VPN & Device Management**, tap your Apple ID, then **Trust**.

With a free Apple ID the app expires after **7 days**. Your saved work stays on the iPad; reconnect and press Run again to renew it. Installing on Dec 7 means it lasts through the final on Dec 16 only if you re-run it once, around Dec 13.
