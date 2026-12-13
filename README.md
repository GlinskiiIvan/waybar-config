# waybar-config

Многослойная конфигурация waybar под палитры Nord / Gruvbox / Everforest:
Hyprland + PipeWire, `config.jsonc` и CSS, разложенный на палитру и базовый слой.

## Структура

```
.
├── config.jsonc              # модули, их поведение, клики
├── style.css                 # точка входа: импорты + переключатель палитры
├── modules/
│   ├── clock.nord.jsonc      # блок часов/календаря в цветах Nord
│   ├── clock.gruvbox-dark.jsonc
│   ├── clock.everforest-dark.jsonc
│   ├── clock.dracula.jsonc
│   └── clock.rose-pine.jsonc
├── palettes/
│   ├── nord.css              # Nord: сырые nord0…nord15 + семантические токены
│   ├── gruvbox-dark.css      # Gruvbox Dark: dark0…dark4, light0…light4, акценты
│   ├── everforest-dark.css   # Everforest Dark: bg-dim…bg5, fg, grey0…2, акценты
│   ├── dracula.css           # Dracula: background/current/raised/comment + акценты
│   └── rose-pine.css         # Rosé Pine: base/surface/overlay, muted, love…iris
├── scripts/
│   └── theme.sh              # переключатель палитры: CSS + фрагмент часов + рестарт
└── styles/
    └── base.css              # типографика, «острова», модули, состояния
```

Доступные палитры: `nord`, `gruvbox-dark`, `everforest-dark`, `dracula`,
`rose-pine`.
Все используют один и тот же контракт токенов и переключаются одной
командой — `scripts/theme.sh` (см. «Как поменять палитру»); активную
показывает `scripts/theme.sh --list`.
Цвета синхронизированы с `rofi/themes/palettes/<схема>.rasi`.

Палитра состоит из двух частей: CSS (`palettes/<схема>.css`) и фрагмент
часов (`modules/clock.<схема>.jsonc`) — почему так, см. «Часы и календарь».

## Слои стилей

Каждый рендер собирается в одном и том же порядке:

1. **Палитра** — `palettes/<схема>.css`.
   Только цвета: сырая рампа (`nord0`…`nord15`) и семантические токены
   (`bg`, `surface`, `stroke`, `fg`, `accent`, `urgent`, `warning`, …).
   Ни виджетов, ни геометрии, ни шрифтов.

2. **База** — `styles/base.css`.
   Шрифт, контракт «острова» (общий пилюльный стиль модулей),
   стили конкретных модулей (`#clock`, `#workspaces`, `#wireplumber`,
   `#temperature`, …), состояния (`muted`, `critical`, `disconnected`)
   и hover. Здесь только токены палитры — ни одного hex.

3. **Точка входа** — `style.css`.
   Импортирует одну палитру и базу. Это единственное место, где
   выбирается цветовая схема.

Правила:

- Hex-цвета живут в `palettes/` и `modules/clock.<схема>.jsonc`. В
  `styles/base.css` и `config.jsonc` их быть не должно — иначе смена
  палитры даст «пятна» старой схемы.
- Импорты держим в один уровень (в `style.css`). Waybar сканирует
  именно этот файл для `reload_style_on_change` и разрешает пути
  относительно `~/.config/waybar/`; вложенный импорт (например,
  `styles/palette.css` → `palettes/nord.css`) выпадает из watch-листа
  и правки палитры не подхватываются без ручного reload.

## Как поменять палитру

```bash
./scripts/theme.sh --list             # что есть и что сейчас активно
./scripts/theme.sh gruvbox-dark       # переключить и перезапустить бар
./scripts/theme.sh nord --no-restart  # только файлы, бар не трогать
```

Скрипт делает три вещи за один проход:

1. в `style.css` оставляет включённым ровно один `@import` из `palettes/`;
2. в `config.jsonc` переписывает `"include"` на `modules/clock.<схема>.jsonc`;
3. перезапускает `waybar` (`pkill -x waybar; setsid -f waybar`).

Почему без скрипта нельзя: цвет ячеек календаря — это Pango-разметка, а не
CSS, поэтому одна и та же палитра физически живёт в двух файлах. Если
переключить только `style.css` (как было в предыдущей версии README), бар
перекрасится, а календарь останется в прошлой теме. Именно это и
исправлено: точка переключения теперь одна — команда.

Добавление новой палитры:

1. `palettes/<схема>.css` — сырые цвета + те же семантические токены;
2. `modules/clock.<схема>.jsonc` — копия любого существующего фрагмента,
   отличаются только пять цветов в `calendar.format`;
3. `./scripts/theme.sh <схема>` — скрипт найдёт оба файла и переключит.

Скрипт умеет листать палитры по кругу — удобно для хоткея:

```lua
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("~/.config/waybar/scripts/theme.sh --next"))
```

Модульные оттенки намеренно привязаны к семантике, а не к «сырым» именам:
`#memory` берёт `@info`, `#wireplumber` — `@purple`, микрофон и
температура — `@orange`. Новая палитра должна дать эти токены, тогда
перекрасится всё, включая состояния.

## Часы и календарь

Календарь рисуется в тултипе через Pango-разметку, и цвета ячеек задаются
тегами `<span color='#…'>` прямо в `calendar.format`. CSS до ячеек не
доходит: waybar 0.16 документирует классы `.calendar-today`,
`.calendar-days`, `.calendar-weeks`, `.calendar-weekdays`,
`.calendar-months`, но в этой сборке они не влияют на разметку — проверено
CSS-селекторами, `@define-color` в палитре и прямо в `style.css`, а также
цветным маркером. Поэтому единственное место, где цвета календаря живут
по-настоящему, — этот фрагмент, и он вынесен в `modules/clock.<схема>.jsonc`
(подключается через `include`), чтобы палитра оставалась цельной.

Акценты в сетке:

| Элемент | Nord | Gruvbox | Everforest | Dracula | Rosé Pine | Как задан |
|---|---|---|---|---|---|---|
| месяцы | `#88c0d0` | `#8ec07c` | `#83c092` | `#8be9fd` | `#9ccfd8` | `<span color>` + bold |
| будни | `#8fbcbb` | `#83a598` | `#7fbbb3` | `#bd93f9` | `#c4a7e7` | `<span color>` + bold |
| дни | `#d8dee9` | `#ebdbb2` | `#d3c6aa` | `#f8f8f2` | `#e0def4` | `<span color>` |
| номера недель | `#5e81ac` | `#7c6f64` | `#859289` | `#6272a4` | `#6e6a86` | `<span color>` + `<small>` |
| сегодня | `#ebcb8b` / `#2e3440` | `#fabd2f` / `#282828` | `#dbbc7f` / `#2d353b` | `#ff79c6` / `#282a36` | `#eb6f92` / `#191724` | `<span background foreground>` |

Структура: `mode: year`, **3 месяца в ряд** — каждый ряд читается как
квартал; `iso8601: true` + `weeks-numbering: "iso"` (понедельник первым,
недели `W01…W53`), `weeks-pos: "right"`. Кегль и вес текста тултипа —
в `styles/base.css` (`tooltip label`: 13 px, weight 400), рамка тултипа —
`@accent-deep` (у Nord синяя, у Gruvbox сине-зелёная).

## Известные ограничения

- **Дублирование часов.** `modules/clock.<схема>.jsonc` отличаются только
  пятью цветами; при правке формата календаря менять нужно все фрагменты.
  Это цена того, что `include` мержит по ключу верхнего уровня (`clock`
  целиком), а не по отдельным полям. Синхронизацию выбора схемы между
  CSS и часами берёт на себя `scripts/theme.sh` — ручное переключение
  только `style.css` снова оставит календарь в прошлой теме.
- **Шрифт.** `JetBrainsMono Nerd Font` в системе не установлен, поэтому
  в `styles/base.css` первым идёт `MesloLGM Nerd Font Mono`. Поставишь
  JetBrains — поменяй порядок в списке `font-family`.
- **Высота.** `"height": 40` в `config.jsonc` подобрана под 14 px и
  Meslo (минимум для текущего набора модулей — 38). При смене шрифта
  или размера — перепроверь: `-l warn` покажет
  `Requested height … is less than the minimum height`.

## Проверка

```bash
# синтаксис JSONC + рендер в отдельном инстансе снизу экрана
waybar -c ~/.config/waybar/config.jsonc -s ~/.config/waybar/style.css -l debug

# только предупреждения (высота, отключённые модули)
waybar -c ~/.config/waybar/config.jsonc -s ~/.config/waybar/style.css -l warn
```

Типичные ошибки CSS, которые waybar показывает в логе:

- `'/*' in comment block` — внутри комментария встретился `/*`
  (например, `palettes/*.css`); CSS-комментарии не вложенные.
- `Failed to open /dev/input/: ENOENT` — `keyboard-state` не может
  открыть устройство. В живой сессии доступ даёт logind ACL, в
  песочнице/контейнере модуль отключается.
