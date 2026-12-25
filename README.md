# dotfiles

Shell, editor, terminal and git config for personal and work machines, on macOS and Linux.

## Install

Needs [just](https://just.systems), [Nushell](https://www.nushell.sh), [Neovim](https://neovim.io),
[Starship](https://starship.rs), [zoxide](https://github.com/ajeetdsouza/zoxide),
[mise](https://mise.jdx.dev) and [fzf](https://github.com/junegunn/fzf).
[carapace](https://carapace.sh) adds completions if it's installed.

```bash
git clone git@github.com:omarshaarawi/.dotfiles.git ~/.dotfiles
cd ~/.dotfiles
just link
just login-shell   # make nu the login shell
```

`just link` never overwrites a file that differs from the repo copy. It prints `SKIP` and exits
non-zero so you can compare the two. It also removes links to files the repo has since deleted.
`just check` reports missing links and `just unlink` removes them all.

## What's here

| Path | Notes |
|------|-------|
| `.config/nushell` | Login shell on both machines |
| `.config/nvim` | See its [README](.config/nvim/README.md). Reviewing diffs: [PR_REVIEW_FLOW.md](PR_REVIEW_FLOW.md) |
| `.config/ghostty` | Rex reads this file too, so it stays even where Ghostty isn't installed |
| `.config/starship` | Prompt |
| `.gitconfig` | Aliases, `gh` as the credential helper. Identity is chosen by home directory, `.gitconfig-personal` for the ones listed |
| `.claude/skills-work` | Work skills, encrypted |
| `.claude/commands` | Global slash commands. Add a `.md` file and rerun `just link` |
| `.claude/statusline-command.sh` | Claude Code status line |
| `.scripts/browse-box.sh` | Sets up the dev box's always-on browser |
| `.scripts/claude-audit.py` | Counts agent failure modes in Claude session logs |

Agent skills, `CLAUDE.md` and `AGENTS.md` live in the private `skills` repo and are synced by
Skillshare. Claude's `settings.json` is a separate file on each machine and isn't tracked.

## Work machines

Restore the age key from 1Password to `~/.config/age/dotfiles-work.txt`, then:

```bash
just set-work   # creates .config/nushell/work.nu from the example (gitignored)
just link       # also decrypts the work skills
```

Work has no git identity in the repo yet. If the home directory isn't listed in `.gitconfig`, git
refuses to commit until you add an `includeIf` for it that points at a file with the work name and
email. After editing a work skill, run `just encrypt-work <name>` and commit the
result. `just decrypt-work <name>` replaces the local copy with the repo's.

## Nushell

On macOS a nu login shell has no `XDG_CONFIG_HOME`, so `just link` also links `env.nu` and
`config.nu` into `~/Library/Application Support/nushell`. History and generated integrations stay
outside the repo, in nu's data directory.

- `env.nu` builds `PATH` and the environment, including what `path_helper` and `brew shellenv`
  provide on macOS. On Linux it starts from `~/.profile`.
- `config.nu` holds settings, keybindings and commands. It regenerates the starship, zoxide, mise
  and carapace integrations on every start.
- `personal.nu` or `work.nu` is sourced last, depending on `~/.is_work_machine`.
- Agents run commands through zsh or bash, not nu. Their environment comes from `~/.zshenv`,
  `~/.zprofile` and `~/.profile`, which are local to each machine.

Programs that expect `$SHELL` to be POSIX are pinned: nvim uses `/bin/sh`, and `FZF_DEFAULT_OPTS`
sets `--with-shell '/bin/sh -c'`.

| Key | Action |
|-----|--------|
| `ctrl+r` | History search (hindsight, where installed) |
| `ctrl+t`, `ctrl+space` | fzf: insert file paths |
| `alt+c` | fzf: cd into a directory |
