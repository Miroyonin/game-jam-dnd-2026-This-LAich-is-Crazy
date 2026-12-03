# SPEC: `cb_hero_sprite` (4-направленный спрайт героя с 10-цветным LUT)

- **Тип:** `Shader 3D` + `Procedural Mesh`
- **Целевой слой / Назначение:** Отображение 2.5D-героя (`64×64`) поверх любой карты/биома с покадровыми анимациями `idle`/`hit` в 4 стороны, динамической LUT-перекраской и вспышкой урона.
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`CBHeroVisuals.get_hero_mesh()`):** одиночный `1:1` вертикальный `ArrayMesh`-квад (`1.5 × 1.5 м`) с нижней опорной точкой на `y = 0.0`, смещённый вперёд на `z = 0.25` и наклонённый на `-32°` вокруг оси `X` в сторону ортографической камеры.
- **Анимация кадров в `vertex()`:**
  - Автоматический режим (`u_manual_frame < 0.0`): `floor(mod(TIME * u_fps, u_frames))` для цикличного `idle` (`6` кадров).
  - Ручной режим (`u_manual_frame >= 0.0`): детерминированное переключение кадров `0 → 1` для одноразового `hit` (`2` кадра).
- **10-цветный LUT во `fragment()`:** безветвящееся квантование равномерной 10-ступенчатой grayscale-текстуры (`00, 1c, 38, 55, 71, 8d, aa, c6, e2, ff`) через `clamp(floor(g * 9.0 + 0.5), 0.0, u_palette_size - 1.0)` и выборку из `10×1` палитры `u_palette_tex`, с последующим `mix()` на `u_flash_color` по `u_flash_amount`.

## 2. Входные параметры (API)
### Uniforms (`cb_hero_sprite.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_hero_tex` | `sampler2D` | `filter_nearest, repeat_disable` | — | Текущий grayscale спрайт-лист (`384×64` или `128×64`) |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest` | — | `10×1` LUT-текстура палитры героя |
| `u_palette_size` | `float` | `hint_range(2.0, 16.0, 1.0)` | `10.0` | Количество цветов в LUT |
| `u_frames` | `float` | `hint_range(1.0, 16.0, 1.0)` | `6.0` | Число кадров в листе (`6` для `idle`, `2` для `hit`) |
| `u_fps` | `float` | `hint_range(1.0, 24.0, 0.5)` | `8.0` | Частота смены кадров в режиме `idle` |
| `u_flip_x` | `float` | `hint_range(0.0, 1.0, 1.0)` | `0.0` | Зеркалирование по горизонтали (`0.0` / `1.0`) |
| `u_manual_frame` | `float` | `hint_range(-1.0, 15.0, 1.0)` | `-1.0` | `-1.0` — авто-цикл; `>= 0.0` — ручной кадр |
| `u_flash_amount` | `float` | `hint_range(0.0, 1.0, 0.05)` | `0.0` | Сила вспышки урона |
| `u_flash_color` | `vec4` | `source_color` | `(0.902, 0.282, 0.180, 1.0)` | Цвет вспышки урона |

### API контроллера (`CBHeroVisuals`)
- `create_player_rig() -> Node3D` — сборка независимого узла героя (`Body` + `HeroFakeLight`).
- `apply_idle_state(player_node, move_dir)` — переключение направления `idle` (`front`/`back`/`left`/`right`).
- `play_hit_state(player_node, move_dir, host) -> Tween` — одноразовый 2-кадровый `hit` (`0.09` с + `0.11` с) с возвратом в `idle`.
- `set_hero_palette(hex_colors)` — обновление 10-цветной LUT-палитры в рантайме.

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 2 (`u_hero_tex` + `u_palette_tex`).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (используется `ALPHA_SCISSOR_THRESHOLD = 0.5`, `unshaded`).
- **Сложность меша:** 2 треугольника (1 квад).

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_hero_sprite.gdshader`
- Модуль: `contract_branch/scripts/presentation/cb_hero_visuals.gd`
- Спрайт-листы: `contract_branch/assets/hero/{idle,hit}_*_sheet.png`
