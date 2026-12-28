# tobi-try integration. `try` is a parser keyword in Nushell, so expose it as `t`.
#
# `try` emits a bash script (cd, git clone, worktree, rename, ...) because it
# expects to be eval'd by a POSIX shell. Run that script in bash, then copy its
# final working directory back into Nushell. stdout carries the script, while
# the TUI renders and reads keys on the terminal.
def --env --wrapped t [...args: string] {
    let tries = ($env.HOME | path join "Work" "tries")
    let picked = (^try exec --path $tries ...$args e> /dev/tty | complete)

    if $picked.exit_code != 0 {
        print -n $picked.stdout
        return
    }

    let cwd_file = (mktemp)
    let script = ($picked.stdout | str trim --right)
    let runner = $"($script)\n__try_status=$?\nif [ \"$__try_status\" -eq 0 ]; then pwd > \"$1\"; fi\nexit $__try_status"
    let ran = (^bash -c $runner _ $cwd_file | complete)

    if ($ran.stdout | is-not-empty) { print -n $ran.stdout }
    if ($ran.stderr | is-not-empty) { print --stderr -n $ran.stderr }

    let dest = if $ran.exit_code == 0 { (open --raw $cwd_file | str trim) } else { "" }
    rm -f $cwd_file

    if ($dest | is-not-empty) {
        cd $dest
    }
}
