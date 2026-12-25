-- Neovim Configuration
-- Using vim.pack.add() (built-in plugin manager) and vim.lsp.config()

if vim.g.neorex then
    vim.g.neorex_config = { ui = { select = "rex", input = "rex" } }
end

-- Load core configuration modules
require("config.settings") -- Vim options and settings
require("config.keymaps")  -- Keybindings
require("config.autocmds") -- Autocommands
require("config.lsp")      -- LSP configuration

-- Plugin Management with vim.pack.add()
-- See :help vim.pack for details
-- Update all plugins with: :lua vim.pack.update()

-- Register and load plugins
vim.pack.add({
    -- Dependencies
    "https://github.com/nvim-lua/plenary.nvim",
    "https://github.com/rafamadriz/friendly-snippets",

    -- Core plugins
    "https://github.com/nvim-telescope/telescope.nvim",
    "https://github.com/nvim-telescope/telescope-fzf-native.nvim",
    { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
    "https://github.com/stevearc/oil.nvim",

    -- Git integration
    "https://github.com/lewis6991/gitsigns.nvim",
    "https://github.com/tpope/vim-fugitive",

    -- Navigation & workflow
    "https://github.com/mbbill/undotree",
    "https://github.com/folke/trouble.nvim",
    "https://github.com/kitlangton/navi.nvim",

    -- All in one
    "https://github.com/nvim-mini/mini.nvim.git",

    -- autocomplete
    { src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },

    -- Git review
    "https://github.com/esmuellert/codediff.nvim",
    "https://github.com/nvim-tree/nvim-web-devicons",

    -- Markdown
    "https://github.com/MeanderingProgrammer/render-markdown.nvim",
}, { load = true })

-- Plugin Configurations

-- Treesitter (nvim-treesitter main branch rewrite)
-- No `nvim-treesitter.configs` module anymore: no ensure_installed, no auto_install.
-- `install()` is async and a no-op for parsers already present. Parsers land in
-- stdpath('data')/site, which is already on the runtimepath.
-- Highlighting comes from Neovim itself (:h treesitter-highlight).
local ts = require('nvim-treesitter')

ts.install({ "lua", "vim", "vimdoc", "go", "rust", "javascript", "typescript", "markdown",
    "markdown_inline", "elixir", "heex", "svelte", "html", "yaml" })

-- Start highlighting on every filetype, installing the parser on demand if we
-- don't have it yet (the old `auto_install = true`).
vim.api.nvim_create_autocmd("FileType", {
    callback = function(ev)
        if pcall(vim.treesitter.start, ev.buf) then
            return
        end

        local lang = vim.treesitter.language.get_lang(ev.match)
        if not lang or not vim.list_contains(ts.get_available(), lang) then
            return
        end

        ts.install({ lang }):await(vim.schedule_wrap(function(err)
            if not err and vim.api.nvim_buf_is_valid(ev.buf) then
                pcall(vim.treesitter.start, ev.buf)
            end
        end))
    end,
})

-- Telescope
local telescope = require('telescope')
telescope.setup {
    pickers = {
        find_files = {
            find_command = { 'rg', '--files', '--hidden', '--no-ignore', '--sortr=modified', '--glob', '!.git', '--glob', '!node_modules' },
        },
        live_grep = {
            additional_args = { '--hidden', '--no-ignore', '--glob', '!.git', '--glob', '!node_modules' },
        },
        grep_string = {
            additional_args = { '--hidden', '--no-ignore', '--glob', '!.git', '--glob', '!node_modules' },
        },
    },
    defaults = {
        mappings = {
            i = {
                ["<C-j>"] = "move_selection_next",
                ["<C-k>"] = "move_selection_previous",
            }
        }
    }
}

pcall(telescope.load_extension, 'fzf')

local builtin = require('telescope.builtin')
-- File finding
vim.keymap.set('n', '<leader>pf', builtin.find_files, { desc = 'Find files (project)' })
vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = 'Find files' })
vim.keymap.set('n', '<C-p>', builtin.git_files, { desc = 'Find git files' })

-- Search
vim.keymap.set('n', '<leader>ps', function()
    builtin.grep_string({ search = vim.fn.input("Grep > ") })
end, { desc = 'Project search (grep)' })
vim.keymap.set('n', '<leader>pws', function()
    local word = vim.fn.expand("<cword>")
    builtin.grep_string({ search = word })
end, { desc = 'Search word under cursor' })
vim.keymap.set('n', '<leader>pWs', function()
    local word = vim.fn.expand("<cWORD>")
    builtin.grep_string({ search = word })
end, { desc = 'Search WORD under cursor' })
vim.keymap.set('n', '<leader>fg', builtin.live_grep, { desc = 'Live grep' })

-- Other
vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = 'Find buffers' })
vim.keymap.set('n', '<leader>fh', builtin.help_tags, { desc = 'Find help' })
vim.keymap.set('n', '<leader>vh', builtin.help_tags, { desc = 'Vim help tags' })

-- Oil.nvim
require("oil").setup({
    delete_to_trash = true,
    view_options = {
        show_hidden = true,
    },
    keymaps = {
        ["<C-h>"] = false,
    },
})
vim.keymap.set("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<space>-", require("oil").toggle_float, { desc = "Open oil in floating window" })

-- Gitsigns
require('gitsigns').setup {
    signs = {
        add          = { text = '│' },
        change       = { text = '│' },
        delete       = { text = '_' },
        topdelete    = { text = '‾' },
        changedelete = { text = '~' },
    },
    on_attach = function(bufnr)
        local gs = package.loaded.gitsigns

        local function map(mode, l, r, opts)
            opts = opts or {}
            opts.buffer = bufnr
            vim.keymap.set(mode, l, r, opts)
        end

        map('n', ']c', function()
            if vim.wo.diff then return ']c' end
            vim.schedule(function() gs.next_hunk() end)
            return '<Ignore>'
        end, { expr = true, desc = "Next hunk" })

        map('n', '[c', function()
            if vim.wo.diff then return '[c' end
            vim.schedule(function() gs.prev_hunk() end)
            return '<Ignore>'
        end, { expr = true, desc = "Previous hunk" })

        map('n', '<leader>hs', gs.stage_hunk, { desc = "Stage hunk" })
        map('n', '<leader>hr', gs.reset_hunk, { desc = "Reset hunk" })
        map('n', '<leader>hS', gs.stage_buffer, { desc = "Stage buffer" })
        map('n', '<leader>hu', gs.undo_stage_hunk, { desc = "Undo stage hunk" })
        map('n', '<leader>hR', gs.reset_buffer, { desc = "Reset buffer" })
        map('n', '<leader>hp', gs.preview_hunk, { desc = "Preview hunk" })
        map('n', '<leader>hb', function() gs.blame_line { full = true } end, { desc = "Blame line" })
        map('n', '<leader>tb', gs.toggle_current_line_blame, { desc = "Toggle line blame" })
        map('n', '<leader>hd', gs.diffthis, { desc = "Diff this" })
    end
}

-- Undotree (old-style plugin, no setup needed)
vim.keymap.set("n", "<leader>u", vim.cmd.UndotreeToggle, { desc = "Toggle Undotree" })

-- Trouble
local trouble = require("trouble")
trouble.setup({ focus = true })

vim.keymap.set("n", "<leader>ts", function()
    if vim.bo.filetype == "oil" or vim.bo.buftype ~= "" then
        vim.api.nvim_echo({ { "Open a source file to see its symbols." } }, false, {})
        return
    end

    if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentSymbol" }) == 0 then
        vim.api.nvim_echo({ { "No language server with document symbols attached to this file." } }, false, {})
        return
    end

    trouble.toggle({ mode = "symbols", focus = false })
end, { desc = "Document symbols" })

vim.keymap.set("n", "<leader>tt", function()
    trouble.toggle({ mode = "diagnostics" })
end, { desc = "Toggle Trouble Diagnostics" })

vim.keymap.set("n", "<leader>tT", function()
    trouble.toggle({
        mode = "diagnostics",
        filter = { buf = vim.api.nvim_get_current_buf() },
    })
end, { desc = "Toggle Trouble (buffer)" })

vim.keymap.set("n", "[t", function()
    if trouble.is_open() then
        trouble.prev({ skip_groups = true, jump = true })
    else
        vim.cmd.cprev()
    end
end, { desc = "Previous trouble/quickfix item" })

vim.keymap.set("n", "]t", function()
    if trouble.is_open() then
        trouble.next({ skip_groups = true, jump = true })
    else
        vim.cmd.cnext()
    end
end, { desc = "Next trouble/quickfix item" })

-- Blink.cmp (Completion engine)
require('blink.cmp').setup({
    keymap = { preset = 'default' },
    appearance = {
        nerd_font_variant = 'mono'
    },
    signature = { enabled = true },
    fuzzy = { implementation = "prefer_rust" },
})

-- Mini
require("mini.pairs").setup()
require("mini.ai").setup()
require("mini.surround").setup()

-- Theme
vim.cmd.colorscheme("bloombilt")

-- Render Markdown (in-buffer rendering)
require('render-markdown').setup({
    heading = {
        enabled = true,
        sign = false,
    },
    code = {
        enabled = true,
        sign = false,
        style = "full",
        border = "thin",
    },
    latex = { enabled = false },
})

vim.opt.number = true
vim.opt.relativenumber = true
-- $SHELL is nu; :!, system() and plugins expect POSIX
vim.opt.shell = "/bin/sh"

require("codediff").setup({
    keymaps = {
        view = {
            toggle_stage = false,
            stage_hunk = false,
            unstage_hunk = false,
            discard_hunk = false,
        },
        explorer = {
            stage_all = false,
            unstage_all = false,
            restore = false,
        },
    },
})
vim.keymap.set("n", "<leader>dd", "<cmd>CodeDiff<CR>", { desc = "CodeDiff: review changes" })
vim.keymap.set("n", "<leader>dh", "<cmd>CodeDiff history %<CR>", { desc = "CodeDiff: file history" })

-- Guided source tours
vim.keymap.set("n", "<leader>nn", "<cmd>NaviNext<CR>", { desc = "Navi: next stop" })
vim.keymap.set("n", "<leader>np", "<cmd>NaviPrev<CR>", { desc = "Navi: previous stop" })
vim.keymap.set("n", "<leader>nc", "<cmd>NaviClear<CR>", { desc = "Navi: clear tour" })

-- Notes
--
-- Update all plugins: :lua vim.pack.update()
-- See installed plugins: :lua =vim.pack.get()
--
-- LSP configurations in lsp/*.lua are automatically loaded by config/lsp.lua
