# REP.EXE

REP.EXE turns gym attendance into character progression. Log or undo a workout in the native iPhone app or directly on its large Home Screen widget. Both use the same offline history, weekly goals and twelve-week heatmap.

## Native iOS · v2.2.0

Open [REP.xcodeproj](native/REP/REP.xcodeproj) in Xcode, select the shared **REP** scheme and run on iOS 17 or later. See the [native guide](native/REP/README.md) for device signing, widget setup, Scriptable import and tests.

- Build [routines](native/REP/Screenshots/Routines.png) and check off exercises in an [active workout](native/REP/Screenshots/ActiveWorkout.png) that survives closing the app.
- Record optional [sets, weights and repetitions](native/REP/Screenshots/SetsExpanded.png) in kg or lb. See your previous sets, [load records and exercise history](native/REP/Screenshots/ExerciseHistory.png).
- Review or correct past days in the [workout journal](native/REP/Screenshots/Journal.png).
- Each of the six flame stages has its own [pixel landscape](native/REP/Screenshots/Environments.png).
- Logging a workout animates the XP bar and flame. Weekly bonuses and level-ups share one award message.
- New flame stages get a skippable reveal. Tap the flame to replay unlocked stages or inspect the [achievement collection](native/REP/Screenshots/Collection.png).
- Six original collectibles appear in the app and [widget](native/REP/Screenshots/Home.png). Unlocks earned on the widget wait for the app to present them.

See the [changelog](CHANGELOG.md) for release details.

## Original Scriptable edition

The original medium widget runs offline in Scriptable. The instructions below apply to that edition.

### Install on iPhone

1. Install [Scriptable](https://scriptable.app/) on the iPhone.
2. Open [dist/REP.EXE.js](dist/REP.EXE.js) as plain text. Transfer the complete contents to the iPhone using Universal Clipboard or a text file.
3. In Scriptable, tap **+**, name the script **REP.EXE**, paste the JavaScript and save it. Run it with the play button.
4. Choose **Preview widget** to check the medium layout. You can cancel the menu without logging anything.
5. Long-press an empty area on the Home Screen, open the widget gallery and search for **Scriptable**. Add the medium rectangle.
6. Long-press the new widget, choose **Edit Widget** and select **REP.EXE** as the script. Leave the parameter blank. Choose **Run Script** for interaction if offered.

For updates, replace the script contents with the new build. All copies use the same local progress files.

### Use it

- **Log workout** records today once. The confirmation shows the XP change and new badges. After logging, **Undo today’s workout** replaces Log. Undo takes effect when selected and is available until local midnight.
- **Weekly goal** sets 1–7 days, with 4 as the default. The change applies this week unless you earned its bonus already. Then it starts next Monday. A lower goal can earn a bonus immediately.
- **Achievements** lists all six badges and their requirements. The small symbols on the widget brighten as you unlock them.
- **Preview widget** shows current saved progress. Use this if the Home Screen still shows an earlier snapshot.

Each workout earns 100 XP. The first time you reach your weekly goal you earn another 200 XP. Every 500 XP adds a level, starting at level 1. The bar shows progress within your level. Open the menu for lifetime XP.

Each heatmap column is a week, Monday at the top and Sunday at the bottom. The rightmost column is this week. Filled sage squares are workouts, the outline marks an unlogged today and the darkest squares are future dates. Streaks count successful weeks. An unfinished week keeps the previous streak alive until Sunday ends.

### Refresh and data

The widget uses [Scriptable’s script URL](https://scriptable.app/docs/reference/urlscheme/) to open the app. Tapping anywhere opens the menu. No workout is recorded until you select Log. The widget requests a refresh after 15 minutes or at the next local midnight, whichever comes first. [iOS controls refresh timing](https://scriptable.app/docs/reference/listwidget/), so the Home Screen can lag behind a save.

Progress lives in Scriptable’s local Library in `rep-exe-0.json` and `rep-exe-1.json`. The newest valid snapshot wins. Recovery from a damaged latest file can lose the most recent edit. There is no cross-device sync or external backup. Deleting Scriptable can erase progress. Dates follow the device calendar when logged and stay fixed when travelling.

### Develop

Use Node.js 22 and npm 10. No packages need installing.

```sh
npm run build
npm test
```

The build writes a standalone [dist/REP.EXE.js](dist/REP.EXE.js). Edit the modules in [src](src), then rebuild. Tests rebuild first and use Node’s built-in test runner. The bundle test uses simulated Scriptable APIs. See [SPEC.md](SPEC.md) for design decisions.

### iPhone verification

- Check for clipping on the medium Home Screen widget and in **Preview widget**. Check the heatmap, badge contrast and text with your display settings.
- Tap the widget and confirm it opens the intended script. On a fresh install, set the target to one day, log once and expect 300 XP and a one-week streak.
- Close and reopen Scriptable. Check that today offers Undo, then undo and verify 0 XP, no filled squares and no unlocked badges. Restore the four-day goal.
- Check that the Home Screen catches up after a save and after local midnight. The app preview reads the latest data immediately.
