# SPEC: scrolling_noise_distortion_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Оптимизированный 2D-эффект огня, дыма, факелов и магических аур на основе скроллинга шума и UV-искажения для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- **В `vertex()`:** вычисляются базовые `v_uv` и скроллируемые координаты шума `v_noise_uv = UV * u_noise_scale + u_scroll_speed * TIME` (перенос арифметики скроллинга из `fragment()` в `vertex()`).
- **В `fragment()`:**
  1. Выполняется выборка бесшовного шума `u_noise_tex` (`filter_linear, repeat_enable`).
  2. По значению шума искажаются UV (`distorted_uv`), причём амплитуда искажения усиливается к верхней части спрайта `(1.0 - v_uv.y)`, чтобы основание пламени оставалось стабильным.
  3. Формируется маска формы: смешивается текстура `TEXTURE` и/или аналитическая форма факела/дыма (`u_procedural_mask`), после чего к ней применяется мягкая эрозия через `smoothstep()` без использования `discard`.
  4. Цвет плавно интерполируется от внешнего (`u_edge_color`) к горячему ядру (`u_core_color`).

## 2. Входные параметры (API)
### Uniforms (`scrolling_noise_distortion_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума (канал R) |
| `u_noise_scale` | `mediump vec2` | — | `vec2(1.5, 1.5)` | Масштаб тайлинга шума |
| `u_scroll_speed` | `mediump vec2` | — | `vec2(0.05, 0.65)` | Скорость скроллинга шума (по Y вверх — положительная в UV) |
| `u_distortion_strength` | `mediump float` | `hint_range(0.0, 0.5, 0.01)` | `0.14` | Сила UV-искажения |
| `u_procedural_mask` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `1.0` | Доля процедурной маски капли/факела (`0.0` — только `TEXTURE`) |
| `u_erosion` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.35` | Порог растворения краёв шумом |
| `u_softness` | `lowp float` | `hint_range(0.01, 0.5, 0.01)` | `0.18` | Мягкость границы растворения |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.92, 0.45, 1.0)` | Цвет горячего ядра |
| `u_edge_color` | `lowp vec4` | `source_color` | `vec4(0.95, 0.28, 0.05, 1.0)` | Цвет внешней кромки |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`u_noise_tex` + `TEXTURE`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`smoothstep`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/scrolling_noise_distortion_2D/scrolling_noise_distortion_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/scrolling_noise_distortion_2D/test_scrolling_noise_2D.tscn`
