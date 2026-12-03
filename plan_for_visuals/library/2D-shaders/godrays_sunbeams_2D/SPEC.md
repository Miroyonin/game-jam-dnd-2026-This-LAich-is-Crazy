# SPEC: godrays_sunbeams_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_add`)
- **Целевой слой / Назначение:** Диагональные 2D-лучи света (окна, лес, пещеры) без текстурных выборок и `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_add` — лучи мягко подсвечивают сцену без чтения экрана.
- **В `fragment()`:**
  - Наклонённая координата `ray_x = v_uv.x + v_uv.y * u_slant` формирует диагональные полосы света из комбинации двух синусоидальных волн разной частоты и скорости.
  - Продольное затухание `pow(1.0 - v_uv.y, u_falloff)` и боковая виньетка исключают резкие границы прямоугольника `ColorRect` (без `discard`).

## 2. Входные параметры (API)
### Uniforms (`godrays_sunbeams_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_beam_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.90, 0.62, 0.55)` | Цвет и базовая прозрачность лучей |
| `u_slant` | `mediump float` | `hint_range(-1.5, 1.5, 0.05)` | `-0.45` | Наклон лучей |
| `u_ray_density` | `mediump float` | `hint_range(4.0, 64.0, 1.0)` | `18.0` | Плотность лучей |
| `u_speed` | `mediump float` | `hint_range(0.0, 4.0, 0.05)` | `0.6` | Скорость переливания лучей |
| `u_falloff` | `mediump float` | `hint_range(0.5, 4.0, 0.1)` | `1.5` | Затухание лучей вниз |
| `u_intensity` | `mediump float` | `hint_range(0.0, 2.5, 0.05)` | `1.0` | Общая яркость |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/godrays_sunbeams_2D/godrays_sunbeams_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/godrays_sunbeams_2D/test_godrays_sunbeams_2D.tscn`
