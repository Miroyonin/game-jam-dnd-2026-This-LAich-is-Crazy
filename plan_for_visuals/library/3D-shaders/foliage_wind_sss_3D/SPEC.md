# SPEC: foliage_wind_sss_3D

- **Тип:** Shader 3D (`spatial`) + `MultiMeshInstance3D`
- **Целевой слой / Назначение:** Оптимизированная растительность/листва: волновое покачивание ветром в `vertex()`, цветовая вариативность через `INSTANCE_CUSTOM` и фейковое подповерхностное рассеяние (SSS) в `light()` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **CPU (`foliage_wind_sss_3D.gd`):**
  - Типизированный `@tool`-генератор `FoliageWindScatter` (`MultiMeshInstance3D`, 1 draw call) собирает низкополигональный пучок травы (`ArrayMesh`, скрещенные сужающиеся сегменты) и расставляет инстансы с детерминированным `RandomNumberGenerator`.
  - В `COLOR.r` запекается затемнение корней (`0.35` у основания → `1.0` на кончиках).
  - В `INSTANCE_CUSTOM`: `R` — фаза ветра, `G` — коэффициент оттенка (`u_base_color` ↔ `u_alt_color`).
- **GPU (`foliage_wind_sss_3D.gdshader`):**
  - **В `vertex()`:** порывы ветра в мировых координатах + индивидуальная фаза смещают вершины пропорционально высоте `max(VERTEX.y, 0.0)`.
  - **В `fragment()`:** 0–1 выборка альбедо, смешивание оттенка инстанса и корневого AO по `COLOR.r` (без `discard`).
  - **В `light()`:** мягкий wrap-diffuse + **Fake SSS** на просвет `pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), u_sss_power)`.

## 2. Входные параметры (API)
### Uniforms (`foliage_wind_sss_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_base_color` | `lowp vec4` | `source_color` | `vec4(0.24, 0.56, 0.22, 1.0)` | Основной цвет листвы/травы |
| `u_alt_color` | `lowp vec4` | `source_color` | `vec4(0.42, 0.68, 0.20, 1.0)` | Вторичный цвет для вариативности по `INSTANCE_CUSTOM.g` |
| `u_root_color` | `lowp vec4` | `source_color` | `vec4(0.08, 0.16, 0.08, 1.0)` | Цвет затемнения у корней (`COLOR.r`) |
| `u_sss_color` | `lowp vec4` | `source_color` | `vec4(0.75, 0.95, 0.28, 1.0)` | Цвет просвечивания на свету (Fake SSS) |
| `u_sss_power` | `mediump float` | `hint_range(1.0, 8.0, 0.1)` | `3.0` | Фокусировка просвечивания |
| `u_sss_strength` | `lowp float` | `hint_range(0.0, 2.0, 0.05)` | `0.65` | Яркость просвечивания |
| `u_wind_speed` | `mediump float` | `hint_range(0.0, 8.0, 0.1)` | `2.2` | Скорость ветра |
| `u_wind_strength` | `mediump float` | `hint_range(0.0, 0.5, 0.01)` | `0.14` | Амплитуда покачивания |
| `u_gust_freq` | `mediump float` | `hint_range(0.1, 3.0, 0.05)` | `0.6` | Частота мировых волн порывов ветра |

### Exports (`foliage_wind_sss_3D.gd`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `seed_value` | `int` | `42` | Детерминированный сид |
| `clump_count` | `int` | `260` | Количество пучков травы |
| `area_size` | `Vector2` | `Vector2(6.5, 6.5)` | Размер поля |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Draw calls:** 1 (`MultiMeshInstance3D`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/foliage_wind_sss_3D/foliage_wind_sss_3D.gdshader`
- Скрипт: `library/3D-shaders/foliage_wind_sss_3D/foliage_wind_sss_3D.gd`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/foliage_wind_sss_3D/test_foliage_wind_sss_3D.tscn`
