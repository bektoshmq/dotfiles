use std 'path add'

# Editor env vars for child processes
$env.EDITOR = "nvim"
$env.VISUAL = "nvim"

# On Windows, XDG dirs, Dev Drive caches and toolchain PATH entries are user
# environment variables set by chezmoi (.chezmoiscripts/*windows-user-env*),
# so every program sees them, not just Nushell.
if $nu.os-info.name != 'windows' {
  $env.XDG_CONFIG_HOME = $"($env.HOME)/.config"
  path add ~/.local/bin
  path add ~/go/bin
  path add ~/.cargo/bin
  path add /opt/homebrew/bin
  path add ~/.bun/bin
  path add ~/.orbstack/bin
}

# mise: apply the current tool env now, so tools are on PATH for the rest of
# startup and in `nu -c`. The hooks from `mise activate` only refresh it on
# prompt and directory changes.
if (which mise | is-not-empty) {
  let vars = (^mise env -s nu | from csv --noheaders --no-infer | rename op name value)
  for $var in $vars {
    if $var.op == "set" {
      if ($var.name | str uppercase) == "PATH" {
        $env.PATH = ($var.value | split row (char esep))
      } else {
        load-env {($var.name): $var.value}
      }
    } else if $var.op == "hide" and $var.name in $env {
      hide-env $var.name
    }
  }
}

# Tool init scripts. Nushell can't run generated code on the fly, so it is
# written to a vendor autoload dir, which Nushell sources after config.nu.
let vendor_autoload = ($nu.data-dir | path join "vendor" "autoload")
mkdir $vendor_autoload

let mise_autoload = ($vendor_autoload | path join "mise.nu")
if (which mise | is-not-empty) {
  # `mise activate nu` is a module (its `mise` wrapper is `export def main`),
  # so it has to be `use`d rather than sourced.
  let mise_module = ($nu.data-dir | path join "mise.nu")
  # mise still emits `str upcase`, deprecated since Nushell 0.114, and a
  # completer taking the legacy positional `context`; Nushell now binds
  # completer parameters by name, and `buffer` replaces `context`.
  (
    ^mise activate nu
    | str replace --all 'str upcase' 'str uppercase'
    | str replace '"nu-complete mise" [context: string]' '"nu-complete mise" [buffer: string]'
    | str replace '--line $context' '--line $buffer'
    | save -f $mise_module
  )
  $"use '($mise_module)'\n" | save -f $mise_autoload
} else {
  rm -f $mise_autoload
}

let zoxide_autoload = ($vendor_autoload | path join "zoxide.nu")
if (which zoxide | is-not-empty) {
  ^zoxide init nushell | save -f $zoxide_autoload
} else {
  rm -f $zoxide_autoload
}

# atuin: Ctrl+R opens shell history search; Up keeps Nushell's own history.
let atuin_autoload = ($vendor_autoload | path join "atuin.nu")
if (which atuin | is-not-empty) {
  ^atuin init nu --disable-up-arrow | save -f $atuin_autoload
} else {
  rm -f $atuin_autoload
}
