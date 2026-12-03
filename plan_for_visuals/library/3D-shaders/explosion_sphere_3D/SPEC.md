# SPEC: explosion_sphere_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`, `blend_mix`)
- **Целевой слой / Назначение:** Импульсный 3D-взрыв (`u_progress` 0→1) на одной low-poly сфере: резкое расширение + деформация в `vertex()`, переход ядро→огонь→дым и эрозия по шуму без `discard` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **В `vertex()`:**
  - Сфера нелинейно расширяется от `0.15` до `u_max_scale` по `ease_out = 1.0 - pow(1.0 - u_progress, 2.5)` и схлопывается при `u_progress = 0` или `1`.
  - Бесшовная 3D-тригонометрическая деформация вдоль `NORMAL` формирует «кипящие» клубы взрыва и передаёт высоту гребня `v_lobe` во `fragment()`.
- **В `fragment()`:**
  - 1 выборка бесшовного шума `u_noise_tex` управляет эрозией краёв на финальной фазе (`ALPHA` через `smoothstep()`, без `discard`).
  - Цвет переходит из яркого ядра (`u_core_color` с `u_emission_boost`) в пламя (`u_fire_color`) и затем в остывающий дым (`u_smoke_color`).

## 2. Входные параметры (API)
### Uniforms (`explosion_sphere_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для эрозии |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс взрыва (`0.0` — старт, `1.0` — распад) |
| `u_max_scale` | `mediump float` | `hint_range(0.5, 5.0, 0.1)` | `2.2` | Максимальный масштаб сферы |
| `u_displace_amp` | `mediump float` | `hint_range(0.0, 0.8, 0.02)` | `0.32` | Амплитуда деформации клубов |
| `u_boil_freq` | `mediump float` | `hint_range(1.0, 10.0, 0.2)` | `3.5` | Частота 3D-деформации |
| `u_seed` | `mediump float` | `hint_range(0.0, 100.0, 0.1)` | `0.0` | Сид сдвига шума и формы клубов |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.96, 0.65, 1.0)` | Цвет горячего ядра |
| `u_fire_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.36, 0.05, 1.0)` | Цвет огненной фазы |
| `u_smoke_color` | `lowp vec4` | `source_color` | `vec4(0.18, 0.17, 0.20, 1.0)` | Цвет остывшего дыма |
| `u_emission_boost` | `mediump float` | `hint_range(0.5, 3.0, 0.05)` | `1.6` | Яркость вспышки |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/explosion_sphere_3D/explosion_sphere_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/explosion_sphere_3D/test_explosion_sphere_3D.tscn`
