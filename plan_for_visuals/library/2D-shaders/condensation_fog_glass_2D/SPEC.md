# SPEC: condensation_fog_glass_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Запотевание стекла / линзы (матовое 4-точечное размытие, неравномерный конденсат по краям и шуму, зона протирания/обзора по `u_wipe_pos`), легко сочетается с `rain_droplets_lens_2D` в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Читает `TEXTURE` из `SubViewportContainer` (без `hint_screen_texture`).
- **Маска запотевания (`fog_mask`):**
  - Формируется из краевого градиента (стекло сильнее потеет к краям) и 1 выборки бесшовного шума `u_noise_tex` для естественных разводов конденсата.
  - Из маски вычитается круглая зона чистого стекла вокруг `u_wipe_pos` с радиусом `u_wipe_radius` (можно привязать к курсору, центру взгляда или дворнику).
- **Матовость:** 4-точечное диагональное размытие `TEXTURE` + лёгкое осветление белёсым оттенком `u_fog_color` пропорционально `fog_mask * u_fog_amount`.

## 2. Входные параметры (API)
### Uniforms (`condensation_fog_glass_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовный шум для разводов конденсата |
| `u_fog_amount` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.85` | Общая плотность запотевания |
| `u_blur_strength` | `mediump float` | `hint_range(0.0, 8.0, 0.1)` | `4.2` | Сила матового размытия сквозь конденсат |
| `u_edge_bias` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.55` | Усиление запотевания к краям экрана |
| `u_fog_color` | `lowp vec4` | `source_color` | `vec4(0.84, 0.90, 0.96, 0.35)` | Белёсый оттенок конденсата |
| `u_wipe_pos` | `highp vec2` | — | `vec2(0.5, 0.5)` | Центр чистого «протёртого» окна (UV) |
| `u_wipe_radius` | `mediump float` | `hint_range(0.0, 0.8, 0.01)` | `0.22` | Радиус чистого окна |
| `u_wipe_softness` | `lowp float` | `hint_range(0.02, 0.4, 0.01)` | `0.14` | Мягкость границы чистого окна |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 5 (`4` blur + `1` `u_noise_tex`, либо 6 с чёткой `orig`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/condensation_fog_glass_2D/condensation_fog_glass_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/condensation_fog_glass_2D/test_condensation_fog_glass_2D.tscn`
