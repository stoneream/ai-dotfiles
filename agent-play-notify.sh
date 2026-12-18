#!/bin/bash -u

# AIエージェント (Codex / Claude Code) の作業完了時に通知音を再生する。
#
# Codex: ~/.codex/config.toml
#   notify = ["bash", "/path/to/agent-play-notify.sh"]
#
# Claude Code: .claude/settings.json (hooks)
#   "Stop": [{"matcher":"","hooks":[{"type":"command","command":"/path/to/agent-play-notify.sh"}]}]
#
# 環境変数 AGENT_NOTIFY_SOUND (または CODEX_NOTIFY_SOUND) で音声ファイルを指定できる。
# 未指定・不在の場合はスクリプト同梱の notify.wav を使用する。

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

SOUND_FILE="${AGENT_NOTIFY_SOUND:-${CODEX_NOTIFY_SOUND:-}}"

if [[ -z "$SOUND_FILE" || ! -f "$SOUND_FILE" ]]; then
  SOUND_FILE="$SCRIPT_DIR/notify.wav"
fi

if [[ ! -f "$SOUND_FILE" ]]; then
  echo "notify sound file not found: $SOUND_FILE" >&2
  exit 1
fi

try_play() {
  cmd="$1"
  shift

  if ! command -v "$cmd" >/dev/null 2>&1; then
    return 1
  fi

  "$cmd" "$@" >/dev/null 2>&1
}

try_play afplay "$SOUND_FILE" && exit 0
try_play paplay "$SOUND_FILE" && exit 0
try_play aplay "$SOUND_FILE" && exit 0
try_play pw-play "$SOUND_FILE" && exit 0
try_play ffplay -nodisp -autoexit -loglevel quiet "$SOUND_FILE" && exit 0
try_play play -q "$SOUND_FILE" && exit 0

echo "no supported audio player found (afplay/paplay/aplay/pw-play/ffplay/play)" >&2
exit 1
