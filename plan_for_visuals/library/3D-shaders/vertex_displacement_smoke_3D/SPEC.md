# SPEC: vertex_displacement_smoke_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Объёмный мультяшный дым, клубы пара и огненные шары на low-poly мешах (сферах/капсулах), видимые со всех ракурсов (включая вид сверху) в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **В `vertex()`:**
  - Выполняется выборка шума `textureLod(u_noise_tex, UV * u_noise_scale + u_scroll_speed * TIME, 0.0).r` (поддерживается в `vertex()` в WebGL 2.0 / GLES3) и комбинируется с тригонометрическим «кипением» по локальным координатам `VERTEX` (убирает шов на стыке UV).
  - Вершины смещаются вдоль `NORMAL` на величину `disp * u_displace_amp`. Нормализованное смещение `v_disp` передаётся во `fragment()`.
- **В `fragment()`:**
  - 0 текстурных выборок (максимальная скорость fill-rate).
  - Вычисляется дешёвый Fresnel `pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), u_fresnel_power)`.
  - Цвет смешивается между `u_core_color` (внутреннее ядро / выпуклости) и `u_edge_color` (края / впадины).
  - `EMISSION` управляется параметром `u_emission` (для огненного шара > 0, для дыма ~ 0).

## 2. Входные параметры (API)
### Uniforms (`vertex_displacement_smoke_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для смещения в `vertex()` |
| `u_noise_scale` | `mediump vec2` | — | `vec2(1.5, 1.5)` | Масштаб шума |
| `u_scroll_speed` | `mediump vec2` | — | `vec2(0.15, 0.35)` | Скорость скроллинга шума |
| `u_displace_amp` | `mediump float` | `hint_range(0.0, 0.8, 0.01)` | `0.22` | Амплитуда смещения вершин вдоль нормали |
| `u_boil_freq` | `mediump float` | `hint_range(0.5, 10.0, 0.1)` | `3.2` | Частота 3D-волн «кипения» |
| `u_boil_speed` | `mediump float` | `hint_range(0.0, 10.0, 0.1)` | `2.4` | Скорость 3D-волн «кипения» |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(0.85, 0.87, 0.90, 1.0)` | Цвет ядра / выпуклостей |
| `u_edge_color` | `lowp vec4` | `source_color` | `vec4(0.28, 0.30, 0.35, 1.0)` | Цвет кромки / впадин |
| `u_fresnel_power` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.0` | Резкость эффекта Френеля |
| `u_emission` | `mediump float` | `hint_range(0.0, 3.0, 0.05)` | `0.0` | Интенсивность свечения (для огненных шаров) |
| `u_roughness` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.9` | Шероховатость поверхности |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0 (шум сэмплируется в `vertex()` через `textureLod`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`clamp`, `mix`, `pow`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/vertex_displacement_smoke_3D/vertex_displacement_smoke_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/vertex_displacement_smoke_3D/test_vertex_displacement_smoke_3D.tscn`
