#!/bin/bash
# Claude Code status line. Reads the status-line JSON on stdin, prints two lines.
set -u

# Settings. Modules render in the order listed; remove one to hide it.
# Styles are space-separated words: "bold", a theme color name (foreground), "on:<name>" (background),
# or a raw SGR code such as "1;31". Icons are Nerd Font code points in hex.
# THEME is one of catppuccin-latte, catppuccin-frappe, catppuccin-macchiato, catppuccin-mocha, dracula,
# gruvbox-dark, gruvbox-light, nord, one-dark, rose-pine, rose-pine-dawn, solarized-dark, solarized-light, tokyo-night or tokyo-night-day
THEME=catppuccin-macchiato
LINE1="account dir git pr package model agent lines cache peak"
LINE2="context five_hour seven_day extra cost"
# Modules removed, in this order, while their line is too wide. Unlisted modules and those at warn or critical level always stay.
DROP_ORDER="package lines agent pr cost peak cache seven_day"
WIDTH_MARGIN=4 # columns Claude Code needs free to show a line untruncated
CONTEXT_BAR_WIDTH=20 # cells in the context bar; 0 hides it
LIMIT_BAR_WIDTH=10   # cells in the 5h and 7d bars; 0 hides them
DIR_MAX_DEPTH=5 # directory components kept, like starship's truncation_length
PEAK_TZ=America/Los_Angeles
PEAK='{"days": [1, 5], "hours": [5, 11]}' # Monday to Friday, 05:00 to 10:59
# [warn, critical]: percent, USD, points ahead of an even pace (pace), or percent of the cache TTL elapsed (cache).
LEVELS='{"context": [60, 75], "limits": [75, 90], "pace": [10, 25], "cost": [20, 40], "cache": [90, 100]}'
PACE_MIN_ELAPSED=20 # percent of a 5h or 7d window that must elapse before its pace can color it
ACCOUNT_ALIASES='{"Personal Workspace": "Personal"}'
MODEL_STYLES='{"haiku": "bold green", "sonnet": "bold mauve", "opus": "bold pink", "fable": "bold peach", "mythos": "bold red"}'
EFFORT_STYLES='{"low": "green", "medium": "teal", "high": "yellow", "xhigh": "bold peach", "max": "bold red"}'
STYLES='{
  "account": "bold base on:blue", "account_edge": "blue", "dir": "bold lavender", "read_only": "red",
  "git": "bold mauve", "git_status": "bold red", "package": "bold peach",
  "model": "bold blue", "effort": "teal",
  "agent": "lavender", "separator": "surface2", "context": "sapphire", "context_unknown": "overlay0", "context_beyond": "surface2",
  "limits": "teal", "cost": "green", "cost_critical": "peach", "lines": "overlay0", "pr": "mauve", "pr_approved": "green", "pr_pending": "yellow",
  "pr_changes_requested": "peach", "pr_draft": "overlay0", "fast": "bold yellow", "lines_added": "green",
  "lines_removed": "red", "cache": "sky", "cache_critical": "peach", "peak": "bold peach", "warn": "yellow", "critical": "bold red"
}'
ICONS='{
  "account": "F2BD", "read_only": "F033E", "branch": "F418", "package": "F03D7", "model": "F4BC",
  "effort": "F140B", "agent": "F0B7B", "context": "F01BC", "five_hour": "F051B",
  "seven_day": "F00ED", "reset": "F006A", "extra": "F0084", "cost": "F0114", "peak": "F0954",
  "bar_filled": "EE04", "bar_empty": "EE01", "separator": "2502", "sub_separator": "EB8A",
  "pill_left": "E0B6", "pill_right": "E0B4", "lines": "F440", "pr": "F407", "fast": "F0907", "cache_warm": "F0238", "cache_cold": "F0717"
}'
PALETTE='{}' # colors that replace those of the theme, such as {"red": "#ff0000"}
# Every theme defines the same color names, which STYLES uses.
THEMES='{
  "catppuccin-latte": {
    "blue": "#1e66f5", "lavender": "#7287fd", "sapphire": "#209fb5", "teal": "#179299", "sky": "#04a5e5", "green": "#40a02b", "yellow": "#df8e1d",
    "peach": "#fe640b", "red": "#d20f39", "mauve": "#8839ef", "pink": "#ea76cb", "overlay0": "#9ca0b0", "surface2": "#acb0be", "base": "#eff1f5"},
  "catppuccin-frappe": {
    "blue": "#8caaee", "lavender": "#babbf1", "sapphire": "#85c1dc", "teal": "#81c8be", "sky": "#99d1db", "green": "#a6d189", "yellow": "#e5c890",
    "peach": "#ef9f76", "red": "#e78284", "mauve": "#ca9ee6", "pink": "#f4b8e4", "overlay0": "#737994", "surface2": "#626880", "base": "#303446"},
  "catppuccin-macchiato": {
    "blue": "#8aadf4", "lavender": "#b7bdf8", "sapphire": "#7dc4e4", "teal": "#8bd5ca", "sky": "#91d7e3", "green": "#a6da95", "yellow": "#eed49f",
    "peach": "#f5a97f", "red": "#ed8796", "mauve": "#c6a0f6", "pink": "#f5bde6", "overlay0": "#6e738d", "surface2": "#5b6078", "base": "#24273a"},
  "catppuccin-mocha": {
    "blue": "#89b4fa", "lavender": "#b4befe", "sapphire": "#74c7ec", "teal": "#94e2d5", "sky": "#89dceb", "green": "#a6e3a1", "yellow": "#f9e2af",
    "peach": "#fab387", "red": "#f38ba8", "mauve": "#cba6f7", "pink": "#f5c2e7", "overlay0": "#6c7086", "surface2": "#585b70", "base": "#1e1e2e"},
  "dracula": {
    "blue": "#bd93f9", "lavender": "#d6acff", "sapphire": "#8be9fd", "teal": "#8be9fd", "sky": "#a4ffff", "green": "#50fa7b", "yellow": "#f1fa8c",
    "peach": "#ffb86c", "red": "#ff5555", "mauve": "#bd93f9", "pink": "#ff79c6", "overlay0": "#6272a4", "surface2": "#6272a4", "base": "#282a36"},
  "gruvbox-dark": {
    "blue": "#83a598", "lavender": "#d5c4a1", "sapphire": "#83a598", "teal": "#8ec07c", "sky": "#8ec07c", "green": "#b8bb26", "yellow": "#fabd2f",
    "peach": "#fe8019", "red": "#fb4934", "mauve": "#d3869b", "pink": "#d3869b", "overlay0": "#928374", "surface2": "#665c54", "base": "#282828"},
  "gruvbox-light": {
    "blue": "#076678", "lavender": "#504945", "sapphire": "#076678", "teal": "#427b58", "sky": "#427b58", "green": "#79740e", "yellow": "#b57614",
    "peach": "#af3a03", "red": "#9d0006", "mauve": "#8f3f71", "pink": "#8f3f71", "overlay0": "#928374", "surface2": "#bdae93", "base": "#fbf1c7"},
  "nord": {
    "blue": "#81a1c1", "lavender": "#d8dee9", "sapphire": "#88c0d0", "teal": "#8fbcbb", "sky": "#88c0d0", "green": "#a3be8c", "yellow": "#ebcb8b",
    "peach": "#d08770", "red": "#bf616a", "mauve": "#b48ead", "pink": "#b48ead", "overlay0": "#616e88", "surface2": "#4c566a", "base": "#2e3440"},
  "one-dark": {
    "blue": "#61afef", "lavender": "#abb2bf", "sapphire": "#61afef", "teal": "#56b6c2", "sky": "#56b6c2", "green": "#98c379", "yellow": "#e5c07b",
    "peach": "#d19a66", "red": "#e06c75", "mauve": "#c678dd", "pink": "#c678dd", "overlay0": "#5c6370", "surface2": "#4b5263", "base": "#282c34"},
  "rose-pine": {
    "blue": "#31748f", "lavender": "#e0def4", "sapphire": "#9ccfd8", "teal": "#95b1ac", "sky": "#9ccfd8", "green": "#95b1ac", "yellow": "#f6c177",
    "peach": "#ebbcba", "red": "#eb6f92", "mauve": "#c4a7e7", "pink": "#ebbcba", "overlay0": "#6e6a86", "surface2": "#524f67", "base": "#191724"},
  "rose-pine-dawn": {
    "blue": "#286983", "lavender": "#464261", "sapphire": "#56949f", "teal": "#6d8f89", "sky": "#56949f", "green": "#6d8f89", "yellow": "#ea9d34",
    "peach": "#d7827e", "red": "#b4637a", "mauve": "#907aa9", "pink": "#d7827e", "overlay0": "#9893a5", "surface2": "#cecacd", "base": "#faf4ed"},
  "solarized-dark": {
    "blue": "#268bd2", "lavender": "#93a1a1", "sapphire": "#268bd2", "teal": "#2aa198", "sky": "#2aa198", "green": "#859900", "yellow": "#b58900",
    "peach": "#cb4b16", "red": "#dc322f", "mauve": "#6c71c4", "pink": "#d33682", "overlay0": "#586e75", "surface2": "#586e75", "base": "#002b36"},
  "solarized-light": {
    "blue": "#268bd2", "lavender": "#586e75", "sapphire": "#268bd2", "teal": "#2aa198", "sky": "#2aa198", "green": "#859900", "yellow": "#b58900",
    "peach": "#cb4b16", "red": "#dc322f", "mauve": "#6c71c4", "pink": "#d33682", "overlay0": "#93a1a1", "surface2": "#93a1a1", "base": "#fdf6e3"},
  "tokyo-night": {
    "blue": "#7aa2f7", "lavender": "#c0caf5", "sapphire": "#7dcfff", "teal": "#73daca", "sky": "#89ddff", "green": "#9ece6a", "yellow": "#e0af68",
    "peach": "#ff9e64", "red": "#f7768e", "mauve": "#9d7cd8", "pink": "#bb9af7", "overlay0": "#565f89", "surface2": "#545c7e", "base": "#1a1b26"},
  "tokyo-night-day": {
    "blue": "#2e7de9", "lavender": "#3760bf", "sapphire": "#007197", "teal": "#118c74", "sky": "#07879d", "green": "#587539", "yellow": "#8c6c3e",
    "peach": "#b15c00", "red": "#f52a65", "mauve": "#7847bd", "pink": "#9854f1", "overlay0": "#848cb5", "surface2": "#a8aecb", "base": "#e1e2e7"}
}'

# A regex avoids starting jq on the critical path; JSON escapes (any backslash) need the real parser.
read_cwd() {
  local key re
  cwd=""
  case $input in *\\*) cwd=$(jq -rn --argjson in "$input" '$in | .workspace.current_dir // .cwd // empty'); return ;; esac
  for key in current_dir cwd; do
    re="\"$key\"[[:space:]]*:[[:space:]]*\"([^\"]*)\""
    if [[ $input =~ $re ]]; then
      cwd=${BASH_REMATCH[1]}
      return
    fi
  done
}

account_name() {
  jq -r '.oauthAccount.organizationName // empty' "${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json" 2>/dev/null
}

# Prints the branch and its status symbols, matching starship's git_branch and git_status defaults.
git_branch_status() {
  git --no-optional-locks status --porcelain=v2 --branch --show-stash 2>/dev/null | awk '
    /^# branch.head / { head = ($3 == "(detached)") ? "HEAD" : $3 }
    /^# branch.ab /   { ahead = substr($3, 2) + 0; behind = substr($4, 2) + 0 }
    /^# stash /       { stashed = 1 }
    /^[12] / {
      x = substr($2, 1, 1); y = substr($2, 2, 1)
      if (x ~ /[MAT]/) staged = 1
      if (y ~ /[MA]/) modified = 1
      if ($2 ~ /D/) deleted = 1
      if ($2 ~ /R/) renamed = 1
    }
    /^u /  { conflicted = 1 }
    /^\? / { untracked = 1 }
    END {
      if (head == "") exit
      s = (conflicted ? "=" : "") (stashed ? "$" : "") (deleted ? "✘" : "") (renamed ? "»" : "") \
          (modified ? "!" : "") (staged ? "+" : "") (untracked ? "?" : "")
      if (ahead && behind) s = s "⇕"; else if (ahead) s = s "⇡"; else if (behind) s = s "⇣"
      print head; print s
    }'
}

# Picks $branch's merge ref out of every branch.*.merge, so git config needn't wait for git status.
read_remote_branch() {
  local key ref
  while read -r key ref; do
    [ "$key" = "branch.$branch.merge" ] && remote_branch=${ref#refs/heads/}
  done <<<"$1"
  [ "$remote_branch" = "$branch" ] && remote_branch=""
}

toml_version() {
  awk -v section="$2" -v q="'" '
    { sub(/\r$/, "") }
    /^[ \t]*\[/ { h = $0; sub(/^[ \t]+/, "", h); sub(/[ \t]*(#.*)?$/, "", h); p = (h == section); next }
    p && match($0, "^[ \t]*version[ \t]*=[ \t]*[\"" q "]") {
      rest = substr($0, RLENGTH + 1)
      print substr(rest, 1, index(rest, substr($0, RLENGTH, 1)) - 1)
      exit
    }' "$1"
}

# Starship's package module for the manifests used here, in its order: the first
# manifest that yields a version wins, and private npm packages yield none.
package_version() {
  local v=""
  [ -f Cargo.toml ] && v=$(toml_version Cargo.toml '[package]')
  [ -z "$v" ] && [ -f package.json ] && v=$(jq -r 'select(.private != true) | .version // empty' package.json 2>/dev/null)
  [ -z "$v" ] && [ -f pyproject.toml ] && v=$(toml_version pyproject.toml '[project]')
  [ -z "$v" ] && [ -f pyproject.toml ] && v=$(toml_version pyproject.toml '[tool.poetry]')
  [ -z "$v" ] && [ -f gradle.properties ] && v=$(awk '
    { sub(/\r$/, "") }
    /^[ \t]*version[ \t]*[=: \t]/ { sub(/^[ \t]*version[ \t]*[=:]?[ \t]*/, ""); sub(/[ \t]+$/, ""); print; exit }' gradle.properties)
  [ -n "$v" ] && echo "v${v#v}"
}

IFS= read -r -d "" input
exec 3< <(account_name)
read_cwd
top="" prefix="" branch="" remote_branch="" git_status="" package="" read_only=false
if cd "${cwd:-.}" 2>/dev/null; then
  cwd=$PWD
  # git status is the slowest lookup: everything else runs while it does.
  exec 4< <(git_branch_status)
  exec 5< <(package_version)
  { read -r top; read -r prefix; } < <(git rev-parse --show-toplevel --show-prefix 2>/dev/null)
  merge_refs=""
  [ -n "$top" ] && merge_refs=$(git config --get-regexp '^branch\..*\.merge$' 2>/dev/null)
  [ -w . ] || read_only=true
  { read -r branch; read -r git_status; } <&4
  [ -n "$branch" ] && read_remote_branch "$merge_refs"
  read -r package <&5
fi
IFS= read -r account <&3

TZ=$PEAK_TZ jq -nr -f /dev/stdin \
  --argjson in "$input" \
  --arg line1 "$LINE1" --arg line2 "$LINE2" --arg drop_order "$DROP_ORDER" \
  --arg columns "${COLUMNS:-}" --argjson width_margin "$WIDTH_MARGIN" \
  --argjson context_bar_width "$CONTEXT_BAR_WIDTH" --argjson limit_bar_width "$LIMIT_BAR_WIDTH" \
  --argjson dir_max_depth "$DIR_MAX_DEPTH" --argjson pace_min_elapsed "$PACE_MIN_ELAPSED" \
  --argjson peak "$PEAK" --argjson levels "$LEVELS" --argjson aliases "$ACCOUNT_ALIASES" \
  --argjson model_styles "$MODEL_STYLES" --argjson effort_styles "$EFFORT_STYLES" \
  --argjson styles "$STYLES" --argjson icons "$ICONS" \
  --arg theme "$THEME" --argjson themes "$THEMES" --argjson palette_overrides "$PALETTE" \
  --arg account "$account" --arg home "$HOME" --arg cwd "$cwd" --arg top "$top" --arg prefix "$prefix" \
  --argjson read_only "$read_only" --arg branch "$branch" --arg remote_branch "$remote_branch" \
  --arg git_status "$git_status" --arg package "$package" <<'JQ'
# The default theme fills in the colors a theme lacks, and replaces an unknown theme.
($themes["catppuccin-macchiato"]
  + ($themes[$theme] // ("statusline: unknown theme: \($theme)\n" | stderr | empty) // {})
  + $palette_overrides) as $palette
|
def hex: ascii_upcase | explode | reduce .[] as $c (0; . * 16 + (if $c >= 65 then $c - 55 else $c - 48 end));
# Nerd Font glyphs outside the BMP (nf-md-*) by code point, rather than as "\u" surrogate pairs.
def glyph: [hex] | implode;
def rgb($layer): ltrimstr("#") as $x | [range(0; 3) as $i | $x[$i * 2:$i * 2 + 2] | hex]
  | "\($layer);2;\(join(";"))";
def sgr: split(" ") | map(
    if . == "bold" then "1"
    elif startswith("on:") then $palette[ltrimstr("on:")] | rgb(48)
    elif test("^[0-9;]+$") then .
    else $palette[.] | rgb(38) end)
  | join(";");
def paint($style; $text): "\u001b[\($style | sgr)m\($text)\u001b[0m";
def link($url): if ($url // "") == "" then . else "\u001b]8;;\($url)\u0007\(.)\u001b]8;;\u0007" end;
# Terminal columns: escape sequences and combining marks take none, CJK characters and emoji take two.
def visible_width:
  gsub("\u001b\\[[0-9;]*m|\u001b\\]8;;[^\u0007]*\u0007|\\p{Mn}|\u200d"; "")
  | gsub("[\\x{1100}-\\x{115F}\\x{231A}-\\x{231B}\\x{23E9}-\\x{23F3}\\x{25FD}-\\x{25FE}\\x{2600}-\\x{27BF}\\x{2B1B}-\\x{2B55}\\x{2E80}-\\x{A4CF}\\x{AC00}-\\x{D7A3}\\x{F900}-\\x{FAFF}\\x{FE30}-\\x{FE6F}\\x{FF00}-\\x{FF60}\\x{FFE0}-\\x{FFE6}\\x{1F300}-\\x{1FAFF}\\x{20000}-\\x{3FFFD}]"; "xx")
  | length;
def times($n): if $n > 0 then . * $n else "" end;
def words: map(select(. != "")) | join(" ");
def pct: rint + 0;
def money: (. * 100 | round) as $c | "\($c / 100 | floor).\($c % 100 | tostring | if length < 2 then "0" + . else . end)";
# A "<kind>_warn" or "<kind>_critical" style overrides the shared one for that kind.
def severity($value; $kind): $levels[$kind] as [$warn, $critical]
  | if $value >= $critical then 2 elif $value >= $warn then 1 else 0 end;
def with_alert($severity): {text: ., alert: ($severity > 0)};
def level($value; $kind; $normal): severity($value; $kind) as $severity
  | if $severity == 2 then $styles["\($kind)_critical"] // $styles.critical
    elif $severity == 1 then $styles["\($kind)_warn"] // $styles.warn else $normal end;
def duration: (. / 60 | floor) as $m | ($m / 60 | floor) as $h | ($h / 24 | floor) as $d
  | if $d > 0 then "\($d)d\($h % 24)h" elif $h > 0 then "\($h)h\($m % 60)m" elif $m > 0 then "\($m)m" else "\(floor)s" end;
def time_left: if . == null then "?" elif . <= now then "now" else . - now | duration end;
def tokens: if . >= 1000000 then "\(. / 100000 | round / 10)M" elif . >= 1000 then "\(. / 1000 | round)k" else tostring end;

($icons | map_values(glyph)) as $icon
| (($columns | tonumber? // 0) - $width_margin) as $max_width

| def separator: " " + paint($styles.separator; $icon.separator) + " ";
  def bar($pct; $width): ([[$pct * $width / 100 | floor, $width] | min, 0] | max) as $filled
    | ($icon.bar_filled | times($filled)) + ($icon.bar_empty | times($width - $filled));
  # Dims the cells past $limit_pct; jq slices strings by code point, one per cell.
  def split_bar($pct; $limit_pct; $width; $style):
    bar($pct; $width) as $cells
    | ([[$limit_pct * $width / 100 | round, $width] | min, 0] | max) as $limit
    | paint($style; $cells[:$limit]) + paint($styles.context_beyond; $cells[$limit:]);
  # How far usage is behind (+) or ahead of (-) an even spread over the window.
  def pace($elapsed; $used): $elapsed - $used | round + 0;
  def signed_pct: if . >= 0 then "+\(.)%" else "\(.)%" end;
  def ttl_secs: if . == "5m" then 300 else 3600 end;

  # Starship's directory rules: contract to the repo root (unless it is $HOME) or to ~,
  # keep the last $dir_max_depth components, and mark a path not starting at ~ or / with "…/".
  def dir_path:
    (if $top != "" and $top != $home then
       ($top | split("/") | last) + ($prefix | rtrimstr("/") | if . != "" then "/" + . else "" end)
     elif $cwd == $home then "~"
     elif ($cwd | startswith($home + "/")) then "~" + ($cwd | ltrimstr($home))
     else $cwd end)
    | (ltrimstr("/") | split("/")) as $parts
    | (if ($parts | length) > $dir_max_depth then $parts[-$dir_max_depth:] | join("/") else . end)
    | if . == "~" or startswith("~/") or startswith("/") then . else "…/" + . end;

  def account:
    ($aliases[$account] // $account) as $name
    | if $name == "" then empty
      else paint($styles.account_edge; $icon.pill_left) + paint($styles.account; "\($icon.account) \($name)")
        + paint($styles.account_edge; $icon.pill_right) end;

  def dir:
    paint($styles.dir; dir_path)
    + (if $read_only then paint($styles.read_only; " \($icon.read_only)") else "" end);

  def git:
    if $branch == "" then empty
    else paint($styles.git; "\($icon.branch) \($branch)\(if $remote_branch != "" then ":" + $remote_branch else "" end)")
      + (if $git_status != "" then " " + paint($styles.git_status; "[\($git_status)]") else "" end) end;

  # GitLab merge requests are numbered !N, GitHub pull requests #N.
  def pr:
    $in.pr.number // empty
    | (if $in.pr.kind == "mr" then "!" else "#" end) as $mark
    | paint($styles["pr_\($in.pr.review_state)"] // $styles.pr; "\($icon.pr) \($mark)\(.)") | link($in.pr.url);

  def package: if $package == "" then empty else paint($styles.package; "\($icon.package) \($package)") end;

  def model:
    ($in.model.id // "" | ascii_downcase) as $id
    | (first($model_styles | to_entries[] | .key as $pattern | select($id | test($pattern)) | .value) // $styles.model) as $style
    | $in.effort.level as $effort
    | paint($style; "\($icon.model) \($in.model.display_name // $in.model.id // "?")")
      + (if $effort == null then ""
         else " " + paint($styles.separator; $icon.sub_separator) + " "
           + paint($effort_styles[$effort] // $styles.effort; "\($icon.effort) \($effort)") end)
      + (if $in.fast_mode == true
         then " " + paint($styles.separator; $icon.sub_separator) + " " + paint($styles.fast; $icon.fast) else "" end);

  def agent: $in.agent.name // empty | paint($styles.agent; "\($icon.agent) \(.)");

  def context:
    $in.context_window as $cw
    | $cw.used_percentage as $ctx
    | $cw.context_window_size as $size
    | ($cw.total_input_tokens // 0) as $used
    | (if $ctx == null then $styles.context_unknown else level($ctx; "context"; $styles.context) end) as $style
    # used_percentage is relative to the auto-compact window, so that window is $used * 100 / $ctx.
    | [paint($style; "\($icon.context) ctx"),
       if $context_bar_width == 0 then empty
       elif $size == null or ($ctx // 0) == 0 or $used == 0 then paint($style; bar($ctx // 0; $context_bar_width))
       else split_bar($used * 100 / $size; $used * 10000 / ($ctx * $size); $context_bar_width; $style) end,
       paint($style; "\($ctx // 0 | pct)%"),
       if $size == null then empty
       else paint($style; "\($icon.sub_separator) \($used | tokens)/\($size | tokens)") end]
    | join(" ") | with_alert(severity($ctx; "context"));

  # Claude Code drops a window once its resets_at passes, until the next API response starts a new one.
  def limit_window($name; $label; $window_secs):
    $in.rate_limits[$name] // empty
    | . as $w
    | ($w.used_percentage // 0) as $used
    | $w.resets_at as $resets_at
    | (if $resets_at == null or $resets_at <= now then [null, null]
       else (100 - ($resets_at - now) * 100 / $window_secs) as $elapsed
         | [$elapsed, pace($elapsed; $used)] end) as [$elapsed, $pace]
    # The worse of the usage level and the pace level; early in a window one burst would put it far ahead of pace.
    | ([severity($used; "limits"),
        if $pace != null and $elapsed >= $pace_min_elapsed then severity(-$pace; "pace") else 0 end] | max) as $severity
    | paint([$styles.limits, $styles.warn, $styles.critical][$severity];
        [$icon[$name], $label, bar($used; $limit_bar_width), "\($used | pct)%", $icon.sub_separator,
         $icon.reset, ($resets_at | time_left), $icon.sub_separator, (if $pace == null then "?" else $pace | signed_pct end)] | words)
    | with_alert($severity);

  def extra:
    $in.rate_limits.spend_limit // empty
    | (.used_percentage // 0) as $used
    | paint(level($used; "limits"; $styles.limits);
        [$icon.extra, "extra",
         if .used_usd != null and .limit_usd != null then "$\(.used_usd | money)/$\(.limit_usd | money)"
         else "\($used | pct)%" end,
         .period // "", $icon.sub_separator, $icon.reset, (.resets_at | time_left)] | words)
    | with_alert(severity($used; "limits"));

  def cost:
    ($in.cost.total_cost_usd // 0) as $cost
    | paint(level($cost; "cost"; $styles.cost); "\($icon.cost) $\($cost | money)")
    | with_alert(severity($cost; "cost"));

  def lines:
    ($in.cost.total_lines_added // 0) as $added
    | ($in.cost.total_lines_removed // 0) as $removed
    | if $added == 0 and $removed == 0 then empty
      else paint($styles.lines; $icon.lines) + " " + paint($styles.lines_added; "+\($added)")
        + " " + paint($styles.lines_removed; "−\($removed)") end;

  def cache:
    $in.prompt_cache // empty
    | select(.caching_observed == true)
    | (if .warm == true and .expires_at != null then [.expires_at - now, 0] | max else 0 end) as $left
    | (100 - $left * 100 / (.ttl | ttl_secs)) as $elapsed
    | paint(level($elapsed; "cache"; $styles.cache);
        if $left > 0
        then [$icon.cache_warm, ($left | duration),
              if .hit_ratio == null then empty else $icon.sub_separator, "\(.hit_ratio * 100 | pct)% hit" end]
        else [$icon.cache_cold, "cold",
              if (.recache_tokens_if_cold // 0) == 0 then empty
              else $icon.sub_separator, (.recache_tokens_if_cold | tokens) end] end | words)
    | with_alert(severity($elapsed; "cache"));

  def peak:
    (now | localtime) as $t
    | if $t[6] >= $peak.days[0] and $t[6] <= $peak.days[1] and $t[3] >= $peak.hours[0] and $t[3] < $peak.hours[1]
      then paint($styles.peak; "\($icon.peak) Peak") else empty end;

  def segment($name):
    if $name == "account" then account
    elif $name == "dir" then dir
    elif $name == "git" then git
    elif $name == "pr" then pr
    elif $name == "package" then package
    elif $name == "model" then model
    elif $name == "agent" then agent
    elif $name == "context" then context
    elif $name == "five_hour" then limit_window("five_hour"; "5h"; 18000)
    elif $name == "seven_day" then limit_window("seven_day"; "7d"; 604800)
    elif $name == "extra" then extra
    elif $name == "cost" then cost
    elif $name == "lines" then lines
    elif $name == "cache" then cache
    elif $name == "peak" then peak
    else empty end;

  # The account pill is followed by a space; every other module by a separator.
  def join_modules:
    reduce .[] as $m
      ({prev: null, out: ""};
       .out += (if .prev == null then "" elif .prev == "account" then " " else separator end) + $m.text
       | .prev = $m.name)
    | .out;

  def fit($drop_order):
    . as $modules
    | def without($dropped): $modules | map(select(.name | IN($dropped[]) | not)) | join_modules;
      def fits($dropped): $max_width <= 0 or (without($dropped) | visible_width) <= $max_width;
      [$drop_order[] | select(IN($modules[] | select(.alert | not) | .name))] as $droppable
    | reduce $droppable[] as $name ([]; if fits(.) then . else . + [$name] end)
    # Dropping a wide module can leave room for narrower ones dropped before it.
    | reduce reverse[] as $name (.; (. - [$name]) as $fewer | if fits($fewer) then $fewer else . end)
    | without(.);

  # A failing module is dropped and logged to stderr, which `claude --debug` shows.
  def render($names):
    [$names | split(" ")[] | select(. != "") as $name
     | (try segment($name) catch ("statusline: \($name): \(.)\n" | stderr | empty))
     | if type == "object" then . else {text: ., alert: false} end
     | .name = $name]
    | fit($drop_order | split(" ") | map(select(. != "")));

  render($line1), render($line2)
JQ
