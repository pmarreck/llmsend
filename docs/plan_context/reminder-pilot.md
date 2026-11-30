# Reminder runtime pilot: verification

The October pilot planned one artificial canary note to the single configured
recipient, an app-server-owned Codex thread. The sending agent was paused
before writing it, the interval went back to 3600 seconds, and the readback
check stayed open. Real traffic on 2026-11-29 exercised the same path end to
end, so the canary was not needed. All times are EST.

## Sequence

1. 13:37:56. The recipient thread completed a turn and went idle. Codex hooks
   fire only during turns, so nothing else would tell it about new mail.
2. 13:40 to 13:44. Two notes arrived in its inbox. The first scan that saw
   them armed a deadline 3600 seconds out; each later minutely scan reported
   `waiting` with the remaining time counting down.
3. 14:41:00. With the deadline reached and the thread verified idle, the
   runtime submitted one native reminder. The service logged `delivered`,
   recorded the daemon's receipt and re-armed `next_due_seconds: 3600`.
4. 14:41:01. The recipient's own transcript shows the reminder, tagged with
   the same operation identity the service logged, arriving as a new turn.
   Its first reply was to process both notes.
5. 14:43. The inbox was empty, and the service has reported `empty` on every
   minutely scan since.

## What this verifies

- Runtime health: one persistent user timer polls minutely; its oneshot
  service exits successfully. The retained journal (from 03:23 that day)
  holds no failure or error lines, only `empty`, `waiting` and this one
  `delivered` status.
- Next-due status: deadlines arm on first sight and re-arm after delivery.
- Native receipt: the daemon accepted the submission and returned a receipt.
- Recipient readback: the recipient's transcript shows the reminder starting
  a turn in an idle thread and the agent acting on the original notes. A
  receipt alone would not prove this; the transcript does.

## Outside this item

The units are linked from immutable store paths into the user's systemd
directory as a reboot-persistent bridge. Activating them through a reviewed
system switch, and folding in a later per-project drop-in that adds a second
configuration to the same service, belong to the machine administrator.
