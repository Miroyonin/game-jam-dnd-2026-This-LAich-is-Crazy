# SPEC: stylized_water_compat_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Стилизованная вода (волны, каустика, Fresnel, береговая пена) без `hint_depth_texture` и `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Без буфера глубины и экрана:** полностью исключены `hint_depth_texture` и `hint_screen_texture`, вызывающие копирование буферов в WebGL 2.0.
- **В `vertex()`:**
  - Две синусоидальные волны смещают `VERTEX.y` и аналитически наклоняют `NORMAL` для естественных бликов.
  - Предвычисляются две встречно-скроллируемые UV-координаты (`v_uv_a`, `v_uv_b`).
- **В `fragment()`:**
  - 2 выборки бесшовного шума `u_noise_tex` формируют узор каустики и пены.
  - Fresnel (`pow(1.0 - dot(NORMAL, VIEW), u_fresnel_power)`) смешивает глубокий цвет, мелкий цвет и отражение неба (`u_sky_color`).
  - Береговая пена вычисляется по радиальной/краевой UV-маске и высоте гребня волны с эрозией через `smoothstep()` (без `discard`).

## 2. Входные параметры (API)
### Uniforms (`stylized_water_compat_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear_mipmap, repeat_enable` | — | Бесшовная текстура шума (каустика / пена) |
| `u_deep_color` | `lowp vec4` | `source_color` | `vec4(0.06, 0.30, 0.48, 0.85)` | Цвет глубины |
| `u_shallow_color` | `lowp vec4` | `source_color` | `vec4(0.18, 0.72, 0.80, 0.75)` | Цвет мелководья / каустики |
| `u_sky_color` | `lowp vec4` | `source_color` | `vec4(0.68, 0.88, 0.98, 1.0)` | Цвет Fresnel-отражения |
| `u_foam_color` | `lowp vec4` | `source_color` | `vec4(0.95, 0.98, 1.0, 1.0)` | Цвет пены |
| `u_wave_amp` | `mediump float` | `hint_range(0.0, 0.3, 0.005)` | `0.06` | Амплитуда вершинных волн |
| `u_wave_freq` | `mediump float` | `hint_range(0.5, 10.0, 0.1)` | `2.4` | Частота волн |
| `u_wave_speed` | `mediump float` | `hint_range(0.0, 5.0, 0.05)` | `1.5` | Скорость волн |
| `u_noise_scale` | `mediump float` | `hint_range(0.5, 16.0, 0.1)` | `3.0` | Масштаб узора каустики/пены |
| `u_scroll_speed` | `mediump float` | `hint_range(0.0, 0.5, 0.01)` | `0.06` | Скорость скроллинга шума |
| `u_fresnel_power` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.5` | Резкость Fresnel-отражения |
| `u_foam_edge_width` | `lowp float` | `hint_range(0.0, 0.5, 0.01)` | `0.18` | Ширина береговой пены по краю UV |
| `u_foam_threshold` | `lowp float` | `hint_range(0.1, 0.95, 0.01)` | `0.52` | Порог появления пены |
| `u_roughness` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.18` | Шероховатость поверхности воды |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`u_noise_tex` × 2)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`smoothstep`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/stylized_water_compat_3D/stylized_water_compat_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/stylized_water_compat_3D/test_stylized_water_compat_3D.tscn`
