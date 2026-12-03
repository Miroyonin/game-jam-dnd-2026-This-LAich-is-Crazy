# SPEC: pixel_cel_dither_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Комбинированный 3D-шейдер (Cel-Shading + матрица Байера 4×4 + квантование цвета за 1 проход) для интеграции 3D-моделей в пиксельный / ретро-стиль в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon`.
- **Аналитическая матрица Байера 4×4:** вычисляется по `FRAGCOORD.xy / u_pixel_size` без массивов и текстур.
- **В `fragment()`:** 1 выборка `u_albedo_tex` (`filter_nearest`) с умножением на `u_base_color`.
- **В `light()`:**
  - К освещённости `ndotl = dot(NORMAL, LIGHT) * ATTENUATION` добавляется смещение `bayer * u_dither_strength`, после чего значение квантуется в `u_light_bands` ступеней (создаёт характерный пиксельный переход свет–тень).
  - Итоговый освещённый цвет дополнительно квантуется до `u_color_levels` уровней на канал с дизерингом.
  - Совместим с `outline_hull_3D` в `next_pass`.

## 2. Входные параметры (API)
### Uniforms (`pixel_cel_dither_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_nearest, repeat_enable` | — | Базовая альбедо-текстура |
| `u_base_color` | `lowp vec4` | `source_color` | `vec4(0.35, 0.72, 0.92, 1.0)` | Базовый цвет объекта |
| `u_shadow_color` | `lowp vec4` | `source_color` | `vec4(0.14, 0.16, 0.28, 1.0)` | Цвет теневой стороны |
| `u_light_bands` | `mediump float` | `hint_range(2.0, 8.0, 1.0)` | `3.0` | Количество ступеней освещения (cel bands) |
| `u_color_levels` | `mediump float` | `hint_range(2.0, 16.0, 1.0)` | `5.0` | Количество уровней цвета на канал |
| `u_dither_strength` | `lowp float` | `hint_range(0.0, 1.5, 0.05)` | `0.45` | Сила дизеринга на границах ступеней |
| `u_pixel_size` | `mediump float` | `hint_range(1.0, 8.0, 1.0)` | `2.0` | Размер ячейки сетки Байера в экранных пикселях |
| `u_spec_threshold` | `mediump float` | `hint_range(0.2, 0.99, 0.01)` | `0.78` | Порог мультяшного блика |
| `u_spec_strength` | `lowp float` | `hint_range(0.0, 1.5, 0.05)` | `0.35` | Яркость блика |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_albedo_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления:** Отсутствуют (`floor`, `step`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/pixel_cel_dither_3D/pixel_cel_dither_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/pixel_cel_dither_3D/test_pixel_cel_dither_3D.tscn`
