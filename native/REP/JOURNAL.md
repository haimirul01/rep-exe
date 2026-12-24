# Workout journal and routines · V2.2c

## One shared history

The app and widget still use the App Group's history.json, stable lock file and atomic replacement. The integer revision protects attendance and goals. Training edits have a separate revision. A confirmation captures the displayed revision and date. Store.commit checks the current local day and revision again under the lock. A stale widget action or open confirmation cannot overwrite a newer edit. Attendance and goal edits request a WidgetKit reload. Checklist edits leave the widget timeline alone. The app reads again on activation.

## Attendance migration

Version 1 stores an array of calendar keys in days. Both native targets decode each key into a session with deterministic identity (legacy-YYYY-MM-DD), so separate reads agree before any write. Reading alone leaves the original file untouched. Version 2 replaced days with sessions. The next successful mutation now writes version 4, preserving existing session IDs. New sessions receive UUID strings. A removal followed by an addition creates a new identity. The stored revision, effective Monday targets, flame state and achievement state survive migration.

Only sessions are persisted as attendance. History.days projects their dates for the existing progression engine. The decoder rejects mixed formats, unknown versions, duplicate identities, duplicate dates and invalid calendar keys. Existing dates remain fixed during travel. Future additions and imports are blocked using local today, without making a saved file unreadable after a timezone change. A scheduled goal may still start next Monday.

The Scriptable export tool continues to produce version 1. Import accepts that shape into an empty native history, preserving the workouts and goals, using a local revision and suppressing past celebrations. The native version 4 file is not a downgrade format for older apps or Scriptable. Keep an original export before testing a downgrade. There is no new export interface.

## Corrections

The journal edits a past civil date independently of today's transaction date. It does not backdate changes to targets. Dates use the same Gregorian Monday–Sunday boundaries as Stats. Removing an entry reverses a bonus only when the week drops below its historical target. The original progression calculation runs over the complete corrected history. No separate XP balance, streak counter or monthly aggregate is saved.

Corrections acknowledge new milestones silently, cancel invalid pending events and retain acknowledgement history. Affected award dates are inferred again where reliable. The collection omits uncertain dates after historical goal edits. Today’s attendance-only actions remain ordinary logging and undo.

## Schema 3 · Training

Training stores the routine library, one optional active run and an opaque revision token. Both native targets use the same codec. A library or checklist action checks the current token and attendance revision under the existing lock and rotates the token. This lets an existing widget button work through multiple exercise edits. The widget reads the latest training state inside its own attendance transaction. Finishing checks both revisions, clears the draft and saves its details atomically. Imports require an empty library and no active run.

A routine has a UUID and ordered exercises with stable UUIDs. Rename and reorder preserve IDs. Duplication creates a distinct routine with the same exercise identities for performance comparisons. New exercises get new IDs. Starting copies the prescription by value into WorkoutRun and creates independently editable rows. The run retains the source routine and start date even after routine edits or deletion.

Attendance counts on the local date when the user confirms **Finish**. A previous day's quick log remains on that day. Starting, checking rows and discarding never change attendance. A finish appends the run to the finish day's session or creates that session. Additional runs reuse the same session ID and receive no duplicate credit. A partial run needs explicit confirmation. Completed rows and skipped rows remain distinguishable.

One-tap undo is limited to attendance without details. Removing a detailed day requires the journal's explicit deletion warning and the matching session ID and revision. An unrelated historical correction preserves all snapshots.

## Schema 4 · Optional performance data

Each Exercise can specify a plannedSets count from 1 through 20. A new run creates that many distinct, empty WorkoutSet rows. The actual ordered array belongs to WorkoutRun.Row. Adding or removing sets never edits the plan. A version 3 checklist decodes with no planned count or recorded sets. Restoring a run reads the actual array, even if all planned sets were removed. Both the app and widget write version 4 so that older writers reject unfamiliar records instead of dropping set data.

Each set has a UUID, optional decimal kilograms, optional integer reps and an independent completion flag. Copy last creates a new UUID with the same values and a cleared flag. The exercise checkbox never changes its sets. The exercise flag still drives checklist progress and the partial finish prompt. Finishing retains all rows, including incomplete ones and rows belonging to skipped exercises.

Training stores the display preference, defaulting to kg. The pound factor is exactly 0.45359237 kg. Input accepts a decimal point or comma with up to three fractional digits, without grouping or signs. Kilograms are stored as Decimal and only the displayed conversion is rounded. Zero is a recorded load. A blank field clears the value. Repetitions are nonnegative whole numbers. The entered weight is never multiplied for paired equipment.

Valid numeric edits, set mutations and unit changes use the locked training transaction. They rotate the training revision without changing attendance or scheduling rewards. Unfinished input formatting is transient. The journal uses the same unit preference as the checklist.

## Extension point

V2.2d can query completed snapshots by stable exercise ID and civil date, excluding the current run. Use the recorded order and canonical loads. A missing value indicates no measurement.
