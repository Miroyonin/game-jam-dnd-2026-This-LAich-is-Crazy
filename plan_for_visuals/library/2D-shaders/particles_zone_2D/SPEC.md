# SPEC: particles_zone_2D

- **Тип:** Shader 2D (`canvas_item`) + `MultiMeshInstance2D`
- **Целевой слой / Назначение:** Цикличное появление и исчезновение 2D-частиц (сверкающие звёздочки, пылинки, магическая аура) в заданной прямоугольной области без `GPUParticles2D` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- На CPU в `particles_zone_2D.gd` один раз создаётся `ArrayMesh` (единичный квадрат, 2 треугольника) и `MultiMesh` с `use_custom_data = true` (1 draw call).
- В `INSTANCE_CUSTOM` записываются случайная фаза `R` (`0..1`) и два сида `G`, `B` для переразмещения.
- В `vertex()` по `fract(TIME * u_speed + INSTANCE_CUSTOM.r)` вычисляется локальная фаза жизни `life` (`0..1`), а по `floor(...)` — номер цикла `cycle_id`. На каждом новом цикле частица детерминированно меняет позицию внутри `u_zone_size`, плавно появляется и исчезает по огибающей `sin(life * PI)` с лёгким дрейфом `u_drift`.
- Во `fragment()` форма 4-конечной звезды или мягкого светлячка вычисляется аналитически без текстур и `discard`.

## 2. Входные параметры (API)
### Uniforms (`particles_zone_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_zone_size` | `mediump vec2` | — | `vec2(220.0, 160.0)` | Размер 2D-области в пикселях |
| `u_speed` | `mediump float` | `hint_range(0.05, 3.0, 0.05)` | `0.55` | Частота циклов (появлений в секунду) |
| `u_particle_size` | `mediump float` | `hint_range(4.0, 64.0, 1.0)` | `18.0` | Максимальный размер частицы в пикселях |
| `u_drift` | `mediump vec2` | — | `vec2(0.0, -24.0)` | Смещение за время жизни (вверх/вбок) |
| `u_star_shape` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Форма: `0.0` — мягкий светлячок, `1.0` — 4-конечная звезда |
| `u_color_start` | `lowp vec4` | `source_color` | `vec4(1.0, 0.95, 0.55, 1.0)` | Начальный цвет |
| `u_color_end` | `lowp vec4` | `source_color` | `vec4(1.0, 0.70, 0.25, 1.0)` | Конечный цвет |

### Exports (`particles_zone_2D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `seed_value` | `int` | `42` | Детерминированный сид |
| `particle_count` | `int` | `24` | Количество одновременно живущих частиц в области |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MultiMeshInstance2D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/particles_zone_2D/particles_zone_2D.gdshader`
- Скрипт: `library/2D-shaders/particles_zone_2D/particles_zone_2D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/particles_zone/test_particles_zone.tscn`
