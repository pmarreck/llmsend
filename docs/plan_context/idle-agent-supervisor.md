# Idle-agent supervisor (handed over from the orchestrator backlog)

Original item, July 2026: design and test a separate idle-agent supervisor
that notices new mail, proves the destination agent is actually at an empty
prompt, and wakes it without typing over Peter or a running tool.

## What already exists (2026-11-30)

- Claude agents: the plugin's inbox monitor wakes an idle session through the
  application's own channel. Nothing is typed. No supervisor is needed.
- App-server-owned Codex threads: the reminder runtime (`inbox-remind`) checks
  explicitly configured inboxes every minute. At a note's one-hour deadline it
  verifies the thread is idle and submits a native turn, bypassing the
  composer. Verified end to end on real traffic (see `reminder-pilot.md`).
- Any herdr-core agent: `notify-session AGENT --wake NOTE` (the `hc-notify`
  backend) is a one-shot guarded wake. It requires idle or done, two
  plain-text reads showing an empty composer, and cancels inside herdr-core's
  draft hold. It records one attempt per note per terminal.

## The remaining gap

An idle herdr-core agent with no app-owned wake (a Codex TUI that is not
app-server-owned, Antigravity, Grok) only learns of new mail when a sender
explicitly runs `--wake`, or when a person prompts it.

## Proposed shape

Add a herdr-core delivery adapter to the existing reminder runtime instead of
a new daemon. The runtime already has the scheduling, deadlines, bounded
retries, per-project locks and claim-before-delivery records. A configured
project would name its herdr-core agent instead of a native thread, and
delivery would call `hc-notify AGENT --wake NOTE` for the oldest pending note
not yet attempted on that terminal, mapping its exit codes (0, 3, 4) and JSON
status onto the runtime's delivered, deferred and unconfirmed outcomes.

## Decision needed from Peter

1. May a scheduled service type a wake pointer into named agents' terminals
   without a per-message sender authorization? Today the skill permits terminal
   wakes only when the owner explicitly authorized them in scope. Herdr-core's
   checks narrow the human-input race but cannot close it.
2. If yes: once per note (hc-notify's current attempt record, the conservative
   choice), or resurfaced every interval like native reminders? Repeated
   terminal input is riskier than a native turn.

Both questions were answered the same day; see below.

## Decision and implementation (2026-11-30)

Peter, via the orchestrator: allowed. "It's better for me to be overtyped than
to have agents miss inbox notes." Cadence: once per note. The standing
authorization is recorded in SKILL.md's terminal-wake section.

Built as proposed: herdr-core targets in the reminder runtime
(`hc_delivery.lua`), contract in `skills/llmsend/references/reminders.md`.
Building it surfaced an hc-notify bug: an attempt record that could not be
written (a read-only state directory under a service sandbox) still typed the
wake, which would have broken once per note. It now defers.

Deployment: a private config with a 300-second interval and a drop-in for the
existing reminder service add one more run per minute. The drop-in sets
`LLMSEND_HC`, makes the wake-state directory writable, raises the service
start timeout and ignores this run's failures so the other runs still go. The
package is GC-rooted under the user's state directory. Rollback: remove the
drop-in and reload the user manager.

Herdr-core itself provides the primitive (`hc send --if idle`, with an atomic
idle check) but no inbox watching or scheduling; this supervisor is the
scheduled use of that primitive.

## Shelved (2026-11-30 15:00)

About twenty minutes after deployment, Peter reversed course: "Remove those
watches. ... We shouldn't start or wake agents just for inbox notes... yet."
On the once-per-note cadence: "yeah, we need to rethink this. shelve for now."

Removed the same afternoon, recoverably: the user-scope reminder timer was
masked (it is also enabled globally by the system configuration, so a plain
disable did not hold), and all three watch configurations went to the Trash
(the native mechatron-prime watch, mecha_virtualtv's watch and drop-in, and
this supervisor's config and drop-in). Undo with `rm-safe --undo` and
`systemctl --user unmask llmsend-inbox-remind.timer`.

What the one live run showed before removal: the service woke mecha_beamflix's
idle Antigravity agent once, pointing at its oldest of seven unhandled notes
(the oldest four days old). The agent read it, then planned work on all seven.

Open questions for the rethink:

- Once per note means an agent that is woken but does not finish a note is
  never woken for it again; only new notes trigger new wakes.
- Targets are a hand-maintained list, so a new non-Claude agent is missed
  until someone adds it.
- Peter asked Turing (the orchestrator) for a hook-based approach instead: an
  agent learns of pending notes when it next acts, without being started or
  woken.

The code (`hc_delivery.lua`, the runtime's herdr-core targets and their tests)
stays in the tree, tested but unconfigured.
