# SPEC: `cb_forest_particles` (Листва, новогоднее конфетти и каменная крошка)

- **Тип:** `CPUParticles3D` + `Shader 3D` (`cb_ny_confetti_particle.gdshader`)
- **Целевой слой / Назначение:** Атмосферное опадание листвы/иголок с деревьев, мигающее конфетти с новогоднего дерева, а также направленные выбросы листвы и каменной крошки при столкновении игрока с препятствием (`PLAYER_BUMPED_TREE`).
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Обычная листва (`CBForestVisuals.create_leaf_particles(false/true, false)`):**
  - `CPUParticles3D` на кэшированном `QuadMesh` (`0.085×0.085`, `BILLBOARD_ENABLED`, `unshaded`) с общим `Gradient` (`_leaf_grad`).
  - Фоновый режим (`amount = 1`, `lifetime = 2.3`, `direction = (-0.05, -1.0, 0.08)`, `gravity = (-0.10, -0.10, 0.0)`), при ударе о дерево (`is_burst = true`, `amount = 5`, `explosiveness = 0.85`).
  - При столкновении с новогодним деревом общий `_leaf_grad` плавно интерполируется в `#3c474e` синхронно с зимней LUT-палитрой.
- **Конфетти / гирлянда новогоднего дерева (`cb_ny_confetti_particle.gdshader`):**
  - Разворот квада к камере в `vertex()` с сохранением масштаба из `MODEL_MATRIX`.
  - Индивидуальная фаза мерцания `v_phase` и периодическое усиление яркости `mix(0.85, u_peak_brightness, smoothstep(0.55, 1.0, blink))` для разноцветных частиц (`color_initial_ramp`).
- **Каменная крошка (`CBForestVisuals.create_rock_chip_particles()`):**
  - При ударе игрока о камень (`prop_category == "rocks"`) спавнится одноразовый выброс (`amount = 7`, `lifetime = 0.55`, `gravity.y = -4.5`), направленный в сторону игрока (`-ev.dir`).

## 2. Входные параметры (API)
### Uniforms (`cb_ny_confetti_particle.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_blink_speed` | `float` | `hint_range(1.0, 20.0, 0.5)` | `7.5` | Частота мигания конфетти |
| `u_peak_brightness` | `float` | `hint_range(1.0, 4.0, 0.1)` | `2.6` | Пиковый множитель яркости вспышки |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 0 (используется `COLOR` частиц).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (полностью CPU-driven `CPUParticles3D`, совместимо с WebGL 2.0 без compute-шейдеров).

## 4. Файлы модуля
- Шейдер конфетти: `contract_branch/shaders/cb_ny_confetti_particle.gdshader`
- Контроллер: `contract_branch/scripts/presentation/cb_forest_visuals.gd`, `contract_branch/scripts/presentation/cb_arena_view_3d.gd`
