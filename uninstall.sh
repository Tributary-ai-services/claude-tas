#!/usr/bin/env bash
# claude-tas uninstaller. Removes the launcher; asks before touching your token.
#
#   curl -fsSL https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/uninstall.sh | bash
#
# Plain `claude` is never modified, so there is nothing to restore.
set -euo pipefail
BIN="${CLAUDE_TAS_BIN_DIR:-$HOME/.local/bin}/claude-tas"
TOKEN_FILE="$HOME/.config/aiqg/tokens.env"

if [ -e "$BIN" ]; then rm -f "$BIN"; echo "Removed $BIN"; else echo "$BIN not found"; fi

if [ -e "$TOKEN_FILE" ]; then
  if [ -r /dev/tty ] && [ -w /dev/tty ]; then
    printf 'Also delete your stored token file %s? [y/N] ' "$TOKEN_FILE" > /dev/tty
    read -r ans < /dev/tty || ans=""
    case "$ans" in y|Y) rm -f "$TOKEN_FILE"; echo "Removed $TOKEN_FILE" ;; *) echo "Kept $TOKEN_FILE" ;; esac
  else
    echo "Kept $TOKEN_FILE (delete it yourself if you no longer need it)."
  fi
  echo "Remember to revoke the token under Settings → API tokens at https://aiqg.air-ops.net."
fi
