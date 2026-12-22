# Реальный `opencode-desktop` на ОС Аврора: технический отчёт

Дата проверки: 2026-12-21 (обновление 2026-12-22: §5u — Device MVK-T2101, §5v — payload RPM на zstd, Release 9, §5w — подсказка о локальном сервере armv7hl) (M1: F2/F3, F4, §5b — `UserDirs`, XDG-пути
песочницы, локальный сервер/`opencode-cli`, §5c — F5 Maliit IME, `Export
logs`, перенос кнопок no-server, §5d — видимый текст prompt-композера, §5e —
clipboard/no-server/NeedsGpu-триггеры, CPU-only Slug-фоллбэк и Aurora
`OpenURI` для reveal/open_path/open_url, §5h — реальный `opencode-desktop`
на TrustPhone T1 (Aurora 5.2.2.140, aarch64), §5i — внешний сервер и
secure-IME F9, §5j — F6: реальный `opencode-desktop` для armv7hl, TLS/DNS/
pairing и нецелевые платформы, §5m — safe area под вырез камеры на
эмуляторе и TrustPhone T1, §5n — скрытие caption-кнопок Rune на TrustPhone
T1, §5q — встроенный OpenSSH `ssh` для SSH-плагина и `OpenURI` каталогов
через `openDirectory` (Emulator + Device T1), §5t — клавиатура Maliit
поднимает UI через `keyboard_inset` (Emulator + Device T1), §5u —
Device-проверка MVK-T2101 (Aurora 5.1.6.110, armv7hl): установка
developer-подписанного Release 8, permissions/песочница, F4/F5/F9,
`keyboard_inset` в диалогах/поиске, внешний сервер, SSH-плагин и
`Export logs`). Уровни: **Emulator** (эмулятор
AuroraOS-5.2.0.180, x86_64) и **Device** (TrustPhone T1, Aurora 5.2.2.140,
aarch64, 64-битный userspace, §5h; MVK-T2101, Aurora 5.1.6.110, armv7hl,
§5u); armv7hl-реальный `opencode-desktop` собран в §5j (Bun CLI для armv7hl
не собирается — только внешний сервер). Целевая платформа порта — только ОС
Аврора; нецелевые платформы
(Windows/macOS/обычный Linux/wasm/мобильные) вне объёма приёмки
(корневой `AGENTS.md` §1).

Дополнительные уровни для частей работы:

- **Compiled + Tested (host)** — патчи форка Rune F2/F3, F4, F5, F9, правки
  2026-12-20 и синхронизация F8 (2026-12-21, merge `upstream/dev`
  `cec2f02444`, юнит-тесты Rune на хосте; форк
  [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
  ветка `aurora`, закреплённая ревизия
  `1902e4a27c03eada3798282dd78f4b902d76a6d8`, коммиты `8059394c`/`c9cb91c9`/
  `77f537d6`/`b23ef826`/`6a3472cc`/`dd132fe741`/`40ebe2d543`/`3ffeb932d9`/
  `2ce10f6b44`/`f3b348d6b6`/`974933c79f`/`615a9196e5`/`1902e4a27c`); **Compiled + RPM** — cross-сборка
  x86_64/aarch64/armv7hl (§5j, §5t).
- **Host-run** — проверка сборки/ELF и подготовка RPM на хосте.

## 1. Сборка реального `opencode-desktop` (x86_64, host)

`packaging/aurora/build.sh` для `x86_64` теперь собирает `opencode-desktop`
из `packages/desktop`:

- профиль `release-quick`, дефолтные фичи, тулчейн `1.99.1` из
  `packages/desktop/rust-toolchain.toml`;
- подключение форка Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git)
  (ветка `aurora`, закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8`) без правки
  `packages/desktop/Cargo.toml`/`Cargo.lock`: `build.sh` генерирует в
  игнорируемом `.aurora-build/` конфиг Cargo с
  `[patch."https://github.com/anomalyco/rune"]` на 23 прямые git-зависимости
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
    `aurora`, `1902e4a27c…`);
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
`baca8d1e` — F5 Maliit IME, `62276728`/`032693b8`/`ce0e208a`/`030456cc`/
`868ca7c5` — документация), закреплённая ревизия
`baca8d1e9e8b0517a011b0cd6df8d738d245b01e` указана в `opencode/aurora/Cargo.toml`/
`Cargo.lock` и `packaging/aurora/build.sh` — F1 выполнен.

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
  (Windows-only, не компилировался/не запускался — нецелевая платформа, вне
  объёма порта, проверен rustfmt-парсингом); `crates/rune/src/window/cpu_first_tests.rs` обновлены/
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

## 5b. `UserDirs`, XDG-пути песочницы и локальный сервер (2026-12-19)

Уровень: **Compiled + Tested (host)** (сборка/`cargo check` с апстрим-пином,
`guardrails.sh` 14/14) и **Emulator** (AuroraOS-5.2.0.180, x86_64).

### Разведка песочницы

- Sailjail/firejail сохраняет на хосте только whitelisted-каталоги
  `ru.lifeteo.opencode`: `~/.local/share/ru.lifeteo/opencode`,
  `~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode` (плюс
  общие каталоги организации); `~/.local/share/rune-opencode` и
  `~/.local/state/rune-opencode` до прошлой правки жили только в
  sandbox-сессии и исчезали на хосте после выхода.
- С выданным `Internet` loopback-соединение разрешено; `os error 95` из
  прошлой сессии был следствием неприменённого разрешения (сейчас без CLI
  было бы `Connection refused (111)`, с CLI — HTTP 200).

### Изменения

- `packages/desktop` (только Linux+Aurora, `ID=auroraos`; обычный
  Linux/Windows/macOS/wasm и `RUNE_DIRS_ROOT` не меняются; подробности —
  `AURORA_FORK.md`):
  - `workspace/system/dirs.rs`: локальный детект Авроры по `/etc/os-release`
    (`OnceLock`), `init_aurora_env` выставляет незаданные
    `XDG_DATA_HOME=$HOME/.local/share/ru.lifeteo/opencode`,
    `XDG_CONFIG_HOME=$HOME/.config/ru.lifeteo/opencode`,
    `XDG_CACHE_HOME=$HOME/.cache/ru.lifeteo/opencode`,
    `XDG_STATE_HOME=$HOME/.local/share/ru.lifeteo/opencode/state`
    (при `RUNE_DIRS_ROOT` — no-op); `apply_aurora_child_env` пробрасывает
    их sidecar; `aurora_xdg_locked` запрещает saved-env перетирать XDG;
  - `lib.rs`: вызов `dirs::init_aurora_env()` в начале `run_native()`;
  - `workspace/servers/sidecar/shell_env.rs`: Aurora XDG-корни применяются
    после login-shell и до `apply_service_overrides` (isolated сохраняет
    приоритет), в `login_env` — после shell env; saved-env на Авроре
    вырезает `XDG_DATA/CONFIG/CACHE/STATE_HOME`;
  - `workspace/servers/sidecar/cli.rs`: поиск bundled CLI в
    `prefix/libexec/<stem>/` (generic) и `prefix/libexec/` (на Авроре —
    APM-раскладка `/opt/app/<pkg>/<ver>/libexec/`); `opencode-cli.version`
    читается рядом с CLI или из `<prefix>/data/` (APM-перенос
    `/usr/share/<пакет>/`).
- `packaging/aurora`:
  - `.desktop`: `Permissions=Internet;UserDirs` (сверено с `aurora-docs`
    5.2.0: `desktop_requirements`, `user_data`, `security_profiles` — профиль
    `regular` допускает `UserDirs`; покрывает `~/Documents`, `~/Downloads`,
    `~/Public`, `~/Music`, `~/Pictures`, `~/Videos`, но не произвольные
    подкаталоги `~`);
  - `build.sh`: `AURORA_CLI_VERSION` (по умолчанию из
    `packages/cli/package.json`, сейчас 2.6.6), `AURORA_CLI_DIR`; загрузка
    через `packages/desktop/scripts/fetch-cli.mjs --target linux-x64` или
    кэш `.aurora-build/opencode-cli`; запись `bin/x86_64/opencode-cli.version`;
    проверка `--version`/`GLIBC`; strip только main-бинарника (Bun-payload
    `opencode-cli` не трогается), для x86_64 `rpmbuild` получает
    `--define "__strip /bin/true"`;
  - spec: `opencode-cli` в `%{_libexecdir}/ru.lifeteo.opencode/opencode-cli`
    (0755), `opencode-cli.version` в
    `%{_datadir}/ru.lifeteo.opencode/opencode-cli.version` (0644) — только
    для x86_64. `/usr/bin/opencode-cli` валидатор отклонил
    (`Executable is in wrong location`), `/usr/libexec/<пакет>/` разрешён
    по `rpm_requirements` §«Пути файлов»; файл версии в libexec валидатор
    отклонил (`bad executable format`), поэтому он в `/usr/share/<пакет>/`.

### Сборка и проверки

- `cargo check -p opencode-desktop --profile release-quick --locked` с
  обычным `packages/desktop/Cargo.toml`/`Cargo.lock` (апстрим Rune
  `e0f37acc…`, без config-патча форка) — OK (1 мин 30 с; только
  существующие предупреждения `timeline-extras`/`plugin_host`).
- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop AURORA_BUILD_JOBS=8
  AURORA_CLI_DIR=/tmp/aurora-cli-263 ./build.sh` — OK; main 231 873 504
  байт (sha256 `66b34633b3ab8c99c8f35c6838cc19ba25836ed4496e29ac5a15cf3e03043143`);
  `opencode-cli` 269 670 576 байт (sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`,
  `GLIBC max 2.17`); RPM 221 155 396 байт (sha256
  `c826a052c6ba61b597ace79d64d8cd79d9c832302340fc27c288d34ec2354512`),
  подписан test regular, `rpm-validator -p regular` — OK (только warning
  про пустой rpath).
- `scripts/guardrails.sh` из `packages/desktop` — 14/14 passed; `file-size`
  errors 0 (`lib.rs` 789, `cli.rs` 793, `dirs.rs` 294, `shell_env.rs` 405).
- Независимое ревью: блокер (зависимость от `rune::env::running_on_aurora`
  из форка → поломка host-сборки с апстрим-пином) и замечания
  (`opencode-cli.version`, порядок env/saved-env, `RUNE_DIRS_ROOT`,
  лишний не-Аврора кандидат `prefix/libexec`) — исправлены и перепроверены.

### Проверка на эмуляторе (Emulator x86_64)

- Установка RPM после uninstall: `installed: true, verified: true`;
  раскладка APM: `/opt/app/ru.lifeteo.opencode/0.1.0-1/{bin,libexec,data}`;
  symlink-и `/usr/libexec/ru.lifeteo.opencode/opencode-cli` и
  `/usr/share/ru.lifeteo.opencode/opencode-cli.version`; sha256 совпадают.
- `audb permission grant ru.lifeteo.opencode --all-requested
  --disable-prompt`: `declared/granted = Internet, UserDirs`.
- `audb app launch ru.lifeteo.opencode`: desktop (`VmRSS` ≈ 155–160 МБ,
  17–25 потоков) запускает `opencode-cli serve --service` (staged из
  `.../rune-opencode/cli/2.6.3-x64-ad17f7241abb/opencode-cli`, `VmRSS` ≈
  347–462 МБ, 11–12 потоков), слушающий `127.0.0.1:49374`;
  `service.json` — в `~/.local/share/ru.lifeteo/opencode/state/opencode/
  service.json`; `GET /api/info`, `/api/plugin?location[directory]=
  /home/defaultuser` → 200 (13869 байт), `/api/project` содержит
  `/home/defaultuser/Documents/Проект по умолчанию` и `/home/defaultuser`.
- Данные: `~/.local/share/ru.lifeteo/opencode/{rune-opencode,opencode,state}`,
  `~/.config/ru.lifeteo/opencode/opencode`, `~/.cache/ru.lifeteo/opencode`;
  по `mountinfo` процесса sandbox `~/Documents`, `~/Downloads`, `~/Public`
  смонтированы rw; `Documents/Проект по умолчанию` создаётся и сохраняется.
  После `app stop` файлы на хосте остаются, `service.json` удаляется; после
  повторного `app launch` `service.json` создаётся заново, проект/БД
  сохраняются (тот же id/created), API снова отвечает. В журнале после
  поднятия sidecar ошибок нет; транзиентные `Connection refused (111)` до
  старта sidecar ожидаемы; `rune: no GPU`/`needs the GPU`/`panic` нет; в
  картах desktop только `libwayland-client`/`libxkbcommon` и системные
  библиотеки.
- Ограничения: Bun CLI только x86_64 (armv7hl — MVP без локального сервера);
  staged-копия CLI ~259 МБ в app data (+270 МБ в `/opt/app`, RPM 221 МБ);
  суммарный RSS desktop+CLI ~0,5 ГБ; `UserDirs` не открывает произвольные
  подкаталоги `~`; диалог разрешений при первом запуске без
  `audb permission grant` интерактивно не проверялся; `~/Downloads`/
  `Export logs` и copy/paste в UI не проверялись; устройство
  5.1.6/armv7hl/TrustPhone не проверялось.

## 5c. F5 — Maliit IME на эмуляторе, `Export logs` и кнопки no-server (2026-12-19)

Уровень: **Compiled + Tested (host)** для форка Rune и **Emulator** для
`opencode-desktop` (AuroraOS-5.2.0.180, x86_64). Протокол Maliit не описан
в `aurora-docs` (сверено 5.2.0/5.2.2: `guides/keyboard/keyboard` описывает
только Silica/Qt, `platform/architecture` подтверждает Maliit как системную
клавиатуру); протокол проверен эмпирически на эмуляторе probe-клиентом и
сверен с локальными исходниками/XML Maliit framework (`dbus_interfaces/`,
`input-context/minputcontext.cpp`).

### Реализация (форк Rune, коммит `baca8d1e`)

- `crates/rune-dbus/src/connection.rs`: `Connection::connect_peer_address`
  — SASL `EXTERNAL` + `NEGOTIATE_UNIX_FD` без `org.freedesktop.DBus.Hello`
  для peer-to-peer сервисов; обычные bus-соединения не меняются.
- `crates/rune-window/Cargo.toml`: `rune-dbus` как optional-зависимость,
  включается фичей `wayland-full` (на не-Wayland/`wayland-core` не
  подключается и не влияет на обычный Linux).
- `crates/rune-window/src/unix/wayland/maliit/`:
  - `machine.rs` — явная машина состояний (`Inactive`/`Active`, явные
    `PreeditState`/`PanelState`), один `step(InputEvent) -> Vec<Effect>`;
    `state_information` (`focusState`, `cursorRectangle (iiii)`, `contentType`,
    `hiddenText`, `predictionEnabled`, `autocapitalizationEnabled`,
    `correctionEnabled`, `maliit-inputmethod-hints`, `enterKeyType`, `winId`,
    `toolbarId`), UTF-16→UTF-8 курсор `updatePreedit`, Qt keyEvent →
    `KeyEvent` (Escape/Tab/Backspace/Enter/Insert/Delete/Home/End/стрелки/
    PageUp/PageDown/Space, буквы с текстом), подсказки Password/Terminal;
  - `client.rs` — рабочий поток `rune-maliit-ime`: ленивое подключение
    (session bus `org.maliit.server` → `/org/maliit/server/address` →
    `org.maliit.Server.Address.address`, fallback
    `$XDG_RUNTIME_DIR/maliit-server/dbus-socket`), peer D-Bus без
    destination; `InputContext` на `/com/meego/inputmethod/inputcontext`
    (`com.meego.inputmethod.inputcontext1`) отвечает на
    `setLanguage`, `setGlobalCorrectionEnabled`, `setRedirectKeys`,
    `setDetectableAutoRepeat`, `updateInputMethodArea`, `commitString`,
    `updatePreedit`, `keyEvent` (учёт `requestType != EventRequestSignalOnly`),
    `imInitiatedHide`, `activationLostEvent`, `preeditRectangle`/`selection`
    (корректные пустые out-аргументы), `setSelection`,
    `notifyExtendedAttributeChanged`, `pluginSettingsLoaded`; вызовы
    `activateContext`/`updateWidgetInformation`/`showInputMethod`/
    `hideInputMethod`/`reset` идут через peer-соединение синхронно в этом
    потоке; reconnect с задержкой 500 мс; при обрыве/выходе эмитится
    `Ime::Disabled`;
  - `mod.rs` — `MaliitBridge` (wake-каналы, pollable fd, drain с
    `clear_wakeup`/`rearm_wakeup` при >64 событиях);
  - `tests.rs` — 10 unit-тестов машины (активация, курсор, скрытие/повторный
    sync, `ActivationLost`→повторная активация, `Disconnected`, commit с
    очисткой preedit, cursor UTF-16, Qt keys, подсказки, буква).
- `unix/wayland/state.rs`: поле `aurora` прогревается в `WaylandState::new`;
  при `aurora && text_input_manager.is_none()` и dirty IME-состоянии bridge
  стартует лениво и получает `Sync(Some(target))`/`Sync(None)` (только при
  смене focused-цели/сброса); `drain_maliit` фильтрует события по
  focus/allowed, пропускает `Disabled`, сбрасывает `maliit_target` после
  `Disabled` (чтобы `imInitiatedHide`/`activationLostEvent` повторно
  показывали/активировали клавиатуру на следующем dirty-событии) и
  синтезирует `Disabled` при аварийном закрытии канала; `dispatched_events`
  ставится только если что-то реально доставлено.
- `unix/wayland/event_loop.rs`: `poll_fds` получает fd событий Maliit как
  `extra_fd` (на обычном Linux/`wayland-core` `None`), `extra_readable`
  дренирует события в `events_sink`; `sync_dirty_window_state` / `run_app`
  без изменений для обычного Wayland/Windows/macOS/wasm.
- opencode: `apps/desktop/src/shell/view/home.rs` — `.flex_wrap()` на строке
  кнопок карточки no-server (`no_server_home`) и на строке add/enable в
  `no_servers_connected_home`, чтобы кнопки переносились на 360 pt; широкая
  вёрстка не меняется. Визуально на эмуляторе no-server-карточка после
  правки не воспроизводилась (в live-приложении с `opencode-cli` она не
  открывается; `--no-local-server` вне песочницы показывает другой экран).

### Проверки (host)

- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 129
  passed; `cargo test -p rune-dbus` — 36 passed;
- `cargo check -p rune-window` (`--features wayland-core`, `--features
  wayland,wayland-dlopen`, без фич, `--features x11`) — OK;
- `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen` —
  без новых замечаний в `rune-window`;
- `scripts/file-size.sh` — errors 0 (`state.rs` 770, `event_loop.rs` 773,
  `maliit/client.rs` 420, `machine.rs` 381, `mod.rs` 56, `tests.rs` 197);
  `scripts/folder-shape.sh` — errors 0; `packages/desktop` `guardrails.sh` —
  14/14 passed.
- Независимое ревью (explore-агент, без MCP): blocker'ов нет; исправлены
  major (сброс `maliit_target` после `Disabled` от `Hide`/`ActivationLost`)
  и minor: декодирование `pluginSettingsLoaded`, `rearm_wakeup` при >64
  командах, `Disabled` при выходе воркера, `requestType`, маска hints
  (`0x47`/`0x44`), явные состояния машины/связи, фильтрация
  `dispatched_events`, массив reset-окон, `aurora` вне кадрового цикла,
  `.flex_wrap()` для второй строки кнопок; добавлены тесты Hide/ActivationLost/
  Disconnected.

### Сборка RPM

- Сборка проверялась с локальным git-клоном рабочей копии форка
  (`AURORA_RUNE_FORK_URL=file:///tmp/rune-aurora-f5`,
  `AURORA_RUNE_FORK_REV=<локальный rev>`); после проверки код закоммичен
  (`baca8d1e`) и запушен в форк (docs-коммит `868ca7c5`), пин обновлён,
  временный клон удалён; апстрим-манифесты и `packages/desktop/Cargo.lock`
  не менялись.
- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop
  AURORA_BUILD_JOBS=8 AURORA_CLI_DIR=/tmp/aurora-cli-263 ./build.sh x86_64`:
  бинарник `ru.lifeteo.opencode` 232 052 192 байт (после strip;
  sha256 `4b610c7a42b1e6abf5568b7522d73162f170d1299a85e053b892b654f0815e09`),
  `GLIBC max 2.35`, `GLIBCXX` не требуется, `main` экспортирован;
  `opencode-cli` без изменений 269 670 576 байт (sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 221 219 022 байт (sha256
  `5c852747958f369f3664f534374358d87bdeb4809582606a0768654044f21ead`),
  подписан test regular, `rpm-validator -p regular` — OK (warning пустой
  rpath).
- RPM подписан test regular (`rpmsign-external dump`: `Noname developer`,
  `Subgroup: regular`, Key ID `1d8521d0…`), `rpm-validator -p regular` — OK
  (warning про пустой rpath).

### Эмулятор (Emulator x86_64)

- Чистая установка через uninstall/install (`installed: true, verified:
  true`), `permission grant --all-requested --disable-prompt`, запуск через
  `audb app launch`.
- `rune-maliit-ime` поток создан (проверено `/proc/<pid>/task/*/comm`),
  в картах desktop по-прежнему только `libwayland-client`/`libxkbcommon` и
  системные библиотеки (без Vulkan/EGL/GLES); `VmRSS` desktop ≈ 157–160 МБ,
  потоков 20–36 в зависимости от фазы; отладочных `MALIITDBG`/`COMPDBG` в
  журнале финальной сборки нет.
- Клавиатура Maliit появляется при фокусе текстового поля (draft-композер,
  поиск проектов) и скрывается при уходе фокуса/открытии меню (в журнале
  worker: `Sync(Some)`/`Sync(None)`, `Ime::Enabled/Disabled`).
- `audb --device emulator text "abc"` в поиске проектов: визуально в поле
  появилось `abc`; тап по Backspace на клавиатуре дал `KeyboardInput
  Backspace` Pressed/Released и визуально `ab`; курсор в поле сдвинулся.
- В draft-композере `audb text` обновляет модель (`composer_on_change`
  len 0→3→4, каретка сдвигается, кнопка отправки становится активной), но
  сам текст/placeholder поля не отрисовывался в 360-pt draft-вьюхе —
  это существующее поведение opencode UI (воспроизводится и вне IME);
  причина и исправление — в §5d (2026-12-19).
- `Help → Экспортировать журналы…`: создан
  `~/Downloads/opencode-debug-20261219T132420.zip` (9,5 КБ), тост с путём;
  архив содержит `perf.json`, `perf/rune-perf-v1.json`, `system.json`,
  `settings.json`, `plugins.json`, `servers.json`, `browser.json`,
  `crash.json`, `updater.json`, `server-1/opencode.log`, `manifest.json`.
  Кнопка «Открыть папку с файлом» (reveal) не проверена — тост успел
  скрыться до тапа.
- Устройство TrustPhone T1 (USB IP 192.168.2.15, заявлено 5.2): хост
  `enp198s0f3u2`/`rndis_host` получил DHCP 192.168.2.6 с server identifier
  192.168.2.15, но ARP/ICMP не проходили (`rx_errors` росли), SSH порт 22
  недоступен (connection refused/timeout); после переподключения и
  включения «Удалённого соединения» устройство по-прежнему не отвечало.
  Device-проверка (5.2 и 5.1.6) не выполнялась; протокол Maliit на
  устройстве и в песочнице другого образа не проверялся.

## 5d. Видимый текст prompt-композера (2026-12-19)

Уровень: **Compiled (host)** (`guardrails` 14/14, `cargo check
-p opencode-desktop --profile release-quick --locked` с апстрим-пином;
автотестов в `packages/desktop` нет), **Host-run** (`--snap`/`--tree`
360×800) и **Emulator** (AuroraOS-5.2.0.180, x86_64). Устройство не
проверялось.

- **Симптом:** в draft- и session-композере не отрисовывались placeholder и
  набранный текст, хотя `s.composer`/каретка/кнопка отправки обновлялись.
  Воспроизводилось и в headless-снимках хоста (`--scene draft`, `--scene
  session`, `--size 360x800`), т.е. не связано с Авророй, CPU-рендером или
  Maliit.
- **Причина:** `packages/desktop/crates/session-view/src/composer/view.rs`
  `editor_frame` вызывал `.grow(if held { 1.0 } else { 0.0 })`. В Rune
  `El::grow(g)` задаёт `flex: g 1 0` (`set_grow` выставляет `flex-basis: 0`),
  поэтому при `held == false` `editor` получал нулевую basis; внутри
  auto-height композера scroll-viewport `editor-scroll` схлопывался в 0 pt
  (`--tree`: rect `editor`/`editor-scroll` h=0 при `editor-pad-host`/`prompt`
  h=45–66) и весь текст обрезался. Подтверждено минимальным временным
  unit-тестом Rune (удалён после проверки): без `.grow(0.0)` viewport растёт
  по контенту до `max_h(180)`.
- **Исправление (общий код opencode, без правок форка Rune/пинов):**
  `editor_frame` вызывает `.grow(1.0)` только при `held` (панель подсказок
  фиксирует высоту композера), иначе `editor` остаётся с `flex-basis: auto`.
  Отличие зафиксировано в `AURORA_FORK.md`.
- **Проверки host:** `scripts/guardrails.sh` — 14/14 passed;
  `cargo check -p opencode-desktop --profile release-quick --locked` с
  апстрим-пином — OK (2 существующих предупреждения), 1 мин 28 с; `--snap`/
  `--tree` на 360×800: `--scene draft` и `--scene session` показывают
  placeholder (поле 66/45 pt), `--scene no-server` — кнопки без overflow.
- **Сборка/RPM:** `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop
  AURORA_BUILD_JOBS=8 ./build.sh x86_64` — 6 мин 20 с (холодный target);
  бинарник 231 988 832 байт (sha256
  `5a1b6c55ee0c3970a85d4879dbbebd7bfdd30bfb66324c460304c9e43f57f7d0`),
  `opencode-cli` без изменений (sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 221 193 628 байт (sha256
  `243ad3d0067f7f367f44c1bf1f0504d9a00ef4caac12b4737ce423a49b01d2aa`),
  подписан test regular, `rpm-validator -p regular` — OK.
- **Эмулятор:** чистая установка (`installed: true, verified: true`),
  `permission grant --all-requested --disable-prompt`, `app launch`;
  sha256 установленного бинарника совпал; `VmRSS` ≈ 160 856 кБ, 19 потоков.
  В draft-композере виден placeholder «Спросите что угодно, / — команды,
  @ — контекст…»; `audb --device emulator text "abc"` отображает `abc` и
  активирует кнопку отправки; длинная строка переносится на две строки,
  карточка растёт, toolbar остаётся под редактором.
- **Ограничения:** на устройстве не проверялось; live-сессия opencode с
  настроенной моделью не открывалась (session-путь проверен host-снимком);
  live-диалог «Сервер OpenCode не найден» с третьей кнопкой на эмуляторе не
  перепроверялся; copy/paste, `reveal` `Export logs` и реальные триггеры
  `Effect`/`ElementShader`/`SlugText` остаются открытыми.

## 5e. 2026-12-20: clipboard/no-server, реальные NeedsGpu-триггеры и Aurora OpenURI

Уровень: **Compiled + Tested (host)** (форк Rune, `harness-log`,
`cargo check` с апстрим-пином, `guardrails` 14/14), **Host-run** (RPM/ELF/
подпись/валидатор) и **Emulator** (AuroraOS-5.2.0.180, x86_64). Устройство
не проверялось.

### Проверки на прежней сборке и находки

- **Clipboard в UI:** в live-приложении `Edit → Выбрать всё → Копировать`
  (`abc123` в draft-композере) обновил буфер — Maliit показал `abc123` на
  клавише буфера; `Edit → Удалить → Вставить` вернул текст в поле. Внешний
  `wl_data_device`-probe выставил `external-paste-42`: Maliit увидел новое
  значение, но `Вставить` в приложении не вставил его (probe не получил
  `wl_data_source.send` от приложения). Чтение внешнего буфера в UI не
  подтверждено; запись из UI подтверждена.
- **no-server live-диалог:** при временно убранных bundled/staged
  `opencode-cli` и чистых данных на 360 pt «Повторить» и «Добавить сервер»
  в первой строке, «Отключить локальный сервер» — во второй; переполнения
  нет (`.flex_wrap()` проверен вживую), CLI восстановлены.
- **`Export logs`/reveal:** архив и тост создаются, но auto-reveal и кнопка
  тоста писали в журнал `export logs: shell reveal failed (Permission denied
  (os error 13)), trying fallback` / `export logs: reveal: Permission denied
  (os error 13)`: `harness-log::reveal` → `browser_policy::reveal_in_file_manager`
  → `xdg-open`, недоступный в Sailjail; XDG portal/`FileManager1` на Авроре
  отсутствуют.
- **`SlugText`:** `--text-renderer slug` (opencode не принимает
  `--font-smoothing slug`) давал `NeedsGpu::SlugText`: `FontSmoothing::support()`
  возвращал `Yes`, т.к. `OUTLINES` оставался `0`; в журнале `rune: the first
  frame needs the GPU (SlugText); it waits for the GPU...`, 3 неудачные
  GPU-попытки и `give_up_surface` — окно пустое.
- **`ElementShader`:** временный плагин (`Shaders.Create` +
  `SetWindowShader("window")`, `--plugin-dir`) под дефолтным `CpuFirst::Only`
  даёт mark `cpu_first.degraded_paint`, пустые notes, строки `needs the GPU`
  нет; с `RUNE_CPU_FIRST=auto` — `rune: a frame needs the GPU (ElementShader,
  element "rune-frame/zoom/zoomed/window-column"); starting GPU handover`,
  затем `holding the previous CPU frame`, в trace
  `cpu_first.needs_gpu=ElementShader`. Плагин удалён после проверки.
- **`Effect`/`NativeSurface`:** на момент §5e через штатный UI не
  воспроизводились: Office/browser sidecar в release-сборке не
  сконфигурированы (`RELEASE_SOURCE=""`), Egg отключён при `ON_GPU=false` на
  CPU-пути. Уточнено в §5f (2026-12-20, продолжение): `NativeSurface`
  воспроизведён в переходном `render_tier=None`, `Effect` в release x86_64
  недостижим.

### Изменения

- **Форк Rune (`rune-aurora`, ветка `aurora`, рабочая копия, не
  закоммичено):**
  - `crates/rune-text/src/lib.rs` — `note_outlines_unavailable()` (ставит
    `OUTLINES=2`); `crates/rune-host/src/window/linux/cpu_frame.rs` вызывает
    её для терминального CPU-only окна (`CpuFirst::Only` или `GpuJob::Failed`),
    `handover.rs` — при обоих переходах `GpuJob::Failed` в `fail_gpu` (в т.ч.
    после неудачного фонового handover). `FontSmoothing::Slug.support()` на
    CPU-only → `No`, остальные outline-режимы → `Fallback`; opencode
    фоллбэкает Slug на `WindfoilChromium` вместо `SlugText`/`give_up_surface`;
  - `crates/rune-shell/src/aurora_intent.rs` (+ тесты) — вызов
    `ru.omp.RuntimeManager.Intents1.InvokeIntent` с телом `sa{sv}a{sv}`
    (`"OpenURI"`, пустые hints, `requestData["uri"]`), ответ не декодируется
    (`call_message_with_options`); `open_path/freedesktop.rs` на Авроре до
    XDG portal: `Open` — `file://` пути, `Reveal` — `file://` каталога
    (родителя для файла), percent-encoding; `open_url.rs` — асинхронный
    вызов через `portal::spawn` для `open`/`open_system`/
    `open_system_with_token` без блокировки UI; обычный Linux и другие
    платформы не меняются;
  - `changelog/unreleased/2026-12-20-aurora-{cpu-only-slug-fallback,openuri-intents}.md`.
- **opencode:** `crates/harness-log/src/lib.rs` — на Linux+Авроре (`ID=auroraos`,
  локальный `OnceLock`-детект) `reveal` после проверки/`record` вызывает
  `rune::reveal_path` (есть в закреплённом апстриме `e0f37acc`), ошибка
  маппится в `LocalPathError::RevealFailed`.
- **Источник:** `aurora-docs` 5.2.0
  `doc/5.2.0/software_development/reference/system_utils/runtime_manager/library/standard_intents`
  (проверено 2026-12-20): `OpenURI` открывает URI из `uri`, для `file://`
  проверяет право чтения, значение не возвращает.

### Проверки (host)

- Форк: `cargo test -p rune-shell --lib` — 36 passed; `cargo check -p
  rune-shell` и `--no-default-features --features dbus` — OK; `cargo check -p
  rune-host` — OK; `cargo check -p rune-text` (`text-full`, `lite-api`,
  `text-system-core`) — OK; `cargo test -p rune --lib open_path` — 31 passed;
  `cargo test -p rune --lib open_url` — 77 passed; clippy без новых
  замечаний; `scripts/file-size.sh`/`folder-shape.sh` — errors 0.
- opencode: `cargo check -p opencode-desktop --profile release-quick --locked`
  (апстрим-пин Rune) — OK, 33,7 с (существующие предупреждения);
  `scripts/guardrails.sh` — 14/14 passed.
- Независимое ревью: major про `fail_gpu` исправлен; `InvokeIntent` не
  декодирует тело ответа; ограничения (процесс-глобальный `OUTLINES`,
  best-effortreveal) зафиксированы ниже.

### Сборка и эмулятор (Emulator x86_64)

- Сборка с локальным клоном рабочей копии форка
  (`AURORA_RUNE_FORK_URL=file:///tmp/rune-aurora-fix`,
  `AURORA_RUNE_FORK_REV=61f43106ddf3b0fe7a9c395377da232c839bad38`,
  target `/tmp/aurora-target-desktop`; код совпадает с коммитами
  `8059394c`/`c9cb91c9`, временный клон удалён, форк запушен `060c7caf`):
  бинарник 232 027 232 байт, sha256
  `bda35dda1c2cfe334cc3483505d50538da7b974abd5c8df4a693479c155ebe57`;
  `opencode-cli` без изменений (sha256 `ad17f724…`); RPM 221 228 141 байт,
  sha256 `cc0f2a3edffb874a1bce046580c7765bd33c4b5362904f3529c71b155b87af36`,
  подписан test regular, `rpm-validator -p regular` — OK (пустой rpath).
- Установка RPM на эмулятор: `installed: true, verified: true`, sha256
  установленного бинарника совпал; запуск `audb app launch` — live-сервер
  стартует, окно рисуется.
- `Export logs`: архив
  `~/Downloads/opencode-debug-20261220T072722.zip` (9,5 КБ), тост с кнопкой
  виден. В журнале RuntimeManager:
  `InvokeIntent "OpenURI" QMap() QJsonObject({"uri":"file:///home/defaultuser/Downloads"})`;
  Rune: `rune: reveal_path(...zip): org.freedesktop.DBus.Error.Failed:
  Operation failed`; `shell reveal failed`/`Permission denied` больше нет.
  Кнопка тоста повторно вызывает тот же `InvokeIntent`. Фактическое открытие
  каталога не проверено: в образе 5.2.0.180 нет
  `ru.auroraos.intentresolver` и файлового менеджера.
- `Slug` после исправления: прямой запуск установленного бинарника с
  `--text-renderer slug --scene session --no-local-server --launch-trace ...
  --launch-trace-quit 6000`: в stderr `text rendering: slug draws as
  WindfoilChromium: Slug draws on the GPU, and this renderer can't build its
  shader`; trace `renderer:"slug"`, `windows:1`, `frame.first.presented`/
  `frame.first.cpu`, notes пусты, марок `cpu_first.needs_gpu` нет; `needs the
  GPU`/`give_up_surface`/`no GPU` отсутствуют.

### Ограничения §5e

- Устройство (5.1.6/armv7hl, TrustPhone 5.2.2/aarch64) не проверялось;
  реальное открытие `OpenURI` файловым менеджером/браузером и проверка
  `file://`-прав на устройстве — открыто; `OpenURI` открывает URI каталога,
  а не «выделяет файл».
- `Effect`/`NativeSurface` через штатный UI не воспроизводились (на момент
  §5e; уточнено в §5f: `NativeSurface` воспроизведён, `Effect` в release
  x86_64 недостижим).
- Внешнее чтение буфера обмена в UI не подтверждено (на момент §5e;
  подтверждено в §5f).
- `OUTLINES`/`FontSmoothing::support()` процесс-глобальны; пометка
  «outline shader недоступен» концевая для CPU-only окна (для одноконного
  opencode на Авроре приемлемо, для многоконных приложений — хрупко).
- `rune::reveal_path` асинхронный/best-effort: ошибка интента идёт в stderr,
  а не в UI (в отличие от прежнего синхронного `xdg-open` в `harness-log`).
- Форк закоммичен и запушен (`8059394c`, `c9cb91c9`, docs `060c7caf`);
  пин `060c7caf…` обновлён в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
  `packaging/aurora/build.sh`. RPM проверен с тем же кодом; отдельная
  пересборка с новым пином не запускалась.

## 5f. 2026-12-20 (продолжение): внешний буфер обмена, NativeSurface, CPU/память и второе окно

Уровень: **Emulator** (AuroraOS-5.2.0.180, x86_64). Код порта и форка Rune не
менялся, сборка не пересобиралась; устройство не проверялось.

### Внешний буфер обмена

- Временный C-probe: `wl_data_device_manager` v1 + `wl_seat` v4 +
  `wl_data_source` с mimes `text/plain;charset=utf-8`,
  `text/plain;charset=UTF-8`, `text/plain`, `UTF8_STRING`, `text/html`;
  `wl_data_device.set_selection(source, 0)` (QtWayland 5.2.0.180 принимает
  `serial=0`), probe остаётся жив и отвечает на `wl_data_source.send`.
- В live-приложении (draft, окно сфокусировано) `Edit (Правка) → Вставить`:
  probe получил `send` для `text/plain;charset=utf-8` и `text/html`,
  в композере появился `external-paste-42`, Maliit видит значение на клавише
  буфера. Пять `send` сразу после `set_selection` идут не от opencode (те же
  пять видны при остановленном приложении).
- Механизм Rune: на композиторах без `ext_data_control_v1`/
  `zwlr_data_control_v1` `hold_wayland_clipboard` (`rune-host`
  `window/geometry.rs` → `stepping.rs` → `platform/wayland/drop/wire/clipboard.rs`)
  заранее привязывает `wl_data_device` к дисплею; `DataControlBoard::window_device`
  читает форматы и `wl_data_offer.receive` через UI-поток (`controller.pump`,
  `ClipboardCmd::{Formats,Read}`). Отдельного wake на событие `selection` нет
  (`needs_wayland_wake` не учитывает hold без drop-target), но вставка
  инициируется вводом (клик/клавиша), который прокачивает очередь; на
  эмуляторе это работает. Владелец внешней selection обязан оставаться жив и
  обслуживать `send`.

### Реальный `NativeSurface`

- Прямой запуск установленного бинарника:
  ```
  RUNE_TEXT_SCALE=1 RUNE_GPU_LOG=1 WAYLAND_DISPLAY=../../display/wayland-0 \
  XDG_RUNTIME_DIR=/run/user/100000 HOME=/home/defaultuser \
  /opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode \
    --fixture /tmp/fixture.json --scene browser --renderer gpu --zoom 0.5 \
    --no-local-server --launch-trace /tmp/ns-trace.json --launch-trace-quit 5000
  ```
  `--zoom 0.5` + `RUNE_TEXT_SCALE=1` дают layout 1440 pt, поэтому
  `browser-pane` попадает в первый кадр при `render_tier=None` до завершения
  GPU-handover.
- Результат: stderr `rune: the first frame needs the GPU (NativeSurface,
  element "rune-frame/.../browser-surface"); it waits for the GPU instead of
  showing a CPU frame`, затем три `rune: no GPU...` / `the window stays on the
  CPU renderer for now (try 1..3 of 3)`. Trace: mark `cpu_first.needs_gpu`,
  `notes.cpu_first.needs_gpu=NativeSurface`,
  `notes.cpu_first.needs_gpu.element=.../browser-surface`,
  `gpu.window.failed` (89,2 мс), после retry — `frame.first.presented`
  (263,7 мс), `io_first_frame.cpu_ns` 94,7 мс, `io_exit.cpu_ns` 260,5 мс.
- В штатном CPU-only запуске (Аврора, `CpuFirst::Only`/`SoftwareCpu`)
  `NativeSurface` не возникает: `BrowserHost::set_render_tier` выставляет
  `cpu_pixels_mode=true`, и `TabSurface::draw` рисует `pixels_fit` вместо
  `El::native_surface`.

### Реальный `Effect` — недостижим в release x86_64

- `--office-check` установленного бинарника: `office: lazy engine not
  installed (no published source pinned in this build) (1.0 ms)`.
  В release-сборке `features/office/src/engine/source.rs`: `RELEASE_SOURCE=""`
  (нет `OPENCODE_RUNE_BUILD_CHANNEL`), `TRUST=""`, runtime-override
  `OPENCODE_OFFICE_ENGINE_*` работает только в debug → `pages::view`/
  `sheet::view` не создают `.effect`-слоты.
- Egg: `features/egg/src/input.rs::ensure_live_at` требует `gpu::on_gpu()`;
  `ON_GPU` выставляется только в `EggGpu::prepare_inner` на GPU-пути
  композитора → на CPU-only `.effect`-слоты egg не рисуются.
- Итог: `Effect` в F2 проверен unit-тестами Rune; реальный триггер требует
  сборки с office-engine или GPU-кадром (на эмуляторе release x86_64
  недоступен).

### CPU, память и `wl_shm`-слоты (live)

- Desktop (`ru.lifeteo.opencode` в firejail): `VmRSS` 149 836 кБ
  (~146,3 МиБ), `VmHWM` 150 004 кБ, `RssAnon` 17 552 кБ, `RssFile`
  123 284 кБ, `RssShmem` 9 000 кБ, 21 поток; `smaps_rollup` `Rss` 152 336 кБ,
  `Pss` 138 070 кБ (`Pss_Anon` 18 464, `Pss_File` 115 106, `Pss_Shmem`
  4 500).
- `opencode-cli`: `VmRSS` 270 516 кБ (~264,2 МиБ), `VmHWM` 340 496 кБ,
  `RssAnon` 174 056 кБ, `RssFile` 94 900 кБ, `RssShmem` 1 560 кБ, 11 потоков;
  `Pss` 262 883 кБ (`Pss_Anon` 174 548, `Pss_File` 86 751, `Pss_Shmem`
  1 584).
- Суммарно desktop+CLI: RSS 420 352 кБ (~410,5 МиБ), PSS 400 953 кБ
  (~391,6 МиБ). Desktop без Bun-сервера: `RssAnon` 17 552 кБ, `Pss`
  138 070 кБ (~134,8 МиБ) — в пределах бюджета Rune ~200 МБ (бюджет по
  private active memory; `Pss` включает разделяемые файловые страницы).
- Простой 10 с (`CLK_TCK=100`): desktop 1 тик = 10 мс (≈0,1 % CPU), CLI
  6 тиков = 60 мс (≈0,6 % CPU).
- `wl_shm` CPU-кадры: в `/proc/<pid>/maps` одно отображение `rw-s ...
  /memfd:rune-frame (deleted)` размером 13 500 кБ = 720×1600×4×3 (3 слота
  по 4 500 кБ); `smaps` `Rss` 9 000 кБ — заняты 2 из 3 слотов, `Pss`
  4 500 кБ (общие страницы с композитором). В `/proc/<pid>/fd` memfd уже
  нет: fd передаётся композитору при `wl_shm.create_pool`.

### Второе окно на `wl_shell`

- `File (Файл) → Новое окно`: второе полноэкранное окно в том же процессе
  (21→28 потоков, `VmRSS` 149 836→168 336 кБ, `RssShmem` 9 000→18 000 кБ,
  два `memfd:rune-frame` по 13 500 кБ — отдельный 3-слотовый пул на окно).
  Transient-родителя/позиционирования `wl_shell` не даёт, оба окна занимают
  весь экран; `BACKGROUND_VISIBLE`/`set_window_flags` форком не отправляются
  (семантика в `aurora-docs` 5.2.0 не описана).

### Ограничения §5f

- Устройство не проверялось; реальный владелец selection в probe использовал
  `serial=0` (QtWayland принял; на реальных приложениях будет валидный serial).
- `audb tap` оставлял QMP-соединение занятым; для автоматизации
  использовался собственный QMP-скрипт (screendump + multitouch
  `mtt begin/data/end` в `btn touch`). После проверки пакет снят, временные
  файлы/данные удалены, эмулятор остановлен.

## 5g. 2026-12-20 (продолжение 2): реальный `Effect` через office-engine

Уровень: **Emulator** (AuroraOS-5.2.0.180, x86_64) + **Compiled/Host-run**
(сборка/RPM/подпись/валидатор). Код порта и форка Rune (`060c7caf…`) не
менялся; устройство не проверялось.

- **Сборка с office-engine:** `./build.sh x86_64` с compile-time
  `OPENCODE_OFFICE_ENGINE_SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`,
  `OPENCODE_OFFICE_ENGINE_TRUST=sha256:cefb50080afab2d62bfbafd9b4719285810bb89554e8882760ef1359b2d04617`,
  target `/tmp/aurora-target-office` (пересборка 1 мин 36 с). Фид отдал
  `0.5.1-11` (`OFFICE_ENGINE_REVISION=11`), архив 15 608 612 байт, sha256
  `cefb5008…04617`. `file:///home/defaultuser/...` отклонён
  `rpm-validator` (`Hardcoded path found`). Бинарник 232 009 824 байт
  (sha256 `af6652f8a3d63e791d7547f6e3b488aae677eaa0a16ab43d41eaaf4f7ec52cf5`),
  `opencode-cli` без изменений (`ad17f724…`), RPM 221 230 428 байт (sha256
  `a2c131170e0121a7cd2271f174a477ae5d92759b8e50b573815861d45a1cef74`),
  подписан test regular, `rpm-validator -p regular` — OK.
- **Движок и документ:** `--office-check
  ~/Documents/office-demo/demo.docx` (минимальный OOXML, 1 страница) →
  `office: lazy engine configured (...)`; `net-trust: read 153 roots...`;
  движок `0.5.1-11` установлен в
  `~/.local/share/ru.lifeteo/opencode/state/co.anomaly.opencode/office-engine/0.5.1.11`;
  `opened: 1 pages, 0 sheets (1073.0 ms)`.
- **UI-сценарий:** fixture-проект `~/Documents/office-demo` с `demo.docx`;
  прямой запуск с `--fixture ... --scene session --renderer cpu
  --no-local-server --launch-trace ... --launch-trace-quit 16000`. Окно
  прямого запуска открывается за Home — карточка поднята QMP-тапом; затем
  QMP-клавиши `Ctrl+Alt+P` → `demo.docx` → Enter; `microsoft-office`
  открыл файл, движок вернул `Opened` с 1 страницей, в панели видна белая
  страница (реальный растр Vello без GPU не проверялся).
- **`Only` (`RUNE_CPU_FIRST=only`, `--renderer cpu`):** trace mark
  `cpu_first.degraded_paint` (8,169 с), notes только
  `startup.input.first=key`; `cpu_first.needs_gpu`/notes с `needs_gpu` нет;
  в stderr нет `needs the GPU`/`no GPU`/`panic` — F2 для `Effect`
  (`PaintDegraded + StayOnCpu`) подтверждена в UI.
- **Контроль (`RUNE_CPU_FIRST=auto`, `--renderer gpu`, `RUNE_GPU_LOG=1`):**
  trace mark `cpu_first.needs_gpu`, `notes.cpu_first.needs_gpu=Effect`,
  `notes.cpu_first.needs_gpu.element=.../office-page-0`, `gpu.window.failed`;
  stderr `rune: a frame needs the GPU (Effect, element "...office-page-0");
  starting GPU handover`, затем `holding the previous CPU frame (no GPU
  handover)`. Причина `Effect` подтверждена через реальный `office-page-0`.
- **Наблюдение:** `--window-script` на CPU-only окне печатал
  `rune-script-window`, но события не применял (по коду
  `start_window_script` только в `window/host/draw/frame.rs`); сценарий
  выполнен QMP-вводом, код не менялся.

### Ограничения §5g

- Только release x86_64/эмулятор; `build.sh` по умолчанию не задаёт
  `OPENCODE_OFFICE_ENGINE_SOURCE`/`TRUST` (нужны env выше); реальный
  растр Vello/GPU, egg (`ON_GPU`), устройства и `OpenURI` на реальном
  файловом менеджере не проверялись.
- После проверки пакет снят, тестовые файлы/данные эмулятора и временные
  файлы хоста удалены, эмулятор остановлен.

## 5h. 2026-12-20 (продолжение 3): TrustPhone T1 (Aurora 5.2.2.140, aarch64) — Device

Уровень: **Compiled + Host-run** (aarch64 cross-сборка/RPM/подпись/валидатор)
и **Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64/userspace 64-бит,
glibc 2.38). Эмулятор в этой части не перепроверялся; MVK-T2101 (5.1.6)
не проверялся.

### Стенд и ограничения аудита

- TrustPhone T1 по USB: RNDIS-интерфейс хоста, устройство доступно по SSH
  (порт 22, `defaultuser`, ключ устройства; ping/SSH проверены);
  `audb` — устройство `phone`, agent 0.4.2; доступны tap/swipe/key/text/
  screenshot/permission/app/package. Root SSH отсутствует; `audb logs`/
  `sandbox`/`perf` требуют root, `journalctl` недоступен `defaultuser`
  (нет группы `systemd-journal`/`sudo`), `audb clipboard` — `UNSUPPORTED`.
  Логи/диагностика: `Export logs` (ZIP) и прямой запуск установленного
  бинарника из SSH со stderr; `WAYLAND_DEBUG`, `/proc/<pid>/{maps,smaps,status}`
  снимались прямым запуском вне sandbox (в firejail `status`/`mountinfo`
  читаются, `maps` в этом образе тоже читались).
- Устройство: Aurora 5.2.2.140, ядро 4.14.186 `aarch64`, `LONG_BIT=64`,
  glibc 2.38, 8 ядер MT6771V/CT, RAM 3,9 ГБ (~1,35 ГБ доступно), экран
  720×1600, `theme_pixel_ratio=1.25`, `cutout_area` `height=80 width=63
  x=31`. Есть `libvulkan.so.1.2.183`, `libEGL.so.1`, `libGLESv2.so.2`
  (на 5.1 Vulkan нет — это разные условия; проверки T1 на 5.1 не переносятся).
  `/home` смонтирован `noexec`, `ima_appraise=enforce` (см. ниже), в отличие
  от эмулятора 5.2.0.180 и условий MVK 5.1.6.

### Изменения (aarch64-сборка и запуск CLI)

- `packaging/aurora/build.sh`: ветка `aarch64` (реальный `opencode-desktop`
  через `cross`, `release-quick`; `BIN_SRC=$DESKTOP_TARGET_DIR/aarch64-unknown-linux-gnu/release-quick/opencode-desktop`),
  проверки ELF64/AArch64/`/lib/ld-linux-aarch64.so.1`, `AURORA_BUILD_DIR`/
  `AURORA_GHOSTTY_CACHE_DIR` для `cross`, `CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc-12`
  (обход `link-order-linux.sh`, который в контейнере брал x86 `cc`),
  `fetch-cli.mjs --target linux-arm64`, кэш CLI `opencode-cli-<arch>`,
  strip десктопа `aarch64-linux-gnu-strip` в образе `opencode-aurora-aarch64`
  (хостовый `strip` binutils 2.41 не понимает AArch64), `__strip /bin/true` для
  `rpmbuild` на x86_64/aarch64 (Bun CLI не стрипается).
- Новые `packaging/aurora/Cross.toml`, `Dockerfile.aarch64` (Ubuntu 22.04 +
  GCC 12 aarch64, glibc 2.35; инструкции совпадают с проверенным образом
  `cross-custom-aurora:aarch64-unknown-linux-gnu-29dfe`; образ
  `opencode-aurora-aarch64`). `Cross.toml` монтирует `AURORA_BUILD_DIR` и
  `GHOSTTY_VT_CACHE_DIR` по тем же абсолютным путям (HOME в контейнере `/`).
- `rpm/ru.lifeteo.opencode.spec`: `opencode-cli`/`opencode-cli.version`
  включаются для `x86_64` и `aarch64` (`%ifarch x86_64 aarch64`).
- `packages/desktop/apps/desktop/src/workspace/servers/sidecar/cli.rs`
  (`resolve_uncached`): на Linux+Авроре bundled CLI не стейджится в app data
  (там `noexec` + IMA appraisal), а запускается напрямую из подписанного
  `/opt/app/ru.lifeteo.opencode/<ver>/libexec/opencode-cli`; обычный Linux/
  Windows/macOS/wasm не меняются. На устройстве подтверждено: процесс
  `opencode-cli serve --service` идёт из `/opt/app/.../libexec/opencode-cli`,
  staged-копий в `~/.local/share/ru.lifeteo/opencode` нет (старые staged-копии,
  созданные прежней версией, на Авроре сами не подчищаются). Эмулятор с этой
  веткой не перепроверялся (отличие зафиксировано в `AURORA_FORK.md`).

### Сборка и артефакты (Host-run)

- `./build.sh aarch64` с `AURORA_DESKTOP_TARGET_DIR=/tmp/.../target-aarch64`,
  `AURORA_CLI_DIR=/tmp/.../opencode-cli-arm64`: холодная `cross`-сборка
  4 мин 53 с (16 CPU, `-j12`); инкрементальная пересборка после `cli.rs`.
- `bin/aarch64/ru.lifeteo.opencode` 210 151 568 байт (sha256
  `65088bc67ce87e5e5544bb98b68b0f6fde3ef527af382b9746839a9a4f941a1c`),
  ELF64 PIE AArch64, `/lib/ld-linux-aarch64.so.1`, `NEEDED` — `libgcc_s.so.1`,
  `libm.so.6`, `libc.so.6`, `main` экспортирован; `bin/aarch64/opencode-cli`
  263 179 256 байт (sha256
  `66fcf3d8a575e3c49bffe409dfc6b4df77b258897ab3a1083680da54e316bc95`,
  `GLIBC max 2.17`); RPM
  `.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-0.1.0-1.aarch64.rpm`
  215 503 997 байт (sha256
  `c757115547620547cf40b8eacdb6ac9f39ea45218d0d8b28539902e4c54687b9`),
  test regular Key ID `1d8521d0…`, `rpm-validator -p regular` — OK (warning
  пустой rpath).
- Хостовые проверки после правок: `cargo check -p opencode-desktop
  --profile release-quick --locked` (апстрим-пин) — OK (20,0 с); `scripts/guardrails.sh`
  — 14/14 passed; `file-size` errors 0 (`cli.rs` 797/800 строк).
- На TrustPhone RPM с тестовым regular принят APM: `installed: true,
  verified: true` (в `/etc/keys/packages/revocation.conf` устройства ключ
  `1d8521d0…` есть в `[revoke-on-bind]`, но установка прошла; на MVK 5.1.6
  ранее требовался developer-сертификат — не обобщать).
- APM-раскладка: `/opt/app/ru.lifeteo.opencode/0.1.0-1/{bin,libexec,data}`;
  `/usr/bin/ru.lifeteo.opencode`,
  `/usr/libexec/ru.lifeteo.opencode/opencode-cli` →
  `/opt/app/.../current/libexec/opencode-cli`,
  `/usr/share/ru.lifeteo.opencode/opencode-cli.version`; sha256 установленных
  бинарника и CLI совпали со сборкой.

### Проверки на устройстве (Device)

- **Permissions:** до запуска `declared=["Internet","UserDirs"]`,
  `granted=[]`, `showPrompt=true`; первый `app launch` показал диалог
  «OpenCode требует следующие разрешения: Интернет, Папки пользователя,
  Уведомления» (скриншот) и завершился таймаутом; после тапа «Разрешить» —
  `granted=["Internet","UserDirs"]`, `showPrompt=false`, приложение
  запустилось. В sandbox mountinfo: `~/.local/share/ru.lifeteo/opencode`,
  `~/.config/...`, `~/.cache/...`, `~/Documents`, `~/Downloads`, `~/Music`,
  `~/Pictures`, `~/Public`, `~/Videos` смонтированы rw/noexec (реальные
  каталоги), произвольных подкаталогов `~` нет; `/opt/app/.../0.1.0-1` —
  rw,nosuid,nodev (без noexec). `/home` вне sandbox — `noexec`,
  `/proc/cmdline` содержит `ima_appraise=enforce`; произвольные копии
  бинарников (`/tmp`, `~`) не исполняются (`Permission denied`), установленные
  APM файлы имеют `security.ima`/`security.appid`.
- **F4:** окно через RuntimeManager и с иконки (поиск приложений → OpenCode)
  занимает 720×1600, UI 2× (layout 360×800 pt), статусбара-оверлея нет;
  `system.json`: `displays=[{width:720,height:1600,scale:1.0}]`,
  `windowScale=2.0`, `windowCount=1`. Прямой запуск с `WAYLAND_DEBUG`:
  `wl_output.mode(…, 720, 1600, 60000)`, `wl_output.scale(1)`,
  `wl_shell_surface.set_title/set_class/set_toplevel`,
  `qt_extended_surface.set_content_orientation_mask(1)`,
  `update_generic_property("STATUSBAR_VISIBLE", array[6])`,
  `wl_shm.create_buffer(…, 720, 1600, 2880, …)`; `xdg_wm_base` нет. Тач и
  in-window меню работают (OpenCode/Файл/Правка/Вид/Переход/Окно/Справка,
  подменю, «Новое окно»); второе окно — полноэкранное в том же процессе
  (потоки 29→48, `RssShmem` 8 952→17 512 кБ, `memfd:rune-frame` 1→2, рабочая
  область второго окна `defaultuser`); закрытие возвращает системный экран
  задач с двумя карточками. Наблюдение: один раз после закрытия окна/тапа
  по карточке был чёрный экран до `app stop/launch` (процесс жив); повторно
  не воспроизводилось. Устройство имеет `theme_pixel_ratio=1.25` и
  `cutout_area` (80×63, x=31); UI остаётся 2×/360×800 pt, обрезки контента
  в проверенных сценариях не замечено; при системном оверлее IntentResolver
  системный статусбар показывался поверх окна и снова скрывался после
  закрытия оверлея.
- **F5:** при фокусе поля создаётся поток `rune-maliit-ime`; клавиатура
  Maliit (RU) появляется при фокусе композера и скрывается при открытии
  меню/уходе фокуса; `audb text "abc123"` (commitString) визуально вставляет
  текст; тап по экранному Backspace удаляет символ (`abc12`); повторный тап
  по полю снова показывает клавиатуру (в т.ч. после скрытия меню). Preedit/
  замена диапазонов и `imInitiatedHide`/`activationLostEvent` отдельно не
  воспроизводились.
- **Clipboard:** `Правка → Выбрать всё → Копировать → Удалить → Вставить`
  в композере восстанавливает `abc12`; клавиша буфера Maliit показывает
  `abc12`; создание заметки в `ru.omp.notes` и вставка с клавиши буфера
  Maliit дают `abc12` в заметке (запись из OpenCode + внешняя вставка в
  другое приложение работают). Обратное направление (копирование в другом
  приложении → вставка в OpenCode) на устройстве не проверялось;
  `audb clipboard` не поддерживается. Тестовая заметка удалена.
- **Локальный сервер/XDG:** `opencode-cli serve --service` запущен напрямую
  из `/opt/app/ru.lifeteo.opencode/0.1.0-1/libexec/opencode-cli`;
  `service.json` — `~/.local/share/ru.lifeteo/opencode/state/opencode/`,
  порт 49374; с Basic auth из `service.json`: `/api/info` 200,
  `/api/plugin?location[directory]=/home/defaultuser` 200 (13 869 байт),
  `/api/project` 200 и содержит `/home/defaultuser/Documents/Проект по
  умолчанию` и `/home/defaultuser`; id проектов сохраняются после
  `app stop`/повторного запуска; `servers.json`: `healthy`, версия 2.6.3;
  staged-копий CLI в app data нет.
- **Export logs/OpenURI:** `Справка → Экспортировать журналы…` создал
  `~/Downloads/opencode-debug-20261220T101403.zip` (11 879 байт, 11 файлов:
  `perf.json`, `perf/rune-perf-v1.json`, `system.json`, `settings.json`,
  `plugins.json`, `servers.json`, `browser.json`, `crash.json`,
  `updater.json`, `server-1/opencode.log`, `manifest.json`). Reveal через
  `OpenURI` дошёл до `ru.auroraos.intentresolver` (pid 2865), но файловый
  менеджер показал «Невозможно открыть файл: Файл типа 'inode/directory' не
  поддерживается» — на T1 установлены `ru.omp.filemanager-0.3.30.2` и
  `ru.auroraos.intentresolver-1.1.5`, но открытие каталога через `OpenURI`
  не работает (в отличие от эмулятора, где intentresolver отсутствует).
  Случайное нажатие пункта справки с URL открыло/вывело вперёд
  `ru.omp.browserpwa` (оранжевый splash) — OpenURL-интент дошёл до браузера,
  содержимое не проверялось.
- **CPU-only/память (5.2.2):** несмотря на наличие `libvulkan`/EGL/GLES,
  desktop в картах (прямой и sandbox запуск) грузит только
  `/usr/lib/libwayland-client.so.0.23.1` и `/usr/lib/libxkbcommon.so.0.0.0`,
  без `libvulkan`/`libEGL`/`libGLES`; `system.json`: `renderer.gpuReady=false`,
  `adapter=null`, `cpuFirstNeedsGpu=null`, `runtimeFlags.flags={}` (без
  `RUNE_CPU_FIRST` — F3 Aurora→Only), `textRenderer=default`; в stderr
  `text rendering: default draws as WindfoilChromium: …` (CPU-only
  фоллбэк), нет `rune: no GPU`/`needs the GPU`/`panic`; trace `notes={}`,
  `frame.first.presented` ≈340 мс. `memfd:rune-frame` 13 500 кБ
  (720×1600×4×3), `Rss 9 000 кБ`, `Pss 4 500 кБ` (2 из 3 слотов); со вторым
  окном — 2 memfd. Desktop `VmRSS` 142–155 МБ, `RssAnon` 18–21 МБ, `Pss`
  ≈145 МБ (144 982 кБ в `smaps_rollup`), `RssShmem` ≈8–9 МБ, 25–29 потоков;
  `opencode-cli` `VmRSS` 278–480 МБ, `RssAnon` 185–385 МБ, 12–21 поток;
  суммарно ~0,4–0,6 ГБ при ~1,35 ГБ доступных. Простой 10 с: desktop
  ~0,3 % CPU (3 тика), CLI ~5 % CPU (50 тиков; на эмуляторе было
  ~0,1 %/0,6 % — на телефоне выше, зафиксировано).
- **Прямой запуск вне sandbox:** установленный бинарник запускается из SSH
  (`/opt/app/.../bin/ru.lifeteo.opencode --fixture … --scene session
  --no-local-server [--launch-trace …]`), сцена session рисуется; IMA не
  блокирует подписанный APM-бинарник. Первый прямой запуск сразу после
  `app stop` получил `qt_extended_surface.close` от композитора (~0,5 с);
  повторный запуск стабильно жил >5 с (в этой сессии ограничение не
  исследовалось).

### Ограничения §5h

- MVK-T2101 (5.1.6, armv7hl) не проверялся; на 5.1 нет Vulkan и другой
  рендер/условия — результаты T1 на 5.1 не переносятся.
- `OpenURI` каталога на T1 показывает ошибку `inode/directory` в
  IntentResolver (пункт `OpenURI`/reveal остаётся открытым для файлового
  менеджера 5.2.2; возможно, нужен иной URI/интент файлового менеджера).
- Эмулятор после правки `cli.rs` (прямой bundled CLI) не перепроверялся;
  внешний сервер/сеть песочницы (LAN/DNS/HTTPS/pairing/SSH-плагин),
  `Effect`/office-engine, `Slug` на устройстве и preedit/`activationLost`
  Maliit не проверялись.
- `audb logs`/root SSH отсутствуют, поэтому stderr RuntimeManager-запуска
  не читается (только `Export logs`, прямой stderr и журналы приложения
  `server-N/opencode.log` в ZIP).
- После проверки: пакет снят (`package uninstall` → `uninstalled: true`),
  удалены данные приложения `~/.local/{share,config,cache}/ru.lifeteo/opencode`,
  тестовый проект `~/Documents/Проект по умолчанию`,
  `~/Downloads/opencode-debug-*.zip`, временные файлы в `/tmp` устройства и
  хоста, тестовая заметка Notes; устройство возвращено на домашний экран.
  Артефакты сборки оставлены в `packaging/aurora/bin/aarch64` и
  `.rpmbuild/RPMS/aarch64` (gitignored; на момент §5h; в продолжении 4
  пересборка x86_64 очистила `.rpmbuild` — сейчас там только `RPMS/x86_64`,
  сохранены `bin/aarch64/*`).

## 5i. 2026-12-20 (продолжение 4): эмулятор после `cli.rs` и внешний сервер (Emulator + Device)

Уровень: **Compiled + Host-run** (пересборка x86_64 RPM; `build.sh` прошёл
сборку, подпись и `rpm-validator`), **Emulator** (AuroraOS-5.2.0.180,
x86_64) и **Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64). MVK-T2101
(5.1.6/armv7hl) не проверялся. Код порта/форка в этой части не менялся:
проверялись текущее дерево (включая правку `cli.rs` из §5h) и штатные
средства апстрима для внешнего сервера.

### Сборка x86_64 после `cli.rs` (Host-run)

- `./build.sh x86_64` с `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-x64`,
  `AURORA_CLI_DIR=…/.aurora-build/opencode-cli`, `AURORA_BUILD_JOBS=12`:
  бинарник 232 008 544 байт (sha256
  `06adf97bbfc74bc048a19ad37ed697e5a6eeb65dc70604f3e7ec526db8d03b6d`);
  RPM `.rpmbuild/RPMS/x86_64/ru.lifeteo.opencode-0.1.0-1.x86_64.rpm`
  221 226 106 байт (sha256
  `e1130b08479781b6cb810c3567087246475f0ca426f1deeab549efd38931ca95`),
  test regular, `rpm-validator -p regular` OK (warning — пустой rpath).
- Установлен на эмуляторе (`audb --device emulator package install`,
  `installed: true, verified: true`), права `Internet;UserDirs` выданы.
  После запуска `opencode-cli serve --service` идёт из
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/libexec/opencode-cli`; staged-копии
  CLI в `~/.local/share/ru.lifeteo/opencode/rune-opencode` нет (каталога
  `cli` нет); `service.json` в `state/opencode`, локальный `/api/info` —
  200 (`pid` sidecar). Правка `cli.rs` на эмуляторе подтверждена.
- На TrustPhone T1 переустановлен тот же aarch64 RPM из §5h (sha256
  бинарника `65088bc6…` совпал; RPM установлен до пересборки x86_64, после
  неё `build.sh` очистил `.rpmbuild` — в дереве остались `bin/aarch64/*`,
  а в `.rpmbuild/RPMS` только x86_64; aarch64 RPM пересобирается
  `./build.sh aarch64`); приложение оставлено установленным и запущенным по
  просьбе оператора (локальный сервер healthy, проект «Проект по
  умолчанию»).

### Стенд внешнего сервера

- Хостовый сервер: `opencode-cli 2.6.3` из `packaging/aurora/bin/x86_64`,
  `serve --hostname 0.0.0.0 --port 4096`, пароль через
  `OPENCODE_SERVER_PASSWORD`, `HOME`/cwd — пустые каталоги `/tmp`. На хосте
  исходящие/локальные HTTP- запросы к серверу зависали (на стенде активен
  сторонний `drweb-firewall` с nftables `tproxy`/`queue` — не проблема
  opencode), но с T1 по RNDIS `http://192.168.2.6:4096/api/info` отвечал
  200; этот путь и использовался для Device-проверок.
- Сервер для эмулятора: `opencode-cli serve --hostname 0.0.0.0 --port 4098`
  запущен внутри эмулятора (через SSH), desktop в песочнице подключался к
  `http://10.0.2.15:4098` (non-loopback IP eth0); из firejail адрес
  доступен.
- Pairing-код получали `POST /api/pair` с Basic (`opencode:<пароль>`),
  ссылка — `http://<адрес>:<порт>/auth/connect/<code>`.

### Проверки на TrustPhone T1 (Device)

- **Pairing-ссылка:** «Добавить сервер» (по умолчанию метод «Ссылка
  сопряжения»), ввод ссылки через Maliit (`audb text`), «Добавить сервер» →
  диалог закрылся, в Settings › Серверы появилась вторая карточка
  `192.168.2.6:4096` с зелёной точкой, заголовок/меню сменились на
  «Серверы». Повторный `GET /auth/connect/<code>` с T1 вернул 401
  (одноразовый код).
- **Хранение:** текущая Rune хранит список серверов не в `servers.json`, а
  в SQLite `~/.local/share/ru.lifeteo/opencode/rune-opencode/opencode.sqlite`
  (строка `state`: `opencode.global.dat`, ключ `server`, `list[]` с
  `type:"http"`, `http.url/password`, `displayName`); `servers.json`
  читается только как legacy-импорт. На устройстве содержимое БД не
  выгружалось (нет `sqlite3`/WAL под рукой) — путь/схема сверены по коду,
  поведение сохранения подтверждено списком серверов и перезапуском
  приложения.
- **Редактирование/имя:** «…» → «Редактировать»: URL и пароль (маска,
  токен сессии) предзаполнены; имя изменено на `HostTest`, Enter/«Сохранить»
  — карточка переименована.
- **Health:** остановка хостового сервера → через ≤12 с точка карточки
  `HostTest` красная; запуск сервера снова → зелёная (опрос/восстановление
  работают).
- **Мультисервер:** в выборе проекта композера «Другие проекты» показаны
  проекты внешнего сервера с бейджем-глобусом `HostTest`
  (`oc-host-work`, `opencode`) рядом с локальным `defaultuser`; выбор
  `oc-host-work` переключил композер на проект внешнего сервера (pill
  `oc-host-work`).
- **Удаление:** «…» → «Удалить…» → диалог «Удалить HostTest?» → «Удалить»:
  тост «Сервер удалён» с «Отменить», вкладки сервера закрыты; проект
  `/tmp/oc-host-work` после удаления сервера стал недоступен локально
  (карточка «Папка проекта не найдена» — ожидаемо, папки хоста нет на
  устройстве). Возврат на «Проект по умолчанию» и перезапуск приложения —
  локальный сервер healthy.
- **Пароль в диалоге:** поле «Пароль (необязательно)» — `SecretInput`
  Rune; при фокусе Maliit скрывается, `audb text` даёт `Focus a text field
  and open the keyboard`; ввод с аппаратной клавиатуры/инъекцией
  `uinput` (проверено на эмуляторе) работает. Это общий дефект форка для
  Авроры (см. ниже).

### Проверки на эмуляторе (Emulator x86_64)

- **Pairing-ссылка:** ссылка на `http://10.0.2.15:4098/auth/connect/<code>`
  введена через Maliit, «Добавить сервер» → карточка `10.0.2.15:4098`
  зелёная (healthy); повторная ссылка отклонена сообщением «Срок действия
  ссылки сопряжения истёк или она уже использована. Выполните opencode
  pair, чтобы получить новую.».
- **Адрес + пароль:** форма переключается «Использовать пароль»; ввод URL
  через Maliit (`http://10.0.2.15:4098`), неверный пароль →
  `Authentication failed. Check the password or paste a new pairing link.`
  (английский fallback — в `rune/ru.json` нет ключа
  `rune.dialog.server.unauthorized`); корректный пароль (введён через
  временный `uinput`-хелпер под root SSH эмулятора, т.к. Maliit для
  `SecretInput` отключён) → сервер сохранён/обновлён, карточка зелёная.
  Невалидный URL (`http://…http://…`) отлавливается на клиенте: «Введите
  действительный адрес сервера HTTP или HTTPS.». Пустой/без схемы адрес
  хоста без `://` для не-loopback трактуется как `https://` (не проверялось
  на TLS).
- **Отключение/включение локального сервера:** «…» локальной карточки →
  «Отключить локальный сервер»: процесс sidecar остановлен,
  создан маркер `rune-opencode/no-local-server`, карточка показывает
  disabled и кнопку «Включить локальный сервер»; нажатие перезапускает
  sidecar, убирает маркер, точка снова зелёная.
- **SSH-плагин:** меню «+» → «Добавить SSH-сервер» (диалог «Хост или
  SSH-команда»); ввод `defaultuser@127.0.0.1` → ошибка «OpenSSH не найден.
  Установите клиент OpenSSH и убедитесь, что ssh доступен в PATH.» с
  деталями `ssh: Permission denied (os error 13)`, хотя `/usr/bin/ssh`
  (OpenSSH 9.9p2) в системе есть (и на эмуляторе, и на T1). Похоже на
  ограничение firejail-профиля (`--private-bin=ru.lifeteo.opencode`),
  требуется отдельная доработка упаковки/песочницы; Askpass/`ControlMaster`/
  `-L`-туннель не проверялись.
- **UI-замечания:** диалог «Добавить сервер» (`Dialog fit` 480 pt) на
  360-pt экране обрезает правый край строки переключателя метода
  («Использовать паро…»/«Использовать ссыл…»); в режиме пароля с открытой
  Maliit клавиатурой футер уходит под клавиатуру (скрывается при уходе
  фокуса). Тексты ошибок `rune.*` частично на английском (fallback).

### Блокер: пароль на сенсорном устройстве (Rune `secure_focus` отключает IME)

В текущем форке `crates/rune-host/src/input/host_events/ime.rs:268`
(`ImeState::step_input`) `want_enabled = input.area.is_some() &&
!input.secure_focus && input.focused` (`ime_sync_step_inner` там же, ~396,
передаёт `secure_focus: rt.has_secure_focus()`); при фокусе на
`SecretInput`/secure-поле `set_ime_allowed(false)`, и мост Maliit
(`crates/rune-window/src/unix/wayland/state.rs:414,464`:
`st.has_focus() && st.ime_allowed`) не получает цель и скрывает клавиатуру. На Авроре без аппаратной
клавиатуры поле пароля в «Добавить сервер»/«Редактировать сервер» (и любые
secure-поля Rune) невозможно заполнить с экрана; `audb text`/Maliit не
работают. Ввод физическими key-событиями (`uinput`) в поле проходит и
проверка `/api/info`/сохранение работают — значит, проблема именно в
политике IME для secure-поля. Требуется правка форка Rune (на Авроре
разрешать Maliit для secure single-line полей, не публикуя окружающий
текст/не давая preedit, либо отдельный `ImePurpose::Password`-путь), после
чего — бамп пина и пересборка RPM.

**Статус F9 (2026-12-20, Compiled + Tested host, Emulator x86_64, Device
TrustPhone T1):** реализовано в `rune-aurora` — на Linux при
`running_on_aurora()` focused editable single-line secure поле получает
`ImePurpose::Password` (cursor area/окружающий текст/preedit не публикуются,
`MaliitTarget`/`state_information` не отправляют `cursorRectangle`), а
непустой `Ime::Commit` (Maliit `commitString`) маршрутизируется до
`TextEdit::ime` через `commit_secure_text` (`Key::Text` +
`InputCause::ImeCommit`); обычный Linux/Windows/macOS/wasm/Android/iOS и
multiline secure поля не менялись. Коммит `b23ef826` запушен в
`origin/aurora`, пин поднят в `aurora/Cargo.toml`, `aurora/Cargo.lock`,
`packaging/aurora/build.sh`. Проверки host: `input::host_events::ime` — 28
passed, `secure_text` — 23 passed, `rune-window` — 130 passed, clippy без
новых замечаний в изменённых файлах, `file-size`/`folder-shape` errors 0;
независимое ревью замечания закрыты. RPM x86_64/aarch64 собраны, подписаны
test regular, `rpm-validator -p regular` OK. На эмуляторе AuroraOS-5.2.0.180
и TrustPhone T1 (5.2.2.140) в «Добавить сервер › Использовать пароль»
клавиатура в поле «Пароль» остаётся видимой, `audb text "secret123"` даёт
9 bullets, Backspace — 8 bullets. MVK-T2101/5.1.6/armv7hl не проверялся.

### Ограничения §5i

- HTTPS/TLS через OS root store и самоподписанный сертификат не
  проверялись; pairing QR-плагин (`Settings › Pairing`, `POST /api/pair`
  локального сервера + OpenTunnel) и DNS/имя хоста не проверялись.
- Создание/открытие новой сессии на внешнем сервере проверено только
  выбором проекта/списка проектов; полноценный диалог новой сессии и
  отправка запроса (нужен провайдер/ключ) не проверялись.
- SSH-плагин: зафиксирована ошибка запуска `ssh` в песочнице; сам
  SSH-туннель/Askpass/ControlMaster не проверялись.
- На T1 хостовый сервер был доступен только по LAN IP (loopback-запросы с
  хоста блокировались сторонним firewall стенда); на эмуляторе использован
  сервер внутри гостя на non-loopback IP `10.0.2.15`.
- MVK-T2101 (5.1.6/armv7hl), `Effect`/`Slug` на устройстве и preedit Maliit
  не перепроверялись; Windows-тест — нецелевая платформа, вне объёма порта
  (`AGENTS.md` §1; в §5j MVK также был недоступен по сети).
- Очистка: тестовые внешние серверы удалены из списка на T1 и эмуляторе,
  сервер на хосте и сервер внутри эмулятора остановлены, временные
  каталоги/скрипты/скриншоты удалены; T1 оставлен с установленным
  aarch64-RPM и запущенным приложением (локальный сервер healthy), эмулятор
  — с установленным x86_64-RPM и локальным сервером.

## 5j. 2026-12-20 (продолжение 9): F6 — платформа только Аврора, armv7hl desktop, TLS/DNS/QR

Уровень: **Compiled** (cross-сборка armv7hl, host-проверка `rune-media-surface`
для armv7), **RPM/Host-run** (ELF/RPM/подпись/валидатор armv7hl), **Emulator**
(x86_64: TLS через OS root store, имя хоста, pairing QR) и **Device**
(TrustPhone T1: отказ самоподписанного TLS). **MVK-T2101 не проверялся**:
устройство `192.168.2.45` в сессии не отвечало на ping/SSH; установка и запуск
armv7hl RPM на реальном устройстве остаются открытыми.

### Правило платформы

Зафиксировано в корневом `AGENTS.md` §1: целевая платформа порта — **только
ОС Аврора** (`aarch64`/`armv7hl`/эмулятор `x86_64`). Сборка/работа на других
платформах (Windows, macOS, обычный Linux вне `ID=auroraos`, `wasm32`,
Android, iOS) не входит в приёмку; если приложение или форк Rune из нашего
дерева там не собирается — это не проблема и не блокер. Требование «не менять
поведение других платформ» относится только к аккуратности правок общего кода
апстрима (изоляция под `running_on_aurora()`/cfg ради будущего merge).
Windows-only тест `win32/handover_tests.rs` переведён в «вне объёма порта»;
Windows-стенд не требуется.

### armv7hl: реальный `opencode-desktop` (Build/RPM, без CLI)

- `packaging/aurora/build.sh armv7hl` больше не собирает MVP-крейт
  `opencode/aurora`: та же ветка `opencode-desktop` (`release-quick`,
  тулчейн 1.99.1), что x86_64/aarch64, через `cross` и `CROSS_CONFIG=Cross.toml`;
  `BIN_SRC=<target>/armv7-unknown-linux-gnueabihf/release-quick/opencode-desktop`;
  `CARGO_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_LINKER=arm-linux-gnueabihf-gcc-12`;
  отдельный `DESKTOP_TARGET_DIR` (`opencode/aurora/target-cross-armv7hl` по
  умолчанию); strip — `arm-linux-gnueabihf-strip` из образа; `__strip
  /bin/true` для rpmbuild на всех архитектурах; `main` проверяется после strip
  для всех целевых архитектур.
- Новые `packaging/aurora/Dockerfile.armv7hl` (Ubuntu 22.04, GCC 12 armhf,
  glibc 2.35, `libatomic1-armhf-cross`, multiarch amd64+armhf) и блок
  `[target.armv7-unknown-linux-gnueabihf]` в `packaging/aurora/Cross.toml`
  (образ `opencode-aurora-armv7hl`, `AURORA_BUILD_DIR`/
  `GHOSTTY_VT_CACHE_DIR` в volumes).
- Общий код: `packages/desktop/crates/terminal/build.rs` — в `zig_target()`
  добавлен `"armv7-unknown-linux-gnueabihf" => Ok("arm-linux-gnueabihf.2.31")`;
  `libghostty-vt.a` для armv7hl собирается Zig 0.17 (`-Dcpu=baseline`,
  `-Dsimd=true`) и кэшируется в
  `~/.cache/seer/ghostty-vt/ghostty-…-arm-linux-gnueabihf.2.31-releasefast`.
- Форк Rune `6a3472cc`: `crates/rune-media-surface/src/native_surface/linux.rs`
  — `fd_len: i64::from(len)`, `dev_ino = Some((u64::from(st.st_dev),
  u64::from(st.st_ino)))`, чтобы Linux native-surface собирался на 32-битном
  ARM (без изменения 64-битных целей). Проверки: `cargo check -p
  rune-media-surface` (host) и `--target armv7-unknown-linux-gnueabihf` — OK
  (3,97 с, существующее предупреждение `rune-gpu`); коммит запушен в
  `origin/aurora`; пин синхронно поднят на
  `6a3472cc0120e0d77a44a18d697bc9731bbfcbba` в `aurora/Cargo.toml`,
  `aurora/Cargo.lock`, `packaging/aurora/build.sh`.
- Сборка (2026-12-20):
  `AURORA_DESKTOP_TARGET_DIR=/tmp/…/target-armv7 AURORA_BUILD_JOBS=12
  ./build.sh armv7hl` — успешно (RPM, подпись, валидатор); `bin/armv7hl/ru.lifeteo.opencode`
  202 884 204 байт (sha256 `fb488bf958bb82a8d9051a205ffaa7337b01c7edb2c946ff742941ebee2fac9f`,
  ELF32 PIE ARM, EABI5, hard-float, `/lib/ld-linux-armhf.so.3`,
  `NEEDED` — `libgcc_s.so.1`/`libm.so.6`/`libc.so.6`/`ld-linux-armhf.so.3`,
  без `libatomic`, `GLIBC max 2.35`, `GLIBCXX` не требуется, `main`
  экспортирован, stripped); `.rpmbuild/RPMS/armv7hl/ru.lifeteo.opencode-0.1.0-1.armv7hl.rpm`
  89 413 142 байт (sha256 `7421e695b6ed009e17aa65bb5eeab88f05be7c0ab8699df106b5079411294394`),
  test regular, `rpm-validator -p regular` OK (warning — пустой rpath).
  В RPM только `/usr/bin/ru.lifeteo.opencode`, `.desktop` и иконки
  (без `opencode-cli`: Bun CLI для armv7hl не собирается; на устройстве
  доступен только внешний сервер). `AURORA_DEVICE=mvk AURORA_INSTALL=1
  AURORA_RUN=1 ./build.sh armv7hl` требует developer-сертификат (тестовый
  regular отозван на 5.1.6) — не выполнялось из-за недоступности MVK.

### Внешний сервер: TLS через OS root store, имя хоста, pairing QR

- Стенд: хостовый `opencode-cli 2.6.3 serve --hostname 0.0.0.0 --port 4096`
  (тестовый пароль стенда задавался через `OPENCODE_SERVER_PASSWORD`, в
  документацию не записан), TLS-прокси `socat
  OPENSSL-LISTEN:4443 … TCP:127.0.0.1:4096`; CA и серверный сертификат с SAN
  `IP:192.168.2.6,IP:10.0.2.2,DNS:opencode-f6.local` (`openssl`).
- **Самоподписанный сертификат (T1):** `curl -sS https://192.168.2.6:4443/api/info`
  — `curl failed to verify the legitimacy of the server`, exit 60; в
  приложении «Добавить сервер › Использовать пароль» с
  `https://192.168.2.6:4443` — ошибка «Не удалось подключиться к серверу»
  (недоверенный сертификат отвергается).
- **TLS через OS root store + имя хоста (эмулятор x86_64):** CA положен в
  `/etc/pki/ca-trust/source/anchors/opencode-f6-ca.crt`, выполнен
  `update-ca-trust extract` (корень появился в `tls-ca-bundle.pem`); в
  `/etc/hosts` гостя добавлено `10.0.2.2 opencode-f6.local`. В приложении
  «Добавить сервер › Использовать пароль»: `https://opencode-f6.local:4443` +
  пароль → сервер сохранён, карточка зелёная/healthy (имя резолвится,
  сертификат проверен через системный store `crates/net-trust`).
  Это проверяет TLS/HTTPS и резолв имени через `/etc/hosts`; публичный DNS и
  внешний интернет не проверялись.
- **Pairing QR-плагин (`Settings › Pairing`, OpenTunnel; эмулятор):**
  `Pair device` → «Setting up remote access…» → диалог с QR-кодом,
  `Expires in 4:39`, кнопки `Edit`/`Refresh`/`Copy link`; переключатель
  `Remote access` включается. Сканирование QR другим устройством и сквозной
  туннель не проверялись.
- **SSH-плагин:** по-прежнему «OpenSSH не найден…» (`ssh: Permission denied
  (os error 13)`); на эмуляторе подтверждено, что RuntimeManager запускает
  приложение через `firejail … --private-bin=ru.lifeteo.opencode`, поэтому
  `/usr/bin/ssh` скрыт; для исправления нужен bundled ssh/изменение профиля
  песочницы — остаётся открытым (`aurora-docs`:
  `doc/sdk/app_development/work/sandbox` — Firejail-изоляция; описание
  `desktop_requirements` по прямому пути на момент проверки не открылось,
  новых разрешений `.desktop` не добавлялось).
- **`OpenURI`/reveal:** на T1 по-прежнему ошибка `inode/directory` при
  открытии каталога `~/Downloads` файловым менеджером (`aurora-docs`:
  `doc/software_development/reference/system_utils/runtime_manager/library/standard_intents`
  — `OpenURI` принимает `uri`, для `file://` проверяет право чтения;
  отдельного интента «открыть каталог» не описано).
- **Создание/открытие сессии на внешнем сервере** (нужен провайдер/ключ) не
  проверялось.

### Очистка §5j

Временные `socat`/`opencode-cli` на хосте остановлены, CA и запись
`opencode-f6.local` удалены с эмулятора (`update-ca-trust` пересобран),
тестовые серверы удалены из списков на эмуляторе и T1, тестовые каталоги
`/tmp/…/f6`, скриншоты и target-каталоги удалены; артефакты сборки
`packaging/aurora/{bin,.rpmbuild,.rpmtmp,.aurora-build}` очищены после снятия
sha256. Ключи/сертификаты подписи не печатались.

## 5k. 2026-12-20 (продолжение 10): окно подключения при отключённом локальном сервере

Уровень: **Compiled + guardrails** (host), **RPM/Host-run** (aarch64
cross-сборка, подпись, валидатор) и **Device** (TrustPhone T1, Aurora
5.2.2.140, aarch64). Эмулятор и MVK-T2101 не перепроверялись.

### Баг и исправление

- Воспроизведено на TrustPhone T1: при сохранённом `disable_local_server`
  (маркер `rune-opencode/no-local-server`) и отсутствии других серверов
  приложение открывало полноэкранный `ConnectServerScreen` («Подключиться
  к серверу») с полями pairing-ссылки/пароля, без кнопки включения локального
  сервера; штатный Home с `no_servers_connected_home` был перекрыт, локальная
  работа терялась.
- Причина: `connect_screen::needs_screen` возвращал `Some(None)` для любого
  `local_server_disabled()`, включая пользовательскую настройку
  `disable_local_server`, хотя такой локальный сервер остаётся управляемым и
  в native Home уже есть карточка с кнопкой «Включить локальный сервер».
- Исправление в общем коде
  `packages/desktop/apps/desktop/src/workspace/servers/connect_screen/mod.rs`:
  при пустом `registry::list` экран подавляется, если
  `has_local_server_slot() && !local_server_forced_disabled()`; при непустом
  списке lone signed-out HTTP-сервер по-прежнему открывает форму входа.
  Поведение web, explicit `--server`/`OPENCODE_SERVER_URL` и
  `--no-local-server`/`OPENCODE_NO_LOCAL_SERVER` сохранено. Модульный doc
  обновлён; отличие зафиксировано в `AURORA_FORK.md`.
- Независимое ревью diff: blocker/major по коду нет (minor по сохранению
  lone signed-out remote и doc учтены до сборки; запись в `AURORA_FORK.md`
  добавлена).

### Сборка и артефакты (Host-run)

- `AURORA_DESKTOP_TARGET_DIR=/tmp/.../target-aarch64-fix
  AURORA_BUILD_JOBS=12 ./build.sh aarch64` — холодная `cross`-сборка
  4 мин 59 с, затем инкрементальная пересборка после уточнения `needs_screen`.
- `bin/aarch64/ru.lifeteo.opencode` 210 241 680 байт (sha256
  `5681fd00ef1484621b9cbc339823b10c3ba34a23e96f40f074d54fe50edb639e`);
  ELF64 PIE AArch64, `/lib/ld-linux-aarch64.so.1`, `GLIBC max 2.35`,
  `main` экспортирован, stripped.
- RPM `.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-0.1.0-1.aarch64.rpm`
  215 507 358 байт (sha256
  `9461fac281a29f32c53be89b1c0d3a26aed527820340ceeaa9d293c87b4ef920`),
  test regular, `rpm-validator -p regular` — OK (warning пустой rpath).
- `scripts/guardrails.sh` — 14/14 passed; `git diff --check` — чисто.
- APM на T1 не переустановил RPM с тем же `0.1.0-1`
  (`alreadyInstalled: true, changed: false`), поэтому пакет снят
  (`package uninstall`, данные приложения предварительно сохранены и
  восстановлены) и установлен заново; установленный бинарник
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` имеет
  sha256 `5681fd00…`, права `Internet`/`UserDirs` выданы заново.

### Проверка на устройстве (Device)

- Исходный баг до установки исправления: при маркере `no-local-server` и
  запуске приложения открывается `ConnectServerScreen` («Подключиться к
  серверу», поля «Ссылка сопряжения»/«Использовать пароль»).
- После установки нового RPM и запуска с тем же маркером: вместо
  `ConnectServerScreen` показывается Home-карточка «Нет подключённых
  серверов» с кнопками «Добавить сервер» и «Включить локальный сервер»
  (русская локаль); нажатие «Включить локальный сервер» удаляет маркер,
  запускает `/opt/app/ru.lifeteo.opencode/0.1.0-1/libexec/opencode-cli serve
  --service` (pid 4411), открывает вкладку «Сессия» с композером проекта
  «Проект по умолчанию»; `GET /api/info` на `http://127.0.0.1:49374` —
  HTTP 200.
- Динамический сценарий: Settings › Сервер › «…» локальной карточки
  «TrustPhoneT1» → «Отключить локальный сервер» — процесс sidecar
  остановлен, создан маркер `no-local-server`, приложение остаётся на
  Home-карточке «Нет подключённых серверов» (полноэкранный
  `ConnectServerScreen` не появляется); повторное «Включить локальный
  сервер» снова поднимает sidecar и возвращает рабочую сессию.
- Итоговое состояние T1: приложение остановлено, RPM `0.1.0-1` установлен,
  бинарник sha256 `5681fd00…`, маркер `no-local-server` отсутствует,
  локальный сервер доступен для следующего запуска.

### Очистка §5k

Удалены временные target-каталог, бэкап данных T1, скриншоты и артефакты
`packaging/aurora/{bin,.rpmbuild,.rpmtmp,.aurora-build}` после снятия sha256;
ключи/сертификаты не печатались.

## 5l. 2026-12-21: F8 — синхронизация форка Rune с upstream (Compiled + Tested host)

- Форк `danilvoe/rune`, ветка `aurora`: добавлен remote `upstream`
  (`https://github.com/anomalyco/rune.git`), `upstream/dev` `cec2f02444`
  (+1043 коммита от базы `e0f37acc…`) влит merge-коммитом `dd132fe741`;
  запушено в `origin/aurora` (`dd132fe741`, docs `f65280a202`).
- Разрешено 7 конфликтов: `ime.rs` (upstream `rt.focused_ime_is_secure()` +
  Aurora `secure_password`), `cpu_first.rs` (upstream-политика
  `Only + Policy::Automatic` перекрывает прежнюю F2-правку; Aurora-хелперы
  `resolve_with_aurora`/`resolve_effective`/`aurora_os_release` сохранены),
  `cpu_first_tests.rs` и `win32/handover_tests.rs` (upstream-версии),
  `rune/src/window/mod.rs` (upstream shim; Aurora-тесты смонтированы в
  `tests/facade_shim/window_cpu_first.rs`), `unix/wayland/event_loop.rs` и
  `state.rs` (Maliit перенесён на `WaylandEventLoopCore::poll_once(state)` и
  `sync_dirty_window_state_into`; `impl WaylandWindow` — в `window/mod.rs`
  как в upstream, с Option-адаптациями). Аврорский diff поверх
  `upstream/dev` — 62 файла, +3777/−179.
- Host-проверки форка: `cargo check` `rune-host`, `rune-window`
  (`wayland,wayland-dlopen` и `wayland-core`), `rune-wayland`, `rune-shell`
  (вкл. `--no-default-features`), `rune-dbus`, `rune --lib`; тесты:
  `rune-wayland` 16 passed, `rune-window --lib` 144 passed, `rune-dbus`
  36 passed, `rune-shell` 49 passed (+ `aurora_intent` 5), `rune --test
  host_app_input host_events::ime` 28 passed, `rune --test window_core
  cpu_first` 39 passed, `aurora_tests` 4 passed, `missing_cpu_boot` 3 passed,
  `dispatch_env` 7 passed/1 ignored, `platform_desktop text_scale` 18 passed;
  `scripts/file-size.sh` errors 0. Полный `window_core` на upstream имеет
  1 пре-существующий провал
  (`apply_unix_app_id_sets_winit_name_with_window_precedence_and_process_fallback`:
  ожидает Debug-формат `general:` вместо `general_name:`; файл побайтно
  совпадает с `upstream/dev` и не входит в аврорский diff).
- Пин `dd132fe741…` обновлён в `aurora/Cargo.toml`, `aurora/Cargo.lock`,
  `packaging/aurora/build.sh`, `aurora/Cross.toml`, README и активных доках.
  `cargo check` в `opencode/aurora` с новым пином — OK (37 с). Проверка
  `opencode-desktop` с тем же config-патчем Cargo (`[patch]` на 19
  git-зависимостей Rune + `lockfile-path`), что и `build.sh x86_64`,
  выявила новое поле `FastPathsReport::spatial` в апстриме Rune: в
  `packages/desktop/apps/desktop/src/shell/perf/scenes.rs` литералы
  переведены на `..FastPathsReport::default()` (совместимо и со старым
  апстрим-пином `e0f37acc`); повторный `cargo check -p opencode-desktop` —
  OK.
- Независимое ревью merge: blocker (не добавленный в индекс
  `tests/facade_shim/window_cpu_first.rs` — исправлен) и minor (перенос
  `impl WaylandWindow` в `window/mod.rs` — исправлен); содержательных потерь
  аврорского поведения не найдено.
- RPM/эмулятор/устройство не пересобирались и не проверялись (уровень
  Compiled + Tested host).

## 5m. 2026-12-21: safe area под вырез камеры (Compiled + Tested host, Emulator, Device T1)

Уровень: **Compiled + Tested host** (4 unit-теста `aurora_safe_area`,
`cargo check -p rune-host --all-features`, clippy/`file-size` errors 0,
два раунда независимого ревью), **Emulator** (AuroraOS-5.2.0.180, x86_64)
и **Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64).

### Причина и исправление

- На T1 вырез (`cutout_area` `height=80`, `width=63`, `x=31` физических px)
  перекрывал кнопку «≡» (app menu) узкого titlebar (`x=8..44 pt`,
  `y=8..36 pt`): на Linux `Cx::safe_area()` оставался нулевым, поэтому
  `root.pt(top)` в OpenCode (`shell/view/mod.rs`) не сдвигал UI.
- Форк Rune (`rune-aurora`, ветка `aurora`, коммиты `40ebe2d543` и
  `3ffeb932d9`, пин `3ffeb932d9a5f37677eeecbaeabf8180b0e00755`): новый
  `crates/rune-host/src/platform/aurora_safe_area.rs` через dlopen
  `libdconf.so.1` / `libglib-2.0.so.0` / `libgobject-2.0.so.0` читает
  `/desktop/sailfish/silica/cutout_area/{height,width,x,y}` один раз за
  процесс (до первого кадра: `preload()` в `Host::from_app`), печатает
  однократный дамп `RUNE_AURORA_SAFE_AREA ... source=dconf|none` и отдаёт в
  `RuntimeCore::set_safe_area` `[top, 0, 0, 0]`, где
  `top = max(height + y, 0) / window.scale_factor()` (логические точки окна).
  OpenCode сам делит `Cx::safe_area()` на `zoom` (2×) и получает `40 pt`.
- На эмуляторе выяснилось: OpenCode на Авроре переопределяет
  `XDG_CONFIG_HOME` на `~/.config/ru.lifeteo/opencode`, из-за чего
  `dconf_client_read` (`user-db:user` → `$XDG_CONFIG_HOME/dconf/user`)
  возвращал NULL. `ensure_dconf_user_db()` создаёт read-through symlink
  `$XDG_CONFIG_HOME/dconf/user` → `$HOME/.config/dconf/user`, если его нет
  (битый symlink пересоздаёт; ошибки игнорируются; реальная БД не меняется).
- `aurora-docs` (2026-12-21, `doc/software_development/guides/qml/screen_insets`,
  `latest`) описывает `SafeZoneRect.insets` только для QML; dconf-ключи в
  документации не описаны и взяты из локального SDK
  (`libsailfishsilica`/Flutter-эмбеддер `libaurora_embedder.so` читает
  `/desktop/sailfish/silica/cutout_area/height` через libdconf) и факта T1
  из §5h.

### Эмулятор x86_64

- В dconf эмулятора записаны `cutout_area`: `height=80`, `width=63`, `x=31`,
  `y=0`. После перезапуска приложения в журнале:
  `RUNE_AURORA_SAFE_AREA cutout_height=80 width=63 x=31 y=0 window_scale=1.0 safe_area=[80.00, 0.00, 0.00, 0.00] source=dconf`.
- Для проверки `source=none` (до записи ключей/без symlink) дамп печатал
  `cutout_height=none ... safe_area=[0.00, 0.00, 0.00, 0.00] source=none error=cutout_area/height unset`.
- RPM `ru.lifeteo.opencode-2.6.3-1.x86_64.rpm` 222 617 538 байт, sha256
  `cf15f16660e79e2be8023efa9b1a555f847688b2153cc3b88a46d24bbaa9d90a`;
  бинарник 234 015 872 байт, sha256
  `57e57ca0084ab324b3d1864b19e4fa8ba47d02232c7b8cfbc38dc8989c486d10`
  (совпал с установленным в `/opt/app/ru.lifeteo.opencode/2.6.3-1/bin/`),
  test regular, `rpm-validator -p regular` OK.
- APM не заменил установленный пакет с тем же `2.6.3-1`
  (`alreadyInstalled: true, changed: false`), поэтому выполнены
  `package uninstall` → `package install`, затем `permission grant`.
  Symlink `~/.config/ru.lifeteo/opencode/dconf/user -> ~/.config/dconf/user`
  создан уже из песочницы; после этого дамп и layout подтверждены.
- UI (скриншоты 360×800): верхняя полоса 40 pt под вырезом, titlebar и
  кнопка «≡» ниже (y≈57), меню открывается ниже зоны выреза; тап по «≡» и
  пункты меню работают.
- Очистка: тестовые ключи `cutout_area/*` в dconf эмулятора сброшены,
  приложение остановлено и пакет снят (`package uninstall`), тестовые
  данные/конфиг приложения и временные файлы эмулятора/хоста удалены.

### TrustPhone T1 (Device, Aurora 5.2.2.140, aarch64)

- Устройство: экран 720×1600, `cutout_area` в dconf:
  `height=80`, `width=63`, `x=31` (физические px; `y` отсутствует → 0).
- На T1 стояла старая `0.1.0-1`; данные приложения
  (`~/.local/share/ru.lifeteo/opencode`, `~/.config/ru.lifeteo/opencode`)
  сохранены в tar, затем `package uninstall` → `package install` нового
  `ru.lifeteo.opencode-2.6.3-1.aarch64.rpm`, данные восстановлены,
  `permission grant ru.lifeteo.opencode --all-requested --disable-prompt`
  выдал `Internet`/`UserDirs`. Установленный
  `/opt/app/ru.lifeteo.opencode/2.6.3-1/bin/ru.lifeteo.opencode` совпал по
  sha256 `56bc521835f4f841b81fab1bd24647a6b35a1684258049a7ccac753f5ef21b01`.
- Symlink `~/.config/ru.lifeteo/opencode/dconf/user -> ~/.config/dconf/user`
  создан автоматически из песочницы; дамп при прямом запуске (SSH, stderr):
  `RUNE_AURORA_SAFE_AREA cutout_height=80 width=63 x=31 y=0 window_scale=1.0 safe_area=[80.00, 0.00, 0.00, 0.00] source=dconf`.
- Запуск через `audb app launch` и снимки 720×1600: верхняя полоса ~80 px
  (40 pt) под вырезом, кнопка «≡» ниже выреза (y≈122 px, вне области
  `x=31..94, y=0..80`); тап `audb tap 68 122` открывает меню
  «OpenCode / Файл / Правка / Вид / Переход / Окно / Справка» ниже зоны
  выреза — кнопка и меню работают.
- После проверки приложение остановлено, внешний `opencode-cli`, запущенный
  прямым прогоном, остановлен; данные/бэкап T1 восстановлены, временные
  файлы удалены; пакет `2.6.3-1` оставлен установленным на T1. Устройство
  возвращено в исходное состояние (приложение не запущено).

### Сборка aarch64

- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64
  AURORA_CLI_DIR=/tmp/opencode-cli-arm64 AURORA_GHOSTTY_CACHE_DIR=$HOME/.cache/seer/ghostty-vt
  AURORA_BUILD_JOBS=12 ./build.sh aarch64` — cold cross-сборка;
  RPM `ru.lifeteo.opencode-2.6.3-1.aarch64.rpm` 217 041 874 байт, sha256
  `55e700dcb0796dc486fe8849b41cedffd41e54d1a067f80530b0fa079143eeb1`;
  бинарник 212 566 832 байт, sha256
  `56bc521835f4f841b81fab1bd24647a6b35a1684258049a7ccac753f5ef21b01`;
  test regular, `rpm-validator -p regular` OK (пустой rpath — warning).

## 5n. 2026-12-21: скрытие caption-кнопок окна Rune на Авроре (Compiled + guardrails, RPM aarch64, Device T1)

**Уровень проверки: Compiled + guardrails 14/14, RPM aarch64 (test
regular, `rpm-validator -p regular` OK), Device TrustPhone T1 (Aurora
5.2.2.140, aarch64).**

- Причина: на Авроре Rune в собственной клиентской рамке (`wl_shell` без
  серверных декораций) рисует три круглые caption-кнопки
  (свернуть/развернуть/закрыть) над titlebar-строкой OpenCode; на T1 они
  были видны справа вверху (в зоне safe area выреза камеры). Требование —
  скрыть все три.
- Реализовано в `opencode` (форк Rune не менялся):
  `packages/desktop/apps/desktop/src/shell/view/chrome.rs` — `app_titlebar()`
  возвращает `Titlebar::new(TITLEBAR_H).controls(false)` только при
  `cfg!(target_os = "linux") && crate::dirs::running_on_aurora()`, иначе
  `Titlebar::new(TITLEBAR_H)`; `apps/desktop/src/lib.rs` — `.titlebar(view::app_titlebar())`
  в `rune_app`. `controls(false)` скрывает кнопки и обнуляет их trailing-инсет,
  сохраняя высоту titlebar 44 pt, drag/resize-полосы и safe area
  (`Cx::safe_area()` → `root.pt(top)`). Обычный Linux/Windows/macOS/wasm не
  меняются.
- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release: 1` → `2`;
  актуальные упоминания `2.6.3-2`/Release 2 обновлены в
  `packaging/aurora/README.md` и `AURORA_FORK.md`.
- Сборка aarch64 (host): `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64
  AURORA_GHOSTTY_CACHE_DIR=$HOME/.cache/seer/ghostty-vt AURORA_BUILD_JOBS=12 ./build.sh aarch64`
  — RPM `ru.lifeteo.opencode-2.6.3-2.aarch64.rpm` 217 043 343 байт, sha256
  `5266f29613c5e63d8801f550631660f404ff2a4c654b8050552bd3a168d9d53b`;
  бинарник 212 611 888 байт, sha256
  `02965eed772e1b3b263e77032761fe3f89408f7e34bfae5e75c450c490b46307`;
  подписан test regular, `rpm-validator -p regular` OK (пустой rpath —
  warning).
- T1: `audb package install ...2.6.3-2.aarch64.rpm` вернул SSH-таймаут, но
  пакет установился (`/opt/app/ru.lifeteo.opencode/2.6.3-2/bin/ru.lifeteo.opencode`
  sha256 `02965eed…` совпал, `current -> 2.6.3-2`, права и данные
  сохранились). Запуск `audb app launch`: кнопок в правом верхнем углу нет;
  titlebar-строка «≡ / Сессия / 3» осталась на `y≈123 px` ниже выреза
  (`x=31..94, y=0..80`), панель — на `y≈168 px` (safe area 40 pt/80 px
  сохранена); тап по «≡» (66,123) открывает боковое меню «OpenCode/Файл/
  Правка/Вид/Переход/Окно/Справка» ниже выреза (верх `y≈160 px`), камерой не
  перекрывается.
- Ограничения: в popped-out Settings и на экране подключения нет собственных
  кнопок закрытия/назад — после скрытия caption-кнопок их закрытие остаётся
  системным средствам/остановке процесса (системный жест на T1 не
  проверялся); aux-окна плагинов (`plugin_host/aux_windows/host.rs`,
  `rune::App::new` без `.titlebar`) по-прежнему получают 36 pt системную
  полосу Rune с тремя кнопками и в правку не входят.
- После проверки приложение остановлено, пакет `2.6.3-2` оставлен
  установленным, временные файлы и target-каталог удалены.

## 5o. 2026-12-21: скрытие Maliit-клавиатуры жестом и возврат тапом (Compiled + Tested host, RPM x86_64/aarch64, Emulator x86_64, Device T1)

**Уровень проверки: Compiled + Tested (host), RPM x86_64/aarch64 (test
regular, `rpm-validator -p regular` OK), Emulator (AuroraOS-5.2.0.180,
x86_64), Device (TrustPhone T1, Aurora 5.2.2.140, aarch64).**

- Причина: жест скрытия клавиатуры Maliit вызывает `imInitiatedHide` →
  `InputEvent::Hide` в `machine.rs` (панель `Hidden`, `Ime::Disabled`),
  `drain_maliit` сбрасывает `maliit_target = None`, хост на
  `Ime::Disabled` инвалидирует курсор, и на следующем кадре `sync_ime`
  повторно отправляет `set_ime_cursor_area` → `state.rs` шлёт
  `Sync(Some(target))` → машина в ветке `Active` при `panel == Hidden`
  безусловно вызывала `showInputMethod` + `Ime::Enabled`; клавиатура
  «пряталась и сразу появлялась». Дополнительно при уходе фокуса после
  скрытия `maliit_target == None` совпадал с `clean == None`, и
  `Sync(None)` не доходил до воркера.
- Реализовано в форке Rune (ветка `aurora`, коммит `2ce10f6b44`,
  запушен; пин `f3b348d6b6f86adfacf059c28696c67e17c48f78` в
  `aurora/Cargo.toml`, `aurora/Cargo.lock`, `packaging/aurora/build.sh`):
  - `crates/rune-window/src/unix/wayland/maliit/machine.rs`: при
    `panel == Hidden` показ (`Reset`/`UpdateWidget(focus_changed=true)`/`Show`/
    `Ime::Enabled`) только по `reset` или смене `purpose`; cursor-only `Sync`
    обновляет `UpdateWidget(focus_changed=false)` без `Show`; неизменная цель
    не шлёт эффектов; новая цель/возврат из `Inactive` по-прежнему
    активирует и показывает;
  - `crates/rune-window/src/unix/wayland/state.rs`: `maliit_sync_needed`
    всегда доставляет `Sync(None)` при пустой цели (деактивация
    `Active/Hidden` воркера при потере фокуса) + unit-тест;
  - `crates/rune-runtime/src/runtime/selection/click.rs`,
    `crates/rune-host/src/input/host_events/ime.rs`,
    `crates/rune-runtime/src/runtime/selection/caret.rs`: на Авроре
    тап/клик по редактируемому полю выставляет существующий `edit.field_tap`
    (и для указателя/мыши), `ime_sync_step_inner` всегда потребляет его на
    Авроре и при `PlatformIme::Disabled` + `ime_state.is_enabled()` форсирует
    `reset = true` → `set_ime_allowed(false→true)` → Maliit `reset`+`Show`;
    чистая политика `aurora_tap_reopens_keyboard`; на не-Авроре
    `take_field_tap` не вызывается (Windows/Android не затронуты);
  - `crates/rune-window/.../maliit/tests.rs` и
    `crates/rune/src/input/host_events/ime_linux_tests.rs`: тесты hide→same/
    cursor/reset/purpose, hide→`Sync(None)`→refocus, политика tap/reset;
  - changelog форка
    `changelog/unreleased/2026-12-21-aurora-maliit-hide-sticky.md`.
- Проверки host: `cargo test -p rune-window --lib --features
  wayland,wayland-dlopen` — 149 passed; `cargo test -p rune --test
  host_app_input host_events::ime` — 29 passed; `cargo check -p rune-window`
  (`wayland-core`, `wayland,wayland-dlopen`) и `cargo check -p rune-host -p
  rune-runtime` — OK; `cargo clippy -p rune-window --lib --features
  wayland,wayland-dlopen`, `cargo clippy -p rune-host --lib`,
  `cargo clippy -p rune-runtime --lib` — без новых замечаний в изменённых
  файлах; `scripts/file-size.sh` — errors 0 (`caret.rs` 799 строк),
  `folder-shape.sh` — errors 0; `packages/desktop` `scripts/guardrails.sh`
  — 14/14 passed. Независимое ревью — 2 раунда: major (потеря `Sync(None)`
  после hide до потери фокуса) и minor (вынос политики tap в чистую функцию
  с тестом) исправлены; остался принятый minor — нет интеграционного теста
  потребления `field_tap` на Авроре (чистая политика покрыта тестом, гонка
  отсутствует).
- RPM (Release 3, spec `ru.lifeteo.opencode-2.6.3-3`):
  - x86_64 (`AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-x64
    AURORA_BUILD_JOBS=12 ./build.sh x86_64`): бинарник 233 985 792 байт,
    sha256 `fa0c8e1c62bb4310fed2d4f228e2132c0c79dcc0d25ffab9fa3a3019969baba9`;
    RPM `ru.lifeteo.opencode-2.6.3-3.x86_64.rpm` 222 594 207 байт, sha256
    `6194edae7c9371e6678b58485dc5130a5576a9c44208890b80afbc8e0f34febe`;
  - aarch64 (`AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64
    AURORA_BUILD_JOBS=12 ./build.sh aarch64`): бинарник 212 628 272 байт,
    sha256 `7a20cd31bf1a017f9190220866d408e270652369b749eba433ab7338c8c9263a`;
    RPM `ru.lifeteo.opencode-2.6.3-3.aarch64.rpm` 217 028 665 байт, sha256
    `4eeb7e6992cea9ed17cbab267f6c0bc678de62fd31675e03654eb6b15a9aade2`;
  - оба подписаны test regular (`Key ID 1d8521d0…`), `rpm-validator -p
    regular` — OK (warning пустой rpath).
- Эмулятор x86_64 (`audb --device emulator`, окно 360×800 логических /
  720×1600 физических): установлен RPM (`installed: true, verified: true`),
  permissions выданы; после запуска клавиатура видна в фокусе композера;
  свайп вниз по клавиатуре `360 600→790` (логические) скрывает её, через
  1 с и 3 с клавиатура остаётся скрытой (курсор в поле/фокус сохранены);
  тап по тому же композеру снова показывает клавиатуру, `audb text "abc"`
  визуально вставляет текст; повторное скрытие → тап по фону (клавиатура
  не появляется) → тап по композеру → клавиатура показывается; открытие
  drawer (`Сессия`) → «Поиск сессий»: поле в фокусе, клавиатура есть,
  свайп скрывает и она не возвращается, тап по полю поиска снова
  показывает клавиатуру, `audb text "test"` отображается в поле.
- TrustPhone T1 (Aurora 5.2.2.140, aarch64, экран 720×1600): RPM
  `2.6.3-3.aarch64` установлен (`installed: true, verified: true`; первая
  попытка `audb package install` вернула SSH-таймаут, повторная — успешна),
  `current -> 2.6.3-3`, sha256 установленного бинарника
  `/opt/app/ru.lifeteo.opencode/current/bin/ru.lifeteo.opencode` =
  `7a20cd31…` совпал со сборкой; permissions `Internet`/`UserDirs`
  сохранены. Запуск: тап по композеру открывает клавиатуру (EN), свайп
  вниз `360 1200→1580` скрывает её (через 1 с и 3 с скрыта, фокус/курсор
  сохранены), тап по тому же полю возвращает клавиатуру, `audb text "ok"`
  вставляет текст; повторное скрытие → тап по фону (клавиатура скрыта) →
  тап по полю → клавиатура показана; в drawer «Поиск сессий» поле получает
  фокус с клавиатурой, свайп скрывает (не возвращается), тап по полю поиска
  возвращает клавиатуру. Приложение остановлено.
- Ограничения: проверены композер и поиск сессий (общий Rune-путь
  `text_input`/`field_tap` для всех редактируемых полей); terminal/secure-
  поле и MVK-T2101/5.1.6/armv7hl отдельно не перепроверялись; после
  проверки временные склады/логи/target-каталоги удалены, эмулятор
  остановлен, пакет `2.6.3-3` оставлен установленным на эмуляторе и T1.

## 5p. 2026-12-21: сборка и проверка v2.6.6 на эмуляторе и TrustPhone T1 (Compiled, RPM, Emulator, Device)

После синхронизации `avrora` с `v2.6.6` собраны и проверены RPM
`ru.lifeteo.opencode-2.6.6-1` для x86_64 и aarch64 (подпись test regular,
`rpm-validator -p regular` OK с warning пустого rpath). Сборка — штатным
`packaging/aurora/build.sh` x86_64 (нативно) и aarch64 (`cross`), форк Rune
`2ce10f6b44…`, `AURORA_BUILD_JOBS=12`, config-патч теперь на 23 прямые
Rune-зависимости; `opencode-cli` версии 2.6.6 скачан `fetch-cli.mjs`
(`opencode-cli.version` = `2.6.6`).

- **Артефакты x86_64:** бинарник после strip 236 377 984 байт (sha256
  `ef42ef65921e74e645370034768082ac6bfbc54c99b5a6c1b3de3b896b428e08`),
  `opencode-cli` 271 636 656 байт (sha256
  `5328c4344c275168580a3c44657079ecfa4edd5d63602cf98acd3aec76463134`,
  на хосте `--version` → `opencode v2.6.6`), RPM 225 735 606 байт (sha256
  `8a635559e8e61d398b13c63da75075b688271cc5237153d8e9b9fb7f4c09e3e8`).
- **Артефакты aarch64:** бинарник после strip 214 368 560 байт (sha256
  `9e2a609082e5e39c9076c2c676e7254651fd3f1868c4c04281aa329be4e785fe`),
  `opencode-cli` 265 145 336 байт (sha256
  `d5eb9afd279ce040003a899e31dbd872a8cd8c48af4310d259f771623f461712`),
  RPM 220 037 255 байт (sha256
  `cdc4a55b330bec9743e282c78efb96976be8d43cbcacc8b2fe6bdadd3be0ea8b`).
  ELF64 AArch64, `GLIBC max 2.35`, `main` экспортирован; CLI AArch64,
  `GLIBC max 2.17`. Оба RPM лежат в
  `packaging/aurora/.rpmbuild/RPMS/{x86_64,aarch64}/`.
- **Эмулятор AuroraOS-5.2.0.180 (x86_64, Emulator):** `audb package install`
  → `installed: true, verified: true`; `current -> 2.6.6-1`, старая
  `2.6.3-3` удалена APM, permissions `Internet`/`UserDirs` сохранены;
  sha256 установленных бинарника и CLI совпали со сборкой. Запуск через
  `audb` и **с иконки Home** открывает окно (360×800 логических, caption-
  кнопок нет); локальный сервер запущен из
  `/opt/app/ru.lifeteo.opencode/2.6.6-1/libexec/opencode-cli serve --service`,
  `GET /api/info` → 200 (`version: 2.6.6`, `hostname: AuroraEmul`),
  `/api/plugin` и `/api/project` → 200, staged-копии CLI
  (`~/.local/share/ru.lifeteo/opencode/rune-opencode/cli`) нет. Maliit:
  тап по композеру показывает клавиатуру (RU), `audb text "test"` вставляет
  текст; свайп вниз `180 600→180 780` (QMP-геометрия 360×800) скрывает её,
  через 1–5 с она не возвращается, фокус/курсор сохранены; тап по полю
  возвращает клавиатуру. Меню «≡» открывается, в логе нет `panic`; при
  старте была кратковременная `sidecar GUI plugin sync failed ... Connection
  refused` до готовности sidecar, затем API 200. Приложение и эмулятор
  остановлены.
- **TrustPhone T1 (Aurora 5.2.2.140, aarch64, Device):** `audb package
  install` → `installed: true, verified: true`; `current -> 2.6.6-1`,
  старая `2.6.3-3` удалена, permissions сохранены; sha256 установленных
  бинарника и CLI совпали со сборкой. Запуск через `audb`, повторный запуск
  после остановки и **с иконки** (поиск «OpenCode» в сетке приложений)
  открывают окно; верхняя зона выреза учтена (titlebar/меню ниже выреза),
  caption-кнопок нет. Локальный сервер — из
  `/opt/app/ru.lifeteo.opencode/2.6.6-1/libexec/opencode-cli serve --service`
  (`RSS` desktop ≈171 МБ, CLI ≈307 МБ), `/api/info` → 200 (`version:
  2.6.6`, `hostname: TrustPhoneT1`), `/api/plugin` и `/api/project` → 200,
  staged-копии CLI нет. Maliit: свайп по клавиатуре `360 1200→360 1580`
  скрывает её и она не возвращается через 3 с; тап по композеру
  (`360 1410`) показывает клавиатуру, `audb text "ok"` вставляет текст,
  Backspace очищает; тап «≡» (`68 122`) открывает меню ниже выреза.
  Приложение остановлено, устройство возвращено на домашний экран.
- **Ограничения:** функциональность провайдера, внешнего сервера/pairing,
  secure-IME, Export logs/OpenURI и MVK-T2101/armv7hl в этой проверке не
  перепроверялись;
  armv7hl по-прежнему не собирается после F8 (ошибка форка Rune
  `rune-staging/src/owned.rs:27`). Временные target-каталоги, `bin/`,
  `.aurora-build/`, логи и скриншоты удалены; пакет `2.6.6-1` оставлен
  установленным на эмуляторе и T1, эмулятор остановлен.

## 5q. 2026-12-21: SSH-плагин (встроенный OpenSSH) и `OpenURI` каталогов через `openDirectory`

Уровни: **Compiled + guardrails/Tested host**, **RPM x86_64/aarch64**
(подпись test regular, `rpm-validator -p regular` OK), **Emulator**
(AuroraOS-5.2.0.180, x86_64) и **Device** (TrustPhone T1, Aurora 5.2.2.140,
aarch64). armv7hl: собран и проверен только `ssh`-бинарь (полная RPM-сборка
armv7hl по-прежнему заблокирована известной ошибкой форка
`rune-staging/src/owned.rs:27` после F8).

### Причины и исправления

- **SSH-плагин.** Firejail-профиль приложения (`--private-bin=ru.lifeteo.opencode`)
  скрывает системный `/usr/bin/ssh`, поэтому плагин падал с
  `ssh: Permission denied (os error 13)` («OpenSSH не найден»). Добавлены:
  - `packaging/aurora/Dockerfile.ssh` — сборка OpenSSH portable `9.9p2` для
    x86_64/aarch64/armv7hl на Ubuntu 22.04 (GCC 12, glibc 2.35), tarball
    закреплён по sha256, `libcrypto`/`libz` статически
    (`-Wl,-Bstatic -lcrypto -lz -Wl,-Bdynamic`); проверка внутри образа
    (класс/машина ELF, NEEDED без libcrypto/libssl/libz/libstdc++, без
    RPATH/RUNPATH, GLIBC ≤ 2.35).
  - `packaging/aurora/build.sh`: для всех архитектур (включая x86_64)
    `build_ssh` собирает/пересобирает образ `opencode-aurora-ssh-<arch>`
    (`AURORA_SSH_REBUILD=1` или если `Dockerfile.ssh` новее), извлекает
    `/out/ssh` в `bin/<arch>/ssh` и проверяет ELF/NEEDED/GLIBC/GLIBCXX/RPATH;
    на x86_64 запускает `ssh -V`. Docker теперь требуется и для x86_64.
  - `rpm/ru.lifeteo.opencode.spec` (`Release: 2`): `ssh` (0755) в
    `%{_libexecdir}/ru.lifeteo.opencode/ssh` для всех архитектур (APM:
    `/opt/app/ru.lifeteo.opencode/<ver>/libexec/ssh`); `opencode-cli` остаётся
    только x86_64/aarch64.
  - `packages/desktop/apps/desktop/src/plugin_host/services/process.rs`:
    `resolve_program` на Linux+Авроре (`running_on_aurora()`) для bare `ssh`
    подставляет `<prefix>/libexec/ssh` (от `current_exe()`); `login_env()`
    может быть `None` в песочнице (`/bin/sh` скрыт), но подмена пути
    сохраняется (`base_env: login_env().map(...)`); при отсутствии файла —
    прежнее поведение, обычный Linux/Windows не затронуты.
  - Найденный при проверке на эмуляторе баг: первая версия правки делала
    `let env = login_env()?`, из-за `None` резолв терялся и снова запускался
    системный `ssh`; исправлено до финальной сборки.
- **`OpenURI` каталога.** Файловый менеджер T1
  (`/usr/share/ru.omp.filemanager/qml/ru.omp.filemanager.qml`) в `OpenURI`
  понимает собственные URI `aurora-ru.omp.filemanager:openStorage[?path]` и
  `aurora-ru.omp.filemanager:openDirectory?<decoded path>`, а `file://` на
  каталог отвергает (`inode/directory`). В форке Rune (коммит `f3b348d6b6`,
  ветка `aurora`, запушен; пин в `opencode/aurora/Cargo.toml`, `Cargo.lock`,
  `packaging/aurora/build.sh` обновлён) `aurora_uri` (`rune-shell/src/
  open_path/freedesktop.rs`) для каталога и для `Reveal` (включая reveal
  файла → родительский каталог) формирует
  `aurora-ru.omp.filemanager:openDirectory?<percent-encoded absolute path>`;
  `Open` файла остаётся `file://`. Тесты `path_uri_tests` — 5 passed,
  `aurora_intent` — 6 passed, `cargo check -p rune-shell --features
  dbus,desktop-shell` OK, `scripts/file-size.sh` errors 0. Схема не описана в
  `aurora-docs`, подтверждена на T1 и эмпирически через `InvokeIntent`.

### Сборка и артефакты

- `./build.sh x86_64`: `ssh` 4 816 656 байт (sha256
  `dae9b84b5d85efaffccd041d52eca3a67f88135e16433b235220a0d7bcd10053`,
  `OpenSSH_9.9p2, OpenSSL 3.0.2`, NEEDED только `libc.so.6`, GLIBC max 2.34);
  main-бинарник после strip 236 372 736 байт (sha256
  `18bd9ac0ed48570fdf2e53bdb895d684398ac7b31356d6385bd9129480dacf23`);
  RPM `ru.lifeteo.opencode-2.6.6-2.x86_64.rpm` 227 759 576 байт (sha256
  `b16fb0a763d322bebfdf9dac89b718c894655a5526e06abf77ad556f5a13f468`).
- `./build.sh aarch64`: `ssh` 4 446 664 байт (sha256
  `edd088ff3ae08164c59d28c7c817afd7886bc0d061c6305f80e51f40c76722f9`,
  NEEDED `libc.so.6`/`ld-linux-aarch64.so.1`, GLIBC max 2.34); main-бинарник
  после strip 214 421 808 байт (sha256
  `d87ed7296632b101e8c12e8605592c8eb858a140e430e82d74406281952c1368`);
  `opencode-cli` без изменений (sha256 `d5eb9afd…`); RPM
  `ru.lifeteo.opencode-2.6.6-2.aarch64.rpm` 221 963 197 байт (sha256
  `cfb50358ad882a8cec95cd9739b390bb4d472343b19591c1598e674debdb85c3`).
- armv7hl: образ `opencode-aurora-ssh-armv7hl` собран, `/out/ssh` 2 672 436
  байт, ELF32 ARM EABI5 hard-float, NEEDED `libc.so.6`/`ld-linux-armhf.so.3`,
  GLIBC max 2.34; полный armv7hl RPM не пересобирался (известный блокер
  `rune-staging`).

### Проверка на эмуляторе (Emulator x86_64)

- Установка/переустановка 2.6.6-2 (APM не переустанавливает тот же NEVR,
  выполнены uninstall + install + `permission grant --all-requested
  --disable-prompt` — после переустановки диалог разрешений, выданы
  `Internet`/`UserDirs`), sha256 установленных main/`ssh` совпали;
  `ssh -V` из `/opt/app/.../libexec/ssh` — `OpenSSH_9.9p2, OpenSSL 3.0.2`.
- SSH-плагин: Settings › Серверы › «+» → «Добавить SSH-сервер» →
  `defaultuser@127.0.0.1` → Askpass-диалог host key («Подключиться к
  127.0.0.1», ED25519 fingerprint) → «Доверять и подключиться» → в журнале
  `plugin ssh: [ssh] connect failed (connection): Warning: Permanently added
  '127.0.0.1' ... defaultuser@127.0.0.1: Permission denied (publickey)`.
  Ошибки `OpenSSH не найден`/`Permission denied (os error 13)` больше нет;
  bundled `ssh` реально запускается в firejail, `Askpass` работает.
- `OpenURI` каталогов на эмуляторе не проверить: в образе 5.2.0.180 нет
  файлового менеджера/intentresolver (как и раньше).

### Проверка на TrustPhone T1 (Device, Aurora 5.2.2.140)

- Установка 2.6.6-2 поверх 2.6.6-1: `installed: true, verified: true`,
  `changed: true`; sha256 main/`ssh` совпали с aarch64-сборкой;
  `/usr/libexec/ru.lifeteo.opencode/ssh` — symlink в
  `/opt/app/.../current/libexec/ssh`, запуск даёт `OpenSSH_9.9p2, OpenSSL
  3.0.2`; `opencode-cli` 2.6.6 без изменений.
- **`Export logs`/reveal:** Справка → «Экспортировать журналы…» создал
  `~/Downloads/opencode-debug-20261221T133030.zip` (28 260 байт) и
  auto-reveal открыл `~/Downloads` в `ru.omp.filemanager` (виден новый ZIP);
  ошибки `inode/directory` нет. Reveal файла идёт через
  `openDirectory`-URI родительского каталога.
- **SSH-плагин:** Settings › Серверы › «+» → «Добавить SSH-сервер» →
  `defaultuser@127.0.0.1` → Askpass host key dialog («Доверять и
  подключиться») → Askpass-запрос пароля `defaultuser@127.0.0.1's password:`.
  Плагин запускает bundled `ssh` внутри firejail, Askpass работает; вход не
  выполнялся (пароль стенда не вводился), диалог отменён, сервер не
  сохранён. `~/.ssh` пользователя в песочнице не whitelisted: `known_hosts`
  в домашнем `.ssh` не сохранился после остановки приложения (ключи/
  `known_hosts` из `~/.ssh` внутри песочницы недоступны/не переживают
  сессию) — ограничение зафиксировано ниже.

### Очистка

Тестовый ZIP в `~/Downloads` удалён, приложение/файловый менеджер на T1
остановлены, тестовый SSH-сервер не сохранён; на эмуляторе приложение
остановлено, пакет 2.6.6-2 оставлен установленным; эмулятор будет остановлен
по завершении сессии. Временные `target`-каталоги, скриншоты, логи и прочие
артефакты сборки удаляются по завершении задачи; итоговые RPM
`ru.lifeteo.opencode-2.6.6-2.{x86_64,aarch64}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`.

## 5r. 2026-12-21: версия и номер сборки в About и пометка неофициального форка (Compiled + guardrails, RPM, Emulator x86_64, Device T1)

Уровни: **Compiled + guardrails** (host), **RPM x86_64/aarch64**, **Emulator**
(AuroraOS-5.2.0.180, x86_64), **Device** (TrustPhone T1, Aurora 5.2.2.140,
aarch64).

### Причина и изменения

- В Settings › About показывалось `Версия 0.0.1`: страница берёт
  `build_version()` desktop-бинарника (`OPENCODE_RUNE_VERSION`, иначе
  `CARGO_PKG_VERSION` = `0.0.1`), а `packaging/aurora/build.sh` использовал
  `PRODUCT_VERSION` только для RPM/CLI и не передавал его в сборку desktop.
- `build.sh` экспортирует `OPENCODE_RUNE_VERSION="$PRODUCT_VERSION"` и
  `OPENCODE_RUNE_BUILD_NUMBER="$RPM_RELEASE"`; `Cross.toml` пропускает обе
  переменные для aarch64/armv7hl; `apps/desktop/build.rs` отслеживает
  `OPENCODE_RUNE_BUILD_NUMBER`; `updater::build_number()` возвращает номер
  сборки порта.
- `AboutInfo` (`features/settings/src/host/dto.rs`) получил `build_number` и
  `aurora_fork`; `dialogs/settings/split.rs` заполняет их из
  `updater::build_number()` и `dirs::running_on_aurora()` (fallback — пусто/
  false); `about.rs` показывает `Версия {version}-{build_number}` (сейчас
  `Версия 2.6.6-3`, без номера — прежний формат) и только на Авроре
  центрированную некликабельную строку «Неофициальный форк для ОС Аврора —
  неофициальная сборка от https://opencode.ai/» (EN: «Unofficial fork for
  Aurora OS — not an official build from https://opencode.ai/»); hash
  страницы About в `shell.rs` учитывает новые поля; строки
  `rune.settings.about.auroraFork` добавлены в `locales/rune/en.json` и
  `ru.json`. Обычный Linux/Windows/macOS/wasm строку не показывают.
- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release: 2` → `3`.

### Сборка и артефакты

- x86_64: main 236 039 808 байт, sha256
  `a2d53b11a707754d2172d8a4bcff9145f336fb32b14ff91280f7726821cabbaf`;
  RPM `ru.lifeteo.opencode-2.6.6-3.x86_64.rpm` 227 665 008 байт, sha256
  `115d8c5a320bf87705b3e3aeb5bc273c89b37a659de6dd47f6569846d9aca141`
  (после cross-сборки aarch64 пересобран `./build.sh x86_64` для сохранения
  обоих RPM; main sha256 не изменился и совпадает с установленным на
  эмуляторе).
- aarch64: main 214 671 664 байта, sha256
  `e8c02563ab5ffe99516f64ca2f8e42c02db7192322baacc331866b2bccb31454`;
  RPM `ru.lifeteo.opencode-2.6.6-3.aarch64.rpm` 222 067 903 байта, sha256
  `7a80816bdcfbdc260734f00acd0a70a71933a711afc16370e15860bcdde1d0f1`.
- Оба RPM подписаны test regular (`Key ID 1d8521d0…`), `rpm-validator -p
  regular` — OK (warning пустого rpath); `opencode-cli` в обоих —
  `opencode v2.6.6`.

### Emulator (x86_64)

- `audb --device emulator package install` → `installed: true, verified:
  true`, `rpm: 2.6.6-3`; sha256 установленного main совпал с собранным,
  `opencode-cli --version` → `opencode v2.6.6`.
- Запуск через `audb app launch` и с иконки Home (карточка OpenCode) открывает
  окно; однократно после обновления показано окно «Примечания к выпуску»,
  закрыто.
- Settings › «О нас»: `Версия 2.6.6-3`; под лицензией — строка
  «Неофициальный форк для ОС Аврора — неофициальная сборка от
  https://opencode.ai/» (в 3 строки, по центру). Тап по версии показывает
  «Скопировано»; глобальный clipboard эмулятора через `audb` недоступен.

### Device TrustPhone T1 (Aurora 5.2.2.140, aarch64)

- `audb --device phone package install` → `installed: true, verified: true`,
  `rpm: 2.6.6-3`; sha256 установленного main совпал с собранным,
  `opencode-cli --version` → `opencode v2.6.6`.
- Запуск через `audb` и с иконки (поиск «OpenCode» в сетке приложений, тап по
  иконке, PID 1866) открывает окно; после обновления показано «Примечания к
  выпуску», закрыто.
- Settings › «О нас»: `Версия 2.6.6-3` и та же строка о неофициальном форке.
  Тап по версии показывает «Скопировано»; в подсказке буфера Maliit
  отобразилось `Версия 2.6.6-3` (подтверждение скопированного значения).
- Логи приложения без `panic`; приложение остановлено, устройство возвращено
  на Home.

### Очистка

Временные `target`-каталоги (`aurora/target-desktop`,
`aurora/target-cross-aarch64`), `packaging/aurora/.aurora-build/`, `bin/`,
скриншоты и логи удалены; итоговые RPM
`ru.lifeteo.opencode-2.6.6-3.{x86_64,aarch64}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; эмулятор остановлен.

## 5s. 2026-12-21: платформа локального сервера на ОС Аврора (F10; Compiled/Tested host, RPM x86_64/aarch64, Device TrustPhone T1)

### Что реализовано

- `packages/util/src/aurora/`: `os-release.ts` (чистый парсер
  `/etc/os-release`), `platform.ts` + `host.node.ts`/`host.workerd.ts`
  (ленивый `runningOnAurora()`; workerd-заглушка через
  `imports.#aurora-host` без `node:fs`), `describe.ts` (подробное описание:
  `PRETTY_NAME [ID=auroraos; VERSION_ID=…; AURORA_BUILD=…;
  AURORA_FLAVOUR=…; linux <arch>; kernel <release>]`, маппинг
  `x64→x86_64`, `arm64→aarch64`, `ia32→i686`), `uri.ts` (percent-encoding
  как в Rune; файл — `file://`, каталог — `aurora-ru.omp.filemanager:openDirectory?…`),
  `dbus.ts` (Unix-сокет, SASL `EXTERNAL`, `InvokeIntent` `sa{sv}a{sv}` в
  `ru.omp.RuntimeManager` `/ru/omp/RuntimeManager/Intents1`
  `ru.omp.RuntimeManager.Intents1`, разбор `METHOD_RETURN`/`ERROR`, таймаут
  30 c), тесты `os-release/describe/uri/dbus.test.ts`.
- `packages/util/src/open.ts`: `openUrl`/`openPath` на Авроре вызывают
  `OpenURI`, при ошибке — best-effort fallback на `open`; вне Авроры прежний
  путь.
- `packages/core/src/instructions/builtins.ts` — `Platform:` через
  `describePlatform()`; `tool/plugin/shell.ts` — описание shell-тула через
  `currentAuroraOsDescription()`; `plugin/skill.ts` — `- OS:` подробной
  строкой; `plugin/provider/gitlab.ts` — `Aurora` в `User-Agent` на Авроре;
  `packages/tui/src/util/system.ts` + `packages/tui/test/util/system.test.ts`
  — `describeOS()` возвращает подробную строку на Авроре.
- `packages/cli/src/aurora/updater.ts` (+ тест): на Авроре `inspect` →
  `update check skipped` (`reason: "aurora-package"`), `check` →
  `unavailable`, `method`/`removal` → `undefined`,
  `latest`/`managed`/`upgrade`/`install`/`apply` → ошибка; `services/updater.ts`
  и ранние guard’ы `commands/handlers/{upgrade.ts,uninstall.ts}` не
  скачивают/не удаляют файлы (сообщения про APM/RPM
  `ru.lifeteo.opencode`; явный `--method curl` также блокируется).
- `packaging/aurora/build-cli.sh` (сборка CLI из форка, проверка Bun 1.4.4
  до реальной сборки, но cache hit — до требования Bun; кэш по версии +
  git rev + dirty-sha256 diff/untracked), `build.sh` (по умолчанию локальный
  CLI; `AURORA_CLI_DIR` и явный `AURORA_CLI_FETCH=1` сохранены),
  `rpm/ru.lifeteo.opencode.spec` (`Release: 4`), README (локальная сборка,
  `BUN_BIN`/`AURORA_CLI_FETCH`, headless `--skip-web-ui`).

### Проверки host

- `packages/util`: `bun test` — 23 pass (5 файлов, включая реальный Unix-сокет
  D-Bus и URI), `bun typecheck` — OK.
- `packages/core`: 167 pass / 6 skip (5 затронутых файлов; с `env -u
  BASH_ENV`, т.к. `BASH_ENV` агентской оболочки подмешивает Android PATH в
  тест `ripgrep`), typecheck OK.
- `packages/cli`: 65 pass / 5 skip (4 файла updater/upgrade), typecheck OK;
  `packages/tui`: 1 pass, typecheck OK; корневой `bun run check` — lint без
  ошибок, turbo typecheck 35/35.
- `bash -n packaging/aurora/build.sh packaging/aurora/build-cli.sh` — OK.
- Независимое ревью: blocker/major нет; исправлены minor (cache hit до
  проверки Bun в `build-cli.sh`; отклонение пустого пути в
  `auroraOpenPathUri` + тест). Устройство выявило и исправило расхождение
  `linux arm64` → `linux aarch64` (маппинг `process.arch`), добавлен тест.

### Сборка и артефакты

- CLI из форка (`build-cli.sh`, `--skip-web-ui`, `OPENCODE_VERSION=2.6.6`,
  `OPENCODE_CHANNEL=latest`):
  - x86_64 (linux-x64-baseline): ELF64 X86-64, GLIBC max 2.17,
    `opencode v2.6.6`, 250 378 416 байт, sha256
    `c18810daac0f87afec2cbad2cccc1df816278958de5aea82f346bb06309ef04d`;
  - aarch64 (linux-arm64): ELF64 AArch64, интерпретатор
    `/lib/ld-linux-aarch64.so.1`, GLIBC max 2.17, 243 846 136 байт,
    sha256 `9c42d2710a6b8e3655d57957631da81a9997a234fd036610a65e0771f6c006ed`;
  - повторный запуск — `cache hit` для обеих архитектур.
- RPM `ru.lifeteo.opencode-2.6.6-4.{x86_64,aarch64}.rpm` собраны PSDK
  `rpmbuild`, подписаны test regular (Key ID `1d8521d0…`), `rpm-validator -p
  regular` — OK (warning пустого rpath):
  - x86_64: 206 408 095 байт, sha256
    `f6a90c4ddafc357ff54aeb550aff4102ae37dc604c1ebc15fdf7aa2f57c7cfe7`;
  - aarch64: 200 811 924 байта, sha256
    `9f4477b3e55813ecfdbd702df57476a18f4f67e9d591a008020718e4055b8748`.
- main desktop после strip: x86_64 236 039 808 байт (sha256
  `15ed6f51848a8e9c6d64593e2a0609344de6145ff6af6ac577bc65f17a02b79b`),
  aarch64 214 671 664 байта (sha256
  `9192c08d0bcccfd8c7f43551c73b054638a5c7451c066314f192a549dfe44ad5`),
  не менялись между пересборками (менялся только CLI).

### Device TrustPhone T1 (Aurora 5.2.2.140, aarch64)

- `audb --device phone package install` aarch64 RPM → `installed: true,
  verified: true`, `rpm: 2.6.6-4`; sha256 установленных
  `/opt/app/ru.lifeteo.opencode/2.6.6-4/libexec/opencode-cli` (9c42d271…)
  и `.../bin/ru.lifeteo.opencode` (9192c08d…) совпали со сборкой.
- `opencode-cli --version` → `opencode v2.6.6`; локальный сервер запущен из
  `/opt/app/ru.lifeteo.opencode/2.6.6-4/libexec/opencode-cli serve --service`;
  `/api/info` → HTTP 200 (`version: 2.6.6`, `hostname: TrustPhoneT1`).
- Новая сессия (`POST /api/session`) + `GET
  /api/experimental/session/<id>/context/raw?includePrompt=true`:
  `Platform: Aurora 5.2.2.140 (Khabarovsk) [ID=auroraos; VERSION_ID=5.2.2.140;
  AURORA_BUILD=140; AURORA_FLAVOUR=release; linux aarch64; kernel 4.14.186]`
  (после исправления маппинга arch); тестовая сессия удалена (`204`).
- `opencode-cli upgrade`, `opencode-cli upgrade --method curl`,
  `opencode-cli uninstall --dry-run`: код 1, сообщения про APM/RPM
  `ru.lifeteo.opencode`, без скачивания/удаления файлов.
- Примечание: uninstall/install через APM сбрасывает данные приложения и
  разрешения; для теста `audb permission grant ru.lifeteo.opencode Internet
  UserDirs --disable-prompt` (штатный первый запуск показывает диалог
  разрешений). Эмулятор x86_64 был недоступен (`audb` broken pipe /
  `audb emulator status` требует emulator) — x86_64 RPM проверен только
  сборкой/подписью/валидацией на хосте. `OpenURI` на устройстве не
  воспроизведён end-to-end (нужен провайдер/TTY); на хосте проверены
  реальные байты D-Bus/URI unit-тестами.

### Очистка

Временные `aurora/target-desktop`, `aurora/target-cross-aarch64`,
`packaging/aurora/.aurora-build/`, `packaging/aurora/bin/`,
`packages/cli/dist/`, временные копии RPM/Bun в `/tmp` и логи удалены;
итоговые RPM `ru.lifeteo.opencode-2.6.6-4.{x86_64,aarch64}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; приложение остановлено, устройство
возвращено на Home; коммит не выполнялся.

## 5t. 2026-12-21: клавиатура Maliit поднимает UI через `keyboard_inset` (Compiled/Tested host, RPM x86_64/aarch64/armv7hl, Emulator x86_64, Device T1)

**Уровень проверки: Compiled + Tested (host), RPM x86_64/aarch64/armv7hl
(подпись `test regular`, `rpm-validator -p regular` — OK), Emulator
(AuroraOS-5.2.0.180, x86_64), Device (TrustPhone T1, Aurora 5.2.2.140,
aarch64). MVK-T2101/5.1.6/armv7hl на устройстве не проверялся.**

### Причина и реализация

- **Симптом:** при показе экранной клавиатуры Maliit поле ввода в чате (и
  нижние элементы других форм/диалогов) скрывалось под клавиатурой:
  `updateInputMethodArea` в `rune-window` декодировался и игнорировался,
  `Cx::keyboard_inset()` оставался `0`, а окно Авроры не сжимается
  композитором. Документация Авроры (`aurora-docs` 5.2.x,
  `guides/keyboard/keyboard`) подтверждает, что у приложений область окна
  уменьшается при показе клавиатуры; Qt `QInputMethod::keyboardRectangle` —
  геометрия клавиатуры в координатах окна.
- **Форк Rune (`rune-aurora`, ветка `aurora`, коммиты
  `974933c79f`/`615a9196e5`/`1902e4a27c`):**
  - `maliit/client.rs` декодирует `updateInputMethodArea(x,y,w,h)` в
    `InputEvent::Area`; `machine.rs` хранит область только у
    `Active`+`PanelState::Shown`, эмитит `Effect::KeyboardArea` при
    изменении и сбрасывает её на `Hide`, деактивации, `ActivationLost`,
    `Disconnected`, смене цели; поздняя `Area` при скрытой панели
    игнорируется.
  - `state.rs`/`window/state.rs`: `drain_maliit` принимает `Some` только
    при совпадении `maliit_target`, `has_focus()` и `ime_allowed`, `None`
    применяет всегда; при смерти воркера очищает области всех окон;
    `should_clear_maliit_target` не затирает новую цель при `Disabled`
    старого окна; `remove_seat_focus`/`set_qt_visibility` сбрасывают
    область при потере фокуса. `keyboard_inset_from_area` поддерживает
    оба формата Maliit: оконный прямоугольник с `y>0` (эмулятор 5.2.0:
    `(0,1129,720,471)` → 471 pt) и height-only `(0,0,w,h)` (T1 5.2.2:
    `(0,0,720,536)` → 536 pt); скрытие `(0,0,0,0)`/`None` → 0.
  - `Window::ime_keyboard_inset` (`WindowBackend` по умолчанию `0.0`;
    Wayland/X11-изоляция, без `wayland-full` — `0.0`) отдаёт нижнюю
    вставку в логических точках окна.
  - `crates/rune-host/src/window/linux/aurora_keyboard.rs` +
    `about_to_wait_in_turn` (только Linux + `running_on_aurora()`):
    `sync_aurora_keyboard_inset` при изменении вызывает
    `RuntimeCore::animate_keyboard_inset(inset, 0.18, EaseOut)`
    (dirty/caret-follow и снэп при Reduce Motion внутри рантайма) и
    запрашивает redraw; при пропавшем окне сбрасывает вставку в 0.
  - `1902e4a27c` (`rune-staging/src/owned.rs`): `OwnedBuffer` на native —
    `#[repr(transparent)]` над `rune_gpu::Buffer` без `Option`
    (`Option`/`Drop` только на `wasm32`), снят провал
    `const assert!(size_of::<OwnedBuffer>() == size_of::<rune_gpu::Buffer>())`
    на 32-битном ARM после F8 — armv7hl RPM снова собирается.
  - Changelog форка: `2026-12-21-aurora-maliit-keyboard-inset.md`,
    `2026-12-21-owned-buffer-armv7-size.md`; пин `rev` в
    `opencode/aurora/Cargo.toml`/`Cargo.lock` и
    `packaging/aurora/build.sh` обновлён на `1902e4a27c…`.
- **Проверки host:** `cargo test -p rune-window --lib --features
  wayland,wayland-dlopen` — **161 passed**; `cargo check -p rune-window
  --features wayland-core` — OK; `cargo check -p rune-host --lib` — OK;
  `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen` —
  без новых замечаний; `cargo clippy -p rune-host --lib -- -A
  clippy::let-underscore-must-use` — без новых замечаний (исходный
  `platform/aurora_safe_area.rs:162` падает на `-D let-underscore-must-use`
  и не относится к diff); `scripts/file-size.sh`/`folder-shape.sh` —
  errors 0; `cargo check -p opencode-desktop` в `packages/desktop` — OK;
  `scripts/guardrails.sh` — 14/14 passed; `bash -n
  packaging/aurora/build.sh`, `git diff --check` — чисто. `cargo check -p
  rune-host --tests` по-прежнему падает на пре-существующих несовпадениях
  тестовых фич апстрима (не связаны с diff).
- **Ревью:** два раунда независимого ревью (закрыты: поздняя `Area` при
  скрытой панели, фильтрация по focus/target/`ime_allowed`, очистка всех
  окон при смерти воркера, сброс при `onscreen_visibility`, dirty-путь
  `animate_keyboard_inset`, гонка `Disabled` старого окна при target
  switch, cfg-импорты `wayland-core`, тесты/комментарии), затем короткое
  ревью дельты height-only `updateInputMethodArea` — OK.

### Сборка и артефакты (Release 8)

- RPM `ru.lifeteo.opencode-2.6.6-8` (signed `test regular`, Key ID
  `1d8521d0…`, `rpm-validator -p regular` — OK, warning пустого rpath):
  - x86_64: 206 425 548 байт, sha256
    `f7190888a1b47813ff456c1fefe80db2f0a03f4b366544330b8f0dbfa65537c5`;
    бинарник 236 139 776 байт, sha256
    `c5fe272ba6564ab28aae7d7fb62d4683045a33c9fd2c8785bffed60f4d82a9d4`;
  - aarch64: 200 776 640 байт, sha256
    `28476872fc62bda71f49e5e68468ba68de079cc0d36c7f653cf1bd059d958955`;
    бинарник 214 708 528 байт, sha256
    `399b5a73d47ce31fa3a1b11595048952b924f6979a80be727a7303578f2f2382`;
  - armv7hl: 93 532 277 байт, sha256
    `1b60b3598529acbaa3255205093270d949e40f9cfa260cbff2cb6a316b96148b`;
    бинарник 206 298 684 байт, sha256
    `3cf00e2e27975dcfa9394ca2c5abeae4f562383278135c8a67dd5f3e1747c3d3`.
- RPM-сборка: x86_64 — нативная (кэш `AURORA_DESKTOP_TARGET_DIR`),
  aarch64/armv7hl — `cross`; для x86_64/aarch64 `AURORA_CLI_DIR` указывал на
  готовый `opencode-cli` 2.6.6 (Bun 1.4.4 на хосте отсутствовал; CLI не
  менялся); armv7hl — без CLI. Временные target-каталоги и логи сборки
  удалены после проверки.

### Emulator (AuroraOS-5.2.0.180, x86_64)

- Установлен `2.6.6-8.x86_64.rpm` (`installed: true, verified: true`),
  приложение запущено; композер с введённым `kb` находится над клавиатурой
  (X11/Wayland-окно 720×1600, UI 2×); тап по содержимому скрывает
  клавиатуру — композер возвращается к нижнему краю; повторный тап по
  композеру снова показывает клавиатуру и поднимает поле ввода. Ввод
  (`audb text "kb"`) отображается в поле над клавиатурой.

### Device TrustPhone T1 (Aurora 5.2.2.140, aarch64)

- Установлен `2.6.6-8.aarch64.rpm` (`installed: true, verified: true`);
  `current -> 2.6.6-8`, sha256 установленного
  `/opt/app/ru.lifeteo.opencode/current/bin/ru.lifeteo.opencode` =
  `399b5a73…` совпал со сборкой; разрешения `Internet`/`UserDirs` выданы.
- Запуск через `audb`: чат открывается, тап по композеру показывает
  клавиатуру Maliit (RU), при этом поле ввода и кнопки отправки/модели
  остаются видимыми над клавиатурой; `audb text "kb"` вводит текст в поле;
  тап по содержимому скрывает клавиатуру — композер возвращается вниз;
  повторный тап по композеру снова показывает клавиатуру и поднимает поле.
  На T1 Maliit `updateInputMethodArea(0,0,720,536)` (height-only) —
  обработан; на эмуляторе `(0,1129,720,471)` — обработан.
- Ограничение: MVK-T2101 (5.1.6/armv7hl) не проверялся (нет связи с
  устройством); диалоги/поиск используют тот же `keyboard_inset` в
  `opencode_ui`/Rune, отдельный сценарий диалога «Добавить сервер» с
  клавиатурой в этой сессии не перепроверялся (в §5i футер диалога уходил
  под клавиатуру — теперь должен подниматься тем же механизмом).

### Очистка

Временные target-каталоги `kb-target-*` в `~/.cache/opencode-kb` и `/tmp`,
скриншоты/логи `/tmp/.private/lifeteo/opencode/*`, `packaging/aurora/bin/`
и `.aurora-build/`, временные CLI-копии удалены; итоговые RPM
`2.6.6-8.{x86_64,aarch64,armv7hl}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; приложение на T1 и эмуляторе
остановлено, эмулятор остановлен, устройство возвращено на Home; на T1
установлен пакет `2.6.6-8`, разрешения выданы.

## 5u. MVK-T2101 (Aurora 5.1.6.110, armv7hl): Device-проверка Release 8 (2026-12-22)

**Уровень проверки: Device** (MVK-T2101, Aurora 5.1.6.110, userspace
`armv7hl` при ядре `aarch64`, экран 1200×2000, `theme_pixel_ratio=1`,
`audb --device mvk` по SSH: `audb-agent`/root SSH на устройстве нет).
Код и RPM в этой сессии не пересобирались: взят существующий
`ru.lifeteo.opencode-2.6.6-8.armv7hl.rpm` (бинарник sha256
`3cf00e2e…`), с него снята подпись `test regular` и он подписан
developer-сертификатом `lifteo.ru` (Key ID `680aef80…`; тестовый
`regular` на 5.1.6 отозван), `rpm-validator -p regular` — OK (только
warning пустого rpath). Установлен через APM (`installed: true,
verified: true`), sha256 установленного
`/opt/app/ru.lifeteo.opencode/2.6.6-8/bin/ru.lifeteo.opencode`
совпал; в пакете нет `opencode-cli` (armv7hl) и есть symlink
`/usr/libexec/ru.lifeteo.opencode/ssh` → `.../libexec/ssh`.

Наблюдение: прямой запуск (и `--inspect-socket <path>` в whitelisted
каталоге данных — live `snap`/`tree`/`input` без скриншотов `audb`),
запуск через RuntimeManager и воспроизведённый firejail-профиль
(`/proc/<pid>/cmdline`), плюс реальный touch через `/dev/input/event3`
(protocol B). Headless `--snap` на MVK недоступен: в образе нет
GPU/Vulkan, а devtools-снимок требует GPU-адаптер (`no GPU adapter`).

### Проверено на устройстве

- **Первый запуск/разрешения:** `audb app launch` показал системный
  `lipstick-windowprompt` (`PermissionPrompt.qml`); тап по «Accept»
  реальным touch выдал `GetGrantedPermissions 100000 ru.lifeteo.opencode`
  → `['Internet', 'UserDirs']`, `GetShowPrompt` → `0`. Повторные
  `audb app stop/launch` запускаются без диалога; приложение работает
  под `firejail --private-bin=ru.lifeteo.opencode ... --profile=
  /etc/sailjail/permissions/{Internet,UserDirs,Base}.permission`.
  В `mountinfo`: `~/Documents`, `~/Downloads`, `~/Music`, `~/Pictures`,
  `~/Public`, `~/Videos`, `~/.local/share/ru.lifeteo/opencode`,
  `~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode` —
  `rw,nosuid,nodev,noexec`; `/opt/app/ru.lifeteo.opencode/2.6.6-8` —
  `rw,nosuid,nodev,noatime`; `~/.ssh` не примонтирован.
- **Окно/рендер (F4):** Wayland globals: `wl_compositor`, `wl_shm`,
  `qt_surface_extension`, `qt_windowmanager`, `wl_seat`, `wl_output`,
  `wl_shell`, `qt_touch_extension`; `xdg_wm_base` отсутствует.
  `wl_output.geometry(0,0,144,240)`, `mode(1200,2000,60000)`,
  `scale(1)`; `wl_shell_surface.set_toplevel()`,
  `set_title("OpenCode Dev")`, `set_class("ai.opencode.desktop.local")`;
  `qt_extended_surface.set_content_orientation_mask(1)`,
  `update_generic_property("STATUSBAR_VISIBLE", "false")`,
  `onscreen_visibility(5)`; `wl_shm_pool.create_buffer(…, 1200, 2000,
  4800, 0)`. `RUNE_AURORA_SAFE_AREA cutout_height=none width=0 x=0 y=0
  window_scale=1.0 safe_area=[0.00, 0.00, 0.00, 0.00] source=none
  error=cutout_area/height unset` (на 5.1.6 `cutout_area` не задан —
  safe area 0); viewport live-tree `[600×1000]`, `scale 2.0`,
  `text_scale 2.0`; в `system.json` (`Export logs`):
  `displays=[{1200,2000,scale:1.0}]`, `windowScale=2.0`, `windowCount=1`,
  `renderer.cpuFirstNeedsGpu=null`, `gpuReady=false`, `arch=arm`.
  Процесс: `VmRSS` ≈ 138–157 МБ, 20–27 потоков; в `/proc/<pid>/maps`
  только `libwayland-client.so.0.21.0`, `libxkbcommon.so.0.0.0`,
  без `libvulkan`/`libEGL`/`libGLES`; в логах нет `no GPU`/`needs the
  GPU`/`panic`; строка `text rendering: default draws as
  WindfoilChromium: This renderer can't build the outline shader…`
  подтверждает CPU-фоллбэк SlugText, текст в live-снимках читаемый.
  No-server экран (`No OpenCode server found`, `Retry`, `Add server`,
  `Disable local server`) отрисован корректно, кнопки в пределах
  окна; `state/opencode/service.json` в данных приложения отсутствует
  (локального CLI/sidecar на armv7hl нет).
- **Второе окно:** `File → New Window` в том же процессе открыло
  второе полноэкранное окно (в `windows` два ключа; оба 600×1000 pt,
  `snap` 1200×2000; потоки 21→32, RSS 142→175 МБ, два
  `memfd:rune-frame`). `File → Close Window` во втором окне закрыл
  его (осталась одна запись, RSS 155 МБ, 26 потоков); после закрытия
  `privateTopmostWindowProcessId` стал `0` (системный экран/переключатель
  задач), реальные touch до оставшегося окна не доходили — как и на T1
  (§5h), визуально экран задач не проверялся.
- **UI/меню/About:** hamburger → `File` (`New Session`, `Settings`,
  `New Window`, `Close Window`, `Quit`), `Help` (`OpenCode
  Documentation`, `Support Forum`, `Export Logs…`, `Check for
  Updates…`, `Share Feedback`, `Report a Bug`). `Settings` открывается
  (`Back to app`, поиск, секции Preferences/Appearance/…/Server/
  Pairing/About). `About`: `Version 2.6.6-8` и строка
  `Unofficial fork for Aurora OS — not an official build from
  https://opencode.ai/`; тап по версии показывает `Copied` (тултип).
  Заголовок окна — `OpenCode Dev` (release-сборка порта).
- **Clipboard в UI:** в поле `Pairing link` диалога «Add server»
  введено `abc123`, `Ctrl+A`/`Ctrl+C`/`Backspace`/`Ctrl+V` (через
  input-события inspect) — поле восстановило `abc123`. Внешняя
  вставка из другого приложения (Notes) на MVK не проверялась.
- **Внешний сервер (armv7hl работает без локального CLI):** на хосте
  поднят `opencode-cli 2.6.6 serve --hostname 0.0.0.0 --port 4096` с
  временным паролем (`192.168.2.12`, проверка с MVK прошла: curl
  `/api/info` → `Unauthorized` без пароля). Pairing-ссылка
  (`POST /api/pair` → `/auth/connect/<code>`) из диалога «Add server»
  добавила сервер `192.168.2.12:4096`: строка с зелёной точкой,
  `servers.json` (экспортный, из ZIP `Export logs`) —
  `remote/http/healthy`, `version: 2.6.6`.
  Режим «Use password»: `http://192.168.2.12:4096` + 24-символьный
  пароль, имя `HostPW` — сервер добавлен и healthy; поле пароля
  рисует точки (24 bullets в `snap`). Меню сервера (`Edit`,
  `Terminal shell`, `Hide`, `Remove…`); `Remove…` → подтверждение
  `Remove 192.168.2.12:4096?` → `Remove` удалил сервер (остался
  `This computer`). При остановке хостового сервера точка стала
  красной, после повторного запуска — снова зелёной (опрос health
  не мгновенный: переходы наблюдались с задержкой ~15–35 с).
  Меню `Add SSH server`/`Add server` на странице Server работает;
  в песочнице внешний сервер тоже подключается (в `ss` на хосте —
  установленные TCP-соединения `192.168.2.45 → 192.168.2.12:4096`).
- **TLS:** самоподписанный сертификат (`socat OPENSSL-LISTEN:4443` →
  `opencode-cli:4096`) с MVK `curl` отвергнут (exit 60), в приложении
  `https://192.168.2.12:4443` + пароль → alert `Could not connect to
  server`. Доверие через OS root store на MVK не проверялось: добавить
  CA в `/etc/pki/ca-trust/...` без root SSH нельзя.
- **Pairing QR-плагин:** `Settings → Pairing` показывает `Pair a
  device`/`Remote access`/`Keep screen active`; `Pair device` на
  armv7hl не создаёт QR: `plugin pairing: [pairing] service command
  failed: get remote: opencode: No such file or directory (os error
  2)`, в диалоге `Could not set up remote access.` (`Use an address`/
  `Try again`). Это следствие отсутствия bundled CLI на armv7hl.
- **Export logs / OpenURI:** `Help → Export Logs…` создал
  `~/Downloads/opencode-debug-20261222T042100.zip` (8 304 байта,
  10 файлов: `perf.json`, `perf/rune-perf-v1.json`, `system.json`,
  `settings.json`, `plugins.json`, `servers.json`, `browser.json`,
  `crash.json`, `updater.json`, `manifest.json`; файла
  `server-1/opencode.log` нет — локального CLI на armv7hl нет);
  тост `Logs exported` + путь + `Open containing folder`. И
  auto-reveal, и кнопка тоста вызывают `reveal_path`, но на 5.1.6
  `ru.omp.RuntimeManager.Error.HandlerNotFound` (файловый менеджер
  `ru.omp.filemanager` в системе есть, но обработчик
  `openDirectory`/OpenURI не зарегистрирован); `inode/directory`
  ошибки нет, ZIP создаётся. В песочнице `Export logs` также создал
  ZIP (`…043542.zip`, 8 464 байта) в `~/Downloads`.
- **SSH-плагин (встроенный OpenSSH):** `/usr/libexec/ru.lifeteo.opencode/ssh`
  (`OpenSSH_9.9p2, OpenSSL 3.0.2`) работает на armv7hl; в `Settings →
  Server → Add SSH server`: `defaultuser@127.0.0.1` → Askpass-диалог
  host key `Connect to 127.0.0.1` (ED25519 SHA256
  `iJVcoGKcZ6xVTFQft1GJIX2Rh+8poJQAxmHDJufrIfs`) → `Trust and
  connect` → Askpass-запрос `defaultuser@127.0.0.1's password:`.
  Проверено и при прямом запуске (создался
  `/opt/app/.../libexec/ssh -T -o RemoteCommand=none -o RequestTTY=no
  -o PermitLocalCommand=no -o ControlMaster=auto …`), и в
  firejail-профиле: в песочнице `known_hosts` вне `~/.ssh` не изменился
  (sha256 до/после совпал; `~/.ssh` внутри не примонтирован), после
  `Cancel` ssh-процесс завершился, сервер не сохранён. Полный
  SSH-вход/туннель/`ControlMaster`/bootstrap не проверялись (пароль
  `defaultuser` не вводился).
- **Maliit IME и `keyboard_inset` (Release 8) на 5.1.6:** поток
  `rune-maliit-ime` создаётся при фокусе. Реальный touch по полю
  `Pairing link`/`Server address` открывает Maliit; `window-body`
  сжимается 1000→740 pt (inset 260 pt = 520 px; Maliit 5.1.6
  `jolla-keyboard.qml` строит оконный прямоугольник с верхом
  `y = screenHeight - columnHeight = 1480` и `height = 520` при экране
  2000 px (ширина по `inputItems.width`) — обработан
  `keyboard_inset_from_area`), диалог `dialog-server` поднимается
  `347.5→163.5/217.5 pt`, футер `dialog-server-footer` остаётся видимым
  до `y=576.5 < 740` (ранее в §5i/§5t футер уходил под клавиатуру —
  на MVK не воспроизводится). Нажатие реальной клавиши Maliit `q`
  (физические 65,1636) вставило `q` в поле `Server address` и `q`-bullet
  в secure-поле `Password`; `Backspace` (1105,1844) удалил символ
  (`abc123`→`''`, bullet→placeholder). Свайп вниз по клавиатуре
  (600,1600→600,1950) скрыл её (`window-body` 740→1000), фокус и
  текст сохранились; повторный тап по полю снова показал её (740).
  То же проверено в поле поиска Settings (`q` → `Backspace`) и в
  песочнице (firejail-профиль): `dialog-server`/`window-body 740`,
  secure-поле с bullet, `snap` подтверждает отсутствие перекрытия.
- **F9 secure-IME:** поле `Password` (`secure=True`) в режиме
  «Use password»; Maliit показывается при фокусе; реальный ввод `q` →
  1 bullet, `Backspace` → пусто/placeholder; `inspect input type`
  24-символьного пароля → 24 bullets (в `snap`), далее сервер
  успешно добавлен. Курсорный прямоугольник для secure-поля
  по-прежнему не публикуется (ограничение §5i).

### Не проверено / ограничения

- Полный SSH-вход, `ControlMaster`, `-L`-туннель и Askpass-пароль
  (нужны учётные данные) — как и на T1.
- Создание/открытие live-сессии у провайдера (нужен провайдер),
  публичный DNS/интернет, сканирование pairing QR другим устройством
  и OpenTunnel — на MVK не проверялись; QR-плагин на armv7hl не
  работает без `opencode` CLI (см. выше).
- TLS через OS root store — нужен root для установки CA в
  `/etc/pki/ca-trust`; проверен только отказ самоподписанного TLS.
- `ElementShader`/`NativeSurface`/`Effect` (office-engine) на MVK не
  воспроизводились; подтверждены CPU-only запуск, отсутствие GPU-библиотек,
  SlugText CPU-фоллбэк и текст в live-снимках.
- Запуск тапом по иконке Home не автоматизирован (нет `audb-agent`/
  скриншотов); после закрытия второго окна экран задач/Home визуально не
  проверялся (только `topmost=0` и отсутствие доставки touch).
- Внешняя вставка из другого приложения в OpenCode (Notes) на MVK не
  проверялась; in-app copy/paste проверен.
- APM после `package uninstall` оставил пустой root-owned каталог
  `/usr/libexec/ru.lifeteo.opencode` (symlink `ssh` и остальное удалены);
  удалить его без root нельзя.

### Очистка

Приложение остановлено, `audb package uninstall ru.lifeteo.opencode` →
`uninstalled: true`; удалены `~/.local/share/ru.lifeteo/opencode`,
`~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode`,
созданный при прямом запуске `~/.ssh/known_hosts`, три тестовых ZIP в
`~/Downloads`, `/tmp/mvk_inspect.py`, `/tmp/mvk_touch.py`, сокет/логи и
снимки на устройстве; `privateTopmostWindowProcessId` → `(0,)` (Home).
На хосте остановлены `opencode-cli` и `socat`, удалены временный
`mvk-check`-каталог, подписанная копия RPM и локальные временные файлы;
исходные RPM в `packaging/aurora/.rpmbuild/RPMS/` не менялись. Коммит
не выполнялся.

## 5v. 2026-12-22: payload RPM переведён на zstd (Release 9)

**Уровень: host (PSDK `rpmbuild`/`rpm-validator`, пересборка payload
существующих бинарников Release 8); дополнительно на реальном устройстве
MVK-T2101 (Aurora 5.1.6.110, armv7hl) проверено чтение и распаковка
zstd-payload через `rpm2cpio` (это не установка пакета и не уровень Device).
Полная сборка бинарника, подпись и установка Release 9 не выполнялись.**

### Причина и изменения

- RPM Release 8 armv7hl занимал 93 532 277 байт (89,2 МиБ) при payload
  gzip -9; распакованное содержимое — 208 974 860 байт, из которых
  206 298 684 байта (98,7%) — stripped-бинарник `ru.lifeteo.opencode`
  (`.text` 144,8 МБ, `.rodata` 39,6 МБ), поэтому замена только формата
  сжатия даёт основной эффект без изменения кода и фич.
- `packaging/aurora/build.sh`: в `RPM_MACROS` добавлен
  `--define "_binary_payload w19T0.zstdio"` (zstd-19 вместо штатного gzip).
  `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release` поднят
  `8` → `9`.
- Обновлены `packaging/aurora/README.md`, `AURORA_PLAN.md`,
  `AURORA_FORK.md`, `AURORA_HISTORY.md`.

### Проверки

- PSDK `rpmbuild 4.16.1.3`, `_binary_payload w19T0.zstdio`: у подписанного
  `test regular` RPM `PAYLOADCOMPRESSOR=zstd`, `PAYLOADFLAGS=19T0`, размер
  69 684 359 байт (−25,5% от 93 532 277), `SIZE` — те же 208 974 860 байт;
  содержимое совпало побайтно (sha256 бинарника `3cf00e2e…`, `ssh`
  `2b8e164f…`).
- `rpm-validator -p regular` (PSDK): код `0`, единственное предупреждение —
  `[rpath] The rpath in binary is empty`.
- PSDK `rpm 4.16.1.3` установил zstd-RPM в чистый `--root`;
  `rpmlib(PayloadIsZstd) <= 5.4.18-1` удовлетворяется.
- MVK-T2101 (rpm 4.16.1.3): подписанный zstd-RPM прочитан и полностью
  распакован через `/usr/bin/rpm2cpio`; sha256 cpio-потока совпал с PSDK
  (`dc7afcd6…`). На устройстве `ldd /usr/bin/rpm2cpio` показывает
  `librpmio.so.9` и `libzstd.so.1`, `/usr/bin/zstd` и `unzstd`
  отсутствуют; отдельный CLI `zstd` не запускался. APM-установка zstd-RPM
  на MVK не выполнялась — для неё нужен RPM, подписанный
  developer-сертификатом `lifteo.ru`.
- Для сравнения проверен xz (`w6T0.xzdio`): 61 038 411 байт (−34,7%),
  PSDK-валидатор и устройство читают его штатно; на хосте `rpm-validator`
  вызывает системный `/usr/bin/rpm2cpio` 4.13, который ошибочно читает
  подписанный xz-RPM (`cpio: преждевременный конец файла` при коде `0`), а
  с `rpm2cpio` из PSDK валидация проходит. Выбран zstd как не требующий
  обходов на хосте.

### Ограничения

- Release 9 не собирался полной `build.sh` (binaries/подпись/установка);
  проверен только payload на бинарниках Release 8. Временные файлы и
  тестовые RPM удалены; на планшете остаётся установленный `2.6.6-8`
  (developer-сертификат; переустановлен после очистки §5u), в этой проверке
  пакет не менялся.

## 5w. 2026-12-22: подсказка о недоступности локального сервера на armv7hl

**Уровень: Compiled + guardrails (host); RPM Release 9 собран/подписан/
провалидирован и установлен на эмулятор x86_64 и MVK-T2101 (armv7hl),
приложения запущены; визуальная проверка баннера на экране не выполнялась.**

### Причина

На MVK-T2101 (Aurora 5.1.6.110, armv7hl) в `ru.lifeteo.opencode` нет
`opencode-cli`: Bun 1.4.4 не собирает single-file CLI для 32-битного ARM,
поэтому локальный сервер «This computer» не запускается — ограничение
зафиксировано в §5u и §6. Пользователь видел только недоступный локальный
сервер без явного объяснения, почему он не работает.

### Изменения

- `apps/desktop/src/workspace/servers/mod.rs`:
  `local_server_unavailable()` возвращает `true` только при
  `target_arch = "arm"`, `running_on_aurora()` и наличии слота локального
  сервера (`has_local_server_slot()`).
- `features/settings/src/host.rs`, `apps/desktop/src/dialogs/settings/mod.rs`:
  метод `SettingsHost::local_server_unavailable()` (дефолт `false`) и его
  переопределение для `App`.
- `features/settings/src/pages/servers.rs`: баннер
  `settings-local-server-unavailable` в начале страницы Settings → Servers
  (предупреждение + объяснение); single/multi-раскладки и строка
  «This computer» не меняются.
- `crates/opencode-i18n/locales/rune/{en,ru}.json`:
  `rune.settings.servers.localUnavailable.{title,description}`.
- Обычный Linux/Windows/macOS/wasm, эмулятор x86_64 и aarch64 не
  затрагиваются; возможность создать/включить локальный сервер остаётся.

### Проверки

- **Compiled:** `cd opencode/packages/desktop && cargo check -p opencode-desktop`
  — успешно.
- **Guardrails:** `bash scripts/guardrails.sh` — `ok (14/14 passed)`,
  включая `tables-check` (i18n) и `text-clip`.
- **UI:** визуально на устройстве/эмуляторе не проверялся (нет
  `audb-agent`/скриншота на MVK). Собран RPM Release 9 с этим изменением
  (`x86_64` — test regular, `armv7hl` — developer-сертификат `lifteo.ru`,
  `rpm-validator -p regular` OK), установлен на эмулятор AuroraOS-5.2.0.180
  (x86_64) и MVK-T2101 (Aurora 5.1.6.110, armv7hl), приложения запущены и
  оставлены установленными; `aurora.pkg` — `2.6.6-9`, sha256 desktop
  совпали со сборками (`d1e1bb8d…` x86_64, `c281b7ad…` armv7hl), бинарник
  armv7hl содержит строки баннера RU/EN. Коммит не выполнялся.

## 6. Ограничения и блокеры

- **MCP `aurora-docs`:** в начале сессии работал, затем отвечал
  `Сессия не найдена или истекла`, позже восстановлен. Сверено (версия
  5.2.0): `Internet`/`UserDirs` (`desktop_requirements`, `user_data`,
  `security_profiles`), пути `/usr/libexec/<пакет>/*` и
  `/usr/share/<пакет>/*` (`rpm_requirements` §«Пути файлов»),
  `rpm_validator`. Доступ к произвольным подкаталогам `~` вне стандартных
  пользовательских каталогов песочницей не даётся. В продолжение 2026-12-20
  MCP доступен (5.2.0); поиск по внутренним Qt-свойствам
  (`BACKGROUND_VISIBLE`, `set_window_flags`, `STATUSBAR_VISIBLE`,
  `qt_surface_extension`) результатов не дал.
- Локальный сервер/`opencode-cli` 2.6.6 работает в песочнице на эмуляторе
  x86_64 (см. §5b, §5i) и на TrustPhone T1/aarch64 (см. §5h); Bun CLI не
  собирается для armv7hl. На T1 `/home`/app data смонтированы `noexec` +
  IMA appraisal, поэтому код `sidecar/cli/` на Авроре запускает подписанный
  bundled CLI из `/opt/app/.../libexec/` напрямую (staged-копия не
  создаётся); суммарный RSS desktop+CLI на T1 ~0,4–0,6 ГБ (§5h). На MVK
  5.1.6/armv7hl CLI нет; проверено отсутствие `service.json`/`opencode-cli`
  и работа desktop с внешним сервером (§5u); в других песочницах не
  проверялось; эмулятор после правки `sidecar/cli/` перепроверен
  (§5i).
- **Внешний сервер:** pairing-ссылка, адрес+пароль, health-индикаторы,
  мультисервер/переключение проектов, отключение/включение локального
  сервера, удаление/переименование проверены на эмуляторе и T1 (§5i);
  secure-IME в поле пароля закрыт F9; в §5j проверены самоподписанный TLS
  (отвергается на T1), TLS через OS root store и имя хоста через
  `/etc/hosts` (эмулятор, зелёный health) и pairing QR-плагин (`Pair device`,
  QR, `Expires`, `Copy link`, `Remote access` на эмуляторе).
  Открыто/блокеры: SSH-плагин — в пакет встроен OpenSSH 9.9p2 `ssh`
  (`/usr/libexec/ru.lifeteo.opencode/ssh`), `process.rs` резолвит его на
  Linux+Авроре; на эмуляторе и T1 проверено до Askpass-диалогов host key и
  пароля (полный вход/туннель/`ControlMaster`/bootstrap сервера не
  проверялись; `~/.ssh` пользователя в песочнице не whitelisted —
  ключи/`known_hosts` из домашнего `.ssh` не используются/не сохраняются,
  возможен вход по паролю через Askpass или `-i` в доступном каталоге);
  `OpenURI` каталога на T1 закрыт 2026-12-21 (`Export logs` открывает
  `~/Downloads` через `aurora-ru.omp.filemanager:openDirectory?...`, §5q),
  выделить файл в каталоге `OpenURI` по-прежнему не умеет; создание/открытие
  новой сессии на внешнем сервере
  (нужен провайдер) и публичный DNS/интернет не проверялись; сквозной
  OpenTunnel/сканирование QR другим устройством не проверялись; на
  MVK/armv7hl (§5u) проверены pairing-ссылка, адрес+пароль, health,
  удаление сервера и отказ самоподписанного TLS; не проверялись pairing
  QR-плагин (на armv7hl нет `opencode` CLI — ошибка `opencode: No such
  file or directory`), TLS через OS root store (нужен root) и создание
  сессии у провайдера; в других песочницах не проверялось.
- Геометрия/масштаб окна (F4) проверены на эмуляторе x86_64 (§5a),
  TrustPhone T1/aarch64 (§5h) и MVK-T2101/armv7hl (§5u): на MVK окно
  1200×2000 (viewport 600×1000 pt, UI 2×, `wl_shell` +
  `qt_surface_extension`, `STATUSBAR_VISIBLE=false`, safe area 0 без
  `cutout_area`), второе окно полноэкранное в том же процессе (закрытие
  возвращает `topmost=0`), in-app copy/paste и About проверены; copy/paste
  в UI и внешняя вставка подтверждены (§5f, §5h); на T1 один раз
  наблюдался чёрный экран после закрытия/тапа по карточке окна (§5h);
  остаются другие песочницы.
- F5 Maliit IME работает на эмуляторе x86_64 (§5c), TrustPhone
  T1/aarch64 (§5h) и MVK-T2101/5.1.6 (§5u): показ/скрытие по фокусу,
  commitString, Backspace, `keyboard_inset` (на 5.1.6 Maliit шлёт оконный
  прямоугольник с `y=1480`, `height=520` → inset 260 pt; диалог «Add server»,
  его футер, поиск Settings и secure-поле F9 проверены, свайп вниз скрывает
  клавиатуру, тап по полю возвращает); остаются другие песочницы,
  preedit/замена диапазонов, `imInitiatedHide`/`activationLostEvent` на
  устройстве. Невидимый текст prompt-поля исправлен в §5d; `reveal`
  `Export logs` на эмуляторе доходит до RuntimeManager через `OpenURI`
  (§5e), на T1 2026-12-21 открывает `~/Downloads` в файловом менеджере через
  `openDirectory` (§5q; ранее была ошибка `inode/directory`, §5h), а на
  MVK 5.1.6 ZIP создаётся, но `reveal_path` даёт
  `ru.omp.RuntimeManager.Error.HandlerNotFound` (§5u); перенос кнопок
  no-server проверен host-снимком 360×800 и в live-диалоге эмулятора
  2026-12-20.
- Реальные триггеры: `ElementShader` проверен плагином, `SlugText`
  воспроизведён и закрыт CPU-only фоллбэком (2026-12-20, §5e);
  `NativeSurface` воспроизведён в переходном `render_tier=None`
  (`--renderer gpu --scene browser`, широкий layout, §5f); `Effect`
  воспроизведён 2026-12-20 в release-сборке с office-engine `0.5.1-11`
  (`Only` → `cpu_first.degraded_paint` без `needs_gpu`, `Auto/gpu` →
  `notes.cpu_first.needs_gpu=Effect`, элемент `office-page-0`, §5g; egg
  по-прежнему требует GPU-кадр); F2/F3 покрыты unit-тестами Rune и
  существующими degraded-render тестами.
- Целевая платформа порта — только ОС Аврора (`AGENTS.md` §1): Windows-only
  тест `win32/handover_tests.rs` не компилировался/не запускался — вне объёма
  порта, Windows-стенд не требуется; другие нецелевые платформы не
  собираются и не блокируют порт.
- armv7hl-реальный desktop собран 2026-12-20 (§5j: `build.sh armv7hl`,
  `Dockerfile.armv7hl`, `Cross.toml`, `terminal/build.rs` → arm-linux-gnueabihf,
  форк `6a3472cc` `rune-media-surface` arm32; RPM без `opencode-cli` и
  валидирован; ELF32/ARM/hard-float/GLIBC 2.35/`main`/без `libatomic`).
  После F8 сборка armv7hl была снова разблокирована 2026-12-21 (§5t:
  `OwnedBuffer` `1902e4a27c`, RPM `2.6.6-8.armv7hl` собран/подписан/
  провалидирован). **MVK-T2101** (5.1.6/armv7hl) проверен 2026-12-22
  (§5u): RPM Release 8 подписан developer-сертификатом и установлен,
  Device-проверки F4/F5/F9/SSH/внешнего сервера пройдены; TrustPhone T1
  (5.2.2/aarch64) проверен на уровне Device (§5h, §5t). Следующая сборка —
  Release 9 с payload zstd-19 (§5v).
- Форк Rune F5 (Maliit) закоммичен `baca8d1e` и запушен в ветку `aurora`
  (docs-коммит `868ca7c5`); правки 2026-12-20 (OpenURI-интенты `8059394c`,
  CPU-only Slug-фоллбэк `c9cb91c9`, фикс `wl_shell configure` `77f537d6`,
  secure-IME F9 `b23ef826`, armv7hl `rune-media-surface` `6a3472cc`, docs)
  запушены; пин `AURORA_RUNE_FORK_REV`/`rev` на 2026-12-20 был поднят на
  `6a3472cc…` (позже F8 — `dd132fe741…`, §5l) в
  `opencode/aurora/Cargo.toml`/`Cargo.lock` и `packaging/aurora/build.sh`.
- Форк Rune опубликован: [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
  ветка `aurora`, закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8`
  (F1–F7, F9, правки 2026-12-20 + armv7hl + F8: `upstream/dev`
  `cec2f02444` влит merge-коммитом `dd132fe741` + safe area
  `40ebe2d543`/`3ffeb932d9` + Maliit hide/tap `2ce10f6b44` +
  `openDirectory`-URI `f3b348d6b6` + keyboard inset
  `974933c79f`/`615a9196e5` + 32-bit `OwnedBuffer` `1902e4a27c`; запушена в
  `origin`).

## 7. Замечания ревью 2026-12-19 (зафиксированы)

- **Исправлено:** спекулятивный GPU-prewarm на Авроре (`warm.rs` →
  `resolve_effective`; на эмуляторе исчезло `rune: no GPU...` без env);
  `warn_missing_cpu_boot` с учётом Aurora-дефолта; независимость
  `dispatch_env_tests` от ОС хоста; нормализация относительного
  `AURORA_DESKTOP_TARGET_DIR`.
- **Исправлено/решается:** `Permissions=Internet` добавлен и сверен с
  `aurora-docs` 5.2.0; в §5b добавлены `UserDirs`, XDG-пути песочницы и
  локальный сервер; остаются произвольные подкаталоги `~` и устройство.
- **Закрыто/вне объёма:** `NativeSurface` воспроизведён 2026-12-20 (§5f);
  `Effect` воспроизведён в release-сборке с office-engine `0.5.1-11` (§5g);
  `ElementShader` и `SlugText` закрыты (§5e); Windows-only
  `win32/handover_tests.rs` не компилировался/не запускался — нецелевая
  платформа, вне объёма порта (`AGENTS.md` §1); `cpu_first_tests.rs`
  (997/1000) и стилистическая заметка к `trim_matches` закрыты 2026-12-20
  (Aurora-тесты вынесены в `cpu_first_aurora_tests.rs`, 939 строк;
  `trim_matches(['"', '\''])`; `cfg_attr` в `rune-core/src/env.rs` починил
  `wasm_target_tests`), там же добавлена фоновая очистка legacy-стадий CLI на
  Авроре (`cli.rs`, 800/800 строк); armv7hl-реальный desktop собран 2026-12-20
  (§5j, MVK-T2101 не проверялся); форк опубликован (F1/F4 выполнены).
- **Ревью 2026-12-20 (§5e):** major про переводы `GpuJob::Failed` в
  `fail_gpu` (без `note_outlines_unavailable`) исправлен; `InvokeIntent`
  использует `call_message_with_options` и не декодирует тело ответа;
  зафиксированы ограничения: процесс-глобальный `OUTLINES`, best-effort
  reveal (ошибка в stderr, не в UI), `OpenURI` открывает URI каталога, а не
  выделяет файл; фактическое открытие на устройстве не проверено.
- **F4-ревью:** blocker'ов нет; учтены замечания: прогрев детекта Авроры в
  `set_linux_display`, комментарий про будущий `wl_output.scale>=2`, фиксация
  ограничений (все окна на экран, скрытый статусбар, устройства не проверены).
- **Ревью §5b (2026-12-19):** исправлены blocker (зависимость общего кода
  от `rune::env::running_on_aurora` форка → локальный детект по
  `/etc/os-release`, host-`cargo check` с апстрим-пином прошёл) и замечания
  major/minor: `opencode-cli.version` в пакете (в `/usr/share/<пакет>/` из-за
  валидатора), порядок `apply_aurora_child_env` до `apply_service_overrides`,
  учёт `RUNE_DIRS_ROOT`, вырезание `XDG_*` из saved-env на Авроре, ограничение
  `prefix/libexec` Авророй; документация/реестр отличий обновлены.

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
- Сверка 2026-12-19 (§5b, через MCP `aurora-docs`, версия 5.2.0):
  `doc/5.2.0/software_development/reference/user_data`,
  `doc/5.2.0/software_development/guidelines/rpm_requirements/desktop_requirements`,
  `doc/5.2.0/software_development/guidelines/rpm_requirements` (§«Пути файлов»:
  `/usr/libexec/<пакет>/*`, `/usr/share/<пакет>/*`),
  `doc/5.2.0/software_development/guidelines/rpm_requirements/spec_requirements`,
  `doc/5.2.0/software_development/guidelines/security_profiles`,
  `doc/5.2.0/sdk/app_development/work/sandbox`,
  `doc/5.2.0/sdk/tools/rpm_validator`.
- `aurora-docs` MCP (2026-12-19, версии 5.2.0/5.2.2):
  `doc/5.2.2/sdk/app_development/work/launch/device`,
  `doc/5.2.2/sdk/app_development/work/launch/developer_mode`,
  `doc/5.2.2/software_development/guides/keyboard/keyboard`,
  `doc/5.2.2/platform/architecture/peripherals/usb`; протокола Maliit в
  документации нет.
- Сверка 2026-12-20 (§5e, через MCP `aurora-docs`, версия 5.2.0):
  `doc/5.2.0/software_development/reference/system_utils/runtime_manager/library/standard_intents`
  (интент `OpenURI`: открывает URI из `uri`, для `file://` проверяет право
  чтения, значение не возвращает); интерфейс
  `ru.omp.RuntimeManager.Intents1.InvokeIntent` (`sa{sv}a{sv}`) и
  `requestData["uri"]` сверены с `client_api` и референсом
  `yamusic-rs/aurora/src/sys.rs`.
- Поиск 2026-12-20 (продолжение, MCP `aurora-docs`, версия 5.2.0):
  `search` по `буфер обмена clipboard`, `BACKGROUND_VISIBLE`,
  `set_window_flags`, `STATUSBAR_VISIBLE`, `qt_surface_extension` и
  `search_code` по `set_window_flags`/`BACKGROUND_VISIBLE` — внутренние
  Qt Wayland свойства в документации не описаны (для clipboard найден
  только QML `Clipboard`/Qt `QClipboard`); решения по этим свойствам не
  принимались.
- Протокол Maliit: `/tmp/maliit-framework` (upstream `maliit/framework`,
  `dbus_interfaces/*.xml`, `connection/*.cpp`, `input-context/minputcontext.cpp`)
  и эмпирический probe-клиент на эмуляторе (Python ctypes `libdbus-1`):
  адрес `org.maliit.server` → `/org/maliit/server/address` →
  `org.maliit.Server.Address.address` =
  `unix:path=/run/user/100000/maliit-server/dbus-socket,guid=…`;
  `activateContext()`→`updateWidgetInformation`→`showInputMethod()`;
  `hideInputMethod()`; `updateWidgetInformation({"focusState":false}, true)`;
  `commitString(s,0,0,-1)`; `keyEvent(i,i,i,s,b,i,y)`.
- Сверка 2026-12-20 (продолжение, §5h, `aurora-docs` 5.2.2):
  `doc/5.2.2/software_development/guides/vulkan_api` (Vulkan API появился с
  5.2, поддержка зависит от устройства; на 5.1 Vulkan нет),
  `doc/5.2.2/platform/architecture/graphics` (Qt/Wayland/Lipstick, GLES/EGL,
  LLVMpipe), `doc/5.2.2/software_development/guides/keyboard/keyboard`
  (Silica/Qt-клавиатура; протокол Maliit в документации не описан),
  `doc/5.2.2/sdk/app_development/work/launch/device` (удалённое соединение
  и SSH), `doc/5.2.2/sdk/app_development/build` (Build Tools для aarch64),
  `doc/5.2.2/sdk/app_development/work/sandbox` и `user_data` (песочница,
  whitelisted-каталоги). Документации IMA/noexec для app data и Maliit
  протокола нет — факты с устройства: `/proc/cmdline`
  (`ima_appraise=enforce`), `mount`, `getfattr security.ima/security.appid`,
  `/etc/sailjail/permissions`, `/proc/<pid>/mountinfo`.
- Исходники `opencode/packages/desktop`, `opencode/packaging/aurora/`,
  форк `https://github.com/danilvoe/rune.git` (локальный клон `rune-aurora/`, ветка `aurora`;
  включая `crates/rune-host/src/window/cpu_first.rs`,
  `crates/rune-host/src/render/warm.rs`,
  `crates/rune-host/src/window/cpu_first/feature_warn.rs`).
- Локальные референсы: `photocraft/docs/aurora-port.md`,
  `yamusic-rs/aurora/README.md`.
