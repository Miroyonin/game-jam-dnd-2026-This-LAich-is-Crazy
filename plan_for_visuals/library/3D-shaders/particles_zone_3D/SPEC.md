# SPEC: particles_zone_3D

- **Тип:** Shader 3D (`spatial`) + `MultiMeshInstance3D` (2D billboard-квады в 3D-пространстве)
- **Целевой слой / Назначение:** Цикличное появление и исчезновение искр, звёздочек или светлячков в заданном 3D-объёме для атмосферы и выделения объектов в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- Для веб-проекта оптимально использовать **2D billboard-квады в 3D-пространстве** (2 треугольника на частицу вместо 8+ у объёмных мешей) на одном `MultiMeshInstance3D` (`1` draw call).
- В `vertex()` по `fract(TIME * u_speed + INSTANCE_CUSTOM.r)` вычисляется локальная фаза жизни `life` (`0..1`), а по `floor(...)` — номер цикла `cycle_id`.
- На каждом цикле частица получает новую псевдослучайную позицию внутри `u_zone_size`, плавно появляется и исчезает по `sin(life * PI)` и ориентируется к камере через базис `MODELVIEW_MATRIX` (без `inverse()` и без ветвлений).
- Во `fragment()` аналитически рисуется 4-конечная звезда или мягкий светлячок без текстурных выборок и `discard`.

## 2. Входные параметры (API)
### Uniforms (`particles_zone_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_zone_size` | `mediump vec3` | — | `vec3(3.0, 2.0, 3.0)` | Размер 3D-области (X, Y, Z) |
| `u_speed` | `mediump float` | `hint_range(0.05, 3.0, 0.05)` | `0.5` | Частота циклов появления |
| `u_particle_size` | `mediump float` | `hint_range(0.05, 1.0, 0.01)` | `0.22` | Максимальный размер биллборда |
| `u_drift_y` | `mediump float` | `hint_range(-2.0, 2.0, 0.05)` | `0.45` | Вертикальный дрейф за цикл |
| `u_star_shape` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Форма: `0.0` — светлячок, `1.0` — 4-конечная звезда |
| `u_color_start` | `lowp vec4` | `source_color` | `vec4(1.0, 0.95, 0.55, 1.0)` | Начальный цвет |
| `u_color_end` | `lowp vec4` | `source_color` | `vec4(1.0, 0.72, 0.25, 1.0)` | Конечный цвет |
| `u_emission_boost` | `mediump float` | `hint_range(0.5, 3.0, 0.05)` | `1.3` | Множитель яркости (`unshaded`) |

### Exports (`particles_zone_3D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `seed_value` | `int` | `42` | Детерминированный сид |
| `particle_count` | `int` | `36` | Количество частиц в 3D-области |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MultiMeshInstance3D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/particles_zone_3D/particles_zone_3D.gdshader`
- Скрипт: `library/3D-shaders/particles_zone_3D/particles_zone_3D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/particles_zone/test_particles_zone.tscn`
