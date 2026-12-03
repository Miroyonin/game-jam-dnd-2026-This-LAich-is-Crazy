# SPEC: hit_flash_dissolve_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Боевой комбо-шейдер для 2D-спрайтов: вспышка при получении урона (`Hit Flash`), растворение шумом при смерти/телепортации (`Dissolve` через `ALPHA` без `discard`) и опциональная 2D-обводка (`Outline`) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Единый материал:** позволяет не переключать `ShaderMaterial` на персонаже во время боя — все три эффекта управляются `uniform`-параметрами.
- **Hit Flash:** `mix(tex.rgb, u_flash_color.rgb, u_flash_amount)`.
- **Noise Dissolve (без `discard`):** по выборке бесшовного шума `u_noise_tex` вычисляется маска растворения `alpha_mask = smoothstep(u_dissolve_amount - u_dissolve_softness, u_dissolve_amount + u_dissolve_softness, noise_val)` и светящаяся кромка сгорания `u_edge_color` шириной `u_edge_width`.
- **Outline:** 4-направленная выборка альфы соседей (`±u_outline_width * TEXTURE_PIXEL_SIZE`) добавляет цветной контур вокруг непрозрачных пикселей (умножается на `alpha_mask`, чтобы контур тоже растворялся).

## 2. Входные параметры (API)
### Uniforms (`hit_flash_dissolve_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для растворения |
| `u_flash_amount` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Сила вспышки удара |
| `u_flash_color` | `lowp vec4` | `source_color` | `vec4(1.0, 1.0, 1.0, 1.0)` | Цвет вспышки |
| `u_dissolve_amount` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс растворения (`0.0` — целый, `1.0` — исчез) |
| `u_dissolve_softness` | `lowp float` | `hint_range(0.01, 0.25, 0.01)` | `0.06` | Мягкость границы растворения |
| `u_edge_width` | `lowp float` | `hint_range(0.0, 0.3, 0.01)` | `0.10` | Ширина светящейся кромки при растворении |
| `u_edge_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.45, 0.10, 1.0)` | Цвет кромки растворения |
| `u_outline_width` | `mediump float` | `hint_range(0.0, 4.0, 0.5)` | `1.0` | Толщина обводки в пикселях текстуры |
| `u_outline_color` | `lowp vec4` | `source_color` | `vec4(0.08, 0.06, 0.12, 1.0)` | Цвет обводки (`a = 0` отключает) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 6 (`TEXTURE` + `u_noise_tex` + 4 соседа для обводки)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`smoothstep`, `mix`, `step`, `max`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/hit_flash_dissolve_2D/hit_flash_dissolve_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/hit_flash_dissolve_2D/test_hit_flash_dissolve_2D.tscn`
