# SPEC: `cb_hero_fakelight` (Радиальный Fake-Light под героем)

- **Тип:** `Shader 3D` + `Procedural Mesh`
- **Целевой слой / Назначение:** Слабое аддитивное свечение на полу под героем для визуального выделения персонажа на любом фоне без реальных источников света `OmniLight3D`.
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`CBHeroVisuals.get_hero_fakelight_mesh()`):** горизонтальный `ArrayMesh`-квад (`3.3 × 3.3 м`, `hs = 1.65`), расположенный на высоте `y = 0.015` внутри корневого узла героя (чтобы исключить Z-fighting с полом на `y = 0.0`), с отключёнными тенями.
- **Радиальное затухание и цвет (`cb_hero_fakelight.gdshader`):**
  - Дистанция от центра: `dist = length(v_uv - vec2(0.5)) * 2.0`.
  - Степенное затухание к краям: `falloff = pow(clamp(1.0 - dist, 0.0, 1.0), 2.2)`.
  - Мягкое дыхание по времени: `pulse = 0.90 + 0.10 * sin(TIME * u_pulse_speed)`.
  - Цвет свечения берётся автоматически из **последнего элемента** LUT-текстуры героя (`last_u = (u_palette_size - 0.5) / u_palette_size`), поэтому при смене палитры героя подсветка перекрашивается автоматически.

## 2. Входные параметры (API)
### Uniforms (`cb_hero_fakelight.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest` | — | `10×1` LUT-текстура героя |
| `u_palette_size` | `float` | `hint_range(2.0, 16.0, 1.0)` | `10.0` | Размер LUT-палитры |
| `u_intensity` | `float` | `hint_range(0.0, 2.0, 0.05)` | `0.42` | Яркость свечения |
| `u_alpha` | `float` | `hint_range(0.0, 1.0, 0.02)` | `0.28` | Прозрачность пятна |
| `u_pulse_speed` | `float` | `hint_range(0.0, 8.0, 0.1)` | `2.6` | Частота дыхания |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 1 (`u_palette_tex`).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (`blend_add`, `depth_draw_never`, `unshaded`).
- **Сложность меша:** 2 треугольника (1 квад).

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_hero_fakelight.gdshader`
- Модуль: `contract_branch/scripts/presentation/cb_hero_visuals.gd`
