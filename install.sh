#!/bin/sh
# Run from a checkout of git@github.com:metamemelord/agents.git.
set -eu

dry_run=false
if [ "$#" -gt 1 ]; then
    printf '%s\n' 'Usage: sh install.sh [--dry-run]' >&2
    exit 2
elif [ "$#" -eq 1 ]; then
    case "$1" in
        --dry-run) dry_run=true ;;
        -h|--help) printf '%s\n' 'Usage: sh install.sh [--dry-run]'; exit 0 ;;
        *) printf 'Unknown argument: %s\n' "$1" >&2; exit 2 ;;
    esac
fi

: "${HOME:?Set HOME before running this installer}"
source_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
instructions="$source_dir/instructions.md"
[ -f "$instructions" ] || { printf 'Missing %s\n' "$instructions" >&2; exit 1; }

install_item() (
    if [ -e "$2" ] || [ -L "$2" ]; then
        printf 'Keeping existing %s\n' "$2"
    elif "$dry_run"; then
        printf 'Would install %s\n' "$2"
    else
        parent=$(dirname -- "$2")
        mkdir -p -- "$parent"
        staging=$(mktemp -d -- "$parent/.agent-install.XXXXXXXXXX")
        trap 'rm -rf -- "$staging"' 0
        trap 'exit 1' HUP INT TERM
        staged_item="$staging/${2##*/}"

        if [ -d "$1" ]; then
            mkdir -- "$staged_item"
            cp -RPp -- "$1/." "$staged_item"
        else
            cat -- "$1" > "$staged_item"
        fi

        # Move through the parent so a concurrent install cannot cause nesting.
        mv -n -- "$staged_item" "$parent/" || {
            [ -e "$2" ] || [ -L "$2" ] || exit 1
        }
        if [ -e "$staged_item" ]; then
            printf 'Keeping existing %s\n' "$2"
        else
            printf 'Installed %s\n' "$2"
        fi
    fi
)

install_agent() {
    # Look for an executable on PATH, without invoking the agent.
    command_path=$(command -v "$1") || return 0
    [ -f "$command_path" ] && [ -x "$command_path" ] || return 0
    found=true
    printf '\n%s\n' "$1"
    if [ "$1" = codex ] && [ -s "$(dirname -- "$2")/AGENTS.override.md" ]; then
        printf '%s\n' 'Codex gives the existing AGENTS.override.md precedence.'
    fi
    if [ -n "$2" ]; then
        install_item "$instructions" "$2"
    else
        printf 'For global Cursor instructions, paste %s into Cursor User Rules.\n' "$instructions"
    fi
    for skill in "$source_dir"/skills/*; do
        [ -d "$skill" ] && [ -f "$skill/SKILL.md" ] || continue
        install_item "$skill" "$3/${skill##*/}"
    done
}

found=false
xdg_config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
claude_home=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
copilot_home=${COPILOT_HOME:-"$HOME/.copilot"}
gemini_home=${GEMINI_CLI_HOME:-"$HOME"}/.gemini
opencode_home=${OPENCODE_CONFIG_DIR:-"$xdg_config_home/opencode"}
grok_home=${GROK_HOME:-"$HOME/.grok"}
kiro_home=${KIRO_HOME:-"$HOME/.kiro"}
amp_home=$xdg_config_home/amp

install_agent codex "${CODEX_HOME:-"$HOME/.codex"}/AGENTS.md" "$HOME/.agents/skills"
install_agent copilot "$copilot_home/copilot-instructions.md" "$copilot_home/skills"
install_agent claude "$claude_home/CLAUDE.md" "$claude_home/skills"
install_agent gemini "$gemini_home/GEMINI.md" "$gemini_home/skills"
install_agent agy "$HOME/.gemini/GEMINI.md" "$HOME/.gemini/config/skills"
install_agent opencode "$opencode_home/AGENTS.md" "$opencode_home/skills"
install_agent grok "$grok_home/AGENTS.md" "$grok_home/skills"
install_agent kiro-cli "$kiro_home/steering/agents.md" "$kiro_home/skills"
install_agent amp "$amp_home/AGENTS.md" "$amp_home/skills"
pi_home=${PI_CODING_AGENT_DIR:-"$HOME/.pi/agent"}
install_agent pi "$pi_home/AGENTS.md" "$pi_home/skills"

install_agent cursor-agent '' "$HOME/.cursor/skills"

if ! "$found"; then
    printf '%s\n' 'No supported agents found on PATH (codex, copilot, claude, gemini, agy, opencode, grok, kiro-cli, amp, pi, cursor-agent).'
fi
