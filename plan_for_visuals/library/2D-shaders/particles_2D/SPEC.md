# SPEC: particles_2D

- **Тип:** Shader 2D (`canvas_item`) + `MultiMeshInstance2D`
- **Целевой слой / Назначение:** Кратковременный 2D-эффект радиального разлёта (звёздочки/искры при нажатии кнопки) без `GPUParticles2D` и циклов во `fragment()` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
Для максимальной производительности в браузере (WebGL 2.0) используется один `MultiMeshInstance2D` (1 draw call) со stateless-шейдером:
- На CPU в `particles_2D.gd` строится единичный квадрат (`ArrayMesh`, 2 треугольника) и `MultiMesh` с `use_custom_data = true`.
- В `INSTANCE_CUSTOM` для каждой частицы записаны:
  - `R` — угол разлёта `0..1` (`0..TAU`)
  - `G` — множитель скорости `0.4..1.0`
  - `B` — скорость вращения
  - `A` — случайная задержка старта `0.0..0.2`
- В `vertex()` по `u_progress` (`0.0..1.0`) вычисляются радиальное смещение с замедлением (`1.0 - (1.0 - t)^2`), гравитация/дрейф, вращение вокруг центра квадрата и масштаб.
- В `fragment()` форма 4-конечной звезды или мягкого круга вычисляется простым аналитическим SDF по `UV` без текстурных выборок, циклов и `discard` (плавное затухание через `ALPHA`).

## 2. Входные параметры (API)
### Uniforms (`particles_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс вспышки (`0.0` — старт, `1.0` — конец) |
| `u_radius` | `mediump float` | `hint_range(10.0, 400.0, 1.0)` | `90.0` | Максимальный радиус разлёта в пикселях |
| `u_gravity` | `mediump float` | `hint_range(-200.0, 400.0, 1.0)` | `40.0` | Вертикальное смещение (гравитация) в пикселях |
| `u_particle_size` | `mediump float` | `hint_range(4.0, 64.0, 1.0)` | `18.0` | Размер одной частицы в пикселях |
| `u_star_shape` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Форма: `0.0` — мягкий круг, `1.0` — 4-конечная звезда |
| `u_color_start` | `lowp vec4` | `source_color` | `vec4(1.0, 0.92, 0.35, 1.0)` | Начальный цвет |
| `u_color_end` | `lowp vec4` | `source_color` | `vec4(1.0, 0.45, 0.15, 0.0)` | Конечный цвет |

### Exports (`particles_2D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `seed_value` | `int` | `42` | Детерминированный сид разлёта |
| `particle_count` | `int` | `20` | Количество 2D-частиц в залпе |
| `duration` | `float` | `0.65` | Длительность анимации при вызове `trigger()` |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MultiMeshInstance2D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/particles_2D/particles_2D.gdshader`
- Скрипт: `library/2D-shaders/particles_2D/particles_2D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/particles_burst/test_particles_burst.tscn`
