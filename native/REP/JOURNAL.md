# Workout journal · V2.2a

## One shared history

The app and widget still use the App Group's history.json, stable lock file and atomic replacement. The revision belongs to the whole history. A confirmation captures the displayed revision and date. Store.commit checks the current local day and revision again under the lock. A stale widget action or open confirmation cannot overwrite a newer edit. Successful app edits request a WidgetKit reload. The app reads again on activation.

## Schema 2

Version 1 stores an array of calendar keys in days. Both native targets decode each key into a session with deterministic identity (legacy-YYYY-MM-DD), so separate reads agree before any write. Reading alone leaves the original file untouched. The next successful mutation writes version 2 with sessions in place of days. New sessions receive UUID strings. A removal followed by an addition creates a new identity. The stored revision, effective Monday targets, flame state and achievement state survive migration.

Only sessions are persisted as attendance. History.days projects their dates for the existing progression engine. The decoder rejects mixed formats, unknown versions, duplicate identities, duplicate dates and invalid calendar keys. Existing dates remain fixed during travel. Future additions and imports are blocked using local today, without making a saved file unreadable after a timezone change. A scheduled goal may still start next Monday.

The Scriptable export tool continues to produce version 1. Import accepts that shape into an empty native history, preserving the workouts and goals, using a local revision and suppressing past celebrations. The native version 2 file is not a downgrade format for older apps or Scriptable. Keep an original export before testing a downgrade. There is no new export interface.

## Corrections

The journal edits a past civil date independently of today's transaction date. It does not backdate changes to targets. Dates use the same Gregorian Monday–Sunday boundaries as Stats. Removing an entry reverses a bonus only when the week drops below its historical target. The original progression calculation runs over the complete corrected history. No separate XP balance, streak counter or monthly aggregate is saved.

Corrections acknowledge new milestones silently, cancel invalid pending events and retain acknowledgement history. Affected award dates are inferred again where reliable. The collection omits uncertain dates after historical goal edits. Today's actions remain ordinary logging and undo.

## Extension points

- **V2.2b** can attach an optional routine ID, immutable snapshot of the routine at start and ordered exercise records to the existing session ID. Store each exercise's own ID, name snapshot and completion flag. Keep drafts outside qualifying attendance until completion. When a quick log already exists for that day, enrich its session in the same locked transaction.
- **V2.2c** can store ordered sets per exercise with optional repetitions and weight plus a unit. Missing values should stay distinct from zero. Editing detail should advance the revision without adding a day or repeating rewards.
- **V2.2d** can query by stable exercise ID and civil date, excluding the current session. Use saved snapshots for historical names and ordering. Attendance-only sessions have no performance data.

Add future fields to the shared codec in both targets together. Bump the schema before persisting detail that an older writer could discard. Tests should verify a widget edit preserves all unrelated session details.
