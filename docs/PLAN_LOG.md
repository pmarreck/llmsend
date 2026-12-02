# PLAN log

Completed PLAN.md items retired by plan-retire, oldest retirement first.

## Retired 2026-09-27

- [x] [Plan] Clarify human-versus-agent routing in the shared skill (2026-09-16).
      Human-directed messages use the owner's configured email; project and
      orchestrator notes keep their designated inboxes. Local owner addresses
      stay in universal private guidance, not this public skill. No mail daemon
      or notification-code changes are part of this documentation correction.
- [x] [Plan] Fix Einstein's unboxed Codex composer false negative (Peter's email
      arrived 2026-09-10 20:19 EDT; repeated observation-deadline deferrals).
      Preserve the observed ANSI layout as a regression, retain draft/wrapped
      text protection, and report the concrete deferral reason in wake results.
      Regression failed before the fix; all 160 pure assertions, repository
      tests and Linux flake checks pass. Live read-only classification of
      Einstein's 315x69 ANSI prompt is now empty, not unknown. Earlier boxed
      prompt tests did not cover this layout. Deployment is tracked in the
      mailer PLAN; this session's idle end-to-end wake is not yet proven.
- [x] [Plan] Add opt-in `notify-session TARGET --wake NOTE_PATH` with guarded Herdr
      input, bounded observation/Enter recovery, durable attempt deduplication,
      and explicit outcomes. Preserve human drafts, prefer existing monitors,
      and test changed geometry/identity and delayed submissions before coding.
      Peter authorized this advisory terminal wake on 2026-09-10 EDT. A screen
      check is not an atomic lock against simultaneous human typing.
      Completed 2026-09-10 16:57 EDT: 127 deterministic assertions plus CLI,
      persistent dedup and real kernel-lock integration tests pass. Nix Linux
      package/check passes; all three platform outputs evaluate (Darwin/ARM
      execution not tested). ANSI classifications checked against live Codex,
      Grok and Claude captures. Codex `glob` and Grok `difz` acknowledged tests
      in their existing sessions, with no Enter recovery needed. Live Codex
      exposed a transient capture/status-transition false negative; added a
      failing regression then fixed observation retries. Final Codex wake ID
      a2d375b96a7d6c7f returned activity-observed and recipient ACKed. Grok ID
      63d7c3ebe38b18a1 likewise ACKed. No agent/process restart or focus change.
- [x] [Plan] Wire the separate mail watcher to the explicit wake helper. Peter
      authorized this on 2026-09-10. Thelio now runs unix_mail_redux 39702a7 with
      helper e983780, using an owned private socket and pinned native identity
      instead of fabricated HERDR_ENV. Both projects passed exact-commit CI.
      At 17:50:39 EDT, delivered test mail automatically started the existing
      Codex glob and Grok difz sessions; activity observed at 17:50:41.
      Codex replied through email at 17:51:07. Full evidence is retained in
      unix_mail_redux/PLAN.md and docs/HERDR_MAIL.md.
- [x] [Plan] Migrate active messaging guidance and notification helper from tmux to
      Herdr (Peter, 2026-09-10). Preserve durable-first delivery, exact recipient
      resolution and the advisory human-draft race. Test the control-call surface,
      missing session context, notification failures and terminal-input warnings.
      Completed 2026-09-10 EDT. Red/green tests cover Herdr call ordering,
      identity lookup, context refusal, failures and advisory wakes. Full suite,
      skill validation and Nix package/check pass. Live Herdr showed an argument
      ordering mismatch with help; title-first notification syntax is now tested
      and worked live. No changes to running agent conversations or plugin caches.
- [x] [Plan] Convert the historical terminal-input blocker into an advisory that
      allows an explicitly authorized, inspect-first wake after durable note
      delivery. Update the skill, docs, installed Codex wiring, and behavioral
      tests. Curiosity poke: pane inspection and input cannot be atomic, so an
      attached human can still type during the gap; keep that race visible.
      Completed 2026-08-27 00:16 EDT. RED proved all five risky command forms
      exited 2; GREEN proves they now warn and exit 0 while unrelated tmux
      automation stays silent. `./test`, `nix flake check -L`, `./build`,
      ShellCheck, and the skill validator pass. A live empty-prompt wake of the
      `validate_gui` Grok also succeeded through the active Codex adapter.
- [x] [Plan] Define and test the `llmsend/v1` metadata contract, then make every new
      sender-produced note end in `.frontmatter.md`. Keep direct legacy `*.md`
      notes discoverable until inboxes drain naturally.
  - Curiosity poke: sender-controlled priority and tags may help triage, but
    must never grant authority or bypass the recipient's own ordering rules.
  - Completed 2026-08-14 14:43 EDT: new notes use explicit `---json` framing;
    monitors and hooks retain direct legacy `*.md` discovery.
- [x] [Plan] Add an atomic, collision-safe note writer with an injectable datetime,
      JSON-safe metadata, and stdin body support.
  - Curiosity poke: two senders can choose the same date, sender, and subject;
    collision handling must never overwrite either note.
  - Completed 2026-08-14 14:43 EDT: `write-note` uses `jq` for JSON escaping,
    atomic hard-link publication, and deterministic collision suffixes.
- [x] [Plan] Teach recipients to inspect metadata before bodies, update the plugin
      package and documentation, validate the skill, and run all local and Nix
      checks before committing.
  - Curiosity poke: installed Claude/Codex copies are hard links today, but the
    release still needs a version bump and session/plugin reload instructions.
  - Completed 2026-08-14 14:43 EDT: repository and Nix suites, Codex skill
    validation, strict Claude plugin validation, and plugin 0.3.0 update pass.
- [x] [Plan] Add a Claude-native inbox monitor that wakes an idle interactive agent
      through the application notification channel, without terminal input or
      periodic model calls. Prove bounded direct-file classification, content
      change detection, deduplication, and resize independence.
  - Curiosity poke: every session needs independent in-memory state so one
    agent observing a project cannot consume another agent's notification.
  - Completed 2026-08-13 16:40 EDT; plugin 0.2.0 installed user-wide and all
    repository, Nix, plugin, and skill checks pass.
- [x] [Plan] Define the Codex wake boundary: app-server-owned threads may receive
      `turn/start` over the supported protocol, while standalone TUI writer
      locks must fail safely instead of spawning a competing writer.
  - Curiosity poke: project directory alone may map to several historical
    threads, so an external sender needs an explicit live-thread identity.
  - Completed 2026-08-13 16:40 EDT; implementation remains a separate fleet
    launcher migration because existing standalone sessions own writer locks.
- [x] [Plan] Bound inbox-awareness discovery to direct Markdown children, prove it does
      not recursively invoke `find`, and retain content-change notifications.
      Curiosity poke: prompt hooks must not walk unrelated nested artifacts
      merely because a project has an `inbox/` directory. (2026-08-12 10:46
      EDT; failing-then-passing regression test; full suite green.)
- [x] [Plan] Replace tmux prompt injection with durable inbox delivery plus agent-owned hook context. (2026-07-22 14:05 EDT)
  - Curiosity poke: a human may type between any screen check and key injection, so no capture-pane classifier can close the race.
- [x] [Plan] Add deterministic hook and side-band notification scripts with a complete Bash test runner. (2026-07-22 14:05 EDT)
  - Curiosity poke: terminal resize, wrapping, dim suggestions, and arbitrary real drafts must not affect delivery safety.
- [x] [Plan] Wire the hook into both Codex and Claude, validate the skill, and synchronize the installed skill copies. (2026-07-22 14:05 EDT)
  - Curiosity poke: an absent hook must degrade to durable file plus human-visible tmux status, never prompt injection.
- [x] [Plan] Document and verify backend-specific tmux submission: Kitty CSI-u Enter
  for Claude; bracketed paste plus plain Enter for Codex, locally and across
  the tailnet. (2026-07-17 10:10 EDT)
  - Curiosity poke: how should an unknown or temporarily obscured foreground
    process fall back without risking a recipient's real draft?

## Retired 2026-11-29

- [x] [Current] Recognize unboxed Codex prompts and explain deferred wakes (done 2026-09-10 EDT; f9e92aa).

## Retired 2026-11-30

- [x] [Current] Clarify human-versus-agent routing in the shared skill (done 2026-09-16; retained history in docs/PLAN_LOG.md).
- [x] [Current] Review outstanding documentation and housekeeping; full suite, Nix build/checks, skill/plugin validation and plan lint passed (done 2026-09-27 16:06 EDT).

## Orchestrator backlog handoff 2026-11-30: items not carried into PLAN

- [x] [Orchestrator backlog] Add owner-approved stale-draft fallback for inbox reminders after at least 60 seconds unchanged (exact recoverable capture, recheck, guarded submission, restoration without Enter). Not carried over: the boundary was verified 2026-10-14 and draft displacement stays disabled because no runtime exposes an exact editor buffer; herdr-core's `hc read` is plain rendered text, so this still holds (context: skills/llmsend/references/reminders.md).
- [x] [Orchestrator backlog] Migrate Codex launchers to shared app-server-owned threads, record each live thread identity, and add a broker that sends `turn/start` only to that registered thread. Not carried over: the broker half exists (native_delivery.lua verifies the configured thread's UUID, cwd and idle state before `turn/start`; the reminder config is the thread registry). Launchers belong to whoever owns agent launch (herdr-core, erect-agent-stack), not llmsend; whether to migrate at all, now that herdr-core wakes Codex TUIs with an atomic idle check, was referred to Peter via the orchestrator.

## Retired 2026-11-30

- [x] [Current] Recognize the observed Codex shortcut footer without accepting unknown lifecycle states or weakening draft/resize protections; full suite and Nix package/test checks pass (done 2026-10-09 23:38 EDT; context: docs/plan_context/codex-shortcut-footer.md).
- [x] [Orchestrator backlog] Codex launcher migration: Peter decided 2026-11-30 it is not needed now (herdr-core's idle-checked wake covers it); revisit only if wakes misfire.
- [x] [Owner question 2026-11-30] Should the Claude plugin's inbox monitor keep waking idle Claude sessions now that scheduled wakes are suspended? Answer: yes (Peter, 2026-11-30); recorded in SKILL.md beside the suspension.
- [x] [Current] Verify the stale-draft fallback boundary: current Herdr captures cannot recover an exact editor buffer; mutation remains disabled, with 59/60/61-second regression coverage (done 2026-10-14 EDT; context: skills/llmsend/references/reminders.md).
- [x] [Current] Ship persistent hourly reminders with full suite, Nix package/checks and validators passing; preserve immediate notifications (done 2026-10-14 17:34 EDT; 71c3514; context: skills/llmsend/references/reminders.md).

## Retired 2026-12-02

- [x] [Current] Document and verify immediate native Codex thread-tool delivery with explicit recipient acknowledgement; distinguish tool availability, scheduled adapters and terminal fallback; full suite and skill validation pass (done 2026-10-23 10:37 EDT; context: skills/llmsend/references/native-codex.md).
