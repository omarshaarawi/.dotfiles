$env.config.show_banner = false
$env.config.edit_mode = "emacs"
$env.config.buffer_editor = "nvim"

$env.config.history = {
    file_format: "sqlite"
    max_size: 1_000_000
    sync_on_enter: true
    # Shared across sessions, like zsh's SHARE_HISTORY.
    isolation: false
    # Pinned so the login shell (no XDG_CONFIG_HOME) and child shells (XDG set) share one file.
    path: ($nu.data-dir | path join history.sqlite3)
    ignore_space_prefixed: true
}

# Deletes go to the macOS Trash (`rm --permanent` to skip it). Replaces zsh's `rm -i`
# without prompting on every `rm -rf`.
$env.config.rm.always_trash = true

$env.config.keybindings ++= [
    {
        name: word_left_alt
        modifier: alt
        keycode: left
        mode: [emacs vi_insert]
        event: { edit: movewordleft }
    }
    {
        name: word_right_alt
        modifier: alt
        keycode: right
        mode: [emacs vi_insert]
        event: { until: [{ send: historyhintwordcomplete } { edit: movewordright }] }
    }
    {
        name: fzf_insert_file
        modifier: control
        keycode: char_t
        mode: [emacs vi_insert]
        event: { send: executehostcommand cmd: "fzf-insert-file" }
    }
    {
        name: fzf_insert_file_space
        modifier: control
        keycode: space
        mode: [emacs vi_insert]
        event: { send: executehostcommand cmd: "fzf-insert-file" }
    }
    {
        name: fzf_cd
        modifier: alt
        keycode: char_c
        mode: [emacs vi_insert]
        event: { send: executehostcommand cmd: "fzf-cd" }
    }
]

# Terminal title is the current directory's name; `cly` overrides it while claude runs.
def set-title [title: string] { print --no-newline $"(ansi osc)0;($title)(char bel)" }
$env.config.hooks.pre_prompt ++= [{|| set-title ($env.PWD | path basename) }]

# Integrations regenerate into nu's vendor autoload dir, which nu loads right after this file.
# Regenerating every start keeps them in step with brew/mise upgrades.
let vendor = $nu.data-dir | path join vendor autoload
mkdir $vendor
[
    [file bin args];
    [starship.nu starship [init nu]]
    [zoxide.nu zoxide [init nushell]]
    [mise.nu mise [activate nu]]
    [carapace.nu carapace [_carapace nushell]]
]
| each {|integration|
    let target = $vendor | path join $integration.file
    if (which $integration.bin | is-empty) {
        rm --force --permanent $target
    } else {
        # One broken tool must not stop the rest of this file: report it and keep the last good copy.
        let out = do { run-external $integration.bin ...$integration.args } | complete
        if $out.exit_code == 0 {
            $out.stdout | save --force $target
        } else {
            print --stderr $"config.nu: ($integration.bin) init failed, keeping the previous ($integration.file): ($out.stderr | str trim)"
        }
    }
}
| ignore

def fzf-preview-opts [] {
    ["--preview" "if [ -d {} ]; then ls -la {}; else head -200 {}; fi"]
}

# ctrl+t / ctrl+space: insert the picked paths at the cursor.
def fzf-insert-file [] {
    let picked = do --ignore-errors { ^fzf --multi ...(fzf-preview-opts) } | lines
    if ($picked | is-not-empty) {
        commandline edit --insert ($picked | each { to nuon } | str join " ")
    }
}

# alt+c: cd into the picked directory.
def --env fzf-cd [] {
    let picked = do --ignore-errors { ^fzf --walker dir,follow,hidden ...(fzf-preview-opts) } | str trim
    if ($picked | is-not-empty) { cd $picked }
}

alias vim = nvim
alias vi = nvim

# Long listing, newest last (zsh's `ls -larht`).
def ll [path: path = "."] { ls --all --long $path | sort-by modified }

alias nuconfig = config nu
alias gitconfig = nvim ~/.gitconfig
alias sshconfig = nvim ~/.ssh/config
alias starshipconfig = nvim ~/.config/starship/starship.toml
alias ghosttyconfig = nvim ~/.config/ghostty/config

# Edit a scratch file with the given extension, deleted when the editor exits.
def tmp [ext: string = "txt"] {
    let file = mktemp --tmpdir $"tmp.XXXXXXXXXX.($ext)"
    run-external $env.EDITOR $file
    rm --permanent $file
}

# Run claude with the terminal title pinned to "<dir>: <args>" (claude rewrites it otherwise).
def --wrapped cly [...args] {
    let dir = $env.PWD | path basename
    let title = $"($dir): ($args | str join ' ')"
    let pin = job spawn { loop { set-title $title; sleep 1sec } }
    try {
        ^claude --dangerously-skip-permissions ...$args
    } finally {
        job kill $pin
        set-title $dir
    }
}

# Not $nu.default-config-dir: on macOS the login shell has no XDG_CONFIG_HOME, so that
# points at ~/Library/Application Support/nushell, which only holds links to env.nu and config.nu.
const nu_dir = $nu.home-dir | path join .config nushell
const machine_file = if ($nu.home-dir | path join .is_work_machine | path exists) {
    $nu_dir | path join work.nu
} else {
    $nu_dir | path join personal.nu
}
source (if ($machine_file | path exists) { $machine_file })

const hindsight_nu = $nu.home-dir | path join git hindsight shell hindsight.nu
source (if ($hindsight_nu | path exists) { $hindsight_nu })
