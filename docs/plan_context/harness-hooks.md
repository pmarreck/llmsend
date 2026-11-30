# Inbox-awareness hooks for Grok and Antigravity

`inbox-awareness-hook` is wired into Claude and Codex (`UserPromptSubmit` and
`PostToolUse`). Grok and Antigravity agents get no inbox awareness at all:
they notice notes only when a person points them at one. Findings below come
from each harness's installed docs and config, read on 2026-11-30 without
starting a session. Re-check the versions before wiring.

## Grok (1.0.92)

- Docs: `~/.grok/docs/user-guide/10-hooks.md`. Hooks live in
  `~/.grok/hooks/*.json` (Claude-style `{"hooks":{Event:[{matcher,hooks:[…]}]}}`)
  or `[[hooks.<Event>]]` tables in `~/.grok/config.toml`. They run only in
  trusted folders.
- `PostToolUse`: `hookSpecificOutput.additionalContext` reaches the model after
  the tool result, wrapped as a system reminder and capped at 10,000
  characters. A non-zero exit drops it.
- `UserPromptSubmit`: stdout is discarded, so there is no prompt-time context.
  A note is surfaced only after the agent's first tool call in a turn.
- Input: `sessionId`/`session_id`, `cwd`, `workspaceRoot`, `hook_event_name`.
  The hook's existing field fallbacks already cover these.
- Change: no script change expected. Add one file,
  `~/.grok/hooks/inbox-awareness.json`:

  ```json
  {"hooks":{"PostToolUse":[{"hooks":[{"type":"command","command":"\"$HOME/Code/llmsend/skills/llmsend/scripts/inbox-awareness-hook\"","timeout":5}]}]}}
  ```

  Verify with fixture input in Grok's shape, then live, by watching a Grok
  agent's next tool call surface a pending note.

## Antigravity (1.5.19)

- Docs: `~/.gemini/antigravity-cli/builtin/skills/agy-customizations/docs/hooks.md`.
  Hooks live in `~/.gemini/config/hooks.json`. Each top-level key names a hook,
  under which come the events `SessionStart`, `PreToolUse`, `PostToolUse`,
  `PreInvocation`, `PostInvocation` and `Stop`.
- `PostToolUse` expects `{}` and cannot add context.
- `PreInvocation` runs before every model call, both on the user's prompt and
  after each tool round. It can add context by printing
  `{"injectSteps":[{"systemMessage":{"systemMessage":"TEXT"}}]}`. Such a
  message persists in the conversation's trajectory.
- Input is camelCase: `conversationId`, `workspacePaths`, `cwd`,
  `hookEventName`, `lastUserInput`, and more.
- Change: an `--harness agy` mode (or a thin adapter) for the hook. It takes
  the session from `conversationId` and the working directory from `cwd` or
  the first of `workspacePaths`, and it prints `injectSteps` instead of
  `hookSpecificOutput`. Nothing is printed when there is nothing to say.
  Then wire it:

  ```json
  "inbox": {"PreInvocation":[{"type":"command","command":"$HOME/Code/llmsend/skills/llmsend/scripts/inbox-awareness-hook --harness agy","timeout":5}]}
  ```

  `PreInvocation` fires before every model call, so the hook's per-session
  deduplication and hourly spacing matter here even more than elsewhere.
  Test that a silent result really prints nothing Antigravity would inject.
  No Antigravity agent is live as of 2026-11-30, so live verification needs
  one.

## Order

Both build on the hourly still-pending reminder, which should ship first, so
each harness gets the finished behavior. Neither change starts or wakes an
agent; both only add context when the agent is already acting.
