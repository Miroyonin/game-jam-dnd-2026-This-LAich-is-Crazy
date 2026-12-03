# SPEC: fake_radial_light_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_add`)
- **Целевой слой / Назначение:** Оптимизированный аддитивный 2D-свет (факел, лампа, аура, подсветка объектов) без `PointLight2D` и карт нормалей/теней для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_add` — свет складывается с фоном без необходимости чтения экрана (`hint_screen_texture`).
- **В `vertex()`:** вычисляются `v_uv` и коэффициент мерцания `v_flicker` по `TIME` (тригонометрия считается один раз на вершину, а не на каждый пиксель).
- **В `fragment()`:**
  - Расстояние от центра квада: `dist = length(v_uv - vec2(0.5)) * 2.0`.
  - Радиальное затухание: `falloff = pow(clamp(1.0 - dist, 0.0, 1.0), u_falloff_power)` (гарантирует `0.0` на краях прямоугольника без жёстких границ).
  - Внутреннее ядро `core = 1.0 - smoothstep(0.0, u_core_size, dist)` плавно смешивает `u_light_color` и `u_core_color`.

## 2. Входные параметры (API)
### Uniforms (`fake_radial_light_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_light_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.65, 0.25, 1.0)` | Основной цвет ореола света |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.95, 0.78, 1.0)` | Цвет яркого центрального ядра |
| `u_core_size` | `mediump float` | `hint_range(0.01, 0.8, 0.01)` | `0.25` | Радиус внутреннего ядра |
| `u_intensity` | `mediump float` | `hint_range(0.0, 3.0, 0.05)` | `1.1` | Яркость света |
| `u_falloff_power` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.2` | Крутизна затухания к краям |
| `u_flicker_amp` | `lowp float` | `hint_range(0.0, 0.6, 0.02)` | `0.0` | Амплитуда мерцания (для факелов/огня) |
| `u_flicker_speed` | `mediump float` | `hint_range(0.0, 20.0, 0.1)` | `7.5` | Скорость мерцания |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/fake_radial_light_2D/fake_radial_light_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/fake_radial_light_2D/test_fake_radial_light_2D.tscn`
