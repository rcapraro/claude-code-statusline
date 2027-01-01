<p align="center">
  <img src="assets/hero.png" alt="The status line under a Claude Code prompt: account, directory, git branch, pull request, package version, model, lines changed and cache on the first line; context, 5-hour limit, 7-day limit and cost on the second" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-a6da95?style=for-the-badge&labelColor=24273a" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/bash-3.2+-8aadf4?style=for-the-badge&labelColor=24273a&logo=gnubash&logoColor=8aadf4" alt="Bash 3.2 or later">
  <img src="https://img.shields.io/badge/macOS_%7C_Linux-c6a0f6?style=for-the-badge&labelColor=24273a" alt="macOS and Linux">
  <a href="https://catppuccin.com"><img src="https://img.shields.io/badge/catppuccin-f5bde6?style=for-the-badge&labelColor=24273a" alt="Catppuccin"></a>
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#modules">Modules</a> ·
  <a href="#configure">Configure</a> ·
  <a href="#troubleshooting">Troubleshooting</a>
</p>

A status line for [Claude Code](https://code.claude.com/docs/en/statusline) in one Bash script.

- **Pace, not only usage.** The 5-hour and 7-day limits show how far you are ahead of or behind an even spend.
- **Colors that mean something.** Context, limits, cost and cache turn yellow, then red or peach, at thresholds you set.
- **Matches your theme.** The four Catppuccin flavors are built in, and you can [add your own](#add-a-theme).
- **Fits your terminal.** Modules drop out in the order you choose when space runs out. One that is in alert never does.
- **Fails in parts.** If a module breaks, it disappears alone and the rest of the line stays.

## Levels

<img src="assets/states.png" alt="The same modules at normal, warning and critical level" width="100%">

The last figure of each limit is the pace. `+19%` means you have used 19 points less than an even spread over the window; `-13%` means 13 points more, so you would run out before the reset. In the context bar, the dimmed end is the part beyond the auto-compact threshold.

## Install

You need [jq](https://jqlang.org) 1.7 or later and a [Nerd Font](https://www.nerdfonts.com) v3 set in your terminal.

**1. Download the script**

```sh
mkdir -p ~/.claude
curl -fsSL https://raw.githubusercontent.com/rcapraro/claude-code-statusline/main/statusline.sh \
  -o ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

**2. Add it to `~/.claude/settings.json`**

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh",
    "refreshInterval": 60
  }
}
```

`refreshInterval` reruns the script every 60 seconds, so the countdowns keep moving while Claude Code is idle.

**3. Check it**

```sh
echo '{}' | ~/.claude/statusline.sh
```

Two colored lines mean it works. Claude Code shows the status line at its next update.

To update, run step 1 again. It replaces the whole file, so save the settings you changed and put them back afterwards.

To uninstall, remove the `statusLine` key and delete the script.

## Modules

| Module | Preview | Shows |
|:--|:--|:--|
| `account` | <img src="assets/modules/account.png" height="36" alt="Acme"> | Organization of the signed-in account |
| `dir` | <img src="assets/modules/dir.png" height="36" alt="…/aurora-api"> | Path from the repository root, or from `~` outside a repository |
| `git` | <img src="assets/modules/git.png" height="36" alt="feat/webhooks [!?⇡]"> | Branch, its remote branch if the name differs, and [status symbols](#git-symbols) |
| `pr` | <img src="assets/modules/pr.png" height="36" alt="#128"> | Pull or merge request, colored by [review state](#pull-request-colors); click to open it |
| `package` | <img src="assets/modules/package.png" height="36" alt="v2.4.0"> | [Version](#package-version) of the project in the current directory |
| `model` | <img src="assets/modules/model.png" height="36" alt="Opus 5.6, high effort, fast mode"> | Model, effort level, and a rabbit in fast mode |
| `agent` | <img src="assets/modules/agent.png" height="36" alt="reviewer"> | Agent the session runs as |
| `lines` | <img src="assets/modules/lines.png" height="36" alt="+482 −97"> | Lines added and removed |
| `cache` | <img src="assets/modules/cache.png" height="36" alt="49m, 94% hit"> | Time before the prompt cache expires and its hit ratio; once cold, the tokens to cache again |
| `peak` | <img src="assets/modules/peak.png" height="36" alt="Peak"> | Reminder during the peak hours you define |
| `context` | <img src="assets/modules/context.png" height="36" alt="ctx 34%, 268k/1M"> | Share of the auto-compact threshold used, and tokens over the full window |
| `five_hour` | <img src="assets/modules/five_hour.png" height="36" alt="5h 31%, resets in 2h30m, pace +19%"> | 5-hour limit, time to reset, pace |
| `seven_day` | <img src="assets/modules/seven_day.png" height="36" alt="7d 42%, resets in 3d11h, pace +8%"> | 7-day limit, time to reset, pace |
| `extra` | <img src="assets/modules/extra.png" height="36" alt="extra $314.12/$500.00 monthly, resets in 12d6h"> | Spend limit set by a Claude apps gateway |
| `cost` | <img src="assets/modules/cost.png" height="36" alt="$6.42"> | Estimated session cost |

A module with nothing to show is hidden. The limits, for instance, need a Claude subscription and appear after the first response.

### Git symbols

`!` modified · `+` staged · `?` untracked · `✘` deleted · `»` renamed · `=` conflicted · `$` stashed · `⇡` ahead · `⇣` behind · `⇕` diverged

A branch that tracks one with another name shows both, as in `local:feat/webhooks`.

### Pull request colors

Green: approved · yellow: pending · peach: changes requested · gray: draft · mauve: any other state

### Package version

With this `package.json` in the current directory, the module shows `v2.4.0`:

```json
{
  "name": "aurora-api",
  "version": "2.4.0"
}
```

The first of these files that gives a version wins:

| Order | File | Version read |
|:--|:--|:--|
| 1 | `Cargo.toml` | `version = "2.4.0"` under `[package]` |
| 2 | `package.json` | `"version": "2.4.0"`, unless the file has `"private": true` |
| 3 | `pyproject.toml` | `version = "2.4.0"` under `[project]`, then under `[tool.poetry]` |
| 4 | `gradle.properties` | `version=2.4.0` |

Only the current directory is searched, not its parents. Other files, such as `pom.xml`, `build.gradle` and `go.mod`, are not read, and neither are inherited versions such as `version.workspace = true`.

## Configure

Every setting is at the top of [`statusline.sh`](statusline.sh). Changes apply at the next update.

### Theme

<img src="assets/themes.png" alt="The status line in the four Catppuccin flavors: Latte, Frappé, Macchiato and Mocha" width="100%">

```bash
THEME=catppuccin-macchiato
```

The built-in themes are `catppuccin-latte` (light), `catppuccin-frappe`, `catppuccin-macchiato` and `catppuccin-mocha` (dark). Pick the one your terminal uses: the script colors the text and leaves the terminal's background as it is. An unknown name falls back to `catppuccin-macchiato`; for any other theme, [add it](#add-a-theme) first.

To change some colors of a theme, set them in `PALETTE`:

```bash
PALETTE='{"mauve": "#ff79c6", "surface2": "#44475a"}'
```

#### Add a theme

**1. Add an entry to `THEMES`**, with a comma between it and the next one. This one is [Nord](https://www.nordtheme.com):

```bash
THEMES='{
  "nord": {
    "blue": "#81a1c1", "lavender": "#d8dee9", "sapphire": "#88c0d0", "teal": "#8fbcbb", "sky": "#88c0d0", "green": "#a3be8c", "yellow": "#ebcb8b",
    "peach": "#d08770", "red": "#bf616a", "mauve": "#b48ead", "pink": "#b48ead", "overlay0": "#616e88", "surface2": "#4c566a", "base": "#2e3440"},
  "catppuccin-latte": {
```

**2. Select it** with `THEME=nord`.

**3. Check it** with `echo '{}' | ~/.claude/statusline.sh`. `unknown theme` means that `THEME` does not match the name of the entry.

The color names are Catppuccin's, whatever the theme. Colors are written `#rrggbb`, and two names can share one.

| Color | Used for |
|:--|:--|
| `blue` | Account, models without their own color |
| `lavender` | Directory, agent |
| `sapphire` | Context |
| `teal` | Limits, medium effort |
| `sky` | Cache |
| `green` | Cost, lines added, approved pull request, low effort, Haiku |
| `yellow` | Warning level, pending pull request, high effort, fast mode |
| `peach` | Critical cost and cache, package, peak, changes requested, xhigh effort, Fable |
| `red` | Critical level, git symbols, read-only icon, lines removed, max effort, Mythos |
| `mauve` | Git branch, pull request, Sonnet |
| `pink` | Opus |
| `overlay0` | Lines icon, draft pull request, context before the first response |
| `surface2` | Separators, end of the context bar beyond the auto-compact threshold |
| `base` | Text on the account background; use the terminal's background color |

A color you leave out comes from `catppuccin-macchiato`, so keep that entry.

### Choose and order modules

```bash
LINE1="account dir git pr package model agent lines cache peak"
LINE2="context five_hour seven_day extra cost"
```

Move a name to move the module; remove it to hide the module.

### Narrow terminals

<img src="assets/widths.png" alt="The same session at 160, 132 and 96 columns: modules are removed as the terminal gets narrower" width="100%">

```bash
DROP_ORDER="package lines agent pr cost peak cache seven_day"
```

When a line is too wide, modules are removed in this order, then put back if they still fit. Modules missing from the list, and those at warning or critical level, always stay.

### Thresholds

```bash
LEVELS='{"context": [60, 75], "limits": [75, 90], "pace": [10, 25], "cost": [20, 40], "cache": [90, 100]}'
```

Each pair is `[warning, critical]`.

| Key | Unit |
|:--|:--|
| `context` | Percent of the auto-compact threshold |
| `limits` | Percent of a 5-hour, 7-day or spend limit |
| `pace` | Points ahead of an even spend |
| `cost` | US dollars |
| `cache` | Percent of the cache lifetime elapsed |

### Other settings

| Setting | Default | Effect |
|:--|:--|:--|
| `CONTEXT_BAR_WIDTH` | `20` | Cells in the context bar; `0` hides it |
| `LIMIT_BAR_WIDTH` | `10` | Cells in the limit bars; `0` hides them |
| `DIR_MAX_DEPTH` | `5` | Directory components kept |
| `PACE_MIN_ELAPSED` | `20` | Percent of a window that must pass before pace can color it |
| `PEAK_TZ`, `PEAK` | Mon–Fri, 05:00–10:59 Pacific | Peak days (`0` is Sunday) and hours (end excluded) |
| `ACCOUNT_ALIASES` | `Personal Workspace` → `Personal` | Other names to show for your organizations |
| `WIDTH_MARGIN` | `4` | Free columns Claude Code needs to avoid truncating a line |

For example, to show the peak reminder from 14:00 to 19:59 in Paris, Monday to Friday, and shorten an organization's name:

```bash
PEAK_TZ=Europe/Paris
PEAK='{"days": [1, 5], "hours": [14, 20]}'
ACCOUNT_ALIASES='{"Acme Corporation": "Acme", "Personal Workspace": "Personal"}'
```

### Colors and icons

`STYLES`, `MODEL_STYLES` and `EFFORT_STYLES` combine `bold`, a [theme](#theme) color such as `mauve`, `on:<color>` for the background, or a raw SGR code such as `1;31`. `ICONS` holds Nerd Font code points in hexadecimal.

- The keys of `MODEL_STYLES` are matched against the model ID, so `opus` covers every Opus version.
- `warn` and `critical` in `STYLES` are shared by the modules with levels, except that cost and cache have their own critical style: `cost_critical` and `cache_critical`.
- To give context, cost or cache its own style for a level, set `<module>_warn` or `<module>_critical`, such as `"context_critical": "bold pink"`.

## Troubleshooting

<details>
<summary><b>The status line is empty</b></summary>

Run the check from the install section. If it prints two lines, start `claude --debug`: the log holds the script's errors, including the name of any module that failed.

</details>

<details>
<summary><b>Icons or bars show as boxes</b></summary>

The terminal is not using a Nerd Font, or uses one without the progress bar glyphs. For the bars, you can use standard blocks in `ICONS`: `"bar_filled": "2588", "bar_empty": "2591"`.

</details>

<details>
<summary><b>It is slow in one repository</b></summary>

Run `git status` there once. The script reads git without taking its lock, to stay out of the way of other git commands, so it cannot save a refreshed index itself. This mostly happens after a clone or a copy.

</details>

<details>
<summary><b>The pull request is not clickable</b></summary>

Your terminal must support OSC 8 links; Terminal.app does not. Use Cmd+click on macOS and Ctrl+click on Linux.

</details>

## Credits

Colors from [Catppuccin](https://catppuccin.com), icons from [Nerd Fonts](https://www.nerdfonts.com), directory and git conventions from [Starship](https://starship.rs).

Released under the [MIT license](LICENSE). This is a personal project, not affiliated with Anthropic.
