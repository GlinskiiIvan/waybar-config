# waybar-config

Многослойная конфигурация waybar под палитру Nord: Hyprland + PipeWire,
`config.jsonc` и CSS, разложенный на палитру и базовый слой.

## Структура

```
.
├── config.jsonc              # модули, их поведение, клики
├── style.css                 # точка входа: импорты + переключатель палитры
├── palettes/
│   ├── nord.css              # Nord: сырые nord0…nord15 + семантические токены
│   └── gruvbox-dark.css      # Gruvbox Dark: dark0…dark4, light0…light4, акценты
└── styles/
    └── base.css              # типографика, «острова», модули, состояния
```

Доступные палитры: `nord` (активна), `gruvbox-dark`. Обе используют один и
тот же контракт токенов, поэтому переключаются одной строкой в `style.css`.
Цвета `gruvbox-dark` синхронизированы с `rofi/themes/palettes/gruvbox-dark.rasi`.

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

- Hex-цвета живут только в `palettes/`. В `styles/base.css` и
  `config.jsonc` их быть не должно — иначе смена палитры даст
  «пятна» старой схемы.
- Импорты держим в один уровень (в `style.css`). Waybar сканирует
  именно этот файл для `reload_style_on_change` и разрешает пути
  относительно `~/.config/waybar/`; вложенный импорт (например,
  `styles/palette.css` → `palettes/nord.css`) выпадает из watch-листа
  и правки палитры не подхватываются без ручного reload.

## Как поменять палитру

1. Добавить файл, например `palettes/catppuccin.css`, с тем же набором
   имён: сырые цвета + семантические токены.
2. В `style.css` закомментировать текущий импорт и раскомментировать
   новый:

   ```css
   /* @import url("palettes/nord.css"); */
   @import url("palettes/gruvbox-dark.css");
   ```

   (в шапке уже лежат заготовки everforest/dracula/rose-pine)

3. Перезагрузить бар:

   ```bash
   pkill -USR2 waybar
   ```

Модульные оттенки намеренно привязаны к семантике, а не к «сырым» именам:
`#memory` берёт `@info`, `#wireplumber` — `@purple`, микрофон и
температура — `@orange`. Новая палитра должна дать эти токены, тогда
перекрасится всё, включая состояния.

## Известные ограничения

- **Календарь в тултипе часов монохромный.** Waybar 0.16 документирует
  классы `.calendar-today`, `.calendar-days`, `.calendar-weeks`,
  `.calendar-weekdays`, `.calendar-months`, но в этой сборке они до
  разметки тултипа не доходят: проверено селекторами, `@define-color`
  (включая размещение прямо в `style.css`) и цветным маркером. Поэтому
  цвета ячеек вынесены не в палитру, а в… никуда: акцент держится на
  `<b>`/`<u>` в `config.jsonc`. Если нужен цветной календарь, придётся
  вернуть `<span color='#…'>` в `calendar.format` — это будет
  единственным hex вне палитры.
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
