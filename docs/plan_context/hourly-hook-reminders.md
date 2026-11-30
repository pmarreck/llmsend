# Hourly pending-note reminders

The inbox-awareness turn hook repeats unchanged pending paths after an hour on
its next invocation. There is no timer or agent wake. A change notice or reminder
restarts the interval for that session and project. Empty inboxes stay silent;
note removal still produces the PLAN reminder. Older state upgrades quietly,
and a backwards clock restarts the interval quietly.

The oldest timestamp prefers a validated sender `datetime`, labeled `sent`.
Invalid or missing timestamps fall back to mtime labeled `file modified`, since
editing or restoring a file does not establish when it was delivered.

## Verification, 2026-11-30

- The prior WIP failed nine assertions covering timestamp provenance and numeric
  parsing. The corrected hook passes those regressions and the full `./test`.
- `nix build --no-link`, skill validation, and Claude plugin validation pass.
  Plugin validation reports an optional listing-icon warning.
- Exact pushed revision `9fd55a7` passed both Mechatron package and test checks;
  the coordinator independently confirmed that result.
- Eight isolated mutants are detected: strict rather than inclusive deadline,
  failure to restart after a reminder, immediate old-state reminder, failure to
  restart after a change notice, choosing newest timestamp, ignoring sender
  datetime, octal clock parsing, and accepting a zero interval.
- **Live Codex:** the existing session received a real `PostToolUse`
  `additionalContext` reminder with three authoritative paths and
  `oldest sent 2026-11-30 15:23 EST`. The elapsed hour was **simulated** by
  backdating only that session's T record by 3601 seconds, after preserving its
  previous bytes privately. No agent was started or woken for the check.
- **Claude:** fixture coverage and installed hook configuration are verified;
  live hourly context remains pending. The coordinator confirmed that no Claude
  session was naturally active, so none was woken just to gather evidence.

Private run logs and the state rollback copy are retained in the ignored project
work area. Fixture success is separate from live application delivery.
