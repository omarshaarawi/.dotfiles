# My Neovim Config

- Built-in plugin manager
- Built-in LSP system

## Quick Start

### 1. Install Plugins

On first startup, Nvim will clone all plugins declared in `vim.pack.add()` to:

```
~/.local/share/nvim/site/pack/core/opt/
```

### 2. Build native matchers

Run `make` in the telescope-fzf-native.nvim plugin directory and `cargo build --release --locked` in blink.cmp after installation or native source changes. Blink tracks stable 1.x. Tree-sitter uses main for its async installer, which needs the `tree-sitter` CLI on `PATH` to compile parsers.

The default Bloombilt colorscheme follows the terminal background. Use `:set background=light` or `:set background=dark` to switch manually.

### 3. Install LSP Servers

Install language servers for the languages you use:

```bash
# Go
brew install gopls golangci-lint

# Lua
brew install lua-language-server

# Rust
rustup component add rust-analyzer

# JavaScript/TypeScript
npm install -g typescript-language-server

# Python
pip install pyright

# Zig
# (zls must be built from source or use zigup)

# See https://github.com/neovim/nvim-lspconfig/blob/master/doc/server_configurations.md
```

## Updating Plugins

Inside Nvim:
```vim
:lua vim.pack.update()
```

**View installed plugins:**
```vim
:lua =vim.pack.get()
```

**Manually remove a plugin:**
```vim
:lua vim.pack.del({'plugin-name'})
```

## Reviewing agent changes

Press `<leader>dd` (Space, then `dd`) or run `:CodeDiff` to review working-tree changes as an agent edits files. Press `<leader>dh` for the current file history. CodeDiff refreshes its file list automatically. Use `]f` and `[f` to move between changed files, `]c` and `[c` for hunks, and `q` to close the review tab.

Staging and discard keymaps are disabled in CodeDiff. Use `<leader>gs` for Git status and `<leader>hs` to stage a hunk with Gitsigns.

Use `<leader>ts` to toggle the document outline for buffers with LSP symbol support.

## Guided source tours

Navi opens a sequence of source locations with notes alongside the code. To try the included tour of this Neovim config:

```sh
cd ~/.dotfiles
nvim -c 'NaviLoad .config/nvim/tours/neovim-config.json'
```

Press `<leader>nn` for the next stop, `<leader>np` for the previous stop, or `<leader>nc` to clear the tour. You can load another JSON tour with `:NaviLoad path/to/tour.json`.

## Reviewing with T3 Code

Press Space y f to copy a Git-relative file reference or Space y p to copy an
absolute one. In visual mode, either shortcut includes the selected line range.
Paste the reference into the T3 thread for the same worktree.

Use ZR in plain Neovim to restart and restore the session after saving changes.

Run `neorex PATH` in Rex to try native panes with this config. NeoRex's one-tab
limit affects tab-based plugins such as CodeDiff. Open those reviews in plain
`nvim`. The Rex config enables native NeoRex selection and input prompts.
