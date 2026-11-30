#!/usr/bin/env bash
# Links this repo's Claude Code config into ~/.claude and registers the MCP
# servers at user scope. Safe to re-run.
#
# Anything already at a link's location that isn't the right link is moved
# aside to <name>.bak.<timestamp> rather than deleted.
#
# The MCP step needs the claude CLI. If it isn't on PATH (for example when
# Claude Code only runs from the VS Code extension), set CLAUDE_BIN to the
# binary's path.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
STAMP="$(date +%Y%m%d%H%M%S)"

link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "ok       $dest"
    return
  fi
  if [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak.$STAMP"
    echo "backup   $dest -> $dest.bak.$STAMP"
  fi
  ln -s "$src" "$dest"
  echo "linked   $dest -> $src"
}

link "$REPO/claude/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
link "$REPO/claude/statusline-command.sh" "$CLAUDE_DIR/statusline-command.sh"

for skill in "$REPO"/claude/skills/*/; do
  skill="${skill%/}"
  link "$skill" "$CLAUDE_DIR/skills/$(basename "$skill")"
done

CLAUDE_BIN="${CLAUDE_BIN:-$(command -v claude || true)}"
if [[ -z "$CLAUDE_BIN" ]]; then
  echo "skipped  MCP servers: claude CLI not found (set CLAUDE_BIN)" >&2
  exit 0
fi
if ! command -v jq >/dev/null; then
  echo "skipped  MCP servers: jq not found" >&2
  exit 0
fi

# Remove then re-add so the user-scope entry always matches the repo.
for name in $(jq -r 'keys[]' "$REPO/claude/mcp-servers.json"); do
  "$CLAUDE_BIN" mcp remove --scope user "$name" >/dev/null 2>&1 || true
  "$CLAUDE_BIN" mcp add-json --scope user "$name" \
    "$(jq -c --arg n "$name" '.[$n]' "$REPO/claude/mcp-servers.json")" >/dev/null
  echo "mcp      $name"
done
