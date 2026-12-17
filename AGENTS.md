# harness-place

A plugin marketplace for both Claude Code and Codex.

## Layout

- `.claude-plugin/marketplace.json`: the Claude Code marketplace. Each entry is `{name, source: "./<plugin>", description}`.
- `.agents/plugins/marketplace.json`: the Codex marketplace. Each entry is `{name, source: {source: "local", path: "./<plugin>"}, policy, category}`.
- `<plugin>/.claude-plugin/plugin.json`: the Claude manifest (name, description, version, author).
- `<plugin>/.codex-plugin/plugin.json`: the Codex manifest (the same fields plus `interface`, `skills`, and optionally `mcpServers`).
- `<plugin>/skills/<skill>/SKILL.md`, `<plugin>/commands/`, `<plugin>/agents/`, `<plugin>/hooks/`, `<plugin>/.mcp.json` as needed.

## Rules

- Every plugin must be listed in both marketplace files and have both manifests.
- Keep `name`, `version`, and `description` identical across a plugin's two manifests.
- Bump a plugin's `version` in both manifests in any commit that changes the plugin. Installed copies from GitHub only update when the version changes.
- Run `claude plugin validate .` before committing.
