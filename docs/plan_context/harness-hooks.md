# Inbox-awareness hooks for Grok and Antigravity

Both adapters are implemented and installed. The owner authorized these PLAN
items on 2026-11-30. They run only during existing agent activity; installing
these configurations starts or wakes no agent. Claude's monitor remains enabled,
and the separate scheduled reminder runtime remains suspended.

## Grok (1.0.92)

The shared hook accepts Grok's `sessionId`, `cwd`/`workspaceRoot` and canonical
`hook_event_name` alias. `PostToolUse` supports `additionalContext`, capped at
10,000 characters; `UserPromptSubmit` discards stdout. Folder trust is required.

Install [the configuration template](../../skills/llmsend/references/hooks/grok.json)
as `~/.grok/hooks/inbox-awareness.json`. The direct global configuration is
installed. `grok inspect --json` confirms discovery, including a trusted project.

The initial assumption that Grok had no hook was incorrect: inspection found it
already inherited the same command from Claude settings through default
compatibility. Both registrations remain visible in inspection. Grok's installed
hook documentation specifies that identical command/argument/environment
handlers across layers execute once per call. The explicit Grok configuration
uses the identical command, preserving that documented deduplication behavior.

## Antigravity (1.5.19)

`PreInvocation` runs before every model call, including after tool rounds.
`PostToolUse` expects `{}` and cannot inject context. The shared hook's
`--harness agy` mode accepts only `PreInvocation`, reads `conversationId`, uses
nonempty `cwd` or the first `workspacePaths` entry, and emits:

```json
{"injectSteps":[{"systemMessage":{"systemMessage":"context"}}]}
```

Merge [the named inbox template](../../skills/llmsend/references/hooks/antigravity.json)
into `~/.gemini/config/hooks.json`. It is installed, preserving the existing
named hooks. Prior configuration bytes and mutation-target metadata are retained
privately for rollback. Empty inboxes and deduplicated notices print zero bytes.

## Verification and remaining limits

- Tests derive envelope and event expectations from the installed harness docs:
  Grok's `user-guide/10-hooks.md` and Antigravity's customization `docs/hooks.md`.
- The Antigravity regression failed nine assertions against the prior hook;
  the adapter passes them. Grok-shaped fixture input verifies its existing input
  contract and hourly context.
- The complete `./test` includes the new harness suite. It covers templates,
  session/project isolation, cwd precedence and fallback, exact hourly boundaries,
  immediate content changes, empty-output silence and PLAN reminders on removal.
- Four adapter mutants are detected: malformed nested output, collapsed
  conversation identity, missing workspace fallback, and `{}` during silence.
- Full local suite, `nix build`, skill validator and plugin validator pass.
- **Live model receipt remains pending for both harnesses.** Grok was idle at
  inspection, and no Antigravity agent was running. Configuration discovery and
  direct command fixtures are not model-delivery evidence. Verify receipt when
  each harness next naturally acts; do not start or wake an agent for this test.

Claude's live hourly verification is tracked separately in PLAN and
[the hourly evidence](hourly-hook-reminders.md). Codex received a real post-tool
reminder there, with its elapsed hour explicitly simulated.
