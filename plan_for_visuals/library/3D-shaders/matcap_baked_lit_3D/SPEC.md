# SPEC: matcap_baked_lit_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`)
- **Целевой слой / Назначение:** Художественное освещение без расчёта реальных источников света и теней на базе MatCap-текстуры и запечённой AO-маски (Channel Packing) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_opaque, cull_back, unshaded` — движок не тратит ресурсы на цикл освещения `light()`.
- **MatCap-проекция:** во `fragment()` нормаль в пространстве камеры `NORMAL.xy` переводится в UV-координаты сферы `clamp(NORMAL.xy * vec2(0.5, -0.5) + 0.5, 0.005, 0.995)`.
- **Channel Packing:** текстура `u_albedo_ao_tex` хранит базовый цвет в `RGB` и запечённый Ambient Occlusion в `A`.
- **Итоговый цвет:** `albedo_ao.rgb * u_tint.rgb * matcap_col * ao_tint`, где `ao_tint` плавно интерполирует `u_ao_color` по каналу `A`.

## 2. Входные параметры (API)
### Uniforms (`matcap_baked_lit_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_matcap_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_disable` | — | 2D-текстура MatCap (сфера освещения) |
| `u_matcap_strength` | `mediump float` | `hint_range(0.0, 2.0, 0.05)` | `1.0` | Множитель яркости MatCap |
| `u_albedo_ao_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_enable` | — | Альбедо (`RGB`) + запечённый AO (`A`) |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Общий оттенок материала |
| `u_ao_color` | `lowp vec4` | `source_color` | `vec4(0.18, 0.20, 0.28, 1.0)` | Цвет теней в областях запечённого AO |
| `u_ao_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.75` | Интенсивность запечённого AO |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`u_matcap_tex` + `u_albedo_ao_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/matcap_baked_lit_3D/matcap_baked_lit_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/matcap_baked_lit_3D/test_matcap_baked_lit_3D.tscn`
