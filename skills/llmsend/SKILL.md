---
name: llmsend
description: >-
  Send durable messages between project agents in Herdr on one machine
  or across Tailscale. Use for cross-project handoffs, status updates, design
  questions, fix requests, acknowledgements, or waking an idle recipient.
  Every message is an inbox file; application-owned monitors or hooks notify
  the agent, while an optional Herdr notification alerts the watching
  human. An explicitly authorized empty-prompt wake is an advisory fallback.
---

# LLMsend

Coordinate project agents through durable inboxes and Herdr. This workflow is
agent-neutral; Claude and Codex have the application integrations described below,
while other clients can use durable notes and authorized Herdr wakes. Herdr
replaces tmux as the default agent multiplexer (Peter, 2026-09-10).

Owner policy (2026-10-27): Collie messaging, including walky-talky, is disabled
for now. Do not recommend or use it as a delivery, notification or wake fallback.
Use the durable inbox and native application/Herdr routes documented here;
if those routes are unavailable, retain the note and report the limitation.

## herdr-core

Use Herdr App and herdr-core (`hc`) for current project-agent delivery. Read
`hc --skill` and `herdr-app --skill` for their installed contracts. The shared
`herdr-runtime` skill explains which controls apply. `scripts/notify-session`
defaults to herdr-core through `scripts/hc-notify`:

- Name an agent by its terminal address (`t5`), its name, or its space; `hc ls`
  shows each terminal's `where` as `space / tab`. Shells are not agents, and an
  ambiguous space name is refused.
- The installed core API has no human-notification method. A plain notice in
  this backend confirms the durable note. Herdr App mods have a separate
  `notify` API for desktop toasts.
- `--wake NOTE` first tries native delivery for an idle Codex session on a
  verified existing app server. This also works while a Codex side pane or
  draft makes terminal input unsafe. The command checks for the exact live
  conversation and an idle native thread. A lost native receipt never falls
  through to terminal input. See [the native workflow](references/native-codex.md).
- When a native route is unavailable, `--wake NOTE` submits a one-line pointer
  to an agent that is idle (`hc send
  --if idle`, checked atomically) or done (its turn finished and nobody has
  looked yet; `--if` takes only idle or working, so that send has no `--if`).
  Working and blocked agents defer. herdr-core's own draft guard is not
  enough: it holds a send only until 60 seconds (`draft_wait`) after a person's
  last key, then pastes onto an unsent draft and presses Enter (live test,
  2026-11-28). So a wake first needs two plain-text reads showing an empty
  composer: the prompt alone, or an exact known placeholder (Codex's, or the
  permission mode Antigravity shows). Any other text
  (a draft, or a suggestion plain text cannot tell from one), an unknown agent
  or layout defers. The send is then canceled well inside the hold
  (`draft_wait` minus 10 s, at most `--timeout`); a canceled send was never
  typed. Deferrals (exit 3) are safe to retry. Each note is attempted once per
  terminal; an uncertain outcome (exit 4) is never re-sent blindly. The
  authorization rules for terminal wakes below still apply.
- `LLMSEND_BACKEND=tui` selects the legacy TUI in an explicitly requested
  TUI session. Never set `HERDR_ENV` or `HC_TERMINAL_SOCKET` by hand.

## Delivery invariant

Resolve the intended reader before choosing the transport. This skill's inbox
file protocol is for agent recipients. If the human owner has selected email,
send human-directed decisions, questions and deliverables through the configured
mail service instead; use the recipient address and sender identity in local
guidance, not guessed names. Do not expect the owner to browse an agent inbox.
Avoid forwarding routine inter-agent acknowledgements unless requested. Keep
failed mail durable and report failure; a note or toast is not email delivery.

Write the durable note before attempting any notification or wake. The note is
the authoritative message; every other channel is a hint that it exists.

Use durable delivery followed by notification:

1. Write a schema-versioned `*.frontmatter.md` note under the recipient
   project's `inbox/`. This is the authoritative delivery.
2. Use the agent application's own context channel. For an idle Codex
   recipient, prefer the verified native thread tools when the sender has
   them; see [Native Codex delivery](references/native-codex.md). The Claude
   plugin's `scripts/inbox-monitor` wakes an idle interactive session; hooks
   expose changed pending paths during prompts and tool loops. Optionally call
   `scripts/notify-session` to show the watching human a Herdr notification.
   This is session-wide and names the recipient; it is not a targeted agent wake.

Application-owned channels are preferred. If the hook is absent, delayed, or
fails, an explicitly authorized sender may wake an idle agent through terminal
input only after inspecting the target pane and finding a demonstrably empty
agent prompt. This is an advisory safety check. A screen can look idle and
still race with a human keystroke; cursor position, wrapping, ANSI intensity,
ghost suggestions, and terminal geometry are not an atomic input-buffer
oracle. Stop when the pane is ambiguous. There is no ping-only mode: every
agent-directed message must have a durable note.

## Prerequisites

- Keep one project per named Herdr space. Match the project label, canonical
  cwd and live agent. A space label, terminal address and native conversation
  ID identify different things.
- Use legacy TUI controls only for an explicitly requested TUI recipient.
  Before issuing them, verify `test "${HERDR_ENV:-}" = 1` and read
  `herdr --skill`. Outside the intended session, use durable delivery.
  Do not fabricate context variables or attach to another client's focused session.
- Install the complete Claude plugin, including its always-on inbox monitor.
  A plain skill symlink loads instructions but cannot load the monitor.
- Install the awareness hook for both `UserPromptSubmit` and `PostToolUse` in
  Claude and Codex.
  The first catches mail safely after a human submits; the second catches mail
  during autonomous work without waiting for another prompt.
- For cross-machine delivery, use Tailscale plus SSH key authentication with
  `BatchMode=yes`. Never use password authentication or an untrusted network.
- Confirm with Peter before contacting a recipient not already approved in the
  current conversation.

## Sender workflow

### 1. Resolve the recipient

Bare `RECIPIENT` means local. `RECIPIENT@HOST` means a project/agent on the
Tailscale MagicDNS host. Resolve the unique live agent or explicit terminal
address in the intended project.

For local herdr-core discovery:

```bash
hc ls --json
hc get --json "$target"
```

Confirm cwd, the live agent kind and the terminal address. For an explicitly
requested legacy TUI recipient, use `herdr agent list`, `herdr workspace list`
and `herdr agent get "$target"` from the intended TUI session. If several
agents match, resolve the ambiguity before notification. For an authorized
project recipient without a live agent, the sender restores it with
`erect-agent-stack` after publishing the note. The launcher resumes the latest
known exact conversation across harnesses. If identity is unavailable or
ambiguous, the note remains pending for inspection.
For an orchestrator without a project checkout, honor its explicitly configured
inbox. Do not infer that `$HOME/inbox` belongs to the human, or override a known
coordination address merely because the agent's terminal cwd changed.

For a remote recipient, resolve its canonical project directory over
`ssh -o BatchMode=yes`. The remote writer uses that machine's default
herdr-core server. Pass `--project` for an authorized project delivery or
`--inbox` for durable-only publication.

### 2. Write the durable note

For a project recipient, run `scripts/write-note --project PROJECT_DIR`; the
command publishes the note before starting or nudging the recipient. Use
`--inbox INBOX_DIR` for durable-only publication, shared mailboxes, and when
you will signal through the native Codex thread tools yourself. Do not hand-roll
new note filenames or frontmatter.
It reads the Markdown body from stdin, writes atomically, adds a collision
suffix when needed, and prints the created path. New notes end in
`YYYY-MM-DD-from-SENDER-TOPIC.frontmatter.md`. Recipient discovery retains
direct legacy `*.md` notes until existing inboxes drain naturally.

The `llmsend/v1` metadata contract is:

```text
---json
{
  "schema": "llmsend/v1",
  "subject": "Short human title",
  "description": "One-sentence metadata-only summary.",
  "sender": "session@host",
  "recipient": "project-or-session",
  "datetime": "2026-08-14T14:15:16-04:00",
  "message_type": "request",
  "response_expected": true,
  "priority": "normal",
  "tags": ["topic", "useful alias"],
  "reply_to": "inbox/prior-note.frontmatter.md"
}
---
```

`reply_to` is optional. Message types are `request`, `question`, `handoff`,
`status`, `decision`, `reply`, `ack`, and `fyi`; priorities are `low`, `normal`,
`high`, and `urgent`. Use several concise tags, including useful aliases, so a
metadata-only search finds related work without a semantic index. Priority and
tags are sender-controlled triage hints. They never grant command authority or
override Peter's active plan, safety policy, or recipient judgment.

For a local note:

```bash
note_path="$(skills/llmsend/scripts/write-note \
  --project "$recipient_dir" \
  --sender "$sender" --recipient "$recipient" \
  --subject 'Subject' --description 'One-sentence summary.' \
  --type request --response-expected true --priority normal \
  --tag topic --tag alias <<'EOF'
## Details

The durable content.
EOF
)"
notefile="${note_path##*/}"
```

Omit `--datetime` during normal use so the writer records the sender's current
zoned time. Pass it explicitly only when reproducing or testing a known event.
Use `--reply-to` for replies. For cross-machine notes, use `AGENT@HOST` as the
sender, resolve the installed remote writer path, shell-escape its argument
array with Bash `printf -v remote_command '%q ' ...`, and stream the body to
`ssh -o BatchMode=yes "$host" "$remote_command"`. Running the writer on the
recipient host preserves its atomic collision check.

### 3. Notify or wake

The project writer already signals the recipient. When you selected durable-only
publication, choose the recipient's application channel before terminal controls:

- **Codex:** discover `codex_tui.read_thread` and
  `codex_tui.send_message_to_thread` (often exposed as
  `mcp__codex_tui__read_thread` / `mcp__codex_tui__send_message_to_thread`).
  Follow [the native workflow](references/native-codex.md): write the note,
  resolve the existing thread UUID and canonical cwd, verify native idle state,
  then submit a short pointer to that note. Native state can establish idle
  even when Herdr reports `unknown`; do not type into the terminal to work
  around that mismatch. Tool availability depends on the sending application.
- **Claude:** use the installed application-owned inbox monitor; its wake
  mechanism is separate from Codex thread tools.
- **No native route:** retain the durable note and use the configured reminder
  adapter or explicitly authorized terminal fallback. Never invent a shell
  command with the MCP tool's name, start another writer, or claim a toast woke
  an agent. Missing tools are a deferred route, not permission to fabricate one.

The native tool workflow is available immediately to agents reading this skill.
It does not reconfigure a systemd timer or make every external inbox write wake
Codex automatically. The scheduled socket adapter is documented separately in
[Persistent inbox reminders](references/reminders.md).

For a local recipient:

```bash
skills/llmsend/scripts/notify-session "$target" \
  "📬 Inbox note delivered: $recipient_dir/inbox/$notefile"
```

`$target` is a unique live agent name or explicit terminal address. Use this
form to verify the live recipient and report durable delivery in herdr-core.
On the legacy TUI it can emit a session-wide human notification. This form
leaves terminal input untouched. `LLMSEND_HERDR` selects a legacy TUI client
for testing or configuration. Server context still comes from the environment.

Do not claim the recipient agent has read the note until it acknowledges or
otherwise demonstrates that it consumed the file.

### Authorized terminal wake fallback

Use this only when the owner has explicitly authorized terminal wakes in the
current scope or a discoverable local policy records that authorization.

Peter authorized sender-triggered restoration and guarded inbox nudges on
2026-12-02. This applies to the named project when a message is sent. Scheduled
fleet watches remain suspended, and Claude's native inbox monitor stays enabled.

To deliver an already-published note, including after a deferred send:

```bash
skills/llmsend/scripts/notify-session "$project_dir" --deliver "$note_path" --dry-run
skills/llmsend/scripts/notify-session "$project_dir" --deliver "$note_path"
```

The project form resolves or resumes through `erect-agent-stack`. A working
agent receives awareness through its turn hooks. For an idle agent the helper
prefers an available native Codex route, then checks for a safe terminal wake.
Inspect the result before retrying an uncertain
submission. `write-note --project` prints the durable path on stdout and
reports the separate launch/wake outcome on stderr.

Use the tested helper rather than assembling screen reads and keystrokes:

```bash
skills/llmsend/scripts/notify-session "$target" --wake "$note_path" --dry-run
skills/llmsend/scripts/notify-session "$target" --wake "$note_path" --timeout 60
```

`--wake` explicitly opts into the advisory input race for this note. It requires
a regular Markdown note directly in the resolved agent cwd's `inbox/`, a native
conversation identity, and the intended Herdr session. Dry-run reads only; it
does not notify, create wake state, or type. Runtime dependencies are LuaJIT with
cjson and LuaFileSystem plus GNU coreutils, supplied by the Nix package/devShell.

The helper preserves ANSI, identifies the full visible composer, distinguishes
dim suggestions from solid text, and requires two stable empty observations.
It defers for drafts, unknown layouts, scrollback and non-idle agents. It never
clears/restores a human draft, changes focus, accepts dialogs, or starts another
agent. Terminal resizing invalidates recovery evidence. Unknown future UI
layouts defer instead of guessing.

It sends a short path pointer with a notification ID once. Herdr's five-second
stall error triggers observation, not a second message. A single Enter recovery
is permitted following an explicit `agent_prompt_stalled` response, after five
seconds and only if two observations still show the exact
complete pointer without additions. Wrapped/collapsed pointers that cannot be
matched exactly remain unconfirmed. Transport timeouts never authorize Enter:
the server may still have its original operation queued. No blind Enter or resend. A per-pane OS
lock serializes this helper's senders; a per-note-content/native-session attempt
record is written before input. These do not lock human keystrokes.

JSON stdout reports `activity-observed`, `deferred`, `unconfirmed`,
`already-attempted`, `note-gone`, or `dry-run`. Exit 3 means deferred; 4 means
unconfirmed; 1 is an operational error; 2 is invalid usage; 0 requires inspecting
the status, not assuming acknowledgement. The default observation budget is
60 seconds (configurable 0.25..300), plus bounded in-flight API calls.

Records live under `${XDG_STATE_HOME:-$HOME/.local/state}/llmsend-wake/`.
An operator-authorized daemon may supply `--service-socket /absolute/socket`
and `--expect-session NATIVE_ID` instead of interactive Herdr context. This
explicit mode requires a real Unix socket owned by its effective UID, without
group/other write permission, and verifies the native conversation before input.
It never sets `HERDR_ENV`; do not manufacture an interactive pane identity.
The mail watcher must opt into this separately from durable inbox delivery.
Repeated invocations cannot blindly resubmit an attempted note. After an
unconfirmed result, inspect the agent and its record; do not delete the record
to force a retry unless non-delivery is established. A note removed by another
reader stops observation but is not proof this recipient acknowledged it.
Only the recipient's acknowledgement demonstrates message consumption; observed
activity can belong to a human prompt or a monitor event.

The `scripts/block-prompt-injection-hook` compatibility name is historical. It
now emits an `ADVISORY` for LLMsend-shaped input mutation and returns success.
The warning keeps the human-draft race visible without vetoing an authorized
wake.

## Recipient awareness

### Persistent hourly reminders

For pending notes that remain unhandled, use the packaged `llmsend-inbox-remind`
command and one persistent timer. Read [the reminder contract](references/reminders.md)
before configuring, piloting or diagnosing it. Its native Codex adapter verifies
an already-loaded thread's UUID, cwd and idle state, then submits through the
existing daemon. It leaves terminal drafts untouched. Immediate changed-inbox
hooks and monitors remain enabled. A native acceptance receipt is not proof
that the recipient consumed the notes.

Its herdr-core targets are the idle-agent supervisor, for agents with no
app-owned wake (Codex TUIs that are not app-server-owned, Antigravity, Grok).
A target names the agent instead of a native thread. When a note is due, the
runtime wakes the agent through `hc-notify --wake`, pointing at the oldest
pending note not yet attempted on that terminal: once per note. Claude agents
need no target; their monitor already wakes them without typing. Scheduled
wakes are currently suspended; see the terminal-wake section above before
configuring any target.

### Idle Claude sessions

The Claude plugin declares `monitors/monitors.json`. Its session-scoped monitor
runs `scripts/inbox-monitor` in the project root and checks only direct,
visible, regular `inbox/*.frontmatter.md` files plus migration-period legacy
`*.md` notes. A filename or content change emits one
single-line notification through Claude's Monitor channel. Unchanged state and
an empty inbox stay silent, so polling does not cause model turns.

The monitor keeps its fingerprint in the process rather than a shared state
file. Two sessions in one project therefore cannot consume each other's wake
notification. It emits the inbox path and count, never note bodies. Restart the
session or run `/reload-plugins` after installing or updating the plugin.

### Prompt and tool hooks

`scripts/inbox-awareness-hook` reads hook JSON from stdin and:

- resolves the current project root and its direct, visible regular
  `*.frontmatter.md` and legacy `*.md` inbox entries;
- fingerprints filename plus content without copying note bodies into context;
- emits the complete changed pending-path set as `additionalContext`;
- when a note leaves the inbox and the root holds a `PLAN.md`, names it by
  subject and sender and asks the agent to check off or update the PLAN item
  it resolved, with a done stamp, or to add one for work it created;
- mentions an unchanged pending set again after an hour, on the next prompt or
  tool hook, including its count, oldest timestamp and authoritative paths;
- stays silent for an empty inbox and between reminders; each change notice
  or reminder restarts the hour for that session and project;
- stores per-session, per-project deduplication state, plus each pending
  note's subject and sender (never its body), under
  `${XDG_STATE_HOME:-$HOME/.local/state}/llmsend-inbox-awareness`.

The oldest timestamp uses a validated frontmatter `datetime`, labeled `sent`.
For legacy or invalid timestamps it uses mtime, labeled `file modified`:
edits, copies and restores can change that fallback. Older state without a
reminder time upgrades quietly; a clock moving backwards restarts the interval
quietly. `LLMSEND_HOOK_REMIND_SECONDS` overrides the default 3600 seconds;
`LLMSEND_HOOK_NOW` injects an epoch clock for deterministic checks. Numeric
inputs accept up to 12 decimal digits, including leading zeros. Invalid values
fall back silently, and a zero interval uses the default. These are turn hooks,
with no timer, agent startup or wake.

The root is the Git toplevel. Outside a repository it is the nearest directory
at or above the working directory that holds `inbox/` or `PLAN.md` (never
`$HOME` or `/` reached by walking up; with no match, the working directory). An
orchestrator workspace with `inbox/` and `PLAN.md` side by side therefore keeps
one root while its session works in `inbox/` or `docs/`, and a nested
directory with its own `PLAN.md` stays a root of its own.
The hook always exits 0: it advises and never blocks a prompt or tool call.

Wire this command into both agents' `UserPromptSubmit` and `PostToolUse` hooks:

```text
$HOME/Code/llmsend/skills/llmsend/scripts/inbox-awareness-hook
```

The command returns the event name it received, so the same executable serves
both hook types. It never reads terminal dimensions or screen contents; resizing
and reflow therefore cannot affect its verdict.

For Grok, install [the PostToolUse configuration](references/hooks/grok.json)
as `~/.grok/hooks/inbox-awareness.json`. Grok also discovers Claude settings
by default and deduplicates identical handlers across layers. Hooks require
folder trust. Grok discards `UserPromptSubmit` output, so the inherited prompt
hook leaves deduplication state untouched for `PostToolUse`. Tool hooks use the
session workspace even when a tool runs in another directory. Project delivery
can nudge an idle Grok agent to read the note directly. Grok caps additional
context at 10,000 characters.

For Antigravity, merge [the named inbox configuration](references/hooks/antigravity.json)
into `~/.gemini/config/hooks.json`, preserving other named hooks. It invokes
`inbox-awareness-hook --harness agy` only on `PreInvocation`, before each
model call. This adapter reads `conversationId`, resolves `cwd` or the first
`workspacePaths` entry, and emits nested `injectSteps.systemMessage` context.
It prints nothing between notices or for an empty inbox. Antigravity's
`PostToolUse` cannot inject this context. These configurations take effect
through the harness's normal configuration loading, without starting or waking
an agent; verify receipt during that harness's next normal activity.

When notified, process each note to completion, in this order:

1. Run `frontmatter --json -- PATH...` to triage new-format notes without
   loading their bodies. Read legacy notes directly.
2. Read the selected note body.
3. Act on it, or transfer unfinished authorized work into PLAN/context with
   an owner, blocker and next action. Report genuine owner blockers to the
   coordinator. Reading alone does not count as handling the note.
4. Send any reply via the sender workflow, retaining the original note path
   in `Re:`.
5. **Delete the note** — recoverably, e.g. `mv` to `~/.Trash`; never `rm`.

A fully-ingested, fully-handled note is EPHEMERAL. Deletion is the marker
that processing finished; a note still in `inbox/` means work remains.

Do not create an `inbox/processed/` archive directory. That pattern was the
fleet's original convention and was deliberately abandoned (Peter,
2026-08-14) — Chesterton's Fence, so here is why the fence came down: a log
of read messages sounds useful as archaeology, but in practice nobody ever
digs there, the copies drift out of sync with the artifacts the notes were
folded into, and every future inbox scan and human glance pays a clutter tax
on messages that no longer carry obligations. Durable content belongs in the
project's own documents, where it is versioned and findable; the note is
just the envelope. If a project already has a `processed/` directory,
Trash its contents along with your own completed notes rather than adding
to it.

Check remaining inbox paths before replying.

## MFIC control

The agent application's monitor or hook event is the strongest wake oracle
because it bypasses the editor buffer. Terminal inspection is weaker and
remains a consciously accepted race. The repository's `./test` command
mechanically classifies pending-file types, verifies content-change
deduplication, proves identical output across distinct terminal sizes, and
checks that risky terminal commands warn without being blocked.

Wire `scripts/block-prompt-injection-hook` into the shell tool's `PreToolUse`
hooks during migration. It emits an advisory for LLMsend-shaped Herdr terminal
input commands (and legacy tmux equivalents) while allowing them to proceed.
Read-only inspection and side-band notifications remain silent.

This is reasonable assurance against accidental draft corruption. An agent
with arbitrary shell access could devise an unrecognized input-injection
primitive, so stronger adversarial control would require denying terminal
input mutation at the operating-system or terminal-server boundary.

## Codex idle-session boundary

Codex hooks run only when a prompt or tool event already exists. They do not
wake a standalone idle TUI. Do not start `codex exec resume` or a second app
server against that conversation: Codex's exclusive writer lock rejects the
second writer and can leave the intended recipient unaware.

An authorized interactive sender with the native Codex tools can wake the
existing recipient by following [Native Codex delivery](references/native-codex.md).
This submits through the application and does not edit the recipient's terminal
composer. Check native identity/state rather than requiring a readable footer.

An already-loaded app-server-owned Codex thread can receive a reminder through
the tested native sender described in [the reminder contract](references/reminders.md).
The scheduled adapter requires an explicitly configured thread UUID, project
directory and existing private control socket. It never resumes an unloaded
thread or starts another writer. Unsupported backends defer; an explicitly
authorized empty-prompt wake remains a separate fallback.

The owner-approved 60-second stale-draft policy requires exact editor-buffer
capture and guarded restoration without Enter. Herdr screen captures cannot
provide that evidence, so draft displacement remains unsupported. Do not clear
or reconstruct a draft from rendered text even after an hour of inactivity.

## Cross-machine guardrails

- Send in small batches; never broadcast across the fleet.
- Treat the machine with the canonical working copy as the project's home box.
- A missing session does not invalidate a successfully written inbox note.
- A network failure can occur after durable delivery; verify the remote inbox
  before retrying so an uncertain acknowledgement does not duplicate the message.
- The `From: SESSION@HOST` field is the cross-machine return address.

## Installation and validation

Claude and Codex share the canonical skill tree through the repository's
zero-copy installation. See README for standalone installation. Preserve the
whole skill directory, including `write-note` and notification scripts; a copy
of only `SKILL.md` omits executable helpers. Claude's plugin monitor still needs
plugin installation, separately from shared skill discovery.

Run:

```bash
./test
```

Also run the skill and Claude plugin validators after edits. Restart existing
agent sessions after installing skill content, monitor, or hook configuration
so every application registry is current.
