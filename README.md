[![Mechatron Prime CI](https://img.shields.io/endpoint?url=https%3A%2F%2Fthelio-nixos.tail66c90.ts.net%2Fbadges%2Fllmsend.json&style=for-the-badge)](https://thelio-nixos.tail66c90.ts.net/mechatron-prime/)

# llmsend

**Hand work to another coding agent even when its session is offline.**
LLMsend saves a Markdown note in the receiving project's inbox before it
tries to notify the agent. Use it locally or across machines with Claude,
Codex, Grok or Antigravity. Try a release handoff in a demo inbox without
waking anyone.

```console
$ echo 'Try the new binary.' | skills/llmsend/scripts/write-note \
    --inbox ./demo-inbox --sender build --recipient docs --subject 'Release ready' \
    --description 'The binary is ready for review.' --type status --tag release \
    --response-expected false --datetime 2026-01-15T12:00:00Z
./demo-inbox/2026-01-15-from-build-release-ready.frontmatter.md
```

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

## Architecture

For Codex recipients, senders with the native `read_thread` and
`send_message_to_thread` tools can submit a durable inbox-note pointer directly
to the verified idle conversation, without terminal typing. Follow
[Native Codex delivery](skills/llmsend/references/native-codex.md) for identity
checks, tool arguments and acknowledgement requirements. This interactive route
is separate from automatic inbox monitoring and the configured reminder timer.

Every new message is a schema-versioned `*.frontmatter.md` file under the
recipient project's `inbox/`. Legacy Markdown notes remain discoverable during
migration.
Claude's session-scoped plugin monitor wakes an idle interactive agent when its
bounded inbox changes. `UserPromptSubmit` and `PostToolUse` hooks surface
pending paths during existing turns; an optional Herdr notification
alerts the watching human.

LLMsend writes the durable inbox file first and prefers application-owned wake
channels. An explicitly authorized sender may wake an idle agent through its
terminal only after verifying a visibly empty prompt. The supplied advisory
hook warns about the residual human-draft race without blocking the command.

The implementation lives in `skills/llmsend/`:

- `SKILL.md` defines local and cross-machine workflows.
- `scripts/inbox-monitor` wakes idle Claude sessions through the application
  notification channel.
- `scripts/inbox-awareness-hook` supplies editor-independent agent context.
- `scripts/inbox-remind --config PRIVATE_JSON` sends hourly aggregate reminders
  through a verified existing native Codex thread. A persistent timer invokes
  this bounded command; pending notes remain authoritative.
- `scripts/notify-session AGENT_OR_PANE MESSAGE` verifies a live Herdr recipient
  and emits a session-wide human notification naming it. This form never writes input.
- `scripts/notify-session AGENT_OR_PANE --wake NOTE_PATH [--timeout 60]`
  wakes an idle agent. For a verified daemon-owned Codex thread it submits a
  native turn. For other supported agents it checks the terminal composer and
  defers around drafts. Both routes prevent duplicate attempts and report JSON
  outcomes. Add `--dry-run` for read-only inspection.
- `scripts/write-note` writes atomic, collision-safe `llmsend/v1` notes from
  stdin with relevance metadata for body-free triage. `--project PROJECT_DIR`
  publishes the note, then reuses or restores the agent through
  `erect-agent-stack` and nudges it through herdr-core when idle. `--inbox DIR`
  publishes the note alone. `notify-session PROJECT_DIR --deliver NOTE`
  runs the same delivery path for an existing note.
- `./test` enforces durable delivery and advisory-hook behavior.

## Install

### Claude Code plugin

```text
/plugin marketplace add pmarreck/llmsend
/plugin install llmsend@llmsend
```

For a local checkout under development:

```bash
claude plugin marketplace add "$HOME/Code/llmsend"
claude plugin install --scope user llmsend@llmsend
```

The plugin is required for Claude's input-free monitor wakeups. A plain `SKILL.md` symlink supplies
instructions and hooks only; Claude does not discover monitors from it.

### Manual

Claude Code can load the repository skill directory through a symlink:

```bash
ln -sfn "$HOME/Code/llmsend/skills/llmsend" "$HOME/.claude/skills/llmsend"
```

For Codex, use its shared agent-skills discovery root. This installation's
shared `llm_skills` repository already links this complete skill for both clients;
do not create a duplicate if it is installed there. For a standalone setup:

```bash
mkdir -p "$HOME/.agents/skills"
ln -s "$HOME/Code/llmsend/skills/llmsend" "$HOME/.agents/skills/llmsend"
```

Wire `inbox-awareness-hook` into both `UserPromptSubmit` and `PostToolUse` for
Claude and Codex. Besides listing newly pending notes, it reminds the agent to
update `PLAN.md` (when the project has one) after a note leaves the inbox. The shared Codex monitor is documentation/package parity;
Codex does not yet expose a session monitor lifecycle. During migration, also
wire `block-prompt-injection-hook`
into the shell tool's `PreToolUse` hooks. It warns on LLMsend-shaped Herdr input
mutation and legacy tmux equivalents but returns success. Read-only inspection
and side-band notifications stay silent. Restart
existing sessions after changing skill or hook configuration. Claude sessions
also need a restart or `/reload-plugins` after a monitor change.

## Herdr delivery

Herdr delivery defaults to herdr-core (`hc`). For the explicitly selected
legacy TUI, set `LLMSEND_BACKEND=tui` in its managed session (`HERDR_ENV=1`). Discover
the exact agent/pane and project cwd with `herdr agent list` and `herdr agent get`.
Write a note with `scripts/write-note` before attempting notification. Read the
[skill](skills/llmsend/SKILL.md) for the metadata contract and authorized wake
workflow. A notification is human-visible; it does not itself make an agent read.

The Nix notification package expects the session's installed `herdr` client on
PATH (or `LLMSEND_HERDR` pointing at that executable). It deliberately does not
bundle a competing Herdr server/client version. No tmux dependency is required.
The note writer uses LuaJIT's file API to remove its temporary name without
passing through `rm` or `unlink` shims that may retain another link in the Trash.
The opt-in wake implementation uses LuaJIT/cjson/LuaFileSystem from the flake.
Its screen checks cannot atomically exclude human typing. It never clears a
draft; unfamiliar layouts and uncertain submissions remain visible as deferred
or unconfirmed outcomes. See the skill's authorized wake section for exit codes,
attempt records and bounded Enter recovery. There is no new polling daemon:
the caller runs the helper for a bounded period and retains deferred inbox work.
On plain remote SSH, write the note and use the recipient's application monitor;
do not invent Herdr context variables to target a possibly unrelated session.

## Persistent reminders

For reminder configuration, private state, retry semantics, supported backends
and deployment verification, read [Persistent inbox reminders](skills/llmsend/references/reminders.md).
The native reminder path leaves prompt drafts untouched. Exact stale-draft
capture is unavailable through the current Herdr API, so displacement remains
disabled.

## Validate

```bash
./test
```

## License

MIT (see `LICENSE`).
