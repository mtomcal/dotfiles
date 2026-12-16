#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/harness.sh"

test_codex_sync_preserves_system_skills_and_prunes_stale_managed_links() {
    local home
    local dotfiles
    local source

    new_tmp_var home
    new_tmp_var dotfiles
    source="$dotfiles/skills/pstack-enhanced/skills"
    mkdir -p "$home/.codex/skills/.system" "$dotfiles/codex" "$source/current"
    : > "$source/current/SKILL.md"
    cp "$DOTFILES_DIR/codex/sync-skills.sh" "$dotfiles/codex/sync-skills.sh"
    chmod +x "$dotfiles/codex/sync-skills.sh"
    ln -s "$source/missing" "$home/.codex/skills/stale"
    ln -s "$dotfiles/shared/skills/legacy" "$home/.codex/skills/legacy"
    ln -s "$dotfiles/skills/codex/rpi-prd" "$home/.codex/skills/rpi-prd"

    HOME="$home" "$dotfiles/codex/sync-skills.sh" --quiet

    [[ -d "$home/.codex/skills/.system" ]] || fail "Codex built-in skills were removed"
    assert_symlink_to "$home/.codex/skills/current" "$source/current"
    [[ ! -e "$home/.codex/skills/stale" && ! -L "$home/.codex/skills/stale" ]] ||
        fail "stale Codex skill link was not removed"
    [[ ! -e "$home/.codex/skills/legacy" && ! -L "$home/.codex/skills/legacy" ]] ||
        fail "legacy shared skill link was not removed"
    [[ ! -e "$home/.codex/skills/rpi-prd" && ! -L "$home/.codex/skills/rpi-prd" ]] ||
        fail "retired skills/codex link was not removed"
}

test_repository_uses_pstack_enhanced_submodule_for_codex_skills() {
    local harness

    for harness in claude copilot; do
        [[ -d "$DOTFILES_DIR/skills/$harness" ]] || fail "missing skills/$harness"
    done
    [[ ! -e "$DOTFILES_DIR/skills/codex" ]] || fail "retired skills/codex root still exists"
    [[ ! -e "$DOTFILES_DIR/shared/skills" ]] || fail "legacy shared skill root still exists"
    [[ ! -e "$DOTFILES_DIR/skills/pi" ]] || fail "retired Pi skill root still exists"

    grep -q 'url = https://github.com/mtomcal/pstack-enhanced' "$DOTFILES_DIR/.gitmodules" ||
        fail "skills/pstack-enhanced submodule is not declared with the https URL"
    [[ "$(git -C "$DOTFILES_DIR" ls-files -s skills/pstack-enhanced)" == 160000* ]] ||
        fail "skills/pstack-enhanced is not a gitlink"
    [[ -f "$DOTFILES_DIR/skills/pstack-enhanced/skills/poteto-mode/SKILL.md" ]] ||
        fail "skills submodule is not checked out; run: git submodule update --init --recursive"
}

run_tests "skills layout"
