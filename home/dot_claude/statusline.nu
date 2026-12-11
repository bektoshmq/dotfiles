# Claude Code status line: model · effort │ ctx tokens/size (%) │ 5h % · wk % │ dir · branch
# Groups are split by a dim │, parts inside a group by ·. A part or group with
# no data is left out. Wired up in ~/.claude/settings.json (statusLine), which
# runs `nu --stdin` so the session JSON arrives as $in.

def color [code: int, text: string] { $"\e[($code)m($text)\e[0m" }

def pct [n: number] { $"($n | math round)%" }

# Compact token count: 950, 160k, 1m, 1.5m.
def tokens [n: number] {
  if $n >= 1_000_000 {
    $"($n / 1_000_000 | math round --precision 1 | into string | str replace -r '\.0$' '')m"
  } else if $n >= 1000 {
    $"($n / 1000 | math round)k"
  } else {
    $"($n)"
  }
}

def main [] {
  let s = ($in | from json)
  let part_sep = $" \e[2m·\e[0m "
  let group_sep = $" \e[2m│\e[0m "

  # Model and its reasoning effort.
  let model = ($s.model?.display_name? | default "")
  let effort = ($s.effort?.level? | default "")
  let model_group = if $model != "" {
    [$model $effort] | where $it != "" | each { color 36 $in } | str join $part_sep
  }

  # Context: 160k/1m (16%), or just the percentage before token counts exist.
  let ctx = $s.context_window?.used_percentage?
  let size = $s.context_window?.context_window_size?
  let usage = $s.context_window?.current_usage?
  let used = if $usage != null {
    ($usage.input_tokens? | default 0) + ($usage.cache_creation_input_tokens? | default 0) + ($usage.cache_read_input_tokens? | default 0)
  }
  let ctx_group = if $used != null and $size != null {
    let suffix = if $ctx != null { $" \((pct $ctx)\)" } else { "" }
    color 33 $"ctx (tokens $used)/(tokens $size)($suffix)"
  } else if $ctx != null {
    color 33 $"ctx (pct $ctx)"
  }

  # Plan usage: 5-hour session and weekly limits.
  let five = $s.rate_limits?.five_hour?.used_percentage?
  let week = $s.rate_limits?.seven_day?.used_percentage?
  let limits_group = [
    (if $five != null { color 35 $"5h (pct $five)" })
    (if $week != null { color 35 $"wk (pct $week)" })
  ] | compact | str join $part_sep

  let dir = ($s.workspace?.current_dir? | default ".")
  let branch = (do { ^git --no-optional-locks -C $dir symbolic-ref --short -q HEAD } | complete | get stdout | str trim)
  # Directory, with the home folder shortened to ~, then the git branch.
  let home = $env.HOME
  let short_dir = if $dir == $home { "~" } else if ($dir | str starts-with $"($home)/") { $dir | str replace $home "~" } else { $dir }
  let place_group = [
    (color 34 $short_dir)
    (if $branch != "" { color 32 $branch })
  ] | compact | str join $part_sep

  [$model_group $ctx_group $limits_group $place_group]
  | compact --empty
  | str join $group_sep
  | print --no-newline $in
}
