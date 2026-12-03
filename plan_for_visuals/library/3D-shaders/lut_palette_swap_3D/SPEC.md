# SPEC: lut_palette_swap_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Универсальная перекраска 3D-материалов через 2D LUT-текстуру палитр
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
Базовый цвет `u_albedo_tex` сэмплируется по `v_uv`, вычисляется яркость `lum = dot(rgb, vec3(0.299, 0.587, 0.114))`.
Яркость квантуется в индекс палитры `idx = floor(clamp(lum, 0.0, 1.0) * (u_palette_size - 1.0) + 0.5)`.
Выборка из LUT-текстуры (`filter_nearest, repeat_disable`) выполняется в центр текселя:
- `U = (idx + 0.5) / u_palette_size`
- `V = (clamp(u_palette_index, 0.0, u_palette_count - 1.0) + 0.5) / u_palette_count` (предвычисляется в `vertex()`)

Итоговый альбедо смешивается с оригиналом через `mix(tex_color.rgb, lut_color.rgb, u_blend) * u_tint.rgb` без ветвлений и `discard`.

## 2. Входные параметры (API)
### Uniforms (для `.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_enable` | — | Основная альбедо-текстура 3D-объекта |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest, repeat_disable` | — | 2D LUT-текстура (строки = палитры, столбцы = цвета) |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Общий оттенок и множитель прозрачности |
| `u_roughness` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.8` | Шероховатость материала |
| `u_palette_size` | `mediump float` | `hint_range(2.0, 256.0, 1.0)` | `8.0` | Количество цветов в одной палитре (ширина LUT) |
| `u_palette_count` | `mediump float` | `hint_range(1.0, 64.0, 1.0)` | `4.0` | Количество палитр в текстуре (высота LUT) |
| `u_palette_index` | `mediump float` | `hint_range(0.0, 63.0, 1.0)` | `0.0` | Индекс активной палитры (строка Y) |
| `u_blend` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `1.0` | Сила применения палитры (`0.0` — оригинал, `1.0` — LUT) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`u_albedo_tex` + `u_palette_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`clamp`, `floor`, `mix`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/lut_palette_swap_3D/lut_palette_swap_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-and-3D/lut_palette_swap/test_lut_palette_swap.tscn`
