# REP.EXE for iOS · 2.2.0 (3)

Version 2.2 adds a workout journal, reusable routines, resumable workouts, optional set tracking and exercise history. See the [changelog](../../CHANGELOG.md).

Open [REP.xcodeproj](REP.xcodeproj) with Xcode 26.0.1, select **REP**, and run on an iPhone simulator. Both the app and embedded FlameWidget extension target iOS 17 and later. The original Scriptable app remains at the repository root. The native project is tracked directly by the parent repository.

## Playing

Log one workout per local day. Use the same button to undo today's quick log. Tap **This week** to set a goal from one to seven days. Four is the default. Changing a completed goal schedules the new target for next Monday. Tap the flame to view the six evolutions, achievement requirements, lifetime XP and best streak.

The chart runs from Monday through Sunday, with the current week on the right. A bright square is a workout, the outline marks today and the dimmest cells are future days. Each workout gives 100 XP. Reaching the goal gives 200 extra XP once that week. Levels start at 1 and advance every 500 XP. A partially completed week keeps last week's streak alive. Missed weeks end the current streak without taking away XP or achievements. Undo recalculates earned rewards.

Add the large REP.EXE widget using the Home Screen widget gallery. The button logs or undoes attendance directly through a parameterized App Intent. After a detailed workout, the widget shows **Workout saved** and removal requires confirmation in the journal. Other taps launch the app. WidgetKit controls redraws. The extension uses a static cel and requests a timeline at local midnight and following edits. The app animates eight discrete frames per stage while active, with a still frame under Reduce Motion.

After a successful log in the app, the flame surges, the segmented bar fills and a floating award shows the XP earned. Weekly completion and level-ups appear together when they coincide. The landscape changes with the current flame stage.

## Exercise history · V2.2d

Open **Routines → Exercise history** or expand an exercise during a workout and tap **History**. The [history screen](Screenshots/ExerciseHistory.png) shows saved sessions, completed sets, the heaviest checked load and a chart of daily peaks. Dashes indicate missing measurements. Turn **Show new load records** off here to hide the [inline notice](Screenshots/LoadRecord.png).

In the routine editor choose **Reuse exercise** to link a movement to its history. Typing the same name for a new exercise starts a separate history. Renaming an existing exercise keeps the link.

The [previous workout reference](Screenshots/PreviousPerformance.png) uses the most recent checked sets with recorded values. **Copy previous sets** creates unchecked entries. If you already entered anything, you can append or cancel. Loads and records have no effect on XP.

For an isolated simulator preview, launch a Debug build with both `-sampleHistory` and `-performanceDemo`.

## Optional sets · V2.2c

Choose kg or lb in the Routines header. In the routine editor, tap **+ Sets** beside an exercise to plan blank sets, or leave it unplanned. During a workout, use the chevron beside the exercise to [expand its sets](Screenshots/SetsExpanded.png). The exercise checkmark still works without any numbers.

Enter the weight of one dumbbell for paired lifts. REP.EXE never doubles your load. Enter **0** for bodyweight or leave the weight blank if unknown. Use [Next and Done](Screenshots/SetEntry.png) during entry. **Copy last** adds an unchecked set with the previous values. Each set has its own checkmark. The [collapsed checklist](Screenshots/SetsCollapsed.png) counts checked sets.

The [journal](Screenshots/SetHistory.png) retains values and checkmarks even on partial workouts. Units can be changed later. Performance details do not affect XP.

## Routines and active workouts · V2.2b

Open [Routines](Screenshots/Routines.png) in the dashboard header. Choose **New routine**, name it and add your exercises. In the [editor](Screenshots/RoutineEditor.png), tap names to rename, drag the handles to reorder or use the minus controls to remove exercises. Save includes a final name still in the add field. Use the menu beside a routine to duplicate or delete it.

Tap **Start** for an independent [checklist](Screenshots/ActiveWorkout.png). Tap an exercise to check or uncheck it. Adding or removing an exercise here affects only this workout. Every checklist change saves locally. **Minimize** returns to the dashboard, where **Resume workout** reopens the checklist even after relaunch. Discarding clears the checklist and retains any separate quick log.

**Finish workout** saves the [checklist in history](Screenshots/RoutineHistory.png) on the local date you finish, even after midnight. You can confirm a partial workout for the same credit. A quick log or another completed routine on that date already counts for attendance, so additional checklists earn no extra XP. Use **View workout** or the heatmap to review details. Removing that day deletes all its checklists after explicit confirmation.

For isolated simulator examples, launch a Debug build with both `-sampleHistory` and `-routineDemo`. These samples reset at launch.

## Workout journal · V2.2a

Tap **Last 12 weeks** on the dashboard or choose **Workout history** in the menu. The [monthly calendar](Screenshots/Journal.png) starts on Monday. Filled squares mark workouts, an underline marks today and an outline marks your selection. Use the arrows to browse months or **Today** to return. The counters show the selected month's workouts, lifetime attendance and your longest run of successful weeks.

Select a day to [review the workout](Screenshots/WorkoutDetails.png) and the goal that applied that week. Tap **Add workout** or **Remove workout**, check the [date and XP change](Screenshots/Correction.png), then confirm or cancel. Past corrections update progression silently. Today's entry uses normal logging and undo. Future days are unavailable.

Both native targets read versions 1–4 and save version 4 on the next write. Older native builds cannot read the upgraded file. See [session storage and migration](JOURNAL.md) for details and the planned extension points.

## Achievements

Tap the flame to see the [collection](Screenshots/Collection.png), then select a collectible to [inspect its artwork](Screenshots/AchievementDetail.png). Locked items show progress. For older or imported records, attendance dates come from sorted workouts. Goal, streak and level dates are omitted when earlier goal edits make the exact unlock day uncertain. New unlocks save their local date alongside the workout or goal edit.

The app groups new achievements into [one notice](Screenshots/AchievementUnlock.png) after XP feedback and any evolution reveal. Widget unlocks wait for the app. Undo removes invalid rewards and cancels pending notices. Previously presented achievements stay acknowledged, even after undo and re-logging. Existing rewards and imports are silent. No achievement grants XP. Reduce Motion and VoiceOver use a still notice.

Compare [all six sprites in both states](Screenshots/Achievements.png). Run `node Tools/art.js` to regenerate them. For an isolated Debug simulator preview, launch with `-sampleHistory -achievementDemo` and log once to unlock First Rep, On Target and Ignited together.

## Evolution reveals

A first-time streak milestone plays a short full-screen reveal after the XP feedback. Widget unlocks wait for the next active app session. If several stages were earned while the app was closed, only the latest eligible one plays automatically. A broken streak or an undo can invalidate a pending reveal. Skip dismisses the sequence. Reduce Motion and VoiceOver use a still reveal with a Done button.

Tap the flame and choose a stage with a play icon to replay it. Replay eligibility follows your best streak, including existing and imported history. Ember is the starting stage. Replays never change attendance, XP or the current flame. The optional evolution record in the shared history tracks automatic presentations separately from workout revisions.

To preview the 12-week unlock in a Debug simulator build, launch with **both** `-sampleHistory` and `-evolutionDemo`, then log one workout. The isolated sample resets on launch.

## Bring your Scriptable history

1. Before changing goals or logging in the native app, run [Tools/Export.js](Tools/Export.js) as a separate script in Scriptable. Save the exported JSON in Files.
2. Open the native app and select **… → Import Scriptable JSON**. Review the workout and target counts and confirm. There is no ongoing sync.
3. The importer accepts Scriptable version 1 histories and native versions 2–4. It checks unique workout dates, future entries and Monday goal keys. It refuses to replace existing workouts, goals, routines or an active session. A native version 4 file also brings its routines, unfinished workout, set details and milestone acknowledgements. The app has no export command. Compare totals with Scriptable before retiring the original.

## Install on a physical iPhone

Use iOS 17 or newer for interactive WidgetKit buttons and a version of Xcode that supports the installed iOS version. The project targets iOS 17.0 for both products and was built with Xcode 26.0.1 and the iOS 26 SDK. Keep this checkout's app and widget on the same development team.

1. On the Mac, open Xcode → Settings → Accounts and add your Apple Account. Connect the unlocked iPhone by cable, accept the trust prompts on both devices and wait for it to finish pairing in Window → Devices and Simulators.
2. On the iPhone, enable Settings → Privacy & Security → Developer Mode after pairing. Restart when prompted and confirm Developer Mode. See [Apple’s device setup guide](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).
3. Open `native/REP/REP.xcodeproj`. Select the blue project in the navigator. Under **Targets**, select **REP**, then **Signing & Capabilities**. Enable automatic signing, choose your team and confirm the bundle identifier `com.haimirulhakim.REP`. Repeat for **FlameWidget** with `com.haimirulhakim.REP.FlameWidget`.
4. Check **App Groups** on each target. Both must select `group.com.haimirulhakim.REP`. Add the capability with **+ Capability** if missing. Both targets reference the same `REP.entitlements`. If using another team that cannot register these identifiers, choose unique identifiers, keep the extension ID prefixed by the app ID plus a dot and match the new group in both `REP.entitlements` and `Shared/Store.swift`. A different group uses a different data container.
5. Confirm Xcode shows no signing errors for either product. Check each provisioning profile’s details for the shared group. If one lacks it, fix the team or registration before installing. Removing the entitlement would break synchronization. See [Apple’s App Group guide](https://developer.apple.com/documentation/xcode/configuring-app-groups).
6. Select the **REP** scheme and your paired iPhone as the run destination. Press **⌘R**. The app installs its widget extension automatically. If iOS reports an untrusted developer, trust your own developer identity in Settings → General → VPN & Device Management. Launch REP.EXE once. Import history now if desired, before logging or changing goals.
7. Long-press the Home Screen, select Edit → Add Widget (or **+** on older iOS), find **REP.EXE**, add the large widget and tap Done. Verify today's count and XP against the app. On an unlogged day, log from the widget, check the app, then undo the test entry. Check the reverse direction and reopen the app. Allow time for WidgetKit to redraw.

### Account limits

[Apple’s membership comparison](https://developer.apple.com/support/compare-memberships/) lists Personal Team limits of ten App IDs, three devices and three installed apps per device, with seven-day provisioning. Rebuild and reinstall when the profile expires. The app and extension need distinct IDs. Personal Team availability varies by capability. If Xcode refuses the shared group, use a team authorized for App Groups. App Store and TestFlight distribution require Apple Developer Program membership. A simulator build alone cannot confirm device provisioning.

### Shared storage

Shared/Store.swift holds a lock through the read, validation and atomic file replacement. A stale revision or local date cannot overwrite newer data. Missing shared storage surfaces an error. The app and extension have no independent fallback or server backup. Test data is compiled only into Debug simulator builds and uses a temporary store. The in-app widget preview has no live App Intent.

## Verification

Run from this directory on a Mac with the indicated simulator installed.

```sh
xcodebuild -project REP.xcodeproj -scheme REP -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max,OS=latest' -parallel-testing-enabled NO test
xcodebuild -project REP.xcodeproj -scheme REP -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

The [shared REP scheme](REP.xcodeproj/xcshareddata/xcschemes/REP.xcscheme) includes both test targets and builds the embedded widget. Keep it shared in Xcode’s Manage Schemes. The unsigned Release command checks device compilation and packaging. Use the signing steps above to install on a phone.

Run `node Tools/fixtures.js` after changes to the original JS rules and review the JSON diff. Run `npm test` at the repository root for the original suite. The dashboard UI test uses an isolated temporary store with the Debug simulator argument `-sampleHistory`. Run `node Tools/art.js` with Node 22 to regenerate the included original sprites, landscape and app icon.

On a physical phone verify a fresh install, widget-to-app and app-to-widget updates, rapid repeated taps, relaunch, midnight rollover, reduced motion, tinted widget rendering, and Files import. Check the iOS 17 runtime separately before release.

## Visual review

[Compare all six environments](Screenshots/Environments.png). The native artwork test renders the shared landscape at frame zero and attaches the comparison to the test results. The app moves the particles on the existing flame clock. Reduce Motion and the widget use the still frame.

The [Home Screen widget](Screenshots/Home.png) and [app preview](Screenshots/WidgetPreview.png) use the same layout. The preview uses isolated sample data and a noninteractive label. The actual widget uses the App Group and a live intent. A cached widget snapshot may survive a rebuild. If it looks outdated, first open the installed app and compare the preview. Then remove just the widget and add it back to request a fresh snapshot. Do not delete the app to refresh the widget.

The [portrait dashboard](Screenshots/Dashboard.png), [landscape dashboard](Screenshots/Landscape.png), [bottom of the landscape scroll view](Screenshots/LandscapeEnd.png) and [flame gallery](Screenshots/Collection.png) show the sample history. The workout action sits outside the scroll view. In landscape the lower rows scroll into view above the button.

On the iPhone SE simulator, compare the [logged widget](Screenshots/HomeSELogged.png), [reopened app](Screenshots/RelaunchedSE.png) and [widget after undo](Screenshots/HomeSEUndone.png). To repeat that check, use a dedicated simulator with an empty App Group and run without `-sampleHistory`. Log on the Home Screen, relaunch the app, undo on the Home Screen and check the app again. Then log in the app and check the widget. Restart the simulator and confirm the count and XP survive. In Settings → Accessibility → Motion, enable Reduce Motion and verify the flame stays still, then restore the previous setting.
