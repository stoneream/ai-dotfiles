#!/bin/bash

set -eu

usage() {
  echo "Usage: $0 [--dry-run]" >&2
}

DRY_RUN=0

case "${1:-}" in
  "") ;;
  --dry-run) DRY_RUN=1 ;;
  *)
    usage
    exit 2
    ;;
esac

if [ "$#" -gt 1 ]; then
  usage
  exit 2
fi

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)
SOURCE_PATH="$REPO_ROOT/.claude/settings.json"
TARGET_HOME=${APPLY_CLAUDE_HOME:-"$HOME"}
TARGET_PATH="$TARGET_HOME/.claude/settings.json"

if [ ! -f "$SOURCE_PATH" ]; then
  echo "source file not found: $SOURCE_PATH" >&2
  exit 1
fi

if [ ! -f "$TARGET_PATH" ]; then
  echo "target file not found: $TARGET_PATH" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required but not found" >&2
  exit 1
fi

NOTIFY_SCRIPT="${AGENT_NOTIFY_SCRIPT:-$REPO_ROOT/agent-play-notify.sh}"

merged=$(jq --slurpfile src <(sed "s|NOTIFY_SCRIPT_PATH|$NOTIFY_SCRIPT|g" "$SOURCE_PATH") \
  '($src[0].permissions.allow // []) as $new_allow
   | [.permissions.allow[]? | select(startswith("mcp__"))] as $mcp_allow
   | .permissions = $src[0].permissions
   | .permissions.allow = ($new_allow + $mcp_allow | unique)
   | .hooks = $src[0].hooks
   | (if ($src[0] | has("sandbox")) then .sandbox = $src[0].sandbox else . end)
   | (if ($src[0] | has("language")) then .language = $src[0].language else . end)' \
  "$TARGET_PATH")

if [ "$(jq -S . "$TARGET_PATH")" = "$(echo "$merged" | jq -S .)" ]; then
  echo "already up to date: $TARGET_PATH"
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "would update: $TARGET_PATH"
  echo "$merged" | jq .
else
  echo "$merged" | jq . > "$TARGET_PATH"
  echo "updated: $TARGET_PATH"
fi
