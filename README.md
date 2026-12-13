# waybar-config

Многослойная конфигурация waybar под палитру Nord: Hyprland + PipeWire,
`config.jsonc` и CSS, разложенный на палитру и базовый слой.

## Структура

```
.
├── config.jsonc              # модули, их поведение, клики
├── style.css                 # точка входа: импорты + переключатель палитры
├── modules/
│   ├── clock.nord.jsonc      # блок часов/календаря в цветах Nord
│   ├── clock.gruvbox-dark.jsonc
│   └── clock.everforest-dark.jsonc
├── palettes/
│   ├── nord.css              # Nord: сырые nord0…nord15 + семантические токены
│   ├── gruvbox-dark.css      # Gruvbox Dark: dark0…dark4, light0…light4, акценты
│   └── everforest-dark.css   # Everforest Dark: bg-dim…bg5, fg, grey0…2, акценты
└── styles/
    └── base.css              # типографика, «острова», модули, состояния
```

Доступные палитры: `nord` (активна), `gruvbox-dark`, `everforest-dark`.
Все используют один и тот же контракт токенов, поэтому переключаются
одной строкой в `style.css` (плюс `include` для часов, см. ниже).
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

1. Добавить файл, например `palettes/catppuccin.css`, с тем же набором
   имён: сырые цвета + семантические токены, и `modules/clock.catppuccin.jsonc`
   по образцу существующих (различаются только цвета в `calendar.format`).
2. В `style.css` закомментировать текущий импорт и раскомментировать
   новый:

   ```css
   /* @import url("palettes/nord.css"); */
   @import url("palettes/gruvbox-dark.css");
   ```

   (в шапке уже лежат заготовки everforest/dracula/rose-pine)

3. В `config.jsonc` переключить тот же выбор для часов:

   ```jsonc
   "include": ["modules/clock.gruvbox-dark.jsonc"],
   ```

4. Перезапустить бар:

   ```bash
   pkill waybar; waybar &
   ```

   Именно рестарт, а не `pkill -USR2`: `include` перечитывается только
   при старте — по сигналу бар подхватит новый CSS, но оставит старый
   блок часов. Проверено: палитра переключалась, а календарь оставался
   в цветах прежней схемы.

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

| Элемент | Nord | Gruvbox | Everforest | Как задан |
|---|---|---|---|---|
| месяцы | `#88c0d0` | `#8ec07c` | `#83c092` | `<span color>` + bold |
| будни | `#8fbcbb` | `#83a598` | `#7fbbb3` | `<span color>` + bold |
| дни | `#d8dee9` | `#ebdbb2` | `#d3c6aa` | `<span color>` |
| номера недель | `#5e81ac` | `#7c6f64` | `#859289` | `<span color>` + `<small>` |
| сегодня | плашка `#ebcb8b` / текст `#2e3440` | `#fabd2f` / `#282828` | `#dbbc7f` / `#2d353b` | `<span background foreground>` |

Структура: `mode: year`, **3 месяца в ряд** — каждый ряд читается как
квартал; `iso8601: true` + `weeks-numbering: "iso"` (понедельник первым,
недели `W01…W53`), `weeks-pos: "right"`. Кегль и вес текста тултипа —
в `styles/base.css` (`tooltip label`: 13 px, weight 400), рамка тултипа —
`@accent-deep` (у Nord синяя, у Gruvbox сине-зелёная).

## Известные ограничения

- **Дублирование часов.** `modules/clock.<схема>.jsonc` отличаются только
  пятью цветами; при правке формата календаря менять нужно оба файла.
  Это цена того, что `include` мержит по ключу верхнего уровня (`clock`
  целиком), а не по отдельным полям.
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
