# Gogh to Pieces for iPhone and iPad (native Swift)

A 100% native SwiftUI port of the web jigsaw puzzle in `../src`. It has no
web views and no third-party dependencies, only SwiftUI, UIKit, CoreGraphics
and GameKit.

## Requirements

- Xcode 16 or later (the project uses Xcode 16 folder-synchronized groups)
- iOS / iPadOS 17 or later (iPhone and iPad)

## Running

1. Open `ios/JigsawPuzzle.xcodeproj` in Xcode.
2. Select the **JigsawPuzzle** scheme and an iPhone or iPad simulator, or a connected device.
3. Choose your team under *Signing & Capabilities* (and change the bundle
   identifier if needed). The target already lists the **Game Center** and
   **iCloud** (iCloud Documents, container `iCloud.com.kaloisi.JigsawPuzzle`)
   capabilities in `JigsawPuzzle.entitlements`; with automatic signing Xcode
   registers them for your App ID. If you change the bundle identifier, change
   the iCloud container to match.
4. Press **Run** (⌘R).

The app runs without Game Center too: progress is then only kept on the device.

From the command line:

```bash
xcodebuild build -project ios/JigsawPuzzle.xcodeproj -scheme JigsawPuzzle -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## TestFlight

The app is in App Store Connect under the name "Gogh to Pieces" (bundle ID
`com.kaloisi.JigsawPuzzle`, team `FYJ656JAAY`). App Store Connect assigns the
build number. A build shows up in TestFlight after Apple finishes processing
it, usually in 5–15 minutes.

The **TestFlight** workflow (`.github/workflows/testflight.yml`) uploads a build
on every push to `main` that changes the iOS app. To upload one by hand, use
*Actions → TestFlight → Run workflow* on `main`.

It needs three repository secrets, added under *Settings → Secrets and variables →
Actions*:

| Secret | Value |
| --- | --- |
| `APP_STORE_CONNECT_KEY_ID` | The key's ID |
| `APP_STORE_CONNECT_ISSUER_ID` | The issuer ID shown above the list of keys |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Everything in the `.p8` file, including the BEGIN and END lines |

The key must have the **Admin** role, which Apple requires for cloud signing.

## Features (same as the web version)

- Start screen with difficulty (Easy 75, Normal 150, Hard 250 pieces) and a
  carousel to pick the painting.
- Paintings listed by the same image service as the web app
  (`https://puzzle.white-hat-de0d.workers.dev/all`).
- Painter, type and board state (not started, in progress or completed, at the
  selected difficulty) menus above the carousel (iOS only) that filter it. The
  choices and the difficulty are remembered on the device. The painter and type menus
  list only choices that have more than one painting with the other filters applied. The
  categories come from the same list and are stored for offline use.
- A painting is downloaded when it is first played and then kept for offline play. The
  About screen can download all of them, after showing the size. Until then the carousel
  uses small thumbnails.
- Classic tab/blank jigsaw pieces scattered and randomly rotated in 15° steps.
- Pieces snap together (within 20 pt and 15°) into groups, with chain reactions.
- Timer with pause/resume. The timer also pauses when the app goes to the background.
- Zoom in, zoom out and reset, plus a reference image on Easy and Normal that can be
  zoomed and panned; the timer waits while it is open.
- A completion screen when every piece is joined, with your best time and **Play Again**.

## Saved games and Game Center

Progress on every puzzle (each painting and difficulty) is saved automatically:
piece positions, rotations, joined groups, the timer and your best time.

- Each save is written to a JSON file in the app's Application Support folder
  first, so saving works offline and without a Game Center account.
- When the player is signed in to Game Center, saves are also stored as
  **Game Center saved games** (`GKSavedGame`, one per puzzle, named
  `puzzle-<hash of the image URL>-<difficulty>`). That lets you start a puzzle on an iPad
  and finish it on an iPhone. Pieces come back exactly where they were. On a
  screen of another size or orientation the whole arrangement is scaled to it, and
  the view starts zoomed out if some pieces are outside the screen.
- Routine saves (after each move) upload after 10 seconds; pausing, leaving a
  puzzle, finishing it or sending the app to the background uploads right away.
- At launch, and when a puzzle opens (waiting at most 6 seconds), local saves
  are reconciled with Game Center. The most recently saved version of a puzzle
  wins, conflicting versions from two devices are resolved the same way, and
  the best time is the fastest one from any device.
- The start screen marks paintings that are in progress or completed (for the
  selected difficulty), and the button changes to **Resume** or **View**. The Game Center access point is
  shown in the top-left corner of the start screen.

Game Center saved games are stored in the player's iCloud, so they need
iCloud Drive to be turned on for the device.

## Picture credits

The About screen (info button on the start screen) credits the pictures and links each
to its Wikimedia Commons page. Almost all are public domain or CC0. Photos under a
license that requires credit are listed in `Model/PaintingCredit.swift`: before adding
a painting to the database, read the license on its file page and add it there if needed.

## Rewards

Every painter, and every type with 3 or more paintings, has three rewards: Easy, Normal
and Hard. A reward is earned by finishing all the category's paintings at that level or a
harder one, and stays earned when paintings are added. The trophy button on the start
screen lists them. The background of the start screen is a jigsaw puzzle with one piece
per category. It shows the rewards for the selected level: an earned one adds the
picture, always in the same place for a given screen size, with a bronze (Easy), silver
(Normal) or gold (Hard) edge.

Rewards are worked out from the saved puzzles and the painting list
(`Model/RewardCategory.swift`) and stored on the device and in iCloud's key-value store
(`Persistence/RewardStore.swift`), so they don't need Game Center. When there is a new
painter, or another type reaches 3 paintings, add its picture (512 × 512 JPEG) to
`JigsawPuzzle/Rewards`.

They replace Game Center achievements, which didn't look at the level. A completed
achievement becomes the reward for Normal (and Easy). The app no longer reports
achievements, but still reads them at launch to move them over. Once every device has
run this version, delete them in App Store Connect, and then
`migrateGameCenterAchievements` can go. Don't add them to an app version: an achievement
that has been released can't be deleted.

## iPhone

The same app runs on iPhone in portrait and landscape. On iPhone the start
screen uses a narrower card and smaller carousel thumbnails, and the in-game buttons, completion card
and reference image use smaller sizes and margins. Pinch to zoom in for the
250-piece puzzles.

## Touch controls

| Action | Gesture |
| --- | --- |
| Select / move a piece or group | Touch and drag it |
| Rotate the selected piece | Drag the round handle above it, twist with two fingers, or use the ↺ / ↻ buttons (45° steps) |
| Pan the board | Drag empty space |
| Zoom | Pinch, or use the + / − buttons |
| Deselect | Tap empty space |
| Select several pieces | Turn on the checklist button, then tap pieces. Dragging any selected piece moves them all |

When you finish a rotation within 10° of a right angle, it snaps to that angle, as on the web.

## Code layout

```
JigsawPuzzle/
  JigsawPuzzleApp.swift      App entry point and root navigation
  Model/
    Geometry.swift           Point/angle helpers
    PuzzleGenerator.swift    Grid + bezier tab/blank piece outlines (CGPath)
    PuzzleState.swift        Entities, selection, hit testing, snapping rules
    PuzzleGame.swift         @Observable view model: loading, zoom/pan, timer, gestures
    GameConfig.swift         Difficulty and image URL
  Persistence/
    SavedPuzzle.swift        Codable saved game (pieces, groups, timer, best time)
    GameStore.swift          Local save files + Game Center sign-in and saved-game sync
  Rendering/
    SpriteRenderer.swift     Pre-renders each piece/group into a bitmap
  Views/
    StartScreenView.swift    Difficulty + image carousel
    PuzzleBoardView.swift    Board, gestures and HUD overlays
    PieceSpriteView.swift    Piece drawing, selection outline and rotation handle
    Theme.swift              Colors and button styles
```

Each piece, and each merged group, is rendered once into a clipped bitmap.
After that, moving and rotating pieces only changes view transforms. One
gesture surface covers the board, and touches are matched against the exact
piece outlines.
