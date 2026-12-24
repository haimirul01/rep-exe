# REP.EXE: original JavaScript design

> This describes the first version, a read-only widget for the Scriptable app. For the current iPhone app, see the [README](README.md) and [native guide](native/REP/README.md).

## Implementation plan

1. Build and test a pure calendar and progression model, including target changes and undo.
2. Add recoverable local storage and the Scriptable app menu.
3. Render the medium widget and original pixel artwork with native stacks and DrawContext.
4. Bundle the modules, exercise the production script with test doubles, document installation and identify device checks.

## Attendance rules

A session represents attendance on one local calendar day. Logging and undo affect today only. Stored YYYY-MM-DD keys stay fixed when travelling. Calendar arithmetic uses UTC on the date components to avoid daylight saving gaps. Monday starts each week. The heatmap shows eleven prior weeks and this week, Monday at top and newest week at right.

Default target is 4 distinct days, adjustable from 1 to 7. Record changes by effective Monday so past weeks never change. Apply a new target to the whole open week unless its bonus has already been earned. In that case schedule it for next Monday. Editing the target again replaces any pending change. Lowering the open goal can immediately earn its bonus.

Each day earns 100 XP. Each qualifying week earns another 200 once. Level is 1 plus whole multiples of 500 XP. Streaks count consecutive successful weeks ending this week if qualified, otherwise ending last week. Missing a week breaks the active streak but retains XP and historical milestones. Rest days have no penalty. Recompute ranks, badges and best streak from history after every change. Undo removes rewards whose requirements are no longer met.

## Presentation and runtime

Use a charcoal surface, light sage highlights, muted supporting text, monospaced counters and small original pixel glyphs. Show character and XP above attendance details. Use a single tap destination for a deliberate app-mode action. The widget is read-only and requests a refresh after 15 minutes or at local midnight, whichever comes first. iOS controls actual timing.

Store versioned JSON in Scriptable's local library. Alternate between two snapshots with increasing revisions, validating on read and after write. Refuse to overwrite unreadable history if neither snapshot works. Check revisions before acting on an open menu. Assume one writer at a time. No accounts, network, iCloud data sync or background service.

Bundle a fixed module list with private scopes using Node built-ins. Keep Scriptable globals in the UI, drawing and storage adapters. Test the model with node:test and exercise the built script in a simulated host. Device layout, launch routing, persistence across app restarts and iOS refresh timing require iPhone checks.
