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

Until then the adapter is not built: the answer determines both whether it is
wanted and how its retry semantics work.
