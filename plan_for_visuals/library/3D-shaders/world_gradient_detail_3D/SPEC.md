# SPEC: world_gradient_detail_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Поддержание единого визуального стиля разномасштабных 3D-ассетов за счёт мировой детализации (независимой от UV и `Scale` узла) и настраиваемого мирового градиента (fake AO / воздушная перспектива) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **В `vertex()`:**
  - Вычисляются мировые координаты вершины `v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz` и мировая нормаль `v_world_normal`.
  - Вдоль произвольной мировой оси `u_gradient_axis` (например `(0, 1, 0)` для Top-Down/FPS или `(0, 0, -1)` для вида сбоку) вычисляется коэффициент градиента `v_grad_t = smoothstep(u_grad_min, u_grad_max, dot(v_world_pos, normalize(u_gradient_axis)))`.
- **В `fragment()`:**
  - Основной цвет `u_albedo_tex` смешивается с мировым градиентом (`u_grad_low_color` → `u_grad_high_color`) с силой `u_grad_strength`.
  - Микродетализация `u_detail_tex` проецируется в мировых координатах по упрощённой 2-плоскостной схеме (горизонталь `XZ` + вертикальные стены `X+Z, Y`) с плавным переходом по `abs(v_world_normal.y)` — всего 2 выборки детализации (3 выборки суммарно с альбедо) и одинаковая плотность фактуры на объектах любого масштаба.

## 2. Входные параметры (API)
### Uniforms (`world_gradient_detail_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_enable` | — | Основная альбедо-текстура объекта |
| `u_base_color` | `lowp vec4` | `source_color` | `vec4(0.75, 0.78, 0.82, 1.0)` | Базовый оттенок объекта |
| `u_detail_tex` | `sampler2D` | `filter_linear_mipmap, repeat_enable` | — | Бесшовная текстура мировой детализации (шум/зерно) |
| `u_detail_scale` | `mediump float` | `hint_range(0.05, 8.0, 0.05)` | `0.65` | Частота детализации в мировых единицах |
| `u_detail_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.28` | Интенсивность наложения детализации |
| `u_gradient_axis` | `highp vec3` | — | `vec3(0.0, 1.0, 0.0)` | Мировая ось градиента (`Y` — высота/AO, `Z` — глубина) |
| `u_grad_min` | `highp float` | — | `0.0` | Начало диапазона градиента по оси |
| `u_grad_max` | `highp float` | — | `4.5` | Конец диапазона градиента по оси |
| `u_grad_low_color` | `lowp vec4` | `source_color` | `vec4(0.16, 0.19, 0.25, 1.0)` | Цвет в нижней/дальней точке градиента |
| `u_grad_high_color` | `lowp vec4` | `source_color` | `vec4(0.92, 0.94, 0.98, 1.0)` | Цвет в верхней/ближней точке градиента |
| `u_grad_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.65` | Сила смешивания мирового градиента |
| `u_roughness` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.85` | Шероховатость материала |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`u_albedo_tex` + 2 проекции `u_detail_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`smoothstep`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/world_gradient_detail_3D/world_gradient_detail_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/world_gradient_detail_3D/test_world_gradient_detail_3D.tscn`
