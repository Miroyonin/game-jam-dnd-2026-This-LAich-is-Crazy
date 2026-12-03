# SPEC: dither_quantize_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Упорядоченный Bayer-дизеринг 4×4, квантование цветовых каналов и опциональная пикселизация (для спрайтов или `SubViewportContainer`) для поддержания единого ретро-/стилизованного стиля в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Пикселизация (опционально):** при `u_pixel_size >= 2.0` координаты `v_uv` округляются к сетке `TEXTURE_PIXEL_SIZE * u_pixel_size` без ветвлений (`step`).
- **Матрица Байера 4×4:** порог смещения вычисляется аналитически по `FRAGCOORD.xy / u_pixel_size` через разложение 2-битных координат (`mod`, `floor`, `abs`) — без массивов, побитовых операций и дополнительных текстур.
- **Квантование:** к цвету добавляется смещение `bayer * (u_dither_strength / (u_color_levels - 1.0))`, после чего каждый канал округляется к ближайшему уровню `floor(c * levels + 0.5) / levels`.

## 2. Входные параметры (API)
### Uniforms (`dither_quantize_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_color_levels` | `mediump float` | `hint_range(2.0, 32.0, 1.0)` | `4.0` | Количество уровней яркости на канал (`2` — жёсткий ретро, `4..6` — стилизованный) |
| `u_dither_strength` | `lowp float` | `hint_range(0.0, 2.0, 0.05)` | `0.85` | Сила матрицы дизеринга (`0.0` — чистая постеризация) |
| `u_pixel_size` | `mediump float` | `hint_range(1.0, 16.0, 1.0)` | `2.0` | Размер пикселя сетки (в экранных/текстурных пикселях) |
| `u_blend` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `1.0` | Смешивание с оригиналом (`0.0` — оригинал, `1.0` — эффект) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`TEXTURE`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/dither_quantize_2D/dither_quantize_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/dither_quantize_2D/test_dither_quantize_2D.tscn`
