# Changelog

## 2.2.0 · Native iOS · Build 3

- **Workout journal.** A monthly calendar shows past workouts, weekly goals and lifetime totals. Add or remove a past day after reviewing its XP change.
- **Routines.** Create, reorder, duplicate and reuse custom exercise lists. An active workout saves every change and resumes after minimizing or closing the app.
- **Sets.** Plan and record optional sets with weight, repetitions and completion, in kg or lb. Performance details do not affect XP.
- **Exercise history.** See the previous sets while training, copy them, and review saved sessions, load records and a chart of daily peaks. Reused exercises share one history across routines.
- **One credit per day.** Finishing a workout after a widget quick log adds its details to the same day without extra XP. The widget cannot undo a detailed workout.

Fixed during release preparation:

- Importing a native history keeps its milestone acknowledgements and unlock dates. Previously these were dropped, so old achievements could be announced again.
- The import confirmation mentions saved routines and an unfinished workout.
- Next, Done, Minimize and similar text buttons have larger touch areas. In landscape, set entry hides the header to leave room above the keyboard.
- The FlameWidget debugging scheme opens the supported large widget.

Histories from 2.0 and 2.1 upgrade on the next save. Earlier versions cannot read the upgraded file. XP, levels, streak rules and achievement requirements are unchanged. The app and widget still require iOS 17 or later.

## 2.1.0 · Native iOS · Build 2

- **Evolving environments.** Six pixel landscapes change with the weekly streak, from Ember’s midnight glow to Eternal’s violet auroras. The large widget uses a still frame.
- **Workout feedback.** A saved workout triggers a flame surge, floating XP, segmented bar animation and haptic feedback. The award includes any weekly bonus and level-up.
- **Flame evolution.** First-time stage unlocks play a skippable reveal. Previously unlocked stages can be replayed from the collection without changing progress.
- **Achievements.** Six original collectibles replace the system icons in the app and widget. The collection shows requirements, progress, enlarged artwork and reliable unlock dates.
- **Celebrations.** Simultaneous achievements share one notice after workout feedback and any flame reveal. Widget unlocks wait for the app. Undo cancels invalid pending rewards, and acknowledged unlocks stay silent. Reduce Motion and VoiceOver use static reveals.

Existing histories remain compatible. XP, levels, streak rules and achievement requirements are unchanged. The app and widget still require iOS 17 or later.

## 2.0.0 · Native iOS

Introduced the SwiftUI companion app, interactive large widget, shared offline storage, evolving streak flame and one-time Scriptable history import.
