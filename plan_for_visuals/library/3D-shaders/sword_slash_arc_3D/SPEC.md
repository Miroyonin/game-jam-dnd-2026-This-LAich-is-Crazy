# SPEC: sword_slash_arc_3D

- **Тип:** Shader 3D (`spatial`, `blend_add`, `unshaded`) + процедурный `ArrayMesh` ленты
- **Целевой слой / Назначение:** 3D-дуга удара меча / когтя с бегущей маской шума и эрозией хвоста по `UV.x` (`u_progress` 0→1) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`sword_slash_arc_3D.gd`):** один раз на CPU собирается изогнутая лента полумесяца (`ArrayMesh`), где `UV.x` идёт вдоль дуги (`0.0` — начало, `1.0` — кончик удара), а `UV.y` — от внутреннего края к внешнему лезвию (`0.0..1.0`).
- **В `vertex()`:** передаётся `v_uv = UV` и скроллируемые координаты шума `v_noise_uv = vec2(UV.x * u_noise_scale.x - u_progress * u_noise_scroll, UV.y * u_noise_scale.y)`.
- **В `fragment()`:**
  - По `u_progress` вычисляются передний фронт удара (`head`) и догоняющий его хвост (`tail`).
  - Сэмплируется бесшовный шум `u_noise_tex` для рваной эрозии хвоста без `discard`.
  - Внешняя кромка (`v_uv.y ~ 1.0`) ярче и острее (`u_core_color`), хвост затухает в `u_trail_color`.

## 2. Входные параметры (API)
### Uniforms (`sword_slash_arc_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для рваного шлейфа |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс взмаха (`0.0` — старт, `1.0` — исчез) |
| `u_noise_scale` | `mediump vec2` | — | `vec2(2.5, 1.2)` | Масштаб шума вдоль и поперёк дуги |
| `u_noise_scroll` | `mediump float` | `hint_range(0.0, 4.0, 0.1)` | `1.2` | Сдвиг шума за время взмаха |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(0.85, 0.96, 1.0, 1.0)` | Цвет яркого лезвия |
| `u_trail_color` | `lowp vec4` | `source_color` | `vec4(0.20, 0.62, 1.0, 1.0)` | Цвет затухающего шлейфа |
| `u_emission_boost` | `mediump float` | `hint_range(0.5, 3.0, 0.05)` | `1.5` | Усиление яркости |

### Exports (`sword_slash_arc_3D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `arc_angle_deg` | `float` | `150.0` | Угол дуги взмаха (градусы) |
| `inner_radius` | `float` | `0.75` | Внутренний радиус ленты |
| `outer_radius` | `float` | `1.65` | Внешний радиус лезвия |
| `segments` | `int` | `20` | Количество сегментов дуги |
| `duration` | `float` | `0.32` | Длительность анимации `trigger()` |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MeshInstance3D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/sword_slash_arc_3D/sword_slash_arc_3D.gdshader`
- Скрипт: `library/3D-shaders/sword_slash_arc_3D/sword_slash_arc_3D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/sword_slash_arc_3D/test_sword_slash_arc_3D.tscn`
