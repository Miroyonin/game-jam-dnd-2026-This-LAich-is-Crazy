# SPEC: night_vision_scope_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Прибор ночного видения (ПНВ): зелёно-фосфорное усиление яркости тёмных сцен, крупное зерно матрицы, сканлайны и опциональная маска бинокля/прицела без `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Читает `TEXTURE` из `SubViewportContainer` (1 выборка, без копирования экрана).
- **В `fragment()`:**
  - Яркость `lum = dot(rgb, vec3(0.299, 0.587, 0.114))` усиливается через `pow(clamp(lum * u_gain, 0.0, 1.0), u_gamma)` и тонируется в фосфорный спектр (`u_nv_dark` → `u_nv_bright`).
  - Добавляется динамическое зерно сенсора (`hash` на сетке `u_grain_size`) и лёгкие сканлайны.
  - Опциональная маска прицела/бинокля (`u_scope_mask`) затемняет края за пределами `u_scope_radius` через `smoothstep()`.

## 2. Входные параметры (API)
### Uniforms (`night_vision_scope_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `1.0` | Смешивание с оригиналом |
| `u_gain` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.6` | Усиление яркости тёмных участков |
| `u_gamma` | `mediump float` | `hint_range(0.4, 2.0, 0.05)` | `0.75` | Кривая контрастности |
| `u_nv_dark` | `lowp vec3` | `source_color` | `vec3(0.02, 0.08, 0.03)` | Цвет теней ПНВ |
| `u_nv_bright` | `lowp vec3` | `source_color` | `vec3(0.35, 1.0, 0.45)` | Цвет яркого фосфора ПНВ |
| `u_grain_strength` | `lowp float` | `hint_range(0.0, 0.35, 0.01)` | `0.12` | Интенсивность зерна матрицы |
| `u_grain_size` | `mediump float` | `hint_range(120.0, 640.0, 10.0)` | `320.0` | Крупность зерна |
| `u_scope_mask` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | `1.0` — круглая маска прицела, `0.0` — весь экран |
| `u_scope_radius` | `mediump float` | `hint_range(0.2, 1.2, 0.02)` | `0.78` | Радиус видимой области маски |
| `u_scope_softness` | `lowp float` | `hint_range(0.01, 0.3, 0.01)` | `0.08` | Мягкость краёв маски |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`TEXTURE`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/night_vision_scope_2D/night_vision_scope_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/night_vision_scope_2D/test_night_vision_scope_2D.tscn`
