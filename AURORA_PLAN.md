# AURORA_PLAN — план портирования OpenCode (Rune) на ОС Аврора

Обновлено: 2026-12-20. Рабочая ветка — `avrora` в `opencode/`.
Статус: **M0 — done** (MVP Rune на эмуляторе и устройстве); **M1 — выполнен
в объёме эмулятора x86_64** (остаются устройство/armv7hl/aarch64, Maliit на
устройстве, Maliit на устройстве, проверка OpenURI на устройстве):
реальный `opencode-desktop` собран из
`packages/desktop` и проверен на эмуляторе AuroraOS-5.2.0.180 (x86_64),
NeedsGpu-скан сцен выполнен, форк Rune дополнен F2/F3/F4 (окно 720×1600,
UI 2×, `qt_surface_extension`); 2026-12-19 добавлены `Permissions=
Internet;UserDirs`, перенаправление XDG-путей в whitelisted-каталоги
песочницы и встроенный `opencode-cli` 2.6.3 (локальный сервер в live-режиме
на эмуляторе), F5 Maliit IME (форк `baca8d1e`, сборка/проверка
на эмуляторе), `Export logs` в `~/Downloads`, перенос кнопок no-server и
видимый текст prompt-композера (UI-фикс `.grow(0.0)`); 2026-12-20 проверены
copy/paste в UI (в приложении), live-диалог no-server, реальный триггер
`ElementShader` (плагин) и `SlugText` (исправлен фоллбэк на CPU-only в
форке); `reveal` `Export logs` переведён на Aurora `OpenURI` в форке
(`aurora_intent`) и `harness-log`; в продолжение 2026-12-20 на эмуляторе
подтверждена внешняя вставка из буфера обмена (постоянный
`wl_data_source`-probe), воспроизведён реальный `NativeSurface` (переходный
`render_tier=None` при `--renderer gpu --scene browser`), измерены
CPU/память и `wl_shm`-слоты (2 из 3 заняты), проверено второе окно на
`wl_shell` (`File → Новое окно`); реальный `Effect` воспроизведён
2026-12-20 в release x86_64 с compile-time `OPENCODE_OFFICE_ENGINE_SOURCE`/
`TRUST` и реальным office-engine `0.5.1-11` (`Only` → `degraded_paint`;
`Auto/gpu` → `needs_gpu=Effect`; egg по-прежнему требует GPU). Форк
[https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
ветка `aurora`, закреплённая ревизия `060c7caff9fbdfeffa1469702dfec713bd363206`
(F1–F5 и правки 2026-12-20 — `8059394c`/`c9cb91c9`, docs `060c7caf`;
Compiled + Tested host; `avrora` запушена в `origin`, `aurora` — в форк).
Устройство в сессии 2026-12-19 не проверялось: попытка подключить
TrustPhone T1 (USB IP 192.168.2.15) не удалась — после DHCP устройство не
отвечало на ARP/ICMP, SSH был недоступен; подробности — `AURORA_HISTORY.md`,
`docs/aurora-desktop.md`.

## Цель этапа M0 (спайк)

Ответить на вопрос: работает ли фреймворк Rune на ОС Аврора вообще, и можно
ли собрать минимальный GUI-MVP, который открывает окно, рисует интерфейс и
принимает ввод. Уровни проверки по согласованию с оператором: **Emulator**
(эмулятор AuroraOS-5.2.0.180, x86_64) и **Device** (MVK-T2101, Aurora
5.1.6.110, armv7hl).

## Что выяснено (2026-12-18)

1. Оконный слой Rune (`rune-window`/`rune-wayland`) — первый-party Wayland,
   требующий `xdg_wm_base`. В композиторе Авроры (Lipstick/QtWayland) его
   нет: есть `wl_shell` v1 (и на устройстве/эмуляторе — по референсам
   PhotoCraft/yamusic). Нужен аддитивный fallback на `wl_shell`.
2. GPU-слой Rune на Linux — только прямой Vulkan (wgpu/hal/naga удалены,
   фича `gles` — no-op). На Авроре 5.1 Vulkan нет; на 5.2 Vulkan API есть
   (документация 5.2.0), но наличие рабочего ICD на конкретном образе не
   проверялось. Для спайка выбран гарантированный CPU-путь Rune
   (`CpuFirst::Only`, `cpu-boot`) с выводом кадров через `wl_shm`.
3. Минимальные фичи Rune для CPU-окна: `default-features = false` +
   `cpu-boot`, `text-full`, `embedded-sans`. Граф — pure Rust, без C/C++;
   в рантайме dlopen `libwayland-client.so.0` (обязательно) и
   `libxkbcommon.so.0` (клавиатура), Vulkan не загружается. Сборка под
   x86_64 нативная, `GLIBC <= 2.38`, `GLIBCXX` не требуется.
4. Упаковка: RPM 4.16 из Platform SDK, подпись `regular`-сертификатом
   (`rpmsign-external`), `rpm-validator -p regular`, установка через APM
   (`audb package install`) — рабочий путь для эмулятора. На MVK-T2101
   (Aurora 5.1.6.110) тестовый `regular` Key ID `1d8521d0…` отозван
   (`revocation.conf`), поэтому для устройства нужна подпись
   developer-сертификатом (`lifteo.ru`, `Subgroup: regular`).
5. Реальное устройство MVK-T2101: ядро `aarch64`, но userspace 32-битный
   (`armv7hl`, `LONG_BIT=32`), glibc 2.38, libstdc++ 6.0.30, экран 1200×2000,
   `libwayland-client.so.0.21.0`, `libxkbcommon.so.0`, Vulkan нет. Сборка —
   `cross` + `opencode/aurora/Dockerfile.armv7hl` (Ubuntu 22.04/GCC 12,
   glibc 2.35: штатный образ cross 0.2.5 на Ubuntu 16.04 не линкует
   `gettid`/`memfd_create`).

## Сделано в M0

- [x] Разведка Rune: минимальные фичи CPU-сборки, ограничения `CpuNeedsGpu`,
      точки патча Wayland-бэкенда.
- [x] Форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (ветка `aurora` от
      `e0f37acc7267`): аддитивный `wl_shell` + `qt_surface_extension` fallback.
- [x] MVP-крейт `opencode/aurora` (`CpuFirst::Only`, окно, текст, кнопка-счётчик).
- [x] Упаковка `opencode/packaging/aurora`: spec, `.desktop`, иконки, `build.sh`.
- [x] Проверка на эмуляторе AuroraOS-5.2.0.180: RPM собран/подписан/валидирован,
      установлен, окно открылось, тапы меняют `Taps: N`, логи идут в journald,
      запуск с иконки работает, процесс без Vulkan/EGL (CPU-only).
- [x] Device-проверка на MVK-T2101 (Aurora 5.1.6.110, armv7hl): cross-сборка
      `build.sh armv7hl` (Cross.toml + Dockerfile.armv7hl), RPM подписан
      developer-сертификатом и прошёл валидатор, установлен через APM
      (`installed/verified`), запуск через RuntimeManager (firejail) и прямой
      запуск открывают topmost-окно; три касания через `/dev/input/event3`
      дали `RUNE_AURORA_MVP_TAP 1/2/3`; `VmRSS` ≈ 30 МБ, Vulkan/EGL/GLES не
      загружены; пакет и временные файлы после проверки удалены. Подробности —
      `AURORA_HISTORY.md`, `docs/aurora-mvp.md`.

## Сделано в M1 (2026-12-19)

**Текущий прогресс:** M1 в объёме эмулятора x86_64 закрыт — сборка
`opencode-desktop`, NeedsGpu-скан 367 сцен, F1 (форк/ветка/пин), F2/F3
(CPU-деградация + Aurora Auto→Only и prewarm), F4 (окно 720×1600, UI 2×,
`qt_surface_extension`, in-window меню/ввод), F5 Maliit IME,
`Permissions=Internet;UserDirs`, XDG-пути песочницы, встроенный
`opencode-cli` 2.6.3/локальный сервер, `Export logs`, видимый prompt-
композер (фикс `editor_frame` в `session-view`), RPM/подпись/валидация,
запуск через RuntimeManager/иконку. На 2026-12-20 (продолжение, см. M1+
ниже) закрыты copy/paste/внешняя вставка, `ElementShader`, `SlugText`,
`NativeSurface` и реальный `Effect` (release-сборка с office-engine
`0.5.1-11`, см. M1+ ниже); открыты F6
(armv7hl/aarch64/устройство/Windows-тест), F7 (гигиена).

- [x] **Сборка реального `opencode-desktop` (x86_64, host):**
      `packaging/aurora/build.sh` для x86_64 собирает `packages/desktop`
      (`release-quick`, дефолтные фичи, тулчейн 1.99.1) через config-патч
      Cargo в `.aurora-build/` (`[patch."https://github.com/anomalyco/rune"]`
      на 19 прямых git-зависимостей Rune + `lockfile-path` на копию
      upstream `Cargo.lock`); `packages/desktop/Cargo.toml`/`Cargo.lock` не
      менялись. Холодная сборка 8 мин 03 с (пересборка с git-пином форка —
      5 мин 56 с; 16 CPU, `-j8`, target ~3,4 ГБ);
      `crates/terminal/build.rs` тянет Zig 0.17/Ghostty. Бинарник
      286 058 920 байт (x86_64 ELF PIE, `GLIBC max 2.35`, `NEEDED` только
      `libgcc_s`/`libm`/`libc`/`ld-linux`, `main` экспортирован); RPM
      100 123 611 байт, подписан test regular, `rpm-validator -p regular` OK
      (warning пустой rpath). armv7hl-ветка `build.sh` по-прежнему собирает
      MVP-крейт `opencode/aurora` cross-ом.
- [x] **NeedsGpu-скан на эмуляторе (до F2/F3):** прогон 367 сцен
      `--list-scenes` с `RUNE_CPU_FIRST=only RUNE_GPU_LOG=1 --renderer cpu
      --fixture ... --launch-trace` (2 воркера; 197 имён без `/` + 144 стори
      с `/` с санитизированными именами; 367 логов, 221 trace-JSON): 0
      `needs the GPU`, 0 `panic`, 0 `no GPU`; 0 марок
      `cpu_first.needs_gpu`/`cpu_first.degraded_paint`, notes пусты. Базовый
      UI/сцены на CPU идут без блокеров; статически потенциальные триггеры —
      `Effect` (Office pages/sheets и egg), `ElementShader` (плагины
      `ui.shader`), `SlugText` (при выборе Slug-сглаживания),
      `NativeSurface` (browser-pane уже переключается на CPU-пиксели в
      software-tier); `LayerMask`/`LinearBlend` не используются.
- [x] **F2/F3 в форке Rune (Compiled + Tested host; ветка `aurora`, ревизия
      `ce0e208a5208ce1375e5fcc551b8bf42ffc414cd`):**
      - F2 (`crates/rune-host/src/window/cpu_first.rs`): для
        `CpuFirst::Only` в `Waiting | Building` все `degradable` причины кроме
        `NativeSurface` (`Effect`, `ElementShader`, `LayerMask`,
        `LinearBlend`, косметика) → `PaintDegraded + StayOnCpu` на первом
        кадре и mid-session при `Policy::Automatic` и `Pinned`;
        `NativeSurface` и недеградируемые (`SlugText`, `OutlineGlyph`,
        `UnknownKind`, `Target`) эскалируют; `Auto`/`Gpu`/`Off`/
        `SoftwareDeferred`/`Failed`/`HandingOver` не менялись;
      - F3: `aurora_os_release()` (парсер `/etc/os-release`, `ID=auroraos`),
        `running_on_aurora()` (`OnceLock`, только `cfg(target_os = "linux")`),
        `resolve_with_aurora`/`resolve_effective`: при незаданном
        `RUNE_CPU_FIRST` и `CpuFirst::Auto` на Авроре → `Only`, иначе без
        изменений; `warm.rs` использует `resolve_effective` (на Авроре
        `Auto`+пустой env не запускает спекулятивный GPU-prewarm),
        `feature_warn.rs` учитывает Aurora-дефолт;
      - тесты: `cpu_first::tests` — 27 passed; `dispatch_env_tests` — 7
        passed, 1 ignored (child прошёл); `cargo check -p rune-host` OK;
        `cargo clippy -p rune-host --lib` без новых замечаний в затронутых
        файлах; `scripts/file-size.sh` errors 0 (`cpu_first.rs` 799 строк,
        `cpu_first_tests.rs` 997); Windows-only `win32/handover_tests.rs`
        обновлён, но не компилировался/не запускался (проверен
        rustfmt-парсингом); changelog
        `rune-aurora/changelog/unreleased/2026-12-19-aurora-cpu-only.md`;
      - оговорки: реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI
        на эмуляторе не воспроизводились; F2 покрыт unit-тестами и
        существующими degraded-render тестами.
- [x] **Эмулятор после F2/F3 (финальный RPM):** `audb emulator package
      install` → `installed: true, verified: true`; установленный бинарник
      `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
      `/usr/bin/ru.lifeteo.opencode`), sha256
      `d446ad9c093007bfddba0d2bbfe2c46813b0a2a8ba18ba25e1ecd13986a8bbc0`;
      запуск через `audb app launch` и тапом по иконке Home открывает окно;
      процесс без `RUNE_CPU_FIRST`, в картах только
      `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
      библиотеки (нет `libvulkan`/`libEGL`/`libGLES`), `VmRSS` ≈ 143 580 кБ,
      `VmSize` ≈ 1 576 384 кБ, 17 потоков; после добавления `Permissions=Internet`
      первый запуск показал диалог разрешений («Интернет», «Уведомления»),
      после «Разрешить» окно открылось; в journal нет `rune: no GPU`/
      `needs the GPU`; live-режим без CLI показывает «Сервер OpenCode не
      найден»; прямой запуск с `--fixture ... --scene session --launch-trace`
      и `RUNE_GPU_LOG=1` рисует сцену без ошибок, marks только
      `cpu.side`/`frame.first.cpu`, notes пусты.
- [x] **F4 — окно 720×1600, UI 2×, `qt_surface_extension`, меню/ввод
      (Compiled + Tested host; Emulator x86_64; коммит форка `79bcdb16`):**
      probe-клиент на эмуляторе подтвердил `wl_output` 720×1600 `scale=1`,
      `set_toplevel` без configure, `set_fullscreen`/`set_maximized` →
      `configure(720,1600)`, `STATUSBAR_VISIBLE=false` (`[0,0,0,1,0,0]`)
      скрывает системный статусбар, `set_content_orientation_mask(1)`
      принимается. В форке: общий `rune-core::env` детект Авроры,
      `rune-host` `text_scale` 2.0 на Авроре без portal/GSettings (UI 2× через
      `effective_zoom`), `rune-window` в `wl_shell` на Авроре задаёт размер
      окна по наибольшему `wl_output` и шлёт portrait-orientation +
      `STATUSBAR_VISIBLE=false` до первого commit; xdg-ветка и обычный Linux
      не менялись. Проверки: rune-window 118 passed, `platform::text_scale`
      14 passed, `window::cpu_first::tests` 27 passed, `file-size.sh` errors 0.
      Сборка `opencode-desktop` с `79bcdb16` — 5 мин 37 с; бинарник
      286 049 784 байт (sha256
      `032b7673c54c71e84cdfea9999235f6194a4ec71e268befb90643a807e722bc7`),
      RPM 100 126 369 байт (sha256
      `dea8b7770ace415f98c72f039aca8555061f620783c7b183273bf7dc9d74ae63`),
      подписан test regular, валидатор OK. На эмуляторе: RPM установлен
      (`installed: true, verified: true`), запуск через RuntimeManager и с
      иконки Home — окно во весь экран 720×1600, UI 2× (layout 360×800 pt),
      статусбара-оверлея нет; WAYLAND_DEBUG: `set_content_orientation_mask(1)`,
      `update_generic_property("STATUSBAR_VISIBLE", array[6])`, буфер
      720×1600; тач (`wl_touch`) и in-window меню работают; `VmRSS` ≈ 144 892
      кБ, 15 потоков, только `libwayland-client`/`libxkbcommon`, без
      Vulkan/EGL/GLES; в journal нет `rune: no GPU`/`needs the GPU`/`panic`.
      Ограничения: live-диалог «Сервер OpenCode не найден» на 360 pt — текст
      третьей кнопки выходит за край диалога (UI opencode); copy/paste в UI не
      проверен (probe подтвердил `set_selection` + запрос data source);
      устройство 5.1.6/armv7hl/TrustPhone не проверялось; если
      `wl_output.scale>=2`, 2× text scale и scale окна перемножатся.

- [x] **Доступ к пользовательским каталогам и локальный сервер (Emulator
      x86_64, 2026-12-19):** `.desktop` получил `Permissions=Internet;UserDirs`
      (сверено с `aurora-docs` 5.2.0: `desktop_requirements`, `user_data`,
      `security_profiles`); XDG-корни на Авроре направлены в whitelisted
      `~/.local/share/ru.lifeteo/opencode`, `~/.config/ru.lifeteo/opencode`,
      `~/.cache/ru.lifeteo/opencode` (state — `.../state`), sidecar получает
      те же корни; в x86_64 RPM встроен `opencode-cli` 2.6.3 в
      `/usr/libexec/ru.lifeteo.opencode/` + версия в
      `/usr/share/ru.lifeteo.opencode/` (валидатор не пускает второй
      исполняемый файл в `/usr/bin`). На эмуляторе: `/api/plugin` → 200,
      `/api/project` создаёт `~/Documents/Проект по умолчанию`, данные и
      проект сохраняются после перезапуска; desktop `VmRSS` ≈ 155–160 МБ,
      `opencode-cli` ≈ 350–460 МБ; staged-копия CLI ~259 МБ в app data.
      Ограничения: Bun CLI только x86_64; `UserDirs` не открывает
      произвольные подкаталоги `~`; устройство не проверялось.

- [x] **F5 — Maliit IME и `Export logs` (Emulator x86_64, 2026-12-19):** в
      форке Rune (`rune-aurora`, ветка `aurora`, коммит `baca8d1e`; запушен)
      добавлены
      `rune-dbus::Connection::connect_peer_address` и Maliit-мост в
      `rune-window`: при `running_on_aurora() && text_input_manager.is_none()`
      ленивый поток `rune-maliit-ime` подключается к peer-D-Bus Maliit
      (адрес через session bus `org.maliit.server` либо напрямую
      `$XDG_RUNTIME_DIR/maliit-server/dbus-socket`), экспортирует
      `/com/meego/inputmethod/inputcontext` и маппит
      `activateContext`/`updateWidgetInformation`/`showInputMethod`/
      `hideInputMethod`/`reset`, `commitString`/`updatePreedit`/`keyEvent`
      в `WindowEvent::Ime`/`KeyboardInput`; явная машина состояний, pollable
      wake-каналы, тесты 129 passed в `rune-window`, 36 в `rune-dbus`, clippy
      чист; `cargo check` для wayland-core/wayland/без фич/x11 OK. На
      эмуляторе: клавиатура показывается/скрывается по фокусу, ввод
      `audb text "abc"` визуально появляется в поиске проектов, Backspace
      (`keyEvent`) удаляет символ; `Help → Экспортировать журналы…` пишет
      `~/Downloads/opencode-debug-…zip` с диагностикой и показывает тост;
      `.flex_wrap()` добавлен строкам кнопок no-server в `home.rs`.
      Ограничения/открыто: TrustPhone T1 (5.2) по USB не подключился
      (ARP/SSH не отвечали), устройства 5.1.6/5.2 не проверены; форк
      закоммичен `baca8d1e` (docs-коммит `868ca7c5`) и запушен, пин обновлён
      на `baca8d1e…`; `reveal` кнопки `Export logs` визуально не проверен
      (перенос кнопок no-server проверен host-снимком 360×800 без overflow).

- [x] **Prompt-композер: видимый placeholder/текст (Emulator x86_64,
      2026-12-19):** причина — `.grow(0.0)` в
      `packages/desktop/crates/session-view/src/composer/view.rs`
      (`editor_frame`) в Rune задаёт `flex: 0 1 0`, scroll-viewport
      `editor-scroll` схлопывался в 0 pt; `.grow(1.0)` теперь только при
      `held`. Проверено на хосте (`--snap`/`--tree` `draft`/`session`/
      `no-server` 360×800), `guardrails` 14/14, `cargo check` с апстрим-пином
      OK, сборка/RPM/подпись/валидатор OK; на эмуляторе видны placeholder,
      `abc`, перенос длинной строки и рост карточки (`VmRSS` ≈ 160 МБ).
      Подробности — `AURORA_HISTORY.md`, `docs/aurora-desktop.md` §5d.

## Сделано в M1+ (2026-12-20, эмулятор x86_64)

- [x] **Clipboard/no-server/reveal/NeedsGpu-проверки:** в live-приложении
      copy/paste через меню работает (`abc123`: копировать → Maliit видит
      значение → удалить → вставить); live-диалог «Сервер OpenCode не найден»
      на 360 pt без переполнения (кнопки переносятся, `.flex_wrap()`);
      реальный `SlugText` (`--text-renderer slug`) воспроизведён (окно не
      рисовалось: GPU-попытки → `give_up_surface`), реальный `ElementShader`
      воспроизведён плагином `Shaders.Create`/`SetWindowShader("window")`
      (`Only`: `cpu_first.degraded_paint` без `needs_gpu`; `RUNE_CPU_FIRST=auto`:
      `needs_gpu` note `ElementShader`); `Export logs` создаёт архив/тост, но
      `reveal` падал на `xdg-open` (EACCES в Sailjail). На момент этой части
      внешнее чтение буфера обмена не было подтверждено, а `Effect`/
      `NativeSurface` через штатный UI не воспроизводились (см. продолжение
      2026-12-20 ниже: внешняя вставка подтверждена, `NativeSurface`
      воспроизведён, `Effect` воспроизведён в сборке с office-engine).
- [x] **Исправления (Compiled + Tested host; Emulator x86_64; форк Rune не
      закоммичен):** в форке `note_outlines_unavailable()` +
      `rune-host` Linux CPU-путь/`fail_gpu` → `FontSmoothing::Slug.support()`
      `No` на терминальном CPU-only окне (opencode фоллбэкает Slug на
      `WindfoilChromium`, окно рисуется); `rune-shell` `aurora_intent`
      (`OpenURI` через `ru.omp.RuntimeManager.Intents1.InvokeIntent`,
      `sa{sv}a{sv}`, `requestData["uri"]`) для `open_path`/`reveal_path`/
      `open_url` на Linux+Aurora; `harness-log::reveal` на Linux+Aurora
      вызывает `rune::reveal_path`. На эмуляторе `Export logs`/кнопка тоста
      доходят до RuntimeManager с `uri=file:///home/defaultuser/Downloads`
      (в журнале `InvokeIntent "OpenURI" ...`), без `Permission denied` от
      `xdg-open`; ошибка `Operation failed` — в образе нет
      `ru.auroraos.intentresolver`/файлового менеджера. Сборка/RPM: бинарник
      sha256 `bda35dda…`, RPM sha256 `cc0f2a3e…`, подпись/валидатор OK,
      установлен и проверен на эмуляторе. Источник: `aurora-docs` 5.2.0
      `standard_intents` (2026-12-20). Подробности — `AURORA_HISTORY.md`,
      `docs/aurora-desktop.md` §5e.

- [x] **Проверки M1+ на эмуляторе (2026-12-20, продолжение; Emulator x86_64,
      RPM `cc0f2a3e…` / установленный бинарник `bda35dda…`):**
      - **Внешний буфер обмена:** C-probe на `wl_data_device_manager` v1 /
        `wl_seat` v4 / `wl_data_source` (mimes `text/plain;charset=utf-8`,
        `text/plain;charset=UTF-8`, `text/plain`, `UTF8_STRING`, `text/html`)
        выставил selection с `serial=0` (QtWayland 5.2.0.180 принимает) и
        остался жив; после `Edit → Вставить` в live-приложении probe получил
        `wl_data_source.send` для `text/plain;charset=utf-8` и `text/html`,
        в композере появился `external-paste-42` (Maliit видит значение).
        Условия: источник selection должен жить и отвечать на `send`;
        немедленные 5 `send` после `set_selection` идут не от opencode (видны
        и при остановленном приложении).
      - **Реальный `NativeSurface`:** прямой запуск установленного бинарника
        с `RUNE_TEXT_SCALE=1 RUNE_GPU_LOG=1 --fixture fixture.json --scene
        browser --renderer gpu --zoom 0.5 --no-local-server --launch-trace …
        --launch-trace-quit 5000` (широкий layout, `browser-pane` в первом
        кадре, `render_tier=None` до handover): в stderr `rune: the first
        frame needs the GPU (NativeSurface, element ".../browser-surface");
        it waits for the GPU instead of showing a CPU frame`, в trace
        `notes.cpu_first.needs_gpu=NativeSurface` + mark `cpu_first.needs_gpu`
        + `gpu.window.failed`; после 3 неудачных GPU-попыток CPU-кадр
        отрисован (`frame.first.presented` ≈ 264 мс). В штатном CPU-only
        режиме `NativeSurface` не возникает намеренно (`cpu_pixels_mode=true`,
        `El::pixels_fit`).
      - **Реальный `Effect`:** в штатной release x86_64 без source/trust
        недостижим: egg требует GPU-кадр, office — движок (`--office-check`:
        `office: lazy engine not installed (no published source pinned in this
        build)`); воспроизведён 2026-12-20 в release-сборке с compile-time
        office-engine (см. M1+ выше и `docs/aurora-desktop.md` §5g).
      - **CPU/память и `wl_shm` (live, эмулятор):** desktop `VmRSS` 149 836 кБ
        (~146,3 МиБ; `VmHWM` 150 004 кБ; `RssAnon` 17 552 кБ, `RssFile`
        123 284 кБ, `RssShmem` 9 000 кБ; `Pss` 138 070 кБ, 21 поток);
        `opencode-cli` `VmRSS` 270 516 кБ (~264,2 МиБ; `VmHWM` 340 496 кБ;
        `RssAnon` 174 056 кБ, `RssFile` 94 900 кБ, `RssShmem` 1 560 кБ;
        `Pss` 262 883 кБ, 11 потоков); суммарно RSS 420 352 кБ (~410,5 МиБ)
        / PSS 400 953 кБ (~391,6 МиБ). В покое за 10 с (100 Гц): desktop
        10 мс CPU (≈0,1 %), CLI 60 мс (≈0,6 %). CPU-кадры Rune: один
        `memfd:rune-frame` (`mmap`) размером 13 500 кБ = 720×1600×4×3
        (3 слота), `Rss` 9 000 кБ = заняты 2 слота (≈4 500 кБ/слот), `Pss`
        4 500 кБ (слоты общие с композитором). `--launch-trace` холодного
        запуска `--scene browser`: `io_first_frame.cpu_ns` ≈ 94,7 мс,
        `io_exit.cpu_ns` ≈ 260,5 мс, `frame.first.presented` ≈ 263,7 мс.
      - **Второе окно на `wl_shell`:** `File → Новое окно` открывает второе
        полноэкранное окно в том же процессе (21→28 потоков, `VmRSS`
        149 836→168 336 кБ, `RssShmem` 9 000→18 000 кБ, два `memfd:rune-frame`
        по 13 500 кБ); transient-родителя/позиционирования `wl_shell` не даёт,
        оба окна во весь экран. `BACKGROUND_VISIBLE`/`set_window_flags` не
        отправляются (семантика в `aurora-docs` 5.2.0 не описана).

- [x] **Реальный `Effect` (Emulator x86_64, 2026-12-20; сборка
      `release-quick` с compile-time `OPENCODE_OFFICE_ENGINE_SOURCE`/
      `TRUST` + реальный office-engine `0.5.1-11`):** собрано
      `build.sh x86_64` с `SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`,
      `TRUST=sha256:cefb5008…04617`, target `/tmp/aurora-target-office`
      (пересборка 1 мин 36 с); бинарник 232 009 824 байт (sha256
      `af6652f8a3d63e791d7547f6e3b488aae677eaa0a16ab43d41eaaf4f7ec52cf5`),
      RPM 221 230 428 байт (sha256
      `a2c131170e0121a7cd2271f174a477ae5d92759b8e50b573815861d45a1cef74`),
      подписан test regular, `rpm-validator -p regular` OK; `file://`
      источник с `/home/defaultuser/...` отклонён валидатором (`Hardcoded
      path found`). Движок `0.5.1-11` (архив 15 608 612 байт) установлен
      приложением; `--office-check` на минимальном `demo.docx` (1 страница) →
      `opened: 1 pages, 0 sheets (1073.0 ms)`. В UI (`Ctrl+Alt+P` →
      `demo.docx` → Enter, плагин `microsoft-office`) получен реальный
      `.effect`-слот `office-page-0`: при `RUNE_CPU_FIRST=only`/`--renderer
      cpu` — mark `cpu_first.degraded_paint` (8,169 с), notes без
      `needs_gpu`, stderr без `needs the GPU`/`no GPU`/`panic`; в контроле
      `RUNE_CPU_FIRST=auto`/`--renderer gpu` — mark `cpu_first.needs_gpu`,
      `notes.cpu_first.needs_gpu=Effect`,
      `notes.cpu_first.needs_gpu.element=.../office-page-0`,
      `gpu.window.failed`, stderr `a frame needs the GPU (Effect, element
      ".../office-page-0"); starting GPU handover` и `holding the previous
      CPU frame`. Код порта/форка не менялся; `build.sh` по умолчанию
      source/trust не задаёт; растр Vello/GPU и устройства не проверялись.
      Подробности — `AURORA_HISTORY.md` (2026-12-20, продолжение 2),
      `docs/aurora-desktop.md` §5g.

## Стратегия деградации эффектов и минимальных правок opencode

Решение (2026-12-18): **деградацию GPU-эффектов делать в форке Rune**
(`rune-paint`/`rune-cpu-boot`/`rune-host`), а не в основном UI-коде opencode.
Подробный план и задачи форка — в [`../rune-aurora/AURORA_PLAN.md`](../rune-aurora/AURORA_PLAN.md).

Почему это безопасно для будущих merge:

- В Rune CPU-режиме (`CpuFirst::Only`) уже есть политика `NeedsGpu`:
  автоматически деградируют без GPU `LayerBlur`, `LayerMotionBlur`,
  `ScrollFadeBlur`, `LayerDropShadow`, `TurnedLayer`, вложенный
  `BackdropBlur`; верхнеуровневый `backdrop_blur` CPU-растеризатор
  поддерживает.
- В UI opencode визуальных эффектов мало: `El::blur` — один вызов в
  `crates/session-view/src/compaction.rs` (уже под software-проверкой);
  `backdrop_blur` — 6 мест (часть gated по GPU); `El::shader` — только
  `plugin_host`; effect-слоты кастомного `AppCompositor`
  (`apps/desktop/src/shell/chrome/compositor.rs`) используются только
  `egg`/`office`, обычный кадр идёт через `draw_ui()`.
- Расширение политики (`Effect`, `ElementShader`, `LayerMask`,
  `NativeSurface`, при необходимости fallback для `SlugText`/`OutlineGlyph`)
  делается в форке Rune, желательно локально для CPU-only/Авроры, без
  изменения поведения desktop GPU-пути.
- В main opencode — только продуктовые решения при необходимости (скрыть
  `Slug` в настройках, отключить browser/office/egg на CPU, тема/прозрачность)
  через тонкий Aurora-профиль/feature или отдельный Aurora-крейт; крупные
  правки UI-компонентов не нужны.
- `CpuFirst::Only` можно включить без правки `apps/desktop/src/lib.rs`:
  env `RUNE_CPU_FIRST=only` из launcher/обёртки или детект Авроры в форке
  Rune (по `/etc/os-release` с проверкой, что обычный Linux не сломан).
- Все отличия Rune — в отдельном форке с закреплённой ревизией; в opencode
  меняется только пин/патч аврорской сборки (или зависимость отдельного
  `aurora`-workspace). Это минимизирует конфликты при `merge dev` в
  `avrora`; реестр отличий — в `AURORA_FORK.md`.

Перед реализацией политики — собрать `opencode-desktop` и на эмуляторе с
`RUNE_GPU_LOG=1`/марками `cpu_first.needs_gpu` собрать фактический список
причин `NeedsGpu` в UI. **Выполнено 2026-12-19:** скан 367 сцен не выявил
`NeedsGpu`, F2/F3 реализованы в форке (см. «Сделано в M1»). На 2026-12-19
реальные триггеры в UI ещё не воспроизводились; на 2026-12-20 проверены
`ElementShader`, `SlugText`, `NativeSurface` (см. M1+ выше), `Effect`
воспроизведён в release-сборке с office-engine (см. M1+ выше).

## Следующие шаги (M1+, после решения оператора)

Выполнено 2026-12-19 и не требует действий в этом списке: **F1** — форк
[danilvoe/rune](https://github.com/danilvoe/rune.git), ветка `aurora`,
закреплённая ревизия `baca8d1e9e8b0517a011b0cd6df8d738d245b01e` в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
`packaging/aurora/build.sh`; **F2/F3/F4/F5** — в ветке `aurora` (F5 —
коммит `baca8d1e`, docs-коммит `868ca7c5`, запушены);
`Permissions=Internet;UserDirs` сверено с `aurora-docs` 5.2.0 (включая
`security_profiles`/`user_data`).

1. **Permissions (закрыто для эмулятора x86_64):** `Permissions=Internet;UserDirs`
   добавлен и сверен с `aurora-docs` 5.2.0 (`desktop_requirements`,
   `user_data`, `security_profiles`); в песочнице доступны `~/Documents`,
   `~/Downloads`, `~/Public` и др. (`mountinfo` rw-bind, проект в
   `~/Documents/Проект по умолчанию` создаётся). Открыто: проверка на
   устройстве 5.1.6/armv7hl/TrustPhone; произвольные подкаталоги `~`
   (вне стандартных пользовательских каталогов) песочницей не открываются.
2. **Локальный сервер/`opencode-cli` (закрыто для эмулятора x86_64):**
   `opencode-cli` 2.6.3 (`fetch-cli.mjs`) входит в x86_64 RPM
   (`/usr/libexec/ru.lifeteo.opencode/opencode-cli`, версия в
   `/usr/share/.../opencode-cli.version`) и запускается desktop в песочнице
   (`service.json` в `state/opencode`, порт 49374, `/api/info`/`/api/plugin`
   200). Открыто: Bun CLI не собирается для armv7hl (ветка остаётся MVP);
   staged-копия ~259 МБ в app data и суммарный RSS desktop+CLI ~0,5 ГБ;
   проверить `noexec`/IMA staged-копии на устройстве.
3. **F4 — остатки (эмулятор закрыт 2026-12-19/20):** проверка на устройстве
   5.1.6/armv7hl/TrustPhone (высота статусбара/safe-area, `theme_pixel_ratio`);
   copy/paste в UI opencode проверен 2026-12-20, включая внешнюю вставку из
   `wl_data_source`-probe (`external-paste-42`); второе/transient-окно на
   `wl_shell` проверено (`File → Новое окно` — второе полноэкранное окно в
   том же процессе, без transient-родителя/позиционирования);
   `BACKGROUND_VISIBLE`/`set_window_flags` форком не отправляются (семантика
   в `aurora-docs` 5.2.0 не описана); overflow-текст третьей кнопки no-server
   исправлен `.flex_wrap()` в `home.rs` (host-снимок `--scene no-server`
   360×800; live-диалог на эмуляторе перепроверен 2026-12-20 — кнопки
   переносятся, переполнения нет).
4. **F5 — Maliit IME (закрыто для эмулятора x86_64 2026-12-19):** мост на
   peer-D-Bus Maliit реализован в форке Rune (коммит `baca8d1e`, запушен;
   docs-коммит `868ca7c5`), пин обновлён на `baca8d1e…`, проверен на
   эмуляторе (клавиатура, ввод, Backspace, скрытие по фокусу). Открыто:
   проверка на TrustPhone T1/5.2.2, MVK-T2101/5.1.6/armv7hl и других
   песочницах; preedit/замена диапазонов Maliit (не наблюдались) и
   `imInitiatedHide`/`activationLostEvent` на реальном устройстве.
   Prompt-текст композера opencode исправлен отдельно (см. пункт
   «Prompt-композер» выше, §5d `docs/aurora-desktop.md`).
5. **F6 — другие платформы и проверки:** armv7hl-реальный
   `opencode-desktop` (сейчас armv7hl собирает MVP-крейт), aarch64
   (TrustPhone T1, Aurora 5.2.2), sysroot Platform SDK; на эмуляторе
   2026-12-20 измерены CPU/память полного desktop и `wl_shm`-слоты (desktop
   `VmRSS` 149 836 кБ / PSS 138 070 кБ, CLI 270 516 кБ / PSS 262 883 кБ,
   простой ≈0,1 %/0,6 %, memfd `rune-frame` 13 500 кБ, заняты 2 из 3
   слотов); `ElementShader` реальный триггер проверен (2026-12-20),
   `SlugText` воспроизведён и исправлен фоллбэком на CPU-only (2026-12-20),
   `NativeSurface` воспроизведён в переходном `render_tier=None` (2026-12-20),
   `Effect` воспроизведён 2026-12-20 в release-сборке с office-engine
   `0.5.1-11` (`Only` → `cpu_first.degraded_paint` без `needs_gpu`,
   `Auto/gpu` → `notes.cpu_first.needs_gpu=Effect`, `office-page-0`);
   остаётся проверка `OpenURI`/reveal на реальном файловом менеджере;
   прогнать Windows-only тест `win32/handover_tests.rs` на Windows; проверить
   на реальном устройстве (в сессиях 2026-12-19/20 устройство не
   проверялось).
6. **Подключение к внешнему/удалённому серверу (не проверялось):** штатная
   возможность апстрима (`apps/desktop/src/workspace/servers/`,
   `dialogs/connect/`, `plugins/ssh`, `plugins/pairing`) в порте не
   проверялась — до сих пор проверен только локальный встроенный
   `opencode-cli`. Что проверить на эмуляторе x86_64 (AuroraOS-5.2.0.180)
   и затем на устройстве:
   - **По адресу + паролю:** поднять OpenCode-сервер на хосте (или втором
     стенде), в desktop на эмуляторе «Добавить сервер» — адрес
     `http://<host-ip>:<port>` и пароль/токен; проверить health-check,
     список сессий, создание/открытие сессии, запись в `servers.json`
     (`~/.local/share/ru.lifeteo/opencode/...`) и сохранность после
     перезапуска приложения.
   - **Сеть в песочнице:** `Permissions=Internet` в `.desktop` уже есть, но
     исходящие соединения в LAN/интернет и DNS из firejail на эмуляторе не
     проверялись; проверить доступность хоста по IP/имени, логи
     `audb logs`/journal.
   - **Pairing (ссылка/QR):** сгенерировать pairing-ссылку на сервере,
     вставить/отсканировать в диалоге подключения; проверить обмен
     одноразового кода на токен (`redeemPairingLink`), отказ при
     повторном использовании кода и при недоступном адресе.
   - **HTTPS/сертификаты:** проверить TLS до удалённого сервера через OS
     root store (`crates/net-trust`); самоподписанный/тестовый сертификат
     ожидаемо не пройдёт — зафиксировать. Сверить с `aurora-docs` 5.2.0
     (`desktop_requirements`, `security_profiles`).
   - **Мультисервер:** несколько записей (свой `sidecar` + внешний),
     переключение вкладок/проектов между серверами, «Отключить локальный
     сервер», health-индикаторы, удаление/переименование сервера.
   - **SSH-плагин (`plugins/ssh`):** проверить в песочнице наличие
     бинарника `ssh`, запуск `Askpass`-хелпера (приложение как askpass),
     `ControlMaster`-сокет в `/tmp/oc-ssh-*` (в firejail приватный `/tmp`),
     `-L`-туннель; при невозможности — зафиксировать ограничение в
     `AURORA_FORK.md`/`docs/aurora-desktop.md`. WSL-плагин (`plugins/wsl`)
     — только Windows, на Авроре неприменим.
   - **Итог проверок** записать в `AURORA_HISTORY.md` и
     `docs/aurora-desktop.md` с честным уровнем (Emulator/Device);
     на armv7hl — только после появления Bun CLI/сети на устройстве.
7. **F8 — синхронизация форка Rune с upstream (открыто 2026-12-20;
   после закрытия F6/F7, отдельным этапом).** Не смешивать с
   функциональными правками: сначала довести до конца текущие задачи
   форка/порта (F6/F7) и зафиксировать проверки на текущей базе, затем
   выполнить F8 (merge `upstream/dev` + конфликтные адаптации + проверки +
   бамп пина/доков) с заморозкой функциональных правок в `aurora` и
   `opencode`; новая работа — уже на синхронизированной базе. Если до
   закрытия F6/F7 предстоят крупные правки горячих Wayland-файлов или пауза
   затягивается — F8 делается раньше.
   Модель — тонкий **живой** форк: ветка `aurora` форка
   [danilvoe/rune](https://github.com/danilvoe/rune.git) стоит на базе
   `e0f37acc…` (19 коммитов, 49 файлов, +3320/−339), а апстрим
   `anomalyco/rune` `dev` на 2026-12-20 уже `6778d546…` (+673 коммита от
   базы). При каждом бампе пина Rune в `opencode` (и минимум раз в месяц)
   вливать `upstream/dev` в `aurora`, разрешать конфликты в пользу апстрима с
   сохранением аврорского поведения под `running_on_aurora()`/`cfg`, держать
   аврорский код в отдельных модулях, а продуктовые решения — в аврорском
   слое `opencode`. После merge синхронно обновлять `rev` в
   `opencode/aurora/Cargo.toml`, `Cargo.lock` и `packaging/aurora/build.sh`.
   Отвязанный «полноценный» форк без синхронизации — только по явному решению
   оператора. Детали, команды и критерии — `../rune-aurora/AURORA_PLAN.md` §2
   («Синхронизация с апстримом») и корневой `AGENTS.md` §2.10.

## Блокеры/риски

- **MCP `aurora-docs` в сессии 2026-12-19** периодически истекал, затем
  восстановлен; сверены `Internet`/`UserDirs` (`desktop_requirements`,
  `user_data`, `security_profiles`), пути `/usr/libexec/<пакет>/*`
  (`rpm_requirements`, `rpm_validator`) — версия 5.2.0.
- **Локальный сервер/`opencode-cli` (x86_64):** Bun CLI 2.6.3 входит в
  x86_64 RPM и работает в firejail (порт 49374, `/api/plugin` 200,
  `service.json` в `~/.local/share/ru.lifeteo/opencode/state/opencode`,
  данные/проект сохраняются). Ограничения: для armv7hl Bun CLI не
  собирается; staged-копия ~259 МБ в app data; суммарный RSS desktop+CLI
  ~0,5 ГБ (бюджет памяти Rune ~200 МБ относится к desktop без Bun-сервера);
  устройство не проверялось.
- **Внешний/удалённый сервер:** не проверялся — ни подключение по адресу +
  паролю, ни pairing-ссылка/QR, ни SSH-плагин; `Permissions=Internet` есть,
  но исходящая сеть/DNS из песочницы, HTTPS через OS root store и поведение
  `ssh`/`Askpass`/`ControlMaster` на Авроре не тестировались (пункт 6
  «Следующих шагов»).
- **Доступ к файлам:** `UserDirs` покрывает стандартные каталоги
  (`~/Documents`, `~/Downloads`, `~/Public`, `~/Music`, `~/Pictures`,
  `~/Videos`); произвольные подкаталоги `~` (например, `~/code`) песочницей
  не открываются. На устройстве не проверялось.
- Форк Rune опубликован и закреплён: `https://github.com/danilvoe/rune.git`,
  ветка `aurora`, ревизия `060c7caff9fbdfeffa1469702dfec713bd363206`
  (F1–F5 и правки 2026-12-20: OpenURI-интенты `8059394c`, CPU-only
  Slug-фоллбэк `c9cb91c9`, docs `060c7caf`). Пин обновлён в
  `opencode/aurora/Cargo.toml`/`Cargo.lock` и `packaging/aurora/build.sh`;
  RPM проверен с тем же кодом (временный клон `61f43106…`, удалён).
- **Дрейф базы форка от апстрима:** `aurora` стоит на `e0f37acc…`, а
  `anomalyco/rune` `dev` на 2026-12-20 — `6778d546…` (+673 коммита). Без
  синхронизации при бампе пина цена merge растёт; задача F8 (см.
  «Следующие шаги» п. 7, ритуал — `../rune-aurora/AURORA_PLAN.md` §2,
  правило — корневой `AGENTS.md` §2.10).
- F2/F3 проверены unit-тестами Rune (host) и существующими degraded-render
  тестами; реальный `ElementShader` проверен плагином на эмуляторе
  (2026-12-20), `SlugText` воспроизведён и исправлен фоллбэком (2026-12-20),
  `NativeSurface` воспроизведён в переходном `render_tier=None` (2026-12-20),
  `Effect` воспроизведён 2026-12-20 в release-сборке с office-engine
  (`Only`: `cpu_first.degraded_paint` без `needs_gpu`; `Auto/gpu`:
  `notes.cpu_first.needs_gpu=Effect`, элемент `.../office-page-0`; egg
  по-прежнему требует GPU-кадр). Windows-тест обновлён, но не прогонялся.
- `Export logs`/reveal на эмуляторе: вызов `OpenURI` доходит до
  RuntimeManager (`InvokeIntent "OpenURI"`), но в образе 5.2.0.180 нет
  `ru.auroraos.intentresolver`/файлового менеджера → `Operation failed`;
  фактическое открытие каталога проверяется на устройстве. `OPENURI` не имеет
  семантики «выделить файл» — открывается URI каталога (`~/Downloads`).
- F4 (геометрия/масштаб) закрыт на эмуляторе x86_64 (окно 720×1600, UI 2×,
  `qt_surface_extension`); copy/paste в UI подтверждён 2026-12-20, включая
  внешнюю вставку (`wl_data_source`-probe); второе окно на `wl_shell`
  открывается полноэкранным в том же процессе (без transient-родителя;
  `BACKGROUND_VISIBLE`/`set_window_flags` не отправляются). Остаются
  устройство 5.1.6/armv7hl/TrustPhone, скрытый статусбар требует safe-area
  отступа для показа и пересмотр 2× text scale при будущем
  `wl_output.scale>=2`.
- armv7hl-реальный `opencode-desktop` не собирался (packaging armv7hl пока
  MVP); aarch64 (TrustPhone T1) не проверялся; в сессии 2026-12-19 реальное
  устройство не проверялось: TrustPhone T1 по USB получил DHCP, но не
  отвечал на ARP/ICMP, SSH недоступен.
- F5 Maliit IME: форк закоммичен `baca8d1e` и запушен (docs-коммит
  `868ca7c5`), пин обновлён на `baca8d1e…` в `opencode/aurora/Cargo.toml`/
  `Cargo.lock` и `packaging/aurora/build.sh`. На устройстве протокол Maliit и
  песочница не проверялись; prompt-поле композера теперь видимо (фикс UI
  `.grow(0.0)`, §5d `docs/aurora-desktop.md`, Emulator x86_64);
  `Export logs` reveal переведён на Aurora `OpenURI` и проверен до
  RuntimeManager (фактическое открытие каталога — на устройстве); перенос
  кнопок no-server проверен host-снимком 360×800 и в live-диалоге на
  эмуляторе 2026-12-20.
- Замечания ревью 2026-12-19 (зафиксированы): исправлены prewarm GPU на
  Авроре, `warn_missing_cpu_boot`, `dispatch_env_tests`, относительный
  `AURORA_DESKTOP_TARGET_DIR`; `Permissions=Internet;UserDirs`, локальный
  сервер/`opencode-cli` 2.6.3 и XDG-пути песочницы закрыты на эмуляторе
  2026-12-19 (§5b `docs/aurora-desktop.md`); реальные триггеры
  `ElementShader`/`SlugText` проверены, `NativeSurface` воспроизведён
  (2026-12-20, §5f), `Effect` воспроизведён в release-сборке с office-engine
  (2026-12-20, §5g); открыты Windows-only тест `win32/handover_tests.rs`,
  лимит `cpu_first_tests.rs` (997/1000 строк — новые тесты выносить),
  стилистическая заметка к `trim_matches` (clippy чист).
- На эмуляторе 5.2.0.180 нет `journalctl --namespace=apps` (с 5.2.1) —
  логи смотреть обычным журналом/`audb logs`.
- MVP-проверки 2026-12-18 (эмулятор и Device MVK-T2101) остаются в силе;
  ограничения устройства (нет `audb-agent`/root SSH, скриншоты/иконка Home не
  автоматизированы) — в `AURORA_HISTORY.md` и `docs/aurora-mvp.md`.
