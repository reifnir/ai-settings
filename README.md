# AI Settings

This repo is intended to keep any common configuration, agents, MCP config, etc that I want to share amongst my computers.

It is initially for use with Claude, but I expect to use it with others.

## Layout

```
claude/
  CLAUDE.md              global instructions, linked to ~/.claude/CLAUDE.md
  skills/<name>/         personal skills, each linked to ~/.claude/skills/<name>
  mcp-servers.json       MCP servers, registered at user scope
  statusline-command.sh  status line script, linked to ~/.claude/statusline-command.sh
CLAUDE.md                instructions for working on this repo
install.sh               creates the links and registers the MCP servers
```

`~/.claude/settings.json` is deliberately not synced. To use the status line, point `statusLine` at the linked script in each machine's own settings:

```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline-command.sh" }
```

The script needs `jq` and `bc`.

## Setup on a new computer

```sh
./install.sh
```

The script is safe to re-run. If something other than the right link is already at a link's location, the script moves it aside to `<name>.bak.<timestamp>` rather than deleting it.

Registering MCP servers needs the `claude` CLI and `jq`. If `claude` isn't on your PATH (for example when you only use the VS Code extension), point `CLAUDE_BIN` at the binary:

```sh
CLAUDE_BIN=~/.vscode-server/extensions/anthropic.claude-code-<version>-linux-x64/resources/native-binary/claude ./install.sh
```

Re-run the script after adding a skill or MCP server here. Each skill is linked individually because `~/.claude/skills/` also holds folders that Claude Code syncs from claude.ai.
