dotfiles := env("HOME") / ".dotfiles"

# Everything the repo owns, by its path under $HOME. link, unlink and check all read this list.
# Slash commands in .claude/commands/ are linked one by one, so machine-local ones can sit beside them.
paths := ".gitconfig .gitattributes .scripts .config/ghostty .config/nushell .config/nvim .config/starship .claude/statusline-command.sh"

# show available recipes
default:
    @just --list

# print "<source><tab><target>" for every link this machine should have
[private]
targets:
    #!/usr/bin/env bash
    set -euo pipefail
    cd "{{dotfiles}}"
    for p in {{paths}} .claude/commands/*.md; do
        printf '%s\t%s\n' "{{dotfiles}}/$p" "$HOME/$p"
    done
    # A nu login shell on macOS starts without XDG_CONFIG_HOME and reads its config from here.
    if [ "$(uname)" = Darwin ]; then
        for f in env.nu config.nu; do
            printf '%s\t%s\n' "{{dotfiles}}/.config/nushell/$f" "$HOME/Library/Application Support/nushell/$f"
        done
    fi

# link everything into place, and drop links to files this repo no longer has
link: prune
    #!/usr/bin/env bash
    set -euo pipefail
    skipped=0
    while IFS=$'\t' read -r src target; do
        mkdir -p "$(dirname "$target")"
        # A real file or directory is only replaced when it matches the repo copy exactly.
        if [ -e "$target" ] && [ ! -L "$target" ]; then
            if [ -f "$target" ] && cmp -s "$src" "$target"; then
                rm -f "$target"
            else
                echo "  SKIP $target (differs from the repo: move it aside, then rerun)"
                skipped=1
                continue
            fi
        fi
        ln -sfn "$src" "$target"
        echo "  $target"
    done < <(just targets)
    [ "$skipped" -eq 0 ]

# remove dangling links into this repo
prune:
    #!/usr/bin/env bash
    set -euo pipefail
    for dir in "$HOME" "$HOME/.config" "$HOME/.claude" "$HOME/.claude/commands" "$HOME/.claude/hooks" "$HOME/.claude/skills" "$HOME/.codex"; do
        [ -d "$dir" ] || continue
        while IFS= read -r l; do
            # Older links are relative (../.dotfiles/...), so match on the directory name.
            case "$(readlink "$l")" in
                *.dotfiles/*) [ -e "$l" ] || { rm "$l"; echo "  pruned $l"; } ;;
            esac
        done < <(find "$dir" -maxdepth 1 -type l)
    done

# remove every link this repo owns
unlink:
    #!/usr/bin/env bash
    set -euo pipefail
    while IFS=$'\t' read -r src target; do
        if [ "$(readlink "$target" || true)" = "$src" ]; then
            rm "$target"
            echo "  removed $target"
        fi
    done < <(just targets)

# fail if any link is missing or points somewhere else
check:
    #!/usr/bin/env bash
    set -euo pipefail
    bad=0
    while IFS=$'\t' read -r src target; do
        if [ "$(readlink "$target" || true)" = "$src" ]; then
            echo "  ok       $target"
        else
            echo "  MISSING  $target"
            bad=1
        fi
    done < <(just targets)
    [ "$bad" -eq 0 ]

# make nu the login shell (asks for your password; adds nu to /etc/shells with sudo if needed)
login-shell:
    #!/usr/bin/env bash
    set -euo pipefail
    nu_bin="$(command -v nu)" || { echo "nu is not installed (brew install nushell)"; exit 1; }
    if ! grep -qx "$nu_bin" /etc/shells; then
        echo "$nu_bin" | sudo tee -a /etc/shells >/dev/null
        echo "added $nu_bin to /etc/shells"
    fi
    chsh -s "$nu_bin"
    echo "login shell is now $nu_bin. open a new terminal."
