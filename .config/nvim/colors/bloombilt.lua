-- Bloombilt, matched to T3 Code. Switch with :set background=light or dark.
vim.cmd("highlight clear")
vim.g.colors_name = "bloombilt"
local light = vim.o.background == "light"
local function paint(names, fg, bg, style)
    for name in names:gmatch("%S+") do
        local attrs = { fg = fg, bg = bg }
        if style then attrs[style] = true end
        vim.api.nvim_set_hl(0, name, attrs)
    end
end
if light then
    paint("Normal SignColumn EndOfBuffer", "#2a2420", "#ffffff")
    paint("NormalFloat Pmenu StatusLineNC TabLineFill", "#2a2420", "#faf7f2")
    paint("FloatBorder WinSeparator LineNr", "#736b63", "#faf7f2")
    paint("CursorLine ColorColumn", nil, "#faf7f2")
    paint("CursorLineNr Title Directory", "#102d2b", nil, "bold")
    paint("Visual PmenuSel StatusLine TabLineSel", "#2a2420", "#dbe7df")
    paint("Search", "#2a2420", "#f6e3ac")
    paint("IncSearch CurSearch Cursor", "#ffffff", "#102d2b")
    paint("Comment NonText", "#736b63", nil, "italic")
    paint("Statement Keyword PreProc Special @keyword", "#b4472f")
    paint("Function @function @function.call @function.method", "#1c5f58")
    paint("String Character @string", "#3d6641")
    paint("Constant Number Boolean Float @number", "#8a5e10")
    paint("Type @type", "#8a5e10")
    paint("Identifier @variable", "#2a2420")
    paint("Operator Delimiter", "#5f5650")
    paint("DiagnosticError ErrorMsg DiffDelete GitSignsDelete", "#a3293c")
    paint("DiagnosticWarn WarningMsg", "#b4472f")
    paint("DiagnosticInfo DiffChange GitSignsChange", "#1c5f58")
    paint("DiagnosticHint Added GitSignsAdd", "#3d6641")
    paint("DiffAdd", "#3d6641", "#eaf3ea")
    paint("DiffText", "#2a2420", "#dbe7df")
    for i, color in ipairs({ "#2a2420", "#a3293c", "#3d6641", "#8a5e10", "#1c5f58", "#923e2b", "#2b756b", "#736b63", "#5f5650", "#9c3a25", "#4f7a52", "#7a5208", "#24544e", "#b4472f", "#1f5c54", "#102d2b" }) do
        vim.g["terminal_color_" .. (i - 1)] = color
    end
else
    paint("Normal SignColumn EndOfBuffer", "#faf7f2", "#102d2b")
    paint("NormalFloat Pmenu StatusLineNC TabLineFill", "#faf7f2", "#0b2321")
    paint("FloatBorder WinSeparator LineNr", "#9db0a8", "#0b2321")
    paint("CursorLine ColorColumn", nil, "#1b3b37")
    paint("CursorLineNr Title Directory", "#ff9978", nil, "bold")
    paint("Visual PmenuSel StatusLine TabLineSel", "#faf7f2", "#376360")
    paint("Search", "#faf7f2", "#5a4d12")
    paint("IncSearch CurSearch Cursor", "#102d2b", "#ff9978")
    paint("Comment NonText", "#9db0a8", nil, "italic")
    paint("Statement Keyword PreProc Special @keyword", "#ff9978")
    paint("Function @function @function.call @function.method", "#8fd6ca")
    paint("String Character @string", "#a8cfa1")
    paint("Constant Number Boolean Float @number", "#ffc68c")
    paint("Type @type", "#ffc68c")
    paint("Identifier @variable", "#faf7f2")
    paint("Operator Delimiter", "#c2d0c9")
    paint("DiagnosticError ErrorMsg DiffDelete GitSignsDelete", "#ff8294")
    paint("DiagnosticWarn WarningMsg", "#ffc68c")
    paint("DiagnosticInfo DiffChange GitSignsChange", "#8fd6ca")
    paint("DiagnosticHint Added GitSignsAdd", "#93bb8d")
    paint("DiffAdd", "#93bb8d", "#1a3b30")
    paint("DiffText", "#faf7f2", "#376360")
    for i, color in ipairs({ "#102d2b", "#ff8294", "#93bb8d", "#ffc68c", "#8fd6ca", "#ff9978", "#6fc3b6", "#c2d0c9", "#9db0a8", "#ffb0bb", "#b5d6af", "#ffd7a8", "#9fdcd1", "#ffb59c", "#a5e8df", "#faf7f2" }) do
        vim.g["terminal_color_" .. (i - 1)] = color
    end
end
