# As the login shell, nu starts from launchd's bare environment: nothing runs
# /etc/zprofile's path_helper or `brew shellenv` for it, so this file does.

def macos-system-paths [] {
    if not ("/etc/paths" | path exists) { return [] }
    ["/etc/paths" ...(glob /etc/paths.d/* | sort)]
    | each { open --raw | lines }
    | flatten
    | str trim
    | where $it != ""
}

# On Linux, ~/.profile is what bash, zsh and the agents' shells load, so take the same
# login environment (Android SDK, bun, op token) from it. nu can't source sh: run it in sh
# and import the result.
if $nu.os-info.name == "linux" and ("~/.profile" | path expand | path exists) {
    ^/bin/sh -c '. "$HOME/.profile" >/dev/null 2>&1; env -0'
    | split row (char nul)
    | parse --regex '(?s)^(?<key>[^=]+)=(?<value>.*)$'
    | where key not-in [PWD OLDPWD SHLVL _ FILE_PWD CURRENT_FILE]
    | reduce --fold {} {|kv, acc| $acc | upsert $kv.key $kv.value }
    | update PATH { split row (char esep) }
    | load-env
}

# Highest priority first. Entries that don't exist on this machine are dropped,
# so the same list works on the Mac and the Linux dev server.
$env.PATH = [
    ~/bin
    # mise's nu hook only runs at a prompt; shims cover `nu -c` (e.g. T3 Code's env capture).
    ~/.local/share/mise/shims
    ~/.local/bin
    ~/.scripts
    ~/go/bin
    /usr/local/go/bin
    /opt/homebrew/bin
    /opt/homebrew/sbin
    /usr/local/bin
    ~/.turso
    ~/.bun/bin
    ~/.swiftly/bin
    ~/.cargo/bin
    ~/.vapi/bin
    /Library/Frameworks/Python.framework/Versions/3.11/bin
    ...($env.PATH? | default [])
    ...(macos-system-paths)
    ~/.config/.foundry/bin
    ~/.orbstack/bin
    /Applications/Obsidian.app/Contents/MacOS
]
| path expand --no-symlink
| uniq
| where { path exists }

load-env {
    EDITOR: nvim
    XDG_CONFIG_HOME: ($nu.home-dir | path join .config)
    STARSHIP_CONFIG: ($nu.home-dir | path join .config starship starship.toml)
    # cmdline-tools follows XDG_CONFIG_HOME to ~/.config/.android, the emulator doesn't; pin both to the one with the AVDs
    ANDROID_USER_HOME: ($nu.home-dir | path join .android)
    # fzf runs --preview/--bind commands through $SHELL, which is nu now. Keep those POSIX.
    FZF_DEFAULT_OPTS: "--height 100% --layout reverse --preview-window=wrap --with-shell '/bin/sh -c'"
}

if ("/opt/homebrew" | path exists) {
    load-env {
        HOMEBREW_PREFIX: /opt/homebrew
        HOMEBREW_CELLAR: /opt/homebrew/Cellar
        HOMEBREW_REPOSITORY: /opt/homebrew
        INFOPATH: /opt/homebrew/share/info
    }
}

if ("~/.swiftly" | path exists) {
    load-env {
        SWIFTLY_HOME_DIR: ($nu.home-dir | path join .swiftly)
        SWIFTLY_BIN_DIR: ($nu.home-dir | path join .swiftly bin)
        SWIFTLY_TOOLCHAINS_DIR: ($nu.home-dir | path join Library Developer Toolchains)
    }
}

# 1Password service account for unattended op. The file is `export KEY=value` lines shared with ~/.zshenv.
let op_env = $nu.home-dir | path join .config op sa.env
if ($op_env | path exists) {
    open --raw $op_env
    | lines
    | parse --regex '^\s*(?:export\s+)?(?<key>[A-Za-z_][A-Za-z0-9_]*)=(?<value>.*)$'
    | each {|kv| {$kv.key: ($kv.value | str trim --char '"' | str trim --char "'")} }
    | reduce --fold {} {|kv, acc| $acc | merge $kv }
    | load-env
}

$env.GITHUB_USERNAME = "omarshaarawi"
if $nu.os-info.name == "macos" {
    $env.SSH_AUTH_SOCK = $nu.home-dir | path join Library "Group Containers" 2BUA8C4S2C.com.1password t agent.sock
}

$env.T3CODE_TELEMETRY_ENABLED = "false"
$env.T3CODE_OTEL_SDK_DISABLED = "true"
$env.DO_NOT_TRACK = "1"
