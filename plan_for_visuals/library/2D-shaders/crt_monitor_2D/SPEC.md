# SPEC: crt_monitor_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Эффект CRT-монитора / ретро-терминала (кривизна стекла, сканлайны, лёгкая хроматическая аберрация, виньетка и фосфорное мерцание) для UI, спрайтов и `SubViewportContainer` в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- В отличие от экранного `crt_distortion`, шейдер работает напрямую по `TEXTURE` (без `hint_screen_texture` и копирования фреймбуфера), что делает его безопасным для браузера на отдельных объектах и `SubViewportContainer`.
- **В `vertex()`:** вычисляются `v_uv` и коэффициент мерцания яркости `v_flicker` по `TIME`.
- **В `fragment()`:**
  - **Кривизна стекла (Barrel Distortion):** центрированные координаты `c = v_uv * 2.0 - 1.0` искажаются как `c * (1.0 + dot(c, c) * u_curvature)`. Выход за границы `[0, 1]` мягко/чётно маскируется через `step()` без `if/else` и `discard`.
  - **Хроматическая аберрация:** 3 выборки `TEXTURE` (R, G, B) со сдвигом `u_aberration`.
  - **Сканлайны и виньетка:** модуляция яркости по `sin(uv.y * u_scanline_count * PI)` и радиальная виньетка по краям экрана.

## 2. Входные параметры (API)
### Uniforms (`crt_monitor_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_curvature` | `mediump float` | `hint_range(0.0, 0.5, 0.01)` | `0.12` | Кривизна CRT-стекла |
| `u_aberration` | `mediump float` | `hint_range(0.0, 0.02, 0.0005)` | `0.003` | Сдвиг R/B каналов |
| `u_scanline_count` | `mediump float` | `hint_range(32.0, 720.0, 4.0)` | `180.0` | Частота горизонтальных строк развёртки |
| `u_scanline_strength` | `lowp float` | `hint_range(0.0, 0.8, 0.02)` | `0.28` | Контрастность сканлайнов |
| `u_vignette` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.35` | Затемнение по углам монитора |
| `u_flicker_amp` | `lowp float` | `hint_range(0.0, 0.2, 0.01)` | `0.03` | Амплитуда мерцания яркости |
| `u_phosphor_tint` | `lowp vec4` | `source_color` | `vec4(1.0, 1.0, 1.0, 1.0)` | Оттенок люминофора (например, зелёный терминал) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`TEXTURE` для R, G, B)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`step`, `clamp`, `mix`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/crt_monitor_2D/crt_monitor_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/crt_monitor_2D/test_crt_monitor_2D.tscn`
