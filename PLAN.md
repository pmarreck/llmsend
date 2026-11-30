# PLAN

Completed work and its validation evidence are preserved in [docs/PLAN_LOG.md](docs/PLAN_LOG.md).

## Current

- [x] Evaluate agentconf's proposed one-shot socket-backed native wake command (from the orchestrator backlog, 2026-11-30). Answer: superseded for herdr-core agents; notify-session --wake with the hc backend is already a one-shot wake with identity, idle and empty-composer rechecks and per-note attempt records, runnable outside an hc terminal; a native-socket variant would add value only for app-server-owned Codex threads and is not built unless a consumer asks (done 2026-11-30 14:15 EST).
- [x] Orchestrator live test found a gap: outside Git, a cwd in <root>/inbox missed the PLAN reminder; the hook now walks up to the nearest inbox/ or PLAN.md root, never adopting HOME or /, and a nested PLAN.md stays its own root; subdirectory regressions and two guard mutants pass, real layout resolves ~/Code (done 2026-11-30 13:58 EST; commit 286f4ee).
- [x] Owner request (via orchestrator): remind the agent to check off or update PLAN when a handled note leaves the inbox; inbox-awareness-hook names the note by subject and sender when the root has a PLAN.md, also outside Git; 28 new assertions, four mutants killed, and the reminder reached this live Claude session when its note was Trashed (done 2026-11-30 13:49 EST; commit 53bb381).
- [x] Recognize Codex's right-aligned warning count (`⚠ 2 warnings · f2 to view`) on the shortcut footer in the Herdr TUI wake parser, rejecting every other suffix; 23 new assertions, three mutants killed, mechatron-prime's 5-case regression passes (done 2026-11-29 22:34 EST; commit 0568ee1; context: docs/plan_context/codex-shortcut-footer.md).
- [x] Verify Hulk's write-note fix (45a745b): the unlink mutant fails 6 assertions, the fix passes, and no temporary note reached the Trash after 22:26:20; inventory of 383 leftovers reported to the orchestrator, none deleted (done 2026-11-29 22:33 EST).
- [x] Exclude Collie/walky-talky from messaging guidance; remove installed global instruction blocks with backups and preserve inbox/native/Herdr routes; complete Nix test suite passes. (done 2026-10-27 21:03 EDT)
- [x] Document and verify immediate native Codex thread-tool delivery with explicit recipient acknowledgement; distinguish tool availability, scheduled adapters and terminal fallback; full suite and skill validation pass (done 2026-10-23 10:37 EDT; context: skills/llmsend/references/native-codex.md).
- [x] Ship persistent hourly reminders with full suite, Nix package/checks and validators passing; preserve immediate notifications (done 2026-10-14 17:34 EDT; 71c3514; context: skills/llmsend/references/reminders.md).
- [x] Verify the stale-draft fallback boundary: current Herdr captures cannot recover an exact editor buffer; mutation remains disabled, with 59/60/61-second regression coverage (done 2026-10-14 EDT; context: skills/llmsend/references/reminders.md).
- [x] Coordinate one declarative reminder runtime and verify a single recipient readback, runtime health and next-due status before marking deployment complete; real traffic replaced the canary: an idle recipient got one native reminder at its deadline, its transcript shows the turn acting on both notes, the inbox drained in two minutes; system-switch activation stays with the machine administrator (context: docs/plan_context/reminder-pilot.md; done 2026-11-29 22:37 EST).

## Shelved

- [ ] Rethink inbox-driven agent wakes (shelved by Peter 2026-11-30 15:00: "We shouldn't start or wake agents just for inbox notes... yet"); the herdr-core supervisor is built and tested but unconfigured, all reminder watches were removed and the timer masked, and Turing was asked for a hook instead (context: docs/plan_context/idle-agent-supervisor.md).
