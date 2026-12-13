#!/usr/bin/env bash
#
# Waybar theme switcher.
#
# A palette lives in two places, because waybar cannot take calendar
# cell colors from CSS (the documented .calendar-* classes never reach
# the tooltip markup in 0.16 — verified):
#
#   palettes/<name>.css          — colors for everything CSS can style
#   modules/clock.<name>.jsonc   — the same palette inside Pango markup
#
# This script flips both in one go and restarts the bar, so the clock
# tooltip can never stay in the previous theme.
#
# Usage:
#   ./scripts/theme.sh                 # list palettes, mark the active one
#   ./scripts/theme.sh gruvbox-dark    # switch and restart waybar
#   ./scripts/theme.sh nord --no-restart
#   ./scripts/theme.sh --next          # cycle to the next palette (for a keybind)
#
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
style="$root/style.css"
config="$root/config.jsonc"
palette_dir="$root/palettes"
clock_dir="$root/modules"

die() { printf 'theme.sh: %s\n' "$*" >&2; exit 1; }

active_palette() {
  # only an uncommented import counts: commented lines start with "/*"
  sed -nE 's|^@import url\("palettes/([a-z0-9-]+)\.css"\);$|\1|p' "$style" | head -n1
}

list() {
  local current; current="$(active_palette)"
  printf 'Доступные палитры (активна: %s):\n' "${current:-?}"
  for css in "$palette_dir"/*.css; do
    [[ -e "$css" ]] || continue
    local name; name="$(basename "$css" .css)"
    local mark="  "
    [[ "$name" == "$current" ]] && mark="* "
    printf '  %s%-18s %s\n' "$mark" "$name" \
      "$([[ -f "$clock_dir/clock.$name.jsonc" ]] && echo '' || echo '(нет clock-фрагмента)')"
  done
}

[[ $# -gt 0 ]] || { list; exit 0; }

no_restart=0
next=0
name=""
for arg in "$@"; do
  case "$arg" in
    --list|-l)       list; exit 0 ;;
    --next|-x)       next=1 ;;
    --no-restart|-n) no_restart=1 ;;
    -h|--help)       sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)              die "unknown flag: $arg" ;;
    *)               name="$arg" ;;
  esac
done

if (( next )); then
  current="$(active_palette)"
  mapfile -t all < <(for css in "$palette_dir"/*.css; do [[ -e "$css" ]] && basename "$css" .css; done | sort)
  (( ${#all[@]} )) || die "в palettes/ нет ни одной схемы"
  name="${all[0]}"
  for i in "${!all[@]}"; do
    if [[ "${all[$i]}" == "$current" ]]; then
      name="${all[$(( (i + 1) % ${#all[@]} ))]}"
      break
    fi
  done
fi

[[ -n "$name" ]] || { list; exit 1; }
[[ -f "$palette_dir/$name.css" ]] || die "нет палитры palettes/$name.css (см. --list)"
[[ -f "$clock_dir/clock.$name.jsonc" ]] || die "нет фрагмента modules/clock.$name.jsonc — календарь останется без цветов"

python3 - "$style" "$config" "$name" <<'PY'
import re
import sys

style_path, config_path, name = sys.argv[1:4]

# --- style.css: exactly one uncommented palette import -----------------
lines = open(style_path, encoding="utf-8").read().splitlines(keepends=True)
pat = re.compile(r'^(\s*)(/\*\s*)?(@import url\("palettes/([a-z0-9-]+)\.css"\);)(\s*\*/)?(\s*)$')
seen = False
out = []
for line in lines:
    m = pat.match(line.rstrip("\n"))
    if not m:
        out.append(line)
        continue
    seen = True
    indent, _, stmt, pal, _, tail = m.groups()
    out.append(f"{indent}{stmt}\n" if pal == name else f"{indent}/* {stmt} */\n")
if not seen:
    out.append(f'@import url("palettes/{name}.css");\n')
open(style_path, "w", encoding="utf-8").writelines(out)

# --- config.jsonc: same choice for the clock fragment ------------------
cfg = open(config_path, encoding="utf-8").read()
cfg, n = re.subn(
    r'"include":\s*\[[^\]]*\]',
    f'"include": ["modules/clock.{name}.jsonc"]',
    cfg,
    count=1,
)
if not n:
    sys.exit("config.jsonc: не найден ключ \"include\"")
open(config_path, "w", encoding="utf-8").write(cfg)
PY

printf 'Палитра: %s\n' "$name"

if (( no_restart )); then
  printf 'Бар не перезапущен (--no-restart). Применить: pkill waybar; waybar &\n'
  exit 0
fi

pkill -x waybar 2>/dev/null || true
sleep 0.2
setsid -f waybar >/dev/null 2>&1 || die "не удалось запустить waybar"
printf 'Waybar перезапущен.\n'

if command -v notify-send >/dev/null 2>&1; then
  notify-send -a waybar "Waybar theme" "$name" >/dev/null 2>&1 || true
fi
