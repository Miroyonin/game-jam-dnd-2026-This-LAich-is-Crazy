# SPEC: lut_palette_swap_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Универсальная перекраска 2D-спрайтов и UI через 2D LUT-текстуру палитр
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
Исходный цвет текселя берётся из `TEXTURE`, после чего вычисляется его яркость `lum = dot(rgb, vec3(0.299, 0.587, 0.114))`.
Яркость квантуется в индекс палитры `idx = floor(clamp(lum, 0.0, 1.0) * (u_palette_size - 1.0) + 0.5)`.
Выборка из LUT-текстуры (`filter_nearest, repeat_disable`) выполняется строго в центр текселя:
- `U = (idx + 0.5) / u_palette_size` (вычисляется во `fragment()`)
- `V = (clamp(u_palette_index, 0.0, u_palette_count - 1.0) + 0.5) / u_palette_count` (переносится в `vertex()` через `varying`)

Итоговый цвет смешивается с оригиналом через `mix(tex_color.rgb, lut_color.rgb, u_blend)` без ветвлений и `discard`.

## 2. Входные параметры (API)
### Uniforms (для `.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest, repeat_disable` | — | 2D LUT-текстура (строки = палитры, столбцы = цвета) |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Общий оттенок и множитель прозрачности |
| `u_palette_size` | `mediump float` | `hint_range(2.0, 256.0, 1.0)` | `8.0` | Количество цветов в одной палитре (ширина LUT) |
| `u_palette_count` | `mediump float` | `hint_range(1.0, 64.0, 1.0)` | `4.0` | Количество палитр в текстуре (высота LUT) |
| `u_palette_index` | `mediump float` | `hint_range(0.0, 63.0, 1.0)` | `0.0` | Индекс активной палитры (строка Y) |
| `u_blend` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `1.0` | Сила применения палитры (`0.0` — оригинал, `1.0` — LUT) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`TEXTURE` + `u_palette_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`clamp`, `floor`, `mix`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/lut_palette_swap_2D/lut_palette_swap_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/lut_palette_swap/test_lut_palette_swap.tscn`
