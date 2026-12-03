# SPEC: fake_light_cone_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`, `blend_add`)
- **Целевой слой / Назначение:** Объёмный луч/конус света (фонарь, окно, прожектор) без реальных `SpotLight3D`, карт теней и `hint_depth_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_add, depth_draw_never, cull_back, unshaded` — не требует сортировки прозрачности и расчёта теней.
- **Геометрия:** усечённый конус (`CylinderMesh` без крышек `cap_top = false, cap_bottom = false`), где `UV.y` идёт от `0.0` (источник) до `1.0` (конец луча).
- **В `vertex()`:** вычисляется затухание при приближении камеры `v_cam_fade = smoothstep(u_fade_near, u_fade_far, dist)`, чтобы конус не обрезался резко о near-plane.
- **В `fragment()`:**
  - Затухание по длине луча: `smoothstep(0.0, u_top_softness, v_uv.y) * pow(1.0 - v_uv.y, u_falloff_power)`.
  - Сглаживание боковых границ (Fresnel): `pow(abs(dot(NORMAL, VIEW)), u_edge_softness)` — убирает жёсткий силуэт конуса на краях.
  - Опциональное мерцание по `TIME` (`u_flicker_amp`, `u_flicker_speed`).

## 2. Входные параметры (API)
### Uniforms (`fake_light_cone_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_light_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.85, 0.55, 1.0)` | Цвет и базовая прозрачность луча |
| `u_intensity` | `mediump float` | `hint_range(0.0, 3.0, 0.05)` | `0.85` | Общая яркость конуса |
| `u_falloff_power` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.0` | Скорость затухания к концу луча |
| `u_top_softness` | `mediump float` | `hint_range(0.01, 0.5, 0.01)` | `0.1` | Мягкость старта у источника света |
| `u_edge_softness` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.2` | Мягкость боковых краёв (Fresnel) |
| `u_fade_near` | `mediump float` | `hint_range(0.0, 5.0, 0.1)` | `0.5` | Дистанция полного исчезновения у камеры |
| `u_fade_far` | `mediump float` | `hint_range(0.5, 10.0, 0.1)` | `2.0` | Дистанция начала затухания у камеры |
| `u_flicker_amp` | `lowp float` | `hint_range(0.0, 0.8, 0.02)` | `0.0` | Амплитуда мерцания |
| `u_flicker_speed` | `mediump float` | `hint_range(0.0, 15.0, 0.1)` | `4.0` | Скорость мерцания |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/fake_light_cone_3D/fake_light_cone_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/fake_light_cone_3D/test_fake_light_cone_3D.tscn`
