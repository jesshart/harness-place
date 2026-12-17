# harness-place

A plugin marketplace for Claude Code and Codex.

## Claude Code

```bash
# one step (Claude Code 2.1.275+)
/plugin install local --marketplace jesshart/harness-place

# from GitHub (installed copies update when a plugin's version is bumped)
claude plugin marketplace add jesshart/harness-place
# or from a local clone (loads files in place; edits apply on next session or /reload-plugins)
claude plugin marketplace add /path/to/harness-place

claude plugin install <plugin>@harness-place
claude plugin update <plugin>@harness-place
```

## Codex

The Codex marketplace lives at `.agents/plugins/marketplace.json`, and each plugin has a `.codex-plugin/plugin.json`.

## Plugins

| Plugin | Description |
| ------ | ----------- |
| `local` | Local harness utilities. Skills: `automating-rotations` (keeps a Boss/Developer/QA session team going past context limits), `deciding` (decisions as a submit-back artifact form) |
