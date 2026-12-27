#!/usr/bin/env bash
# claude-tas installer.
#
#   curl -fsSL https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/install.sh | bash
#
# or download it, read it, then run it:
#
#   curl -fsSLO https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/install.sh
#   bash install.sh
#
# What it does: downloads `claude-tas` to ~/.local/bin, makes it executable,
# and (if you have a terminal) asks for your gateway token and stores it in
# ~/.config/aiqg/tokens.env with mode 600. It changes nothing else: no shell
# rc edits, no sudo.
#
# Options:  --no-token   skip the token prompt
#           --dir DIR    install into DIR instead of ~/.local/bin
# Env:      CLAUDE_TAS_REF   branch or tag to install (default: main)
set -euo pipefail

REPO="Tributary-ai-services/claude-tas"
REF="${CLAUDE_TAS_REF:-main}"
BASE="${CLAUDE_TAS_BASE_URL:-https://raw.githubusercontent.com/$REPO/$REF}"
BIN_DIR="${CLAUDE_TAS_BIN_DIR:-$HOME/.local/bin}"
CONF_DIR="$HOME/.config/aiqg"
TOKEN_FILE="$CONF_DIR/tokens.env"
ASK_TOKEN=1

while [ $# -gt 0 ]; do
  case "$1" in
    --no-token) ASK_TOKEN=0 ;;
    --dir) shift; BIN_DIR="${1:?--dir needs a path}" ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "install.sh: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '%s\n' "$*"; }
fail() { printf '\033[31minstall.sh: %s\033[0m\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || fail "curl is required"
command -v bash >/dev/null 2>&1 || fail "bash is required"

case "$(uname -s)" in
  Linux|Darwin) ;;
  *) fail "unsupported OS $(uname -s). On Windows, run this inside WSL." ;;
esac

if ! command -v claude >/dev/null 2>&1; then
  say "note: Claude Code ('claude') is not on your PATH yet. Install it first:"
  say "      https://docs.claude.com/en/docs/claude-code/setup"
fi

say "Downloading claude-tas ($REF) ..."
mkdir -p "$BIN_DIR"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL "$BASE/claude-tas" -o "$TMP" || fail "download failed from $BASE/claude-tas"
head -1 "$TMP" | grep -q '^#!/usr/bin/env bash' || fail "downloaded file is not the script (got a web page?)"
grep -q 'claude-tas' "$TMP" || fail "downloaded file does not look like claude-tas"
install -m 0755 "$TMP" "$BIN_DIR/claude-tas"
say "Installed $BIN_DIR/claude-tas ($("$BIN_DIR/claude-tas" --version 2>/dev/null || echo unknown version))"

HAVE_TOKEN=0
if [ -n "${TAS_GATEWAY_TOKEN:-}" ] || { [ -r "$TOKEN_FILE" ] && grep -q '^TAS_GATEWAY_TOKEN=tas_qg_live_' "$TOKEN_FILE"; }; then
  HAVE_TOKEN=1
  say "Gateway token already configured; leaving it alone."
fi

if [ "$HAVE_TOKEN" = 0 ] && [ "$ASK_TOKEN" = 1 ]; then
  if [ -r /dev/tty ] && [ -w /dev/tty ]; then
    say ""
    say "Paste your gateway token (starts with tas_qg_live_). Input is hidden."
    say "Get one at https://aiqg.air-ops.net → Settings → API tokens. Press Enter to skip."
    printf 'Token: ' > /dev/tty
    IFS= read -rs TOKEN < /dev/tty || TOKEN=""
    printf '\n' > /dev/tty
    TOKEN="$(printf '%s' "$TOKEN" | tr -d '[:space:]"')"
    if [ -z "$TOKEN" ]; then
      say "Skipped. Add it later (see README)."
    else
      case "$TOKEN" in
        tas_qg_live_*)
          mkdir -p "$CONF_DIR"
          chmod 700 "$CONF_DIR"
          ( umask 077; printf 'TAS_GATEWAY_TOKEN=%s\n' "$TOKEN" > "$TOKEN_FILE" )
          chmod 600 "$TOKEN_FILE"
          HAVE_TOKEN=1
          say "Saved to $TOKEN_FILE (mode 600)."
          ;;
        *) say "That does not start with tas_qg_live_, so it was NOT saved. Is it your Anthropic key? Re-run the installer." ;;
      esac
    fi
  else
    say "No terminal available for a token prompt; add the token yourself (see README)."
  fi
fi

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    say ""
    say "$BIN_DIR is not on your PATH. Add this line to ~/.bashrc or ~/.zshrc, then open a new terminal:"
    say "    export PATH=\"$BIN_DIR:\$PATH\""
    ;;
esac

say ""
say "Next:"
[ "$HAVE_TOKEN" = 1 ] || say "  1. Create a token (README, step 3) and save it: mkdir -p $CONF_DIR && printf 'TAS_GATEWAY_TOKEN=tas_qg_live_...\\n' > $TOKEN_FILE && chmod 600 $TOKEN_FILE"
say "  - claude-tas --check    verify the gateway and your token"
say "  - claude-tas            start Claude Code through the gateway"
say "  - claude                still goes direct to Anthropic"
