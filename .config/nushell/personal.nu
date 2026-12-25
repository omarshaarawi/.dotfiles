$env.GITHUB_USERNAME = "omarshaarawi"

if $nu.os-info.name == "macos" {
    $env.SSH_AUTH_SOCK = $nu.home-dir | path join Library "Group Containers" 2BUA8C4S2C.com.1password t agent.sock
}

def --wrapped claude-work [...args] {
    with-env { CLAUDE_CONFIG_DIR: ($nu.home-dir | path join .claude-bloombilt) } { ^claude ...$args }
}
