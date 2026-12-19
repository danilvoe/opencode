# AURORA_FORK — отличия аврорского порта от апстрима

Рабочая ветка порта — `avrora` в `opencode/`. Документ ведётся по мере
появления отличий; статусы: `нет`, `появилось — перейти`, `заменено`,
`оставляем: причина`.

Обновлено: 2026-12-19 (реальный `opencode-desktop` на эмуляторе
AuroraOS-5.2.0.180, патч форка Rune F2/F3 и F4 — окно 720×1600, UI 2×,
`qt_surface_extension`; ранее — MVP-спайк Rune на эмуляторе
AuroraOS-5.2.0.180 и устройстве MVK-T2101, Aurora 5.1.6.110, armv7hl).

## 1. Код `opencode` (ветка `avrora`)

Ядро апстрима (`packages/desktop`, `packages/*`) не меняется. На этом этапе
добавлены только отдельные аврорские каталоги/файлы в корне репозитория
(`packages/desktop/Cargo.toml`/`Cargo.lock` на 2026-12-19 не правились:
подключение форка Rune для x86_64-сборки выполняется config-патчем Cargo в
игнорируемом `.aurora-build/`):

| Путь | Назначение | Статус |
|---|---|---|
| `aurora/` | Отдельный Cargo-крейт `opencode-aurora-mvp` (`[workspace]`, вне workspace `packages/desktop`): минимальное Rune-приложение с CPU-рендером (`CpuFirst::Only`); используется веткой `armv7hl` `build.sh` и как smoke-проверка Rune; зависит от форка `danilvoe/rune` (ветка `aurora`, rev `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`). | появилось — спайк MVP (обновлено 2026-12-19) |
| `aurora/Cross.toml`, `aurora/Dockerfile.armv7hl` | Кросс-сборка armv7hl через `cross`: образ Ubuntu 22.04 + GCC 12 armhf (glibc 2.35); с 2026-12-19 добавлен `git` для git-зависимости форка Rune, mount `AURORA_REPO_ROOT` убран. | появилось — спайк MVP (обновлено 2026-12-19) |
| `packaging/aurora/` | `build.sh`: для **x86_64** собирает реальный `opencode-desktop` из `packages/desktop` (`release-quick`, дефолтные фичи, тулчейн 1.99.1) через config-патч Cargo в `.aurora-build/` (`[patch."https://github.com/anomalyco/rune"]` на 19 прямых git-зависимостей Rune + `resolver.lockfile-path` на копию upstream `Cargo.lock`), с `AURORA_DESKTOP_TARGET_DIR`, `AURORA_BUILD_JOBS` и `RUSTFLAGS=-C link-arg=-Wl,--export-dynamic`; для **armv7hl** — MVP-крейт `opencode/aurora` cross-ом (`AURORA_DEVICE`). spec `ru.lifeteo.opencode` 0.1.0-1 (Summary/Description обновлены), `.desktop` обновлён (`Name`/`Name[ru]=OpenCode`, `Comment`/`Comment[ru]`, `Exec=/usr/bin/ru.lifeteo.opencode`, `Permissions=Internet`), иконки 86/108/128/172 — сборка RPM, подпись и валидация PSDK. | появилось — спайк MVP (2026-12-18); расширено 2026-12-19 (x86_64 = `opencode-desktop`, Emulator) |
| `docs/aurora-mvp.md` | Технический отчёт по MVP и ограничениям. | появилось — спайк MVP |
| `docs/aurora-desktop.md` | Технический отчёт по сборке/запуску реального `opencode-desktop` на эмуляторе, NeedsGpu-скану, патчу F2/F3 и ограничениям. | появилось — 2026-12-19 |
| `AURORA_PLAN.md`, `AURORA_HISTORY.md`, `AURORA_FORK.md` | План, журнал и этот реестр отличий. | появилось (обновлено 2026-12-19) |

`aurora/Cargo.toml` и config-патч в `packaging/aurora/build.sh` используют
форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (ветка `aurora`,
закреплённая ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`, F4; docs-коммит
`030456cc`); пины/манифесты `packages/desktop` не меняются
(F1 выполнен).

## 2. Форк Rune (`https://github.com/danilvoe/rune.git`, ветка `aurora`)

- Расположение: `rune-aurora/` рядом с `opencode/` — локальный клон форка
  [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (вне git-репозитория
  `opencode`), чтобы не коммитить кодовую базу Rune в форк opencode.
- База: `anomalyco/rune` ревизия `e0f37acc7267c784780ba8839719d49ec5fa2c67`
  (совпадает с пином `anomalyco/rune` в `packages/desktop/Cargo.toml`).
- Рабочая ветка: **`aurora`** (запушена в форк 2026-12-19, `origin` =
  `https://github.com/danilvoe/rune.git`). Коммиты: `98b49f21` (wl_shell), `61754083` (F2/F3),
  `79bcdb16` (F4: окно/масштаб/qt_surface_extension на Авроре),
  `62276728`/`032693b8`/`ce0e208a`/`030456cc` (документация); закреплённая
  ревизия — `79bcdb16ec95a662943826f2fd2ac5a7f7746d03` (F1/F4 выполнены;
  docs-коммит `030456cc` идёт следом, код не меняет).
- Контекст, правила и backlog задач форка (для передачи между сессиями):
  [`../rune-aurora/AURORA_PLAN.md`](../rune-aurora/AURORA_PLAN.md).

Причина отличий: оконный слой Rune на Linux использует первый-party Wayland
(`rune-wayland` + `rune-window`) и требует глобал `xdg_wm_base`; композитор
ОС Аврора (Lipstick/QtWayland) его не предоставляет — есть только `wl_shell`
(v1) и (на части образов) `qt_surface_extension`. Без аддитивного fallback
на `wl_shell` окно Rune на Авроре не создаётся.

| Что изменено (в `rune-aurora/`) | Зачем | Статус |
|---|---|---|
| `tools/gen-wayland-protocols.mjs` | Перестал выбрасывать `wl_shell`/`wl_shell_surface` из `wayland.xml`; добавлены бакет `qt` (`qt_surface_extension`, `qt_extended_surface`) и `surface-extension.xml`. | появилось — спайк |
| `crates/rune-wayland/src/proto/{shell.rs,qt.rs,mod.rs}` (сгенерированы), `src/lib.rs`, `src/tests.rs` | Биндинги `wl_shell*` (в core) и Qt `surface-extension` (в `wayland`); счётчики интерфейсов 97/40 вместо 93/38. | появилось — спайк |
| `crates/rune-window/src/unix/wayland/{state.rs,event_loop.rs,dispatch.rs}` | Опциональный bind `wl_shell` и `qt_surface_extension`; при отсутствии `xdg_wm_base` создаётся `wl_shell_surface` (`set_title`/`set_class`/`set_toplevel` или `set_maximized`/`set_fullscreen`), `initial_configure_done = true`; ping→pong; configure→Resized; Qt close/onscreen_visibility→CloseRequested/Focused. | появилось — спайк |
| `crates/rune-window/src/unix/wayland/window/{state.rs,mod.rs}` | `xdg_surface`/`xdg_toplevel` стали `Option`; ветки методов окна для `wl_shell` (title, maximized/fullscreen, drag_move/drag_resize, decorations=false, no-op minimize/window-menu); уничтожение прокси через `destroy_object`; `qt_visibility`. | появилось — спайк |
| `crates/rune-window/src/platform/wayland.rs`, `.../frame_callback_tests.rs` | `wayland_toplevel()` теперь `Option<XdgToplevel>`; тесты обновлены только под `Option`-поля и счётчики интерфейсов (93/38→97/40 в `rune-wayland/src/tests.rs`), ожидания xdg-тестов не менялись. | появилось — спайк |
| `changelog/unreleased/2026-12-18-wl-shell-fallback.md` | Запись changelog по правилам `rune-aurora/AGENTS.md` (пригодится при коммите в форк). | появилось — спайк |
| `crates/rune-wayland/Cargo.toml` | Только комментарии со счётчиками протоколов/интерфейсов (31/97, 8 core/40, 23 extended/57). | появилось — спайк |
| `crates/rune-host/src/window/cpu_first.rs` | F2: в `needs_gpu_policy`, ветка `Waiting \| Building`, для `CpuFirst::Only` все `degradable` причины кроме `NativeSurface` (`Effect`, `ElementShader`, `LayerMask`, `LinearBlend`, косметика) возвращают `PaintDegraded + StayOnCpu` на первом кадре и mid-session при `Policy::Automatic` и `Pinned`; `NativeSurface` и недеградируемые (`SlugText`, `OutlineGlyph`, `UnknownKind`, `Target`) эскалируют; `Auto`/`Gpu`/`Off`/`SoftwareDeferred`/`Failed`/`HandingOver` не менялись. F3: `aurora_os_release()` (парсер `/etc/os-release`, `ID=auroraos`, кавычки/пробелы, комментарии), `running_on_aurora()` (`OnceLock`, только `cfg(target_os = "linux")`), `resolve_with_aurora`/`resolve_effective`: при незаданном `RUNE_CPU_FIRST` и `CpuFirst::Auto` на Авроре → `Only`, иначе без изменений; `effective()` использует это. | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune-host/src/render/warm.rs` | F3 (по ревью, в форке `61754083`): `start_for` использует `resolve_effective`, чтобы на Авроре `Auto` + пустой env не запускал спекулятивный GPU-prewarm (на эмуляторе до исправления было `rune: no GPU...` при запуске без env, после — исчезло). | появилось — спайк 2026-12-19 |
| `crates/rune-host/src/window/cpu_first/feature_warn.rs` | F3 (в форке `61754083`): учитывает Aurora-дефолт для `warn_missing_cpu_boot`. | появилось — спайк 2026-12-19 |
| `crates/rune/src/window/cpu_first_tests.rs` | Обновлены/добавлены тесты под F2/F3 (27 passed в `window::cpu_first::tests`). | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune/src/window/dispatch_env_tests.rs` | Сделан независимым от ОС хоста (7 passed, 1 ignored; child-тест `effective_env_child` прошёл). | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune/src/window/win32/handover_tests.rs` | Обновлён под F2; Windows-only, не компилировался/не запускался, проверен rustfmt-парсингом. | появилось — в форке (ветка `aurora`, `61754083`) |
| `changelog/unreleased/2026-12-19-aurora-cpu-only.md` | Changelog изменений F2/F3. | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune-core/src/env.rs` | F4: общий детект Авроры `aurora_os_release` (парсер `ID=auroraos`) и `running_on_aurora` (`OnceLock`, `/etc/os-release`, только Linux; off-Linux/wasm — false); `rune-host` `cpu_first`/`feature_warn` делегируют сюда. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-host/src/platform/text_scale.rs` | F4: на Linux для Авроры `platform_current`/`platform_cached` возвращают `AURORA_UI_SCALE = 2.0` без portal/GSettings (даёт UI 2× в opencode через `effective_zoom`); `RUNE_TEXT_SCALE`/test overrides выше приоритетом; `set_linux_display` прогревает детект Авроры. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-window/src/unix/wayland/aurora.rs`, `aurora_tests.rs`, `mod.rs` | F4: хелперы Aurora+`wl_shell`: логический размер вывода (transform/scale), выбор наибольшего монитора, режим `Toplevel`/`Maximized`/`Fullscreen`, начальный размер по монитору только на Авроре; `configure_qt_extended_surface` — `set_content_orientation_mask(PortraitOrientation)` и `update_generic_property("STATUSBAR_VISIBLE", QVariant(false) [0,0,0,1,0,0])`; 5 unit-тестов. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-window/src/unix/wayland/event_loop.rs` | F4: в ветке `wl_shell` при `running_on_aurora()` начальный `size`/`floating_size` окна = размер наибольшего `wl_output` (обычное окно остаётся `set_toplevel`, не превращается в maximized/fullscreen); qt-запросы до первого `wl_surface.commit()`; xdg-ветка и не-Aurora Linux без изменений. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune/src/platform/text_scale_tests.rs` | F4: тест `aurora_linux_scale_is_two_x_without_os_probe_and_keeps_override_precedence` (14 passed в `platform::text_scale`). | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `changelog/unreleased/2026-12-19-aurora-wl-shell-window.md` | F4: changelog изменений окна/масштаба/qt_surface_extension. | появилось — в форке (ветка `aurora`, `79bcdb16`) |

Поведение обычного desktop Wayland сохранено: при наличии `xdg_wm_base`
используется прежняя xdg-ветка с прежним порядком запросов;
`qt_surface_extension` создаётся только для `wl_shell`-окон.

Проверки форка на хосте (Compiled + Tested):

- `cargo check -p rune-wayland` — OK;
- `cargo check -p rune-window --features wayland,wayland-dlopen` — OK;
- `cargo check --tests -p rune-window --features wayland,wayland-dlopen` — OK;
- `cargo test -p rune-wayland` — 16 passed; `--no-default-features --features wayland-core` — 16 passed;
- `cargo check -p rune-window --features wayland-core` — OK;
- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 112 passed.

Проверки форка 2026-12-19 (Compiled + Tested, host, F2/F3):

- `cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
- `cargo test -p rune --lib window::dispatch_env_tests` — 7 passed, 1 ignored
  (child-тест `effective_env_child` прошёл);
- `cargo check -p rune-host` — OK (существующие предупреждения);
- `cargo clippy -p rune-host --lib` — новых замечаний в затронутых файлах нет;
- `bash scripts/file-size.sh` — errors 0 (`cpu_first.rs` 799 строк,
  `cpu_first_tests.rs` 997);
- `crates/rune/src/window/win32/handover_tests.rs` обновлён, но Windows-only
  тест не компилировался/не запускался (проверен rustfmt-парсингом).

Проверки форка 2026-12-19 (F4, Compiled + Tested host, коммит `79bcdb16`):

- `cargo check -p rune-core` — OK;
- `cargo check -p rune-window --features wayland,wayland-dlopen` и
  `--tests` — OK; `cargo check --features wayland-core` и `--tests` — OK;
- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 118
  passed (включая 5 новых Aurora-тестов);
- `cargo check -p rune-host` — OK; `cargo test -p rune --lib
  window::cpu_first::tests` — 27 passed; `cargo test -p rune --lib
  platform::text_scale` — 14 passed;
- `cargo clippy -p rune-host --lib` и `cargo clippy -p rune-window --lib
  --features wayland,wayland-dlopen` — новых замечаний в затронутых файлах
  нет; `bash scripts/file-size.sh` — errors 0 (`event_loop.rs` 767 строк,
  `aurora.rs` 110, `aurora_tests.rs` 169).

Проверки на устройстве (Device, 2026-12-18):

- MVK-T2101, Aurora 5.1.6.110, armv7hl (32-битный userspace при ядре
  aarch64), glibc 2.38: fork Rune с `wl_shell`/`qt_surface_extension`
  открывает окно MVP через `audb app launch` (firejail) и при прямом запуске;
  три касания через `/dev/input/event3` дают `RUNE_AURORA_MVP_TAP 1/2/3`;
  `VmRSS` ≈ 30 МБ, Vulkan/EGL/GLES не загружаются. Подробности —
  `AURORA_HISTORY.md` и `docs/aurora-mvp.md`.
- В этой сессии MCP `aurora-docs` был недоступен (`Сессия не найдена или
  истекла`); новых выводов по документации Авроры не делалось, использованы
  факты устройства, локальные референсы и SDK.

Проверено на эмуляторе (Emulator, 2026-12-19, x86_64):

- реальный `opencode-desktop` из `packages/desktop` с локальным форком Rune
  (config-патч `.aurora-build/`, без правки манифестов/лока апстрима) после
  F2/F3 установлен (`audb emulator package install` → `installed: true,
  verified: true`), запускается через `audb app launch`
  (RuntimeManager/firejail) и тапом по иконке Home; без `RUNE_CPU_FIRST` в
  окружении окно открывается, в картах только `libwayland-client.so.0.23.1`,
  `libxkbcommon.so.0.0.0` и системные библиотеки (нет
  `libvulkan`/`libEGL`/`libGLES`), `VmRSS` ≈ 143 580 кБ, `VmSize` ≈ 1 576 384 кБ,
  17 потоков; в journal нет `rune: no GPU`/`needs the GPU`; после добавления
  `Permissions=Internet` первый запуск показал диалог разрешений («Интернет»,
  «Уведомления»), после «Разрешить» окно открылось. Подробности —
  `docs/aurora-desktop.md`, `AURORA_HISTORY.md`.
- NeedsGpu-скан 367 сцен до F2/F3: 0 `needs the GPU`/`panic`/`no GPU`, 0
  марок `cpu_first.needs_gpu`/`cpu_first.degraded_paint`.
- F4 (2026-12-19, Emulator x86_64, коммит `79bcdb16`): на эмуляторе
  `wl_output` 720×1600 `scale=1`; probe-клиентом подтверждено, что
  `set_toplevel` не шлёт configure, а `set_fullscreen`/`set_maximized` дают
  `configure(720,1600)`; `STATUSBAR_VISIBLE=false` (`[0,0,0,1,0,0]`) скрывает
  системный статусбар, `[0,0,0,1,0,1]` — показывает overlay;
  `set_content_orientation_mask(1)` принимается. Новый RPM
  (`opencode-desktop`, форк `79bcdb16`) собран/подписан/валидирован
  (`rpm-validator OK`), установлен (`installed: true, verified: true`),
  запускается через RuntimeManager и с иконки Home: окно занимает весь экран
  720×1600, UI 2× (layout 360×800 pt, узкая раскладка), статусбара-оверлея
  нет; в WAYLAND_DEBUG — `set_toplevel`,
  `set_content_orientation_mask(1)`, `update_generic_property("STATUSBAR_VISIBLE",
  array[6])`, буфер 720×1600; тач (`wl_touch`) доставляется, in-window меню
  открывается; `VmRSS` ≈ 144 892 кБ, 15 потоков, только
  `libwayland-client`/`libxkbcommon` (без Vulkan/EGL/GLES), в журнале нет
  `rune: no GPU`/`needs the GPU`/`panic`. Ограничения: в live-диалоге
  «Сервер OpenCode не найден» на 360 pt текст третьей кнопки выходит за край
  диалога (UI opencode, не Rune); copy/paste в UI не проверен (probe
  подтвердил `wl_data_device.set_selection` и запрос data source
  композитором, чтение требует фокуса клиента); устройство 5.1.6/armv7hl не
  проверялось; при будущем `wl_output.scale>=2` 2× text scale и scale окна
  перемножатся.
- MCP `aurora-docs` в начале сессии работал, затем истёк и позже восстановился;
  для `.desktop` сверено и добавлено `Permissions=Internet` (доступ к
  файлам/`UserDirs` — отдельная задача).

Замечания ревью 2026-12-19 (зафиксированы):

- Исправлено (коммит `61754083`): prewarm GPU на Авроре (`warm.rs` →
  `resolve_effective`), `warn_missing_cpu_boot` с Aurora-дефолтом,
  независимость `dispatch_env_tests` от ОС хоста, нормализация
  `AURORA_DESKTOP_TARGET_DIR` в `opencode/packaging/aurora/build.sh`.
- Открыто: Windows-only `win32/handover_tests.rs` не компилировался/не
  запускался; `cpu_first_tests.rs` — 997/1000 строк (следующие тесты выносить
  в отдельный файл); стилистическая заметка к `trim_matches` (clippy новых
  замечаний не дал); реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI
  не воспроизводились; `Permissions=Internet` добавлен и сверен с
  `aurora-docs` 5.2.0 (доступ к файлам/`UserDirs` — отдельная задача).

Ограничения спайка/патчей:

- F4 (2026-12-19) закрыл геометрию/масштаб на эмуляторе x86_64: окно
  `opencode-desktop` 720×1600, UI 2×; остаётся проверка на устройстве
  5.1.6/armv7hl/TrustPhone (другой `theme_pixel_ratio`/высота статусбара) и
  copy/paste в UI; скриншот на устройстве не снимался (нет
  `audb-agent`/root SSH, `lipstick.saveScreenshot` требует `privileg`),
  запуск с иконки на устройстве не автоматизирован;
- Maliit/экранная клавиатура через D-Bus (в Rune её нет; `zwp_text_input_v3`
  на Авроре отсутствует);
- `xdg-popup`/transient/меню (`set_wayland_parent` на `wl_shell` возвращает
  `false`; `wayland_wm_state` — `None`; `set_minimized`/`show_window_menu` —
  no-op);
- `qt_surface_extension` generic properties (`STATUSBAR_VISIBLE` и т. п.) и
  content orientation не отправляются;
- Linux GPU-бэкенд Rune на этой ревизии — прямой Vulkan (wgpu удалён, `gles`
  — no-op), поэтому на Авроре 5.1 без Vulkan используется CPU-рендер
  (`CpuFirst::Only`/F3); UI, требующий GPU-эффектов, на CPU не поддерживается
  — на 2026-12-19 деградируемые причины (кроме `NativeSurface`, а также
  недеградируемые `SlugText`/`OutlineGlyph`) в `CpuFirst::Only` переводятся в
  `PaintDegraded + StayOnCpu` (F2), но реальные триггеры
  `Effect`/`ElementShader`/`SlugText` в UI на эмуляторе не воспроизводились;
- форк опубликован: `https://github.com/danilvoe/rune.git`, ветка
  `aurora`, закреплённая ревизия `79bcdb16ec95a662943826f2fd2ac5a7f7746d03` (F1/F4 выполнены; docs-коммит `030456cc`); Windows-only
  `handover_tests.rs` не компилировался/не запускался;
- на 2026-12-19 MCP `aurora-docs` был недоступен, затем восстановлен: для
  `.desktop` сверено разрешение `Internet` (сеть; `Permissions=Internet`),
  доступ к пользовательским файлам/каталогам проектов — отдельная задача;
  устройство в этой сессии не проверялось, armv7hl-реальный desktop не
  собирался.
