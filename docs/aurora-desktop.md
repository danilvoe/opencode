# Реальный `opencode-desktop` на ОС Аврора: технический отчёт

Дата проверки: 2026-12-19 (M1: F2/F3 и F4). Уровень: **Emulator** (эмулятор
AuroraOS-5.2.0.180, x86_64). Реальное устройство в этой сессии не
проверялось; armv7hl-реальный `opencode-desktop` не собирался (armv7hl в
`packaging/aurora/build.sh` пока собирает MVP-крейт `opencode/aurora`).

Дополнительные уровни для частей работы:

- **Compiled + Tested (host)** — патчи форка Rune F2/F3 и F4 (юнит-тесты Rune
  на хосте; форк [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`, закреплённая
  ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`, docs-коммит
  `030456cc`).
- **Host-run** — проверка сборки/ELF и подготовка RPM на хосте.

## 1. Сборка реального `opencode-desktop` (x86_64, host)

`packaging/aurora/build.sh` для `x86_64` теперь собирает `opencode-desktop`
из `packages/desktop`:

- профиль `release-quick`, дефолтные фичи, тулчейн `1.99.1` из
  `packages/desktop/rust-toolchain.toml`;
- подключение форка Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git)
  (ветка `aurora`, закреплённая ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`) без правки
  `packages/desktop/Cargo.toml`/`Cargo.lock`: `build.sh` генерирует в
  игнорируемом `.aurora-build/` конфиг Cargo с
  `[patch."https://github.com/anomalyco/rune"]` на 19 прямых git-зависимостей
  Rune (включая `rune-kit-core` и `rune-theme-opencode`) как
  `{ git = URL, rev = REV }` и
  `[resolver] lockfile-path` на копию upstream `Cargo.lock` в
  `.aurora-build/Cargo.lock`; Cargo не меняет upstream-манифесты/лок, сборка
  без `--locked`;
- флаги/переменные:
  - `AURORA_DESKTOP_TARGET_DIR` — target-каталог `opencode-desktop`
    (по умолчанию `opencode/aurora/target-desktop`; относительный путь
    нормализуется от корня `opencode/`);
  - `AURORA_BUILD_JOBS` — число параллельных задач (по умолчанию 8);
  - `AURORA_RUNE_FORK_URL` / `AURORA_RUNE_FORK_REV` — переопределение URL
    форка и закреплённой ревизии (по умолчанию форк `danilvoe/rune`, ветка
    `aurora`, `79bcdb16…`);
  - `RUSTFLAGS="-C link-arg=-Wl,--export-dynamic"` — экспорт `main` для
    `silica-qt5`/`rpm-validator`.

Результаты холодной сборки в этой сессии (16 CPU, `-j8`, target в `/tmp`
через `AURORA_DESKTOP_TARGET_DIR`):

- время — 8 мин 03 с для холодной сборки; после перевода на git-пин форка
  пересборка `release-quick` заняла 5 мин 56 с, объём target — ~3,4 ГБ;
- внешняя зависимость `crates/terminal/build.rs` при холодном кэше скачивает
  Zig 0.17 и Ghostty для `libghostty-vt.a` (кэш `~/.cache/seer/ghostty-vt`);
- на диске `/home` свободно ~9 ГБ — для полной сборки может требоваться
  вынесенный target-каталог (`AURORA_DESKTOP_TARGET_DIR`).

Бинарник до упаковки (итоговая сборка с git-пином форка): 286 058 920 байт,
sha256 `278e2046875eef3f760f8a299840102b2ab802a3fff1ffc7da6d61a08880d46f`,
x86_64 ELF PIE, `GLIBC max 2.35`,
`GLIBCXX` не требуется, `NEEDED` — только `libgcc_s.so.1`, `libm.so.6`,
`libc.so.6`, `ld-linux-x86-64.so.2`, символ `main` экспортирован.

## 2. RPM, подпись, установка

- RPM: 100 123 611 байт, sha256
  `892cde654b0b5e96ae0c7e3b25495c2e2dd544de6708c98b4ba797cf41e90987`
  (включает `.desktop` с `Permissions=Internet`).
- Подписан тестовым regular-сертификатом (`rpmsign-external dump`: `Noname
  developer`, Group developer, Subgroup regular, Key ID `1d8521d0…`).
- `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).
- Установка: `audb emulator package install` →
  `installed: true, verified: true`.
- Установленный бинарник:
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
  `/usr/bin/ru.lifeteo.opencode` →
  `/opt/app/.../current/bin/ru.lifeteo.opencode`), sha256
  `d446ad9c093007bfddba0d2bbfe2c46813b0a2a8ba18ba25e1ecd13986a8bbc0`.

Обновление упаковки под реальный клиент:

- `.desktop`: `Name`/`Name[ru]=OpenCode`, `Comment`/`Comment[ru]` —
  `OpenCode (Rune)` / `OpenCode (Rune) для ОС Аврора`,
  `Exec=/usr/bin/ru.lifeteo.opencode` (как в `packaging/aurora/rpm/`).
- spec: `Summary`/`Description` обновлены под реальный клиент (x86_64) и
  MVP-сборку (armv7hl).

## 3. NeedsGpu-скан на эмуляторе (до F2/F3)

На собранном `opencode-desktop` прогнаны все 367 сцен из `--list-scenes` на
эмуляторе с
`RUNE_CPU_FIRST=only RUNE_GPU_LOG=1 --renderer cpu --fixture ... --launch-trace`
(2 воркера):

- 197 сцен без `/` в имени и 144 стори с `/` (для них имена файлов
  санитизированы);
- всего 367 логов, из них 221 trace-JSON;
- в логах: 0 строк `needs the GPU`, 0 `panic`, 0 `no GPU`;
- в trace-JSON: 0 марок `cpu_first.needs_gpu`/`cpu_first.degraded_paint`,
  notes пусты; только `cpu.side`/`frame.first.cpu`.

Вывод: базовый UI и сцены на CPU идут без блокеров. Статически потенциальные
триггеры (в сценах не проявились):

- `Effect` — Office-превью pages/sheets и egg;
- `ElementShader` — сторонние плагины `ui.shader`;
- `SlugText` — если пользователь выберет Slug-сглаживание;
- `NativeSurface` — browser-pane уже переключается на CPU-пиксели в
  software-tier;
- `LayerMask`/`LinearBlend` в opencode не используются.

## 4. Патч форка Rune F2/F3

Состояние: **Compiled + Tested (host)**; форк
[https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`
(коммиты `98b49f21` — wl_shell, `61754083` — F2/F3, `79bcdb16` — F4,
`62276728`/`032693b8`/`ce0e208a`/`030456cc` — документация), закреплённая
ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`
указана в `opencode/aurora/Cargo.toml` и `packaging/aurora/build.sh` — F1
выполнен.

### F2 — политика CPU-деградации

Файл `rune-aurora/crates/rune-host/src/window/cpu_first.rs`:

- в `needs_gpu_policy`, ветка `Waiting | Building`, для `CpuFirst::Only` все
  `degradable` причины кроме `NativeSurface` (`Effect`, `ElementShader`,
  `LayerMask`, `LinearBlend` и косметика) возвращают
  `PaintDegraded + StayOnCpu` на первом кадре и mid-session, при
  `Policy::Automatic` и `Pinned`;
- `NativeSurface` и недеградируемые причины (`SlugText`, `OutlineGlyph`,
  `UnknownKind`, `Target`) по-прежнему эскалируют;
- ветки `Auto`/`Gpu`/`Off`/`SoftwareDeferred`/`Failed`/`HandingOver` не
  менялись.

### F3 — CPU-only по умолчанию на Авроре без правки opencode

Файлы форка `rune-host`:

- `aurora_os_release()` — чистый парсер `/etc/os-release` (`ID=auroraos`,
  кавычки/пробелы, комментарии игнорируются);
- `running_on_aurora()` — `OnceLock` + чтение `/etc/os-release`, только
  `cfg(target_os = "linux")`, иначе `false`;
- `resolve_with_aurora`/`resolve_effective`: при не заданном `RUNE_CPU_FIRST`
  и builder `CpuFirst::Auto` на Авроре → `Only`; любой заданный env, иной
  режим или обычный Linux — без изменений; `effective()` использует это;
- дополнительно (по ревью): `crates/rune-host/src/render/warm.rs` `start_for`
  использует `resolve_effective`, чтобы на Авроре при `Auto` + пустом env не
  запускать спекулятивный GPU-prewarm (на эмуляторе до исправления при
  запуске без env было `rune: no GPU...`, после — исчезло);
- `crates/rune-host/src/window/cpu_first/feature_warn.rs` учитывает
  Aurora-дефолт для `warn_missing_cpu_boot`;
- тесты: `crates/rune/src/window/dispatch_env_tests.rs` сделан независимым от
  ОС хоста; `crates/rune/src/window/win32/handover_tests.rs` обновлён под F2
  (Windows-only, не компилировался/не запускался, проверен
  rustfmt-парсингом); `crates/rune/src/window/cpu_first_tests.rs` обновлены/
  добавлены тесты;
- новый changelog:
  `rune-aurora/changelog/unreleased/2026-12-19-aurora-cpu-only.md`.

Проверки F2/F3:

- `cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
- `cargo test -p rune --lib window::dispatch_env_tests` — 7 passed, 1 ignored
  (child-тест `effective_env_child` прошёл);
- `cargo check -p rune-host` — OK (существующие предупреждения);
- `cargo clippy -p rune-host --lib` — новых замечаний в затронутых файлах нет;
- `bash scripts/file-size.sh` — errors 0 (`cpu_first.rs` 799 строк,
  `cpu_first_tests.rs` 997).

## 5. Проверка на эмуляторе после F2/F3 (финальный RPM)

- `audb emulator package install` (после uninstall предыдущей версии) →
  `installed: true, verified: true`.
- Запуск `audb --device emulator app launch ru.lifeteo.opencode`
  (RuntimeManager/firejail) и запуск тапом по иконке Home (после первого
  запуска через RuntimeManager, чтобы лончер обновил плитку) открывают окно.
  После добавления `Permissions=Internet` первый запуск показал диалог
  разрешений Авроры («Интернет», «Уведомления»); после нажатия «Разрешить»
  окно открылось и приложение запустилось в CPU-only режиме.
- Процесс без `RUNE_CPU_FIRST` в окружении (`WAYLAND_DISPLAY=../../display/wayland-0`,
  `XDG_RUNTIME_DIR=/run/user/100000`); в `/proc/<pid>/maps` только
  `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
  библиотеки, нет `libvulkan`/`libEGL`/`libGLES`.
- Память/потоки: `VmRSS` ≈ 143 580 кБ, `VmSize` ≈ 1 576 384 кБ, 17 потоков.
- В journal нет `rune: no GPU`/`needs the GPU` (только безвредный xkbcommon
  Compose и сообщения про отсутствие локального `opencode` CLI/sidecar).
- Live-режим без CLI показывает экран «Сервер OpenCode не найден» (ожидаемо,
  приложение работает).
- Прямой запуск установленного бинарника из SSH без `RUNE_CPU_FIRST` с
  `--fixture /tmp/fixture.json --scene session --launch-trace` и
  `RUNE_GPU_LOG=1`: без ошибок/`needs the GPU`/`no GPU`, marks только
  `cpu.side`/`frame.first.cpu`, notes пусты; сцена сессии отрисовывается.

## 5a. F4 — окно 720×1600, масштаб 2× и `qt_surface_extension` (2026-12-19)

Уровень: **Compiled + Tested (host)** для патча форка (`79bcdb16`) и
**Emulator** для реального `opencode-desktop` (новый RPM).

Эмпирическая проверка протокола на эмуляторе (probe-клиент на
`libwayland-client`, не входит в репозиторий):

- `wl_output`: mode 720×1600, `scale=1`, `transform=0`; `xdg_wm_base` нет,
  есть `wl_shell` v1, `qt_surface_extension` v1, `wp_viewporter` v1,
  `wl_data_device_manager` v1, `zwp_text_input_manager_v2` v1.
- `set_toplevel()` с буфером 720×800 — configure не приходит, окно 720×800 в
  левом верхнем углу; `set_toplevel()` с буфером 720×1600 занимает весь экран.
- `set_fullscreen(Default, 0, None)` и `set_maximized(None)` присылают
  `wl_shell_surface.configure(edges=0, w=720, h=1600)`;
  `qt_extended_surface.onscreen_visibility`: fullscreen → 5, maximized → 4.
- `update_generic_property("STATUSBAR_VISIBLE", [0,0,0,1,0,0])` скрывает
  системный статусбар (полный экран без overlay), `[0,0,0,1,0,1]` показывает
  его поверх окна; `set_content_orientation_mask(1)` (PortraitOrientation)
  принимается без ошибок. Lipstick шлёт клиенту `SOFTBUTTONS_HEIGHT`
  (QVariant int = 0 на эмуляторе) — Rune его игнорирует.
- Причина «мелкого» UI: на Авроре нет GNOME Settings portal/GSettings, поэтому
  `Cx::system_text_scale()=1.0`; opencode `effective_zoom = user_zoom *
  system_text_scale` → 1×. Референс `yamusic-rs` использует прикладной
  масштаб 2× на Авроре (эмулятор/TrustPhone 720×1600, MVK 1200×2000), не трогая
  `wl_output.scale`.

Патч форка `79bcdb16`:

- `rune-core::env::{aurora_os_release, running_on_aurora}` — общий детект
  (`ID=auroraos` в `/etc/os-release`, `OnceLock`, только Linux);
  `rune-host` `cpu_first`/`feature_warn` делегируют.
- `rune-host/src/platform/text_scale.rs`: на Linux при `running_on_aurora()`
  `platform_current`/`platform_cached` возвращают `AURORA_UI_SCALE = 2.0` без
  portal/GSettings; `RUNE_TEXT_SCALE` и test overrides выше приоритетом;
  `set_linux_display` прогревает детект.
- `rune-window/src/unix/wayland/aurora.rs` + `event_loop.rs`: только в ветке
  `wl_shell` при `running_on_aurora()` начальный размер окна = логический
  размер наибольшего `wl_output` (transform/scale учтены); обычное окно
  остаётся `set_toplevel()` (maximized/fullscreen — как раньше); перед первым
  `wl_surface.commit()` шлются `set_content_orientation_mask(PortraitOrientation)`
  и `update_generic_property("STATUSBAR_VISIBLE", [0,0,0,1,0,0])`. xdg-ветка и
  не-Aurora Linux без изменений.

Проверки форка (host): `cargo check -p rune-core` OK;
`cargo check -p rune-window --features wayland,wayland-dlopen` и `--tests` OK;
`cargo check --features wayland-core` и `--tests` OK;
`cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 118
passed (включая 5 Aurora-тестов); `cargo check -p rune-host` OK;
`cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
`cargo test -p rune --lib platform::text_scale` — 14 passed;
`cargo clippy` по `rune-host`/`rune-window` — новых замечаний в затронутых
файлах нет; `bash scripts/file-size.sh` — errors 0.

Сборка/проверка на эмуляторе (x86_64):

- сборка `opencode-desktop` с форком `79bcdb16` — 5 мин 37 с (`release-quick`,
  target в `/tmp/aurora-target-desktop`), бинарник 286 049 784 байт (sha256
  `032b7673c54c71e84cdfea9999235f6194a4ec71e268befb90643a807e722bc7`),
  x86_64 ELF PIE, `GLIBC max 2.35`, `GLIBCXX` не требуется;
- RPM 100 126 369 байт (sha256
  `dea8b7770ace415f98c72f039aca8555061f620783c7b183273bf7dc9d74ae63`),
  подписан test regular (`rpmsign-external dump`: `Noname developer`,
  `Subgroup: regular`, Key ID `1d8521d0…`), `rpm-validator -p regular` — OK
  (только warning про пустой rpath);
- установка `audb emulator package install` → `installed: true, verified:
  true`; `audb permission grant … --all-requested --disable-prompt` сохраняет
  `Internet` и отключает диалог разрешений;
- запуск через `audb app launch` и с иконки Home (карточка OpenCode) —
  окно занимает весь экран 720×1600 (QMP-скриншот 360×800), UI 2× (layout
  360×800 pt, узкая раскладка), системного статусбара-оверлея нет; в
  WAYLAND_DEBUG при прямом запуске с `--fixture ... --scene session
  --launch-trace`: `set_toplevel`, `set_content_orientation_mask(1)`,
  `update_generic_property("STATUSBAR_VISIBLE", array[6])`, буфер
  `create_buffer(…, 720, 1600, 2880, …)`, `set_buffer_scale`/`set_destination`
  не требуются (scale 1);
- ввод: тап по меню (`wl_touch.down/up` в surface-local 52,42) открывает
  in-window меню OpenCode (Файл/Правка/Вид/…); тап по композеру открывает
  in-window выбор модели; `wl_keyboard.enter/leave` приходит;
  экранная клавиатура Maliit отсутствует (F5, `audb text` требует клавиатуру);
- память/карты: `VmRSS` ≈ 144 892 кБ (рантайм-запуск) / 150 396 кБ (прямой
  с `WAYLAND_DEBUG`), `RssAnon` ≈ 15–20 МБ, 15 потоков (рантайм), в
  `/proc/<pid>/maps` только `libwayland-client.so.0.23.1`,
  `libxkbcommon.so.0.0.0` и системные библиотеки (нет
  `libvulkan`/`libEGL`/`libGLES`); в journal нет `rune: no GPU`/`needs the
  GPU`/`panic`;
- clipboard (протокольный probe): `wl_data_device_manager` есть,
  `set_selection` с `text/plain;charset=utf-8` принимается, композитор
  запрашивает data source (`send` вызывается), но probe-чтение требует фокуса
  клиента — в UI opencode copy/paste ещё не проверялся;
- замечание: в live-диалоге «Сервер OpenCode не найден» на 360 pt третий
  текст кнопки выходит за правый край диалога — это вёрстка opencode
  (не Rune), отдельная задача UI; на fixture-сцене «session» вёрстка
  помещается.

Ограничения F4: устройство 5.1.6/armv7hl/TrustPhone не проверялось;
клиентский статусбар скрыт (`STATUSBAR_VISIBLE=false`) — показ статусбара
потребует safe-area отступа в UI; `BACKGROUND_VISIBLE`/`set_window_flags` не
отправляются; если Аврора начнёт отдавать `wl_output.scale>=2`, 2× text
scale и scale окна перемножатся — потребуется пересмотр; все `wl_shell`-окна
на Авроре (включая settings/aux) получают размер экрана.

## 6. Ограничения и блокеры

- **MCP `aurora-docs`:** в начале сессии работал, затем отвечал
  `Сессия не найдена или истекла`, позже восстановлен. По `desktop_requirements`
  и `user_data` (версия 5.2.0) сверено разрешение `Internet`: в `.desktop`
  добавлено `Permissions=Internet` (сеть/локальный сервер/провайдеры).
  Доступ к пользовательским каталогам/проектам (`UserDirs`/`Documents`)
  требует отдельного решения и пока не заявлялся.
- Локальный сервер/`opencode-cli` в пакет не входит; sidecar в firejail
  пишет `GET /api/plugin ... Operation not supported (os error 95)`.
- Геометрия/масштаб окна (F4) исправлены на эмуляторе x86_64 (см. §5a):
  окно 720×1600, UI 2×, `qt_surface_extension` portrait + скрытый статусбар;
  остаются устройство 5.1.6/armv7hl/TrustPhone, copy/paste в UI и
  overflow-текст третьей кнопки в узком live-диалоге opencode.
- Реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI на эмуляторе не
  воспроизведены (Office-движок/плагин shaders/настройка Slug); F2 покрыт
  unit-тестами Rune и существующими degraded-render тестами.
- Windows-тест обновлён, но не прогонялся; armv7hl-реальный desktop не
  собирался (packaging armv7hl пока MVP); устройство в этой сессии не
  проверялось.
- Форк Rune опубликован: [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
  ветка `aurora`, закреплённая ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03` (F1/F4 выполнены; docs-коммит `030456cc`).

## 7. Замечания ревью 2026-12-19 (зафиксированы)

- **Исправлено:** спекулятивный GPU-prewarm на Авроре (`warm.rs` →
  `resolve_effective`; на эмуляторе исчезло `rune: no GPU...` без env);
  `warn_missing_cpu_boot` с учётом Aurora-дефолта; независимость
  `dispatch_env_tests` от ОС хоста; нормализация относительного
  `AURORA_DESKTOP_TARGET_DIR`.
- **Исправлено/решается:** `Permissions=Internet` добавлен и сверен с
  `aurora-docs` 5.2.0; доступ к файлам/`UserDirs` — отдельная задача.
- **Открыто/блокеры:** реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI не
  воспроизведены; Windows-only `win32/handover_tests.rs` обновлён, но не
  компилировался/не запускался; `cpu_first_tests.rs` — 997/1000 строк
  (следующие тесты выносить в отдельный файл); стилистическая заметка к
  `trim_matches` (clippy новых замечаний не дал); armv7hl-реальный desktop не
  собирался; форк опубликован (F1/F4 выполнены).
- **F4-ревью:** blocker'ов нет; учтены замечания: прогрев детекта Авроры в
  `set_linux_display`, комментарий про будущий `wl_output.scale>=2`, фиксация
  ограничений (все окна на экран, скрытый статусбар, устройства не проверены).

## 8. Источники

- `aurora-docs` MCP, версия документации **5.2.0** (начало сессии
  2026-12-19: `get_doc_versions`, `search`, `get_document` для
  `doc/5.2.0/software_development/guidelines/rpm_requirements/desktop_requirements`;
  позже MCP стал недоступен — `Сессия не найдена или истекла`).
- Сверка 2026-12-18 (см. `docs/aurora-mvp.md` и `AURORA_HISTORY.md`):
  `doc/5.2.0/platform/architecture/graphics`,
  `doc/5.2.0/platform/architecture/wayland`,
  `doc/5.2.0/software_development/guides/vulkan_api`,
  `doc/5.2.0/software_development/guidelines/rpm_requirements` (+
  `spec_requirements`, `desktop_requirements`),
  `doc/5.2.0/sdk/tools/rpm_validator`,
  `doc/5.2.0/sdk/tools/rpmsign_external`,
  `doc/5.2.0/sdk/app_development/packaging/package_signing`,
  `doc/5.2.0/software_development/guidelines/security_profiles`,
  `doc/5.2.0/software_development/guides/application_compatibility`.
- Исходники `opencode/packages/desktop`, `opencode/packaging/aurora/`,
  форк `https://github.com/danilvoe/rune.git` (локальный клон `rune-aurora/`, ветка `aurora`;
  включая `crates/rune-host/src/window/cpu_first.rs`,
  `crates/rune-host/src/render/warm.rs`,
  `crates/rune-host/src/window/cpu_first/feature_warn.rs`).
- Локальные референсы: `photocraft/docs/aurora-port.md`,
  `yamusic-rs/aurora/README.md`.
