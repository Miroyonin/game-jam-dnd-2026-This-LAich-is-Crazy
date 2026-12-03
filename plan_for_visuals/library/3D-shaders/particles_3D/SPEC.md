# SPEC: particles_3D

- **Тип:** Shader 3D (`spatial`) + `MultiMeshInstance3D`
- **Целевой слой / Назначение:** Кратковременный 3D-эффект радиального разлёта частиц (золото, искры, пыль) без Compute-шейдеров и Transform Feedback для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
Вместо `GPUParticles3D` (который в WebGL 2.0 опирается на Transform Feedback и буферы состояния) используется **stateless-шейдер** на одном `MultiMeshInstance3D` (1 draw call):
- В `particles_3D.gd` на CPU один раз создаётся низкополигональный `ArrayMesh` (октаэдр — 8 треугольников) и `MultiMesh` с `use_custom_data = true`.
- Для каждого инстанса через детерминированный `RandomNumberGenerator` в `INSTANCE_CUSTOM` записываются:
  - `R` — азимутальный угол `0..1` (`0..TAU`)
  - `G` — угол подъёма `0..1`
  - `B` — множитель скорости `0.5..1.0`
  - `A` — случайная фаза / задержка старта `0.0..0.2`
- В `vertex()` по параметру `u_progress` (`0.0..1.0`) вычисляются:
  - локальное время `t = clamp((u_progress - delay) / (1.0 - delay), 0.0, 1.0)`
  - баллистическая траектория: `dir * speed * t + vec3(0.0, -0.5 * u_gravity * t * t, 0.0)`
  - масштаб с плавным появлением и затуханием к нулю при `t = 0` и `t = 1` (чтобы не использовать `discard`).
- В `fragment()` без ветвлений и текстурных выборок смешиваются `u_color_start` и `u_color_end` по `t`.

## 2. Входные параметры (API)
### Uniforms (`particles_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс вспышки (`0.0` — старт, `1.0` — конец) |
| `u_speed` | `mediump float` | `hint_range(0.5, 20.0, 0.1)` | `4.5` | Начальная радиальная скорость разлёта |
| `u_gravity` | `mediump float` | `hint_range(-5.0, 20.0, 0.1)` | `9.8` | Гравитация (положительная — вниз, отрицательная — всплытие пыли) |
| `u_particle_scale` | `mediump float` | `hint_range(0.02, 1.0, 0.01)` | `0.15` | Базовый размер частицы |
| `u_spin_speed` | `mediump float` | `hint_range(0.0, 20.0, 0.1)` | `6.0` | Скорость вращения частицы |
| `u_color_start` | `lowp vec4` | `source_color` | `vec4(1.0, 0.85, 0.25, 1.0)` | Начальный цвет |
| `u_color_end` | `lowp vec4` | `source_color` | `vec4(0.9, 0.45, 0.1, 0.0)` | Конечный цвет (альфа затухает) |

### Exports (`particles_3D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `seed_value` | `int` | `42` | Детерминированный сид разлёта |
| `particle_count` | `int` | `28` | Количество частиц в одном залпе |
| `duration` | `float` | `0.85` | Длительность анимации при вызове `trigger()` |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MultiMeshInstance3D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/particles_3D/particles_3D.gdshader`
- Скрипт: `library/3D-shaders/particles_3D/particles_3D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/particles_burst/test_particles_burst.tscn`
