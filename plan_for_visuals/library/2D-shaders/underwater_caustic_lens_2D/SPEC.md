# SPEC: underwater_caustic_lens_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Эффект плотной мутной водной среды для камеры (лёгкое волновое преломление, 4-точечная мутность, сжатие контраста и глубинная виньетка) без текстур шума и `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Работает по `TEXTURE` из `SubViewportContainer` (без `hint_screen_texture` и `hint_depth_texture`).
- **Однородная плотная среда (без лишней текстуры шума):**
  - В `fragment()` выполняются плавное волновое преломление (`sin`/`cos`), лёгкое 4-точечное размытие мутности (`u_blur_strength`), тонирование с поднятием дымки (`u_haze_lift`) и глубинная виньетка.
  - Для затуманивания дальних 3D-объектов в тестовой сцене дополнительно используется вершинный туман (`retro_ps1_vertex_3D` с `u_snap_strength = 0.0`), что даёт ощущение объёмной глубины с нулевой нагрузкой на пиксели.

## 2. Входные параметры (API)
### Uniforms (`underwater_caustic_lens_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `1.0` | Смешивание с оригиналом |
| `u_wave_amp` | `mediump float` | `hint_range(0.0, 0.02, 0.001)` | `0.006` | Амплитуда плавного преломления |
| `u_wave_speed` | `mediump float` | `hint_range(0.0, 6.0, 0.1)` | `1.8` | Скорость колебаний воды |
| `u_blur_strength` | `mediump float` | `hint_range(0.0, 4.0, 0.1)` | `1.4` | Мутность среды (радиус размытия в текселях) |
| `u_water_tint` | `lowp vec4` | `source_color` | `vec4(0.12, 0.52, 0.68, 1.0)` | Цвет водной среды |
| `u_tint_strength` | `lowp float` | `hint_range(0.0, 0.85, 0.02)` | `0.35` | Сила тонирования |
| `u_haze_lift` | `lowp float` | `hint_range(0.0, 0.35, 0.01)` | `0.08` | Поднятие дымки (сжатие контраста) |
| `u_vignette` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.40` | Затемнение по краям |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 5 (`4` blur + `1` orig для плавного `u_intensity`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/underwater_caustic_lens_2D/underwater_caustic_lens_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/underwater_caustic_lens_2D/test_underwater_caustic_lens_2D.tscn`
