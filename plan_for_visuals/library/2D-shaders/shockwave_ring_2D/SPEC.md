# SPEC: shockwave_ring_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_add`)
- **Целевой слой / Назначение:** Расширяющаяся 2D-ударная волна (прыжок, взрыв, парирование, клик) на одном кваде без `hint_screen_texture` и текстурных выборок для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_add` — волна ярко подсвечивает сцену без чтения экрана (`hint_screen_texture`).
- **В `vertex()`:** передаётся `v_uv = UV`.
- **В `fragment()`:**
  - Расстояние от центра квада `dist = length(v_uv - vec2(0.5)) * 2.0`.
  - Нелинейное расширение радиуса `ease_out = 1.0 - pow(1.0 - u_progress, 2.0)`.
  - Кольцо формируется аналитически через два `smoothstep()` вокруг текущего радиуса `r = ease_out * u_max_radius` с затуханием толщины и альфы к `u_progress = 1.0`.
  - Вторичное внутреннее эхо-кольцо (`u_echo_strength`) усиливает ощущение импакта.

## 2. Входные параметры (API)
### Uniforms (`shockwave_ring_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс волны (`0.0` — старт, `1.0` — затухла) |
| `u_max_radius` | `mediump float` | `hint_range(0.2, 1.0, 0.01)` | `0.92` | Максимальный радиус кольца внутри квада |
| `u_ring_width` | `mediump float` | `hint_range(0.01, 0.4, 0.01)` | `0.12` | Ширина ударного кольца |
| `u_ring_softness` | `lowp float` | `hint_range(0.005, 0.2, 0.005)` | `0.04` | Мягкость краёв кольца |
| `u_echo_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.05)` | `0.4` | Яркость внутреннего эхо-кольца |
| `u_color_start` | `lowp vec4` | `source_color` | `vec4(0.55, 0.95, 1.0, 1.0)` | Начальный цвет вспышки |
| `u_color_end` | `lowp vec4` | `source_color` | `vec4(0.18, 0.55, 1.0, 0.0)` | Конечный цвет (альфа затухает) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/shockwave_ring_2D/shockwave_ring_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/shockwave_ring_2D/test_shockwave_ring_2D.tscn`
