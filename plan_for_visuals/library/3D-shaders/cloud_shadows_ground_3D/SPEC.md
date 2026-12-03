# SPEC: cloud_shadows_ground_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`, `blend_mix`, `depth_draw_never`)
- **Целевой слой / Назначение:** Проплывающие тени от облаков или кроны деревьев в мировых координатах `XZ` (накладной слой над землёй без реальных карт теней) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Накладывается на `PlaneMesh` чуть выше поверхности земли (`y = 0.02..0.05`) с `depth_draw_never`, поэтому работает поверх любых материалов ландшафта.
- **В `vertex()`:** вычисляются мировые координаты `world_xz` и скроллируемый `v_noise_uv = world_xz * u_cloud_scale + u_wind_dir * (u_wind_speed * TIME)`.
- **В `fragment()`:** 1 выборка бесшовного шума `u_noise_tex` преобразуется через `smoothstep(u_coverage - u_softness, u_coverage + u_softness, noise_val)` в прозрачность тени `ALPHA` (без `discard`).

## 2. Входные параметры (API)
### Uniforms (`cloud_shadows_ground_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear_mipmap, repeat_enable` | — | Бесшовная текстура шума облаков/кроны |
| `u_base_color` | `lowp vec4` | `source_color` | `vec4(0.55, 0.68, 0.38, 0.0)` | Базовый/освещённый цвет (`a = 0` — режим прозрачного оверлея, `a = 1` — самостоятельный материал) |
| `u_shadow_color` | `lowp vec4` | `source_color` | `vec4(0.05, 0.08, 0.14, 0.45)` | Цвет и максимальная плотность тени |
| `u_cloud_scale` | `mediump float` | `hint_range(0.01, 2.0, 0.01)` | `0.08` | Масштаб теней в мировых единицах |
| `u_wind_dir` | `mediump vec2` | — | `vec2(1.0, 0.4)` | Направление движения теней по XZ |
| `u_wind_speed` | `mediump float` | `hint_range(0.0, 2.0, 0.02)` | `0.15` | Скорость движения теней |
| `u_coverage` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.52` | Порог покрытия тенями |
| `u_softness` | `lowp float` | `hint_range(0.02, 0.5, 0.02)` | `0.20` | Мягкость краёв тени |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/cloud_shadows_ground_3D/cloud_shadows_ground_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/cloud_shadows_ground_3D/test_cloud_shadows_ground_3D.tscn`
