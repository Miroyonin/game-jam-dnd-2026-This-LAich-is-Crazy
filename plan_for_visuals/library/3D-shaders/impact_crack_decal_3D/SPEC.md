# SPEC: impact_crack_decal_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`, `blend_mix`)
- **Целевой слой / Назначение:** Процедурный ударный след и радиальные трещины на поверхности земли (замена `Decal` без буфера глубины) с остывающим свечением и затуханием по `u_progress` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Без `Decal` и `hint_depth_texture`:** применяется на плоский `PlaneMesh` / `QuadMesh` чуть выше пола (`y = 0.02`, `depth_draw_never`), что полностью безопасно для WebGL 2.0.
- **В `fragment()`:**
  - Полярные координаты `r = length(p)`, `angle = atan(p.y, p.x)` и 1 выборка `u_noise_tex` формируют `u_crack_branches` извилистых радиальных трещин.
  - В начале удара (`u_progress` близок к `0`) трещины ярко светятся цветом `u_glow_color`, затем остывают до тёмного цвета `u_crack_color` и плавно исчезают через `ALPHA` без `discard`.

## 2. Входные параметры (API)
### Uniforms (`impact_crack_decal_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для искривления трещин |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.15` | Жизненный цикл следа (`0.0` — удар, `1.0` — исчез) |
| `u_crack_branches` | `mediump float` | `hint_range(3.0, 16.0, 1.0)` | `7.0` | Количество лучей трещин |
| `u_crack_width` | `lowp float` | `hint_range(0.02, 0.4, 0.01)` | `0.14` | Толщина трещин |
| `u_scorch_radius` | `lowp float` | `hint_range(0.1, 0.9, 0.02)` | `0.45` | Радиус центрального пятна нагара |
| `u_crack_color` | `lowp vec4` | `source_color` | `vec4(0.06, 0.05, 0.06, 0.95)` | Цвет остывших трещин и кратера |
| `u_glow_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.45, 0.10, 1.0)` | Цвет горячего свечения в момент удара |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/impact_crack_decal_3D/impact_crack_decal_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/impact_crack_decal_3D/test_impact_crack_decal_3D.tscn`
