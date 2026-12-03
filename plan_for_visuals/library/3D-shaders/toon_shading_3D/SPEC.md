# SPEC: toon_shading_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Стилизованный Cel-shading (ступенчатое освещение, чёткий блик и опциональный Fresnel rim) для поддержания единого художественного стиля в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon`.
- **В `fragment()`:** 1 выборка `u_albedo_tex`, умножение на `u_base_color`, а также дешёвый Fresnel rim-контур в `EMISSION` (`pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), u_rim_power)`).
- **В `light()`:**
  - `ndotl = dot(NORMAL, LIGHT) * ATTENUATION` квантуется через `smoothstep(u_shadow_threshold - u_shadow_softness, u_shadow_threshold + u_shadow_softness, ndotl)`.
  - Освещённая и теневая зоны смешиваются с `u_shadow_color` и записываются в `DIFFUSE_LIGHT`.
  - Блик (`SPECULAR_LIGHT`) вычисляется по вектору половинного угла с резким порогом `u_spec_threshold` через `smoothstep()`.

## 2. Входные параметры (API)
### Uniforms (`toon_shading_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_enable` | — | Основная альбедо-текстура (по умолчанию белая) |
| `u_base_color` | `lowp vec4` | `source_color` | `vec4(0.35, 0.65, 0.92, 1.0)` | Базовый цвет объекта |
| `u_shadow_color` | `lowp vec4` | `source_color` | `vec4(0.28, 0.32, 0.48, 1.0)` | Оттенок теневой стороны |
| `u_shadow_threshold` | `mediump float` | `hint_range(-0.5, 0.8, 0.01)` | `0.15` | Порог перехода свет/тень |
| `u_shadow_softness` | `mediump float` | `hint_range(0.005, 0.3, 0.005)` | `0.03` | Мягкость границы тени |
| `u_spec_gloss` | `mediump float` | `hint_range(4.0, 128.0, 1.0)` | `32.0` | Размер блика |
| `u_spec_threshold` | `mediump float` | `hint_range(0.1, 0.99, 0.01)` | `0.75` | Порог отсечения мультяшного блика |
| `u_spec_strength` | `lowp float` | `hint_range(0.0, 1.5, 0.05)` | `0.35` | Яркость блика |
| `u_rim_color` | `lowp vec4` | `source_color` | `vec4(0.85, 0.95, 1.0, 1.0)` | Цвет контурной подсветки Fresnel |
| `u_rim_power` | `mediump float` | `hint_range(1.0, 8.0, 0.1)` | `3.5` | Резкость Fresnel rim |
| `u_rim_strength` | `lowp float` | `hint_range(0.0, 1.5, 0.05)` | `0.25` | Интенсивность Fresnel rim |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_albedo_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления:** Отсутствуют (`smoothstep`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/toon_shading_3D/toon_shading_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/toon_and_outline_3D/test_toon_and_outline_3D.tscn`
