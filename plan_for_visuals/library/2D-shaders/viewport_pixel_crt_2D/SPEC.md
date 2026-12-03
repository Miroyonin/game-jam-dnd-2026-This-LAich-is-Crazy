# SPEC: viewport_pixel_crt_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Единый комбинированный пост-проход без `hint_screen_texture`: пикселизация до виртуального разрешения + 4×4 Bayer Dithering + квантование цвета + CRT-кривизна/сканлайны/виньетка для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Применяется на `SubViewportContainer` (читает готовую `TEXTURE` вьюпорта, не вызывая копирования фреймбуфера через `hint_screen_texture`).
- **Этапы в одном проходе `fragment()`:**
  1. **Кривизна CRT (`u_curvature`):** искажение UV по бочкообразной кривой и обрезка границ через `step()`.
  2. **Пикселизация (`u_virtual_res`):** привязка координат к виртуальной сетке `floor(uv * u_virtual_res) / u_virtual_res`.
  3. **Хроматическая аберрация (`u_aberration`):** 3 выборки `TEXTURE` (R, G, B).
  4. **Bayer Dithering 4×4 + Квантование (`u_color_levels`, `u_dither_strength`):** аналитический дизеринг в ячейках виртуальной сетки.
  5. **Сканлайны, виньетка и мерцание (`v_flicker` из `vertex()`).**

## 2. Входные параметры (API)
### Uniforms (`viewport_pixel_crt_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_virtual_res` | `highp vec2` | — | `vec2(320.0, 180.0)` | Виртуальное разрешение пиксельной сетки |
| `u_pixelate` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Включение привязки к виртуальной сетке |
| `u_color_levels` | `mediump float` | `hint_range(2.0, 32.0, 1.0)` | `6.0` | Количество уровней яркости на канал |
| `u_dither_strength` | `lowp float` | `hint_range(0.0, 1.5, 0.05)` | `0.65` | Сила дизеринга 4×4 |
| `u_curvature` | `mediump float` | `hint_range(0.0, 0.4, 0.01)` | `0.10` | Кривизна CRT-стекла |
| `u_aberration` | `mediump float` | `hint_range(0.0, 0.015, 0.0005)` | `0.002` | Сдвиг R/B каналов |
| `u_scanline_strength` | `lowp float` | `hint_range(0.0, 0.8, 0.02)` | `0.25` | Контрастность сканлайнов |
| `u_vignette` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.35` | Затемнение по углам |
| `u_flicker_amp` | `lowp float` | `hint_range(0.0, 0.15, 0.01)` | `0.02` | Мерцание яркости |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Общий оттенок (например, зелёный фосфор) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`TEXTURE` для R, G, B)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/viewport_pixel_crt_2D/viewport_pixel_crt_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/viewport_pixel_crt_2D/test_viewport_pixel_crt_2D.tscn`
