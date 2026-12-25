dotfiles := env("HOME") / ".dotfiles"

# Everything the repo owns, by its path under $HOME. link, unlink and check all read this list.
# Slash commands in .claude/commands/ are linked one by one, so machine-local ones can sit beside them.
paths := ".gitconfig .gitconfig-personal .gitconfig-work .gitattributes .scripts .config/ghostty .config/nushell .config/nvim .config/starship .claude/statusline-command.sh"

# Work skills, committed only as age-encrypted tarballs because this repo is public. On a work
# machine (~/.is_work_machine, see set-work) they are decrypted into ~/.claude/skills.
work_skills := "gameplan pactima-playwright zoom-hub aws-bento snapdocs-pr"
work_blobs := dotfiles / ".claude/skills-work"
age_key := env("HOME") / ".config/age/dotfiles-work.txt"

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
    if [ -f "$HOME/.is_work_machine" ]; then
        for name in {{work_skills}}; do
            [ -e "$HOME/.claude/skills/$name" ] || just decrypt-work "$name" || skipped=1
        done
    fi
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
    if [ -f "$HOME/.is_work_machine" ]; then
        for name in {{work_skills}}; do
            [ -e "$HOME/.claude/skills/$name" ] || { echo "  MISSING  ~/.claude/skills/$name (just decrypt-work $name)"; bad=1; }
        done
    fi
    [ "$bad" -eq 0 ]

# mark this as a work machine: nu sources work.nu, and link decrypts the work skills
set-work:
    #!/usr/bin/env bash
    set -euo pipefail
    touch "$HOME/.is_work_machine"
    work_nu="{{dotfiles}}/.config/nushell/work.nu"
    if [ ! -f "$work_nu" ]; then
        cp "$work_nu.example" "$work_nu"
        echo "created $work_nu, edit it for this machine"
    fi
    echo "now run: just link"

# mark this as a personal machine
set-personal:
    rm -f "$HOME/.is_work_machine"

# decrypt work skills into ~/.claude/skills, replacing local copies (all, or the ones named)
decrypt-work *names=work_skills:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -f "{{age_key}}" ] || { echo "no age key at {{age_key}}: restore it from 1Password, then rerun"; exit 1; }
    mkdir -p "$HOME/.claude/skills"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    for name in {{names}}; do
        # Unpack fully before touching the installed copy, so a bad key or blob can't delete it.
        age -d -i "{{age_key}}" "{{work_blobs}}/$name.tgz.age" | tar xzf - -C "$tmp"
        rm -rf "$HOME/.claude/skills/$name"
        mv "$tmp/$name" "$HOME/.claude/skills/$name"
        echo "  decrypted ~/.claude/skills/$name"
    done

# encrypt work skills from ~/.claude/skills into the repo (all, or the ones named)
encrypt-work *names=work_skills:
    #!/usr/bin/env bash
    set -euo pipefail
    for name in {{names}}; do
        [ -d "$HOME/.claude/skills/$name" ] || { echo "no skill at ~/.claude/skills/$name"; exit 1; }
        # -h: a skill can be a link into another library; archive its contents, not the link.
        tar czhf - -C "$HOME/.claude/skills" "$name" | age -R "{{work_blobs}}/recipients.txt" -o "{{work_blobs}}/$name.tgz.age"
        echo "  encrypted $name"
    done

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
