# AURORA_HISTORY — журнал порта OpenCode (Rune) на ОС Аврору

Записи ведутся по датам; в каждой — что сделано, где проверялось (уровень по
`AGENTS.md`: Compiled / Tested / Host-run / Emulator / Device), команды,
результаты и найденные ограничения.

## 2026-12-18 — M0: MVP Rune на эмуляторе AuroraOS-5.2.0.180 (x86_64)

**Уровень проверки: Emulator** (устройства MVK-T2101/TrustPhone T1 не
проверялись).

### Задача

Проверить принципиальную возможность запуска OpenCode (Rune) на ОС Аврора
минимальным MVP: открыть окно, нарисовать UI и принять тап на эмуляторе.

### Разведка

- Исходники Rune: ревизия `e0f37acc7267c784780ba8839719d49ec5fa2c67`
  (как пин в `packages/desktop/Cargo.toml`).
- Оконный слой Rune требует `xdg_wm_base`
  (`crates/rune-window/src/unix/wayland/event_loop.rs`, `state.rs`) — на
  Авроре его нет, есть `wl_shell` v1; в `rune-wayland` протокол `wl_shell*`
  был намеренно исключён генератором. Вердикт: нужен аддитивный fallback.
- GPU на Linux в Rune — только прямой Vulkan (`rune-gpu`, wgpu удалён,
  `gles` — no-op). Для спайка выбран CPU-путь `CpuFirst::Only` (`cpu-boot`)
  с `wl_shm`-кадрами (`rune-host/src/platform/cpu_frames/wayland.rs`).
- Минимальные фичи для CPU-окна: `cpu-boot`, `text-full`, `embedded-sans`;
  граф pure Rust (C/C++ нет), runtime dlopen `libwayland-client.so.0` и
  `libxkbcommon.so.0`; `GLIBCXX` не требуется.
- Сверено с MCP `aurora-docs` (версия **5.2.0**, проверено 2026-12-18):
  `doc/5.2.0/platform/architecture/graphics`,
  `doc/5.2.0/platform/architecture/wayland`,
  `doc/5.2.0/software_development/guides/vulkan_api` (Vulkan доступен с 5.2),
  `doc/5.2.0/software_development/guidelines/rpm_requirements`,
  `.../rpm_requirements/spec_requirements`,
  `.../rpm_requirements/desktop_requirements`,
  `doc/5.2.0/sdk/tools/rpm_validator`,
  `doc/5.2.0/sdk/tools/rpmsign_external`,
  `doc/5.2.0/sdk/app_development/packaging/package_signing`,
  `doc/5.2.0/software_development/guidelines/security_profiles`,
  `doc/5.2.0/software_development/guides/application_compatibility`.
  Наличие `wl_shell`/отсутствие `xdg_wm_base` в конкретном образе в
  документации напрямую не описано — опирались на локальные проверенные
  референсы `photocraft/docs/aurora-port.md` §0.1 и `yamusic-rs/aurora/README.md`
  (эмулятор 5.2.0.180: `wl_shell` v1, `xdg_wm_base` нет, `wl_seat` v4), а
  затем подтвердили на эмуляторе запуском MVP.

### Реализовано

1. Форк Rune `https://github.com/danilvoe/rune.git` (локальный клон `rune-aurora/`),
   ветка `aurora` от `e0f37acc7267` (на 2026-12-18 правки не закоммичены —
   спайк; позже закоммичено и запушено 2026-12-19 в ветку `aurora`, см.
   запись M1):
   - генератор протоколов: `wl_shell`/`wl_shell_surface` в core,
     `qt_surface_extension`/`qt_extended_surface` в extended (`qt.rs`);
   - `rune-window`: опциональный bind `wl_shell` и `qt_surface_extension`;
     ветвление `create_window`: xdg при наличии `xdg_wm_base`, иначе
     `wl_shell_surface` (`set_title`/`set_class`, `set_toplevel` или
     `set_maximized`/`set_fullscreen`), `initial_configure_done = true`;
     `ping`→`pong`; `configure`→`Resized`; Qt `close`→`CloseRequested`,
     `onscreen_visibility`→`Focused`; методы окна для wl_shell (`Option`
     xdg-полей, drag_move/drag_resize, decorations=false, no-op
     minimize/menu, уничтожение прокси).
   - Проверки форка (Compiled + Tested, host):
     `cargo check -p rune-wayland` — OK;
     `cargo check -p rune-window --features wayland,wayland-dlopen` — OK;
     `cargo check --tests -p rune-window --features wayland,wayland-dlopen` — OK;
     `cargo test -p rune-wayland` — 16 passed (и 16 с `wayland-core`);
     `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 112 passed.
2. Аврорский слой в `opencode/`:
   - `aurora/` — отдельный Cargo-крейт `opencode-aurora-mvp` (свой
     `[workspace]`), зависимость на форк `danilvoe/rune` (ветка `aurora`,
     закреплённая ревизия `ce0e208a5208ce1375e5fcc551b8bf42ffc414cd`), фичи
     `cpu-boot,text-full,embedded-sans`;
     `App::new(...).cpu_first(CpuFirst::Only).run()`, окно 360×640, тёмная
     тема, заголовок `Rune on Aurora`, подпись `OpenCode MVP / CPU renderer`,
     кнопка `Taps: N`; маркеры в stderr `RUNE_AURORA_MVP_START/ENV/TAP`.
   - `packaging/aurora/` — `build.sh`, spec `ru.lifeteo.opencode` 0.1.0-1,
     `.desktop` (`silica-qt5`, `OrganizationName=ru.lifeteo`,
     `ApplicationName=opencode`, без разрешений), иконки 86/108/128/172.
3. Документация: `AURORA_FORK.md`, `AURORA_PLAN.md`, этот журнал,
   `docs/aurora-mvp.md`; план/контекст/backlog форка Rune —
   `rune-aurora/AURORA_PLAN.md` (для передачи между сессиями). В план
   зафиксирована стратегия: деградация GPU-эффектов делается в форке Rune
   (`rune-paint`/`rune-cpu-boot`/`rune-host`), main opencode не правится
   (только продуктовые отключения через Aurora-профиль при необходимости).

### Сборка и упаковка (host, Compiled)

Команда: `cd opencode/packaging/aurora && ./build.sh x86_64`.

- `cargo build --release --target x86_64-unknown-linux-gnu` (`opencode/aurora`):
  успешно, ~1 мин 21 с; бинарник 38 137 400 байт, sha256 (финальная
  пересборка после правок комментариев/скрипта)
  `e81832fbe0e6897d9027e84a8b8aaf321b2e8d8e1f5b730e838b2d9914cd7378`.
- ELF: PIE, stripped; `NEEDED` — `libgcc_s.so.1`, `libm.so.6`, `libc.so.6`,
  `ld-linux-x86-64.so.2`; `GLIBC max 2.35` (допустимо ≤ 2.38), `GLIBCXX` не
  требуется; `main` экспортирован (`--export-dynamic`).
- RPM 4.16 из PSDK: `ru.lifeteo.opencode-0.1.0-1.x86_64.rpm` (15 807 401 байт,
  sha256 `9289deae6681d16b532edbd4a8a2bdd7225ca555d49a86cc2a1c90ae61742fc2`).
- Подпись `rpmsign-external sign`: `Subject: Noname developer (for testing only,
  do not use for production)`, `Group: developer`, `Subgroup: regular`,
  Key ID `1d8521d0…`.
- `rpm-validator -p regular`: OK (единственное замечание —
  `(WARNING) [rpath] The rpath in binary is empty`).
- Финальная пересборка (после правок `build.sh` и комментариев) повторно
  установлена на эмулятор и проверена: `installed: true, verified: true`,
  `RUNE_AURORA_MVP_START` + `RUNE_AURORA_MVP_TAP 1` в журнале, на скриншоте
  `Taps: 1`.
- Артефакты лежат в `packaging/aurora/bin/` и `packaging/aurora/.rpmbuild/`
  (в `.gitignore`, не коммитятся).

### Проверка на эмуляторе (Emulator)

Эмулятор: `AuroraOS-5.2.0.180`, x86_64, устройство `audb` — `emulator`.

1. `audb emulator start` → `running: true`.
2. `audb --device emulator package install .../ru.lifeteo.opencode-0.1.0-1.x86_64.rpm`
   → `installed: true, verified: true` (APM, без ошибок подписи/валидатора).
3. `audb --device emulator app launch ru.lifeteo.opencode` → Pid 1186 (позже
   1209 — процесс приложения под firejail), окно отрисовано.
4. Скриншот QMP (360×800): в левом верхнем углу окно с клиентской рамкой
   Rune (`Rune on Aurora`, кнопки `− □ ×`), внутри — заголовок
   `Rune on Aurora`, подпись `OpenCode MVP / CPU renderer`, синяя кнопка
   `Taps: 0`. Окно занимает ~180×320 QMP-пикселей (логический размер 360×640
   и масштаб образа требуют отдельной проверки на следующем шаге).
5. Два тапа по кнопке (`audb tap 90 191`):
   - скриншот показывает `Taps: 2`;
   - в journald: `RUNE_AURORA_MVP_TAP 1`, `RUNE_AURORA_MVP_TAP 2`;
   - при старте: `RUNE_AURORA_MVP_START version=0.1.0 window=360x640
     renderer=cpu-only`, `WAYLAND_DISPLAY=../../display/wayland-0`,
     `XDG_RUNTIME_DIR=/run/user/100000`, `HOME=/home/defaultuser`.
6. `audb app stop` → возврат на Home; тап по иконке приложения
   (`OpenCode Rune…`, синяя иконка) запустил новое окно (Pid 1390, в журнале
   новый `RUNE_AURORA_MVP_START`) — запуск с иконки проверен.
7. `/proc/1390/maps` (через root SSH): загружены только
   `/usr/lib/libwayland-client.so.0.23.1` и `/usr/lib/libxkbcommon.so.0.0.0`;
   нет `libvulkan`, `libEGL`, `libGLES`. `VmRSS: 39 116 kB`,
   `VmSize: 205 720 kB` — подтверждение CPU-only рендера.
8. Логи на 5.2.0.180: `audb --device emulator logs` и root SSH
   `journalctl` (namespace `apps` появился с 5.2.1, здесь его нет).

По завершении проверки эмулятор остановлен, пакет удалён, временные
скриншоты удалены.

### Итог

Фреймворк Rune работоспособен на ОС Аврора (эмулятор 5.2.0.180) в режиме
CPU-рендера при наличии патча окна `wl_shell`: окно открывается, UI
отрисовывается, тапы обрабатываются, процесс не использует GPU/Vulkan.
Ограничения и следующие шаги — в `AURORA_PLAN.md` и `docs/aurora-mvp.md`.

## 2026-12-18 — M0: Device-проверка MVP на MVK-T2101 (armv7hl, Aurora 5.1.6.110)

**Уровень проверки: Device** (эмулятор 5.2.0.180 проверен ранее).

### Стенд и ограничения сессии

- Устройство `mvk` (конфиг `audb`), SSH `defaultuser` по ключу; MVK-T2101,
  Aurora 5.1.6.110, ядро `aarch64` 5.4.161, но userspace 32-битный
  (`getconf LONG_BIT=32`, `lipstick` — ARM EABI5 hard-float), glibc 2.38,
  libstdc++ 6.0.30, экран 1200×2000, 8 ядер Unisoc T618, ~3,7 ГБ RAM.
- `libwayland-client.so.0.21.0` и `libxkbcommon.so.0.0.0` есть, Vulkan нет.
- `audb-agent` и root SSH на устройстве не настроены (`audb doctor`:
  `agent.connected=false`, `rootShell` — `Root SSH is not configured`);
  `audb app launch/stop`, `audb package install/uninstall`, `audb info`
  работают через SSH/RuntimeManager/APM.
- MCP `aurora-docs` в этой сессии недоступен: `echo`, `get_doc_versions`,
  `search` возвращают `Сессия не найдена или истекла`. Это блокер для новых
  решений по документации Авроры; использованы факты устройства (SSH/`audb`),
  локальные проверенные референсы (`photocraft`/`yamusic-rs`) и Platform SDK,
  без догадок.

### Реализовано

- `opencode/aurora/Cross.toml`: для `armv7-unknown-linux-gnueabihf` задан
  `Dockerfile.armv7hl` и `volumes = ["AURORA_REPO_ROOT"]` — корень
  `OpenCodeAurora` монтируется по тому же пути, чтобы работала
  path-зависимость `../../rune-aurora/crates/rune`.
- `opencode/aurora/Dockerfile.armv7hl`: Ubuntu 22.04 + GCC 12
  (`gcc-12-arm-linux-gnueabihf`, `g++-12-arm-linux-gnueabihf`, cross libc/
  libstdc++). Штатный образ cross 0.2.5 (Ubuntu 16.04, glibc 2.23) падал при
  линковке на `gettid`/`memfd_create`; Ubuntu 22.04 даёт glibc 2.35 ≤ 2.38.
- `opencode/packaging/aurora/build.sh`: аргумент `armv7hl` (cross-сборка в
  `opencode/aurora/target-cross-armv7hl`), проверка ELF32/ARM/EABI5/
  hard-float/интерпретатора `ld-linux-armhf.so.3`, `GLIBC <= 2.38`,
  `GLIBCXX <= 3.4.30`, экспорт `main`; RPM PSDK `--target "$ARCH"`; новый
  `AURORA_DEVICE` (по умолчанию `emulator`) для `AURORA_INSTALL`/`AURORA_RUN`;
  `LC_ALL=C` для парсинга `readelf`; проверка наличия форка Rune.
- `opencode/packaging/aurora/rpm/ru.lifeteo.opencode.spec` — обновлены
  комментарии/описание под x86_64-эмулятор и armv7hl-устройства; логика не
  менялась. `opencode/aurora/.gitignore` — добавлен `target-cross-*/`.
- Независимый subagent-ревью изменений: блокеров/major нет; исправлены
  minor-замечания (hard-float/интерпретатор в ELF-проверке, текст ошибки
  glibc, проверка форка, комментарий о воспроизводимости образа и
  безвредном предупреждении хост-`strip`).

### Сборка, подпись и установка

- `cd opencode/packaging/aurora && AURORA_SIGN=0 AURORA_VALIDATE=0 ./build.sh armv7hl`
  → cross-сборка за 1 мин 32 с (образ Docker собран заранее), бинарник
  `bin/armv7hl/ru.lifeteo.opencode` 33 205 512 байт, sha256
  `8aa0918426db030f3f6277e5ae7a853b959fcfe7f7e4fd9050e365da5f9bc40f`;
  ELF 32-bit LSB PIE ARM EABI5 hard-float, интерпретатор
  `/lib/ld-linux-armhf.so.3`, `NEEDED` — `libgcc_s.so.1`, `libm.so.6`,
  `libc.so.6`, `ld-linux-armhf.so.3`, `GLIBC max 2.35`, `GLIBCXX` не нужен,
  `main` экспортирован. Хост-`strip` в rpmbuild печатает безвредное
  `Unable to recognise the format` (бинарник уже stripped cargo).
- RPM: `.rpmbuild/RPMS/armv7hl/ru.lifeteo.opencode-0.1.0-1.armv7hl.rpm`
  (15 090 691 байт, sha256
  `52198b2093faa4dd4ffd4d79d5346da7404045e0879c215b6d94c41424dcd11e`).
  Тестовый `regular` Key ID `1d8521d0…` на MVK в
  `/etc/keys/packages/revocation.conf` (`blacklisted`), поэтому оператор
  подписал RPM вручную developer-сертификатом `lifteo.ru` (`Subgroup:
  regular`, Key ID `680aef80…`; `KEY_PASSPHRASE` не печатался).
  `rpm-validator -p regular`: OK (только warning про пустой rpath).
- `audb --device mvk package install …` → `installed: true, verified: true`;
  APM: `/opt/app/ru.lifeteo.opencode/0.1.0-1/`, symlink
  `/usr/bin/ru.lifeteo.opencode`, `.desktop`/иконки; `APM.GetPackage` вернул
  `general.version=0.1.0-1`, `certificate.id=680aef80…`;
  sha256 установленного бинарника
  `8aa0918426db030f3f6277e5ae7a853b959fcfe7f7e4fd9050e365da5f9bc40f` совпал
  со сборкой.

### Проверка на устройстве

1. Запуск через RuntimeManager: `audb --device mvk app launch
   ru.lifeteo.opencode` → `launched: true`, Pid 7103 (firejail), внутренний
   процесс `/usr/bin/ru.lifeteo.opencode` Pid 7136; topmost-окно
   `privateTopmostWindowProcessId` → `(7136,)`; `VmRSS` 30 368 кБ; в
   `/proc/7136/maps` только `libwayland-client.so.0.21.0`,
   `libxkbcommon.so.0.0.0` и системные библиотеки; `libvulkan`/`libEGL`/
   `libGLES` отсутствуют.
2. Прямой запуск из SSH с захватом stderr: PID 6958, topmost `(6958,)`;
   журнал:
   `RUNE_AURORA_MVP_START version=0.1.0 window=360x640 renderer=cpu-only`,
   `RUNE_AURORA_MVP_ENV WAYLAND_DISPLAY=../../display/wayland-0`,
   `XDG_RUNTIME_DIR=/run/user/100000`, `HOME=/home/defaultuser`;
   `xkbcommon: ERROR: couldn't find a Compose file for locale "C"` (безвредно).
3. Ввод: в `/dev/input/event3` (`himax-touchscreen`, диапазон X 0..1199,
   Y 0..1999) инжектированы три касания protocol B в точку (180, 366);
   в лог пришли `RUNE_AURORA_MVP_TAP 1`, `2`, `3` — кнопка `Taps: N`
   отрисована и принимает касания. `VmRSS` 30 696 кБ, `VmSize` 68 652 кБ,
   9 потоков; карты — `libwayland-client`/`libxkbcommon`/glib/gio/libstdc++
   и т. п., без Vulkan/EGL/GLES.
4. Наблюдение: окно 360×640 с scale 1 на экране 1200×2000 выглядит мелким
   (тап в (180,366) попал в кнопку, т. е. окно в (0,0) и без масштабирования);
   масштаб/геометрия — задача F4.
5. Ограничения проверки: скриншот не снимался — `audb-agent`/root SSH нет, а
   `org.nemomobile.lipstick.saveScreenshot` отвечает `AccessDenied` (нет
   группы `privileg`); запуск тапом по иконке Home-экрана не автоматизирован,
   проверен запуск через RuntimeManager (`audb app launch`).
6. После проверки: `audb --device mvk app stop`, `audb --device mvk package
   uninstall ru.lifeteo.opencode` (`uninstalled: true`), проверено удаление
   `/opt/app/ru.lifeteo.opencode`, `/usr/bin/ru.lifeteo.opencode`,
   `.desktop`/иконок и временных файлов в `/run/user/100000`; topmost снова
   `(0,)`, APM `PackageNotExist`.

### Итог

MVP Rune (CPU-only, `wl_shell` fallback) работает на реальном устройстве
MVK-T2101 (Aurora 5.1.6.110, armv7hl): RPM собирается cross-ом, ставится
через APM с developer-подписью, окно открывается под firejail и через прямой
запуск, касания через реальный touchscreen-ввод доходят до кнопки, Vulkan/EGL
не используются, RSS ≈ 30 МБ. Открытые задачи: масштаб/геометрия окна,
Maliit, aarch64, полный `opencode-desktop`, постоянный форк Rune; MCP
`aurora-docs` в сессии был недоступен.

## 2026-12-19 — M1: реальный `opencode-desktop` на эмуляторе, NeedsGpu-скан и F2/F3

**Уровень проверки: Emulator** (AuroraOS-5.2.0.180, x86_64); реальное
устройство в этой сессии не проверялось. Части работы: **Compiled + Tested
(host)** — патч форка Rune F2/F3 (юнит-тесты Rune на хосте, файлы не
закоммичены), **Host-run** — сборка и упаковка.

### Задача

Собрать реальный `opencode-desktop` из `packages/desktop` для эмулятора
x86_64, снять фактический список `NeedsGpu` по UI/сценам, реализовать в форке
Rune деградацию CPU-эффектов (F2) и автоматический CPU-only на Авроре без
правки `opencode` (F3), проверить установку и запуск на эмуляторе.

### Сборка `opencode-desktop` (host, x86_64)

- `packaging/aurora/build.sh` для `x86_64` теперь собирает
  `opencode-desktop` из `packages/desktop` (профиль `release-quick`,
  дефолтные фичи, тулчейн `1.99.1` из `packages/desktop/rust-toolchain.toml`);
  ветка `armv7hl` по-прежнему собирает MVP-крейт `opencode/aurora` cross-ом.
- Подключение локального форка Rune без правки
  `packages/desktop/Cargo.toml`/`Cargo.lock`: `build.sh` генерирует в
  игнорируемом `.aurora-build/` конфиг Cargo с
  `[patch."https://github.com/anomalyco/rune"]` на 19 прямых
  git-зависимостей Rune (в т. ч. `rune-kit-core` из `crates/rune-kit-core`,
  `rune-theme-opencode` из `themes/opencode`) и `[resolver] lockfile-path` на
  копию upstream `Cargo.lock` в `.aurora-build/Cargo.lock`; Cargo не меняет
  upstream-манифесты/лок. Сборка без `--locked`.
- Флаги/переменные: `AURORA_DESKTOP_TARGET_DIR` (по умолчанию
  `opencode/aurora/target-desktop`; относительный путь нормализуется от
  корня `opencode/`), `AURORA_BUILD_JOBS` (по умолчанию 8), `RUSTFLAGS` с
  `-C link-arg=-Wl,--export-dynamic` (экспорт `main` для `silica-qt5`/
  `rpm-validator`).
- Холодная сборка: 8 мин 03 с (16 CPU, `-j8`, target в `/tmp` через
  `AURORA_DESKTOP_TARGET_DIR`), target ~3,4 ГБ; пересборка после перевода на
  git-пин форка — 5 мин 56 с. Внешняя зависимость
  `crates/terminal/build.rs` при холодном кэше скачивает Zig 0.17 и Ghostty
  для `libghostty-vt.a` (кэш `~/.cache/seer/ghostty-vt`). На диске `/home`
  свободно ~9 ГБ — для полной сборки может требоваться внешний
  target-каталог.
- Бинарник до упаковки (итоговая сборка с git-пином форка): 286 058 920 байт
  (sha256 `278e2046875eef3f760f8a299840102b2ab802a3fff1ffc7da6d61a08880d46f`),
  x86_64 ELF PIE, `GLIBC max 2.35`,
  `GLIBCXX` не требуется, `NEEDED` — только `libgcc_s.so.1`, `libm.so.6`,
  `libc.so.6`, `ld-linux-x86-64.so.2`, `main` экспортирован.
- RPM: 100 123 611 байт, sha256
  `892cde654b0b5e96ae0c7e3b25495c2e2dd544de6708c98b4ba797cf41e90987`
  (с `Permissions=Internet`);
  подписан тестовым regular-сертификатом (`rpmsign-external dump`: `Noname
  developer`, Group developer, Subgroup regular, Key ID `1d8521d0…`);
  `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).
- `.desktop` обновлён: `Name`/`Name[ru]=OpenCode`, `Comment`/`Comment[ru]`
  («OpenCode (Rune)» / «OpenCode (Rune) для ОС Аврора»),
  `Exec=/usr/bin/ru.lifeteo.opencode`; в spec обновлены
  `Summary`/`Description` под реальный клиент/MVP.

### NeedsGpu-скан на эмуляторе (до F2/F3)

На собранном `opencode-desktop` прогнаны все 367 сцен из `--list-scenes` на
эмуляторе с
`RUNE_CPU_FIRST=only RUNE_GPU_LOG=1 --renderer cpu --fixture ... --launch-trace`
(2 воркера):

- 197 сцен без `/` в имени + 144 стори с `/` (для них имена файлов
  санитизированы); всего 367 логов, из них 221 trace-JSON;
- в логах: 0 строк `needs the GPU`, 0 `panic`, 0 `no GPU`;
- в trace-JSON: 0 марок `cpu_first.needs_gpu`/`cpu_first.degraded_paint`,
  notes пусты; только `cpu.side`/`frame.first.cpu`.

Вывод: базовый UI/сцены на CPU идут без блокеров. Статически потенциальные
триггеры (в сценах не проявились): `Effect` (Office-превью pages/sheets и
egg), `ElementShader` (сторонние плагины `ui.shader`), `SlugText` (если
пользователь выберет Slug-сглаживание), `NativeSurface` (browser-pane уже
переключается на CPU-пиксели в software-tier); `LayerMask`/`LinearBlend` в
opencode не используются.

### Патч форка Rune F2/F3 (Compiled + Tested host; закоммичено локально 2026-12-19)

- **F2** (`rune-aurora/crates/rune-host/src/window/cpu_first.rs`): в
  `needs_gpu_policy`, ветка `Waiting | Building`, для `CpuFirst::Only` все
  `degradable` причины кроме `NativeSurface` (`Effect`, `ElementShader`,
  `LayerMask`, `LinearBlend` и косметика) возвращают `PaintDegraded +
  StayOnCpu` на первом кадре и mid-session, при `Policy::Automatic` и
  `Pinned`; `NativeSurface` и недеградируемые (`SlugText`, `OutlineGlyph`,
  `UnknownKind`, `Target`) по-прежнему эскалируют; `Auto`/`Gpu`/`Off`/
  `SoftwareDeferred`/`Failed`/`HandingOver` не менялись.
- **F3**: `aurora_os_release()` — чистый парсер `/etc/os-release`
  (`ID=auroraos`, кавычки/пробелы, комментарии игнорируются);
  `running_on_aurora()` — `OnceLock` + чтение `/etc/os-release`, только
  `cfg(target_os = "linux")`, иначе false; `resolve_with_aurora`/
  `resolve_effective`: при `RUNE_CPU_FIRST` не задан и builder
  `CpuFirst::Auto` на Авроре → `Only`; любой заданный env/иной режим/обычный
  Linux без изменений; `effective()` использует это.
- Дополнительно (по ревью):
  `crates/rune-host/src/render/warm.rs` `start_for` использует
  `resolve_effective`, чтобы на Авроре `Auto` + пустой env не запускал
  спекулятивный GPU-prewarm (на эмуляторе до исправления при запуске без env
  был `rune: no GPU...`, после — исчез);
  `crates/rune-host/src/window/cpu_first/feature_warn.rs` учитывает
  Aurora-дефолт для `warn_missing_cpu_boot`;
  `crates/rune/src/window/dispatch_env_tests.rs` сделан независимым от ОС
  хоста; `crates/rune/src/window/win32/handover_tests.rs` обновлён под F2
  (Windows-only, не компилировался/не запускался, проверен
  rustfmt-парсингом); `crates/rune/src/window/cpu_first_tests.rs` обновлены/
  добавлены тесты; новый changelog
  `rune-aurora/changelog/unreleased/2026-12-19-aurora-cpu-only.md`.
- Проверки: `cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
  `cargo test -p rune --lib window::dispatch_env_tests` — 7 passed, 1 ignored
  (child-тест `effective_env_child` прошёл); `cargo check -p rune-host` — OK
  (существующие предупреждения); `cargo clippy -p rune-host --lib` — новых
  замечаний в затронутых файлах нет; `bash scripts/file-size.sh` — errors 0
  (`cpu_first.rs` 799 строк, `cpu_first_tests.rs` 997).

### Проверка на эмуляторе после F2/F3 (финальный RPM)

- `audb emulator package install` (после uninstall предыдущей версии) →
  `installed: true, verified: true`; итоговый RPM собран уже с git-пином форка
  `ce0e208a…` и `Permissions=Internet`.
- Установленный бинарник:
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
  `/usr/bin/ru.lifeteo.opencode` →
  `/opt/app/.../current/bin/ru.lifeteo.opencode`), sha256
  `d446ad9c093007bfddba0d2bbfe2c46813b0a2a8ba18ba25e1ecd13986a8bbc0`.
- Запуск `audb --device emulator app launch ru.lifeteo.opencode`
  (RuntimeManager/firejail) и запуск тапом по иконке Home (после первого
  запуска через RuntimeManager, чтобы лончер обновил плитку) открывают окно.
- Процесс без `RUNE_CPU_FIRST` в окружении (`WAYLAND_DISPLAY=../../display/wayland-0`,
  `XDG_RUNTIME_DIR=/run/user/100000`); в `/proc/<pid>/maps` только
  `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
  библиотеки, нет `libvulkan`/`libEGL`/`libGLES`; `VmRSS` ≈ 143 580 кБ,
  `VmSize` ≈ 1 576 384 кБ, 17 потоков; после добавления `Permissions=Internet`
  первый запуск показал диалог разрешений («Интернет», «Уведомления»), после
  «Разрешить» окно открылось; в journal нет `rune: no GPU`/
  `needs the GPU` (только безвредный xkbcommon Compose и сообщения про
  отсутствие локального `opencode` CLI/sidecar).
- Live-режим без CLI показывает экран «Сервер OpenCode не найден» (ожидаемо,
  приложение работает); sidecar в firejail пишет
  `GET /api/plugin ... Operation not supported (os error 95)`.
- Прямой запуск установленного бинарника из SSH без `RUNE_CPU_FIRST` с
  `--fixture /tmp/fixture.json --scene session --launch-trace` и
  `RUNE_GPU_LOG=1`: без ошибок/`needs the GPU`/`no GPU`, marks только
  `cpu.side`/`frame.first.cpu`, notes пусты; сцена сессии отрисовывается.

### Форк `danilvoe/rune`, ветка `aurora` и закрепление ревизии (2026-12-19)

- Локальный `rune-aurora/` переведён на форк
  [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git): `origin` перенастроен на форк,
  ветка `aurora/mvp` переименована в `aurora` и запушена
  (`git push -u origin aurora`); закреплённая ревизия —
  `ce0e208a5208ce1375e5fcc551b8bf42ffc414cd` (коммиты `98b49f21` wl_shell, `61754083` F2/F3,
  `62276728`/`032693b8`/`ce0e208a` документация; ветка `dev` форка новее —
  `521264d3`, наша ветка `aurora` намеренно базируется на пине
  `e0f37acc7267` из `packages/desktop/Cargo.toml`).
- `opencode/aurora/Cargo.toml`: path-зависимость
  `../../rune-aurora/crates/rune` заменена на
  `rune = { git = "https://github.com/danilvoe/rune.git", rev = "ce0e208a5208ce1375e5fcc551b8bf42ffc414cd" }`;
  `opencode/aurora/Cargo.lock` перегенерирован (записи source форка).
- `opencode/packaging/aurora/build.sh`: config-патч для 19 прямых
  git-зависимостей Rune теперь указывает
  `{ git = "https://github.com/danilvoe/rune.git", rev = "ce0e208a5208ce1375e5fcc551b8bf42ffc414cd" }` (переопределяется
  `AURORA_RUNE_FORK_URL`/`AURORA_RUNE_FORK_REV`); локальный клон форка для
  сборки не требуется. `aurora/Cross.toml`/`Dockerfile.armv7hl` обновлены:
  mount `AURORA_REPO_ROOT` убран, в образ добавлен `git`.
- `rpm/ru.lifeteo.opencode.desktop`: `Permissions=Internet` (сверено с
  `aurora-docs` 5.2.0 `desktop_requirements`: `Internet` — подключение к
  сети, профиль «Все»); MCP `aurora-docs` в этой части сессии был доступен.
- Проверка: сборка `opencode-desktop` с git-патчем форка прошла (5 мин 56 с),
  RPM подписан/валидирован (`rpm-validator OK`), установлен и запущен на
  эмуляторе; после добавления `Permissions=Internet` первый запуск показал
  диалог разрешений Авроры («Интернет», «Уведомления»), после «Разрешить»
  окно открылось, CPU-only (без `libvulkan`/EGL/GLES, `VmRSS` ≈ 143 580 кБ,
  17 потоков).

### Замечания ревью 2026-12-19 (зафиксированы)

- Исправлено: prewarm на Авроре (`warm.rs` → `resolve_effective`, на эмуляторе
  исчезло `rune: no GPU...`); `warn_missing_cpu_boot` учитывает
  Aurora-дефолт; `dispatch_env_tests` не зависит от ОС хоста; относительный
  `AURORA_DESKTOP_TARGET_DIR` нормализуется.
- Решено по восстановлении MCP `aurora-docs`: `Permissions=Internet` добавлен
  в `.desktop` (сверено с `desktop_requirements`/`user_data` 5.2.0); доступ к
  проектам/`UserDirs` — отдельная задача. Открыто: реальные триггеры
  `Effect`/`ElementShader`/`SlugText` в UI не
  воспроизведены; Windows-only `win32/handover_tests.rs` обновлён, но не
  компилировался/не запускался; `cpu_first_tests.rs` — 997/1000 строк
  (следующие тесты выносить в отдельный файл); стилистическая заметка к
  `trim_matches` (clippy новых замечаний не дал); armv7hl-реальный desktop не
  собирался; форк опубликован (F1 выполнен).

### Ограничения и блокеры

- MCP `aurora-docs` в начале сессии работал, затем истёк (`Сессия не найдена
  или истекла`) и позже восстановился. Список разрешений `.desktop` сверен:
  добавлено `Internet` (сеть; профиль «Все»); доступ к проектам/пользовательским
  файлам (`UserDirs`/`Documents` и т. п.) — отдельная задача.
- Локальный сервер/`opencode-cli` в пакет не входит; sidecar в firejail
  пишет `GET /api/plugin ... Operation not supported (os error 95)`.
- Геометрия/масштаб окна (F4) на эмуляторе: окно в левом верхнем углу,
  интерфейс компактный; не исправлялось.
- Реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI на эмуляторе не
  воспроизведены (Office-движок/плагин shaders/настройка Slug); F2 покрыт
  unit-тестами Rune и существующими degraded-render тестами.
- Windows-тест обновлён, но не прогонялся; armv7hl-реальный desktop не
  собирался (packaging armv7hl пока MVP); устройство в этой сессии не
  проверялось.
- Форк Rune опубликован: `https://github.com/danilvoe/rune.git`, ветка `aurora`,
  закреплённая ревизия `ce0e208a5208ce1375e5fcc551b8bf42ffc414cd` (коммиты `98b49f21`, `61754083`, `62276728`,
  `032693b8`, `ce0e208a`); `opencode/aurora/Cargo.toml` и config-патч
  `packaging/aurora/build.sh` переведены с path на git-пин — F1 выполнен.

Подробности — `docs/aurora-desktop.md`, `packaging/aurora/README.md`,
`AURORA_PLAN.md`, `AURORA_FORK.md`, `../rune-aurora/AURORA_PLAN.md`.

## 2026-12-19 — M1/F4: окно 720×1600, UI 2× и qt_surface_extension на эмуляторе

**Уровень проверки: Emulator** (AuroraOS-5.2.0.180, x86_64); для патча
форка Rune — **Compiled + Tested (host)**. Реальное устройство не
проверялось.

### Задача

Закрыть F4 в объёме эмулятора: разобраться с геометрией/масштабом окна
`opencode-desktop` на `wl_shell`, отправить `qt_surface_extension` свойства
(ориентация/статусбар), проверить in-window меню, ввод и буфер обмена.

### Эмпирическая разведка на эмуляторе (probe-клиент)

Временный probe-клиент на `libwayland-client` (вне репозитория) и
`wayland-info` (скопирован на эмулятор) показали:

- `wl_output` mode 720×1600, `scale=1`, `transform=0`; глобалы: `wl_shell`
  v1, `qt_surface_extension` v1, `wp_viewporter` v1,
  `wl_data_device_manager` v1, `zwp_text_input_manager_v2` v1; нет
  `xdg_wm_base`, `wp_fractional_scale`, `zwp_text_input_manager_v3`.
- `set_toplevel()` с буфером 720×800 — configure не приходит (окно 720×800 в
  левом верхнем углу); `set_toplevel()` с буфером 720×1600 занимает весь экран.
- `set_fullscreen(Default, 0, None)` / `set_maximized(None)` дают
  `wl_shell_surface.configure(edges=0, w=720, h=1600)`; `onscreen_visibility`
  fullscreen → 5, maximized → 4.
- `qt_extended_surface.update_generic_property("STATUSBAR_VISIBLE",
  QVariant(bool))`: `[0,0,0,1,0,1]` показывает системный статусбар overlay,
  `[0,0,0,1,0,0]` скрывает; `set_content_orientation_mask(1)` принимается.
  Lipstick шлёт клиенту `SOFTBUTTONS_HEIGHT` (int, 0 на эмуляторе).
- Причина мелкого UI: `rune-host` `text_scale` на Linux читает GNOME
  portal/GSettings, которых на Авроре нет → `Cx::system_text_scale()=1.0`;
  референс `yamusic-rs` использует прикладной масштаб 2× на Авроре, не меняя
  `wl_output.scale`.

### Патч форка Rune (Compiled + Tested host; коммит `79bcdb16`)

- `crates/rune-core/src/env.rs`: общие `aurora_os_release(content)` и
  `running_on_aurora()` (`OnceLock`, `/etc/os-release`, только Linux; вне
  Linux/wasm — false); `rune-host` `cpu_first` и `feature_warn` делегируют.
- `crates/rune-host/src/platform/text_scale.rs`: на Linux при
  `running_on_aurora()` `platform_current`/`platform_cached` возвращают
  `AURORA_UI_SCALE = 2.0` без portal/GSettings; `RUNE_TEXT_SCALE` и test
  overrides выше приоритетом; `set_linux_display` прогревает детект.
  В opencode `effective_zoom = user_zoom * system_text_scale` применяется
  один раз через `cx.zoom` (двойного масштабирования нет).
- `crates/rune-window/src/unix/wayland/{aurora.rs,aurora_tests.rs,mod.rs,event_loop.rs}`:
  только в ветке `wl_shell` при `running_on_aurora()` начальный
  `size`/`floating_size` = логический размер наибольшего `wl_output`
  (transform/scale учтены); обычное окно остаётся `set_toplevel()` (не
  превращается в maximized/fullscreen), `maximized`/`fullscreen` — как раньше;
  перед первым `wl_surface.commit()` шлются
  `set_content_orientation_mask(Orientation::PortraitOrientation)` и
  `update_generic_property("STATUSBAR_VISIBLE", QVariant(false))`.
  xdg-ветка и обычный Linux не изменены; changelog
  `rune-aurora/changelog/unreleased/2026-12-19-aurora-wl-shell-window.md`.
- Проверки: `cargo check -p rune-core` OK; `cargo check -p rune-window
  --features wayland,wayland-dlopen` и `--tests` OK; `cargo check
  --features wayland-core`/`--tests` OK; `cargo test -p rune-window --lib
  --features wayland,wayland-dlopen` — 118 passed (включая 5 новых);
  `cargo check -p rune-host` OK; `cargo test -p rune --lib
  window::cpu_first::tests` — 27 passed; `cargo test -p rune --lib
  platform::text_scale` — 14 passed; clippy по `rune-host`/`rune-window` без
  новых замечаний в затронутых файлах; `scripts/file-size.sh` — errors 0.
- Независимое ревью: blocker'ов нет; учтены замечания (прогрев детекта
  Авроры в `set_linux_display`, комментарий про будущий `wl_output.scale>=2`,
  фиксация ограничений).
- Форк запушен: `79bcdb16` (`feat(rune-window): Aurora OS wl_shell window
  sizing, UI scale and qt surface properties`), docs-коммит `030456cc`;
  пин обновлён в `opencode/aurora/Cargo.toml`, `aurora/Cargo.lock` и
  `packaging/aurora/build.sh`.

### Сборка, RPM и эмулятор (Emulator x86_64)

- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop ./build.sh x86_64`:
  сборка 5 мин 37 с (`release-quick`, форк `79bcdb16`), бинарник 286 049 784
  байт (sha256
  `032b7673c54c71e84cdfea9999235f6194a4ec71e268befb90643a807e722bc7`),
  `GLIBC max 2.35`, `GLIBCXX` не требуется; RPM 100 126 369 байт (sha256
  `dea8b7770ace415f98c72f039aca8555061f620783c7b183273bf7dc9d74ae63`),
  подписан test regular, `rpm-validator -p regular` OK (warning пустой rpath).
- Установка на эмулятор → `installed: true, verified: true`; после
  переустановки разрешение `Internet` выдано `audb permission grant
  ru.lifeteo.opencode --all-requested --disable-prompt` (диалог отключён).
- Запуск `audb app launch` и тап по карточке/иконке OpenCode на Home: окно
  занимает весь экран (QMP-скриншот 360×800 = физические 720×1600), UI 2×
  (layout 360×800 pt, узкая раскладка), системного статусбара-оверлея нет.
- Прямой запуск с `WAYLAND_DEBUG=client RUNE_GPU_LOG=1 --fixture
  /tmp/fixture.json --scene session --launch-trace`: в протоколе
  `set_toplevel`, `qt_extended_surface.set_content_orientation_mask(1)`,
  `update_generic_property("STATUSBAR_VISIBLE", array[6])`, буфер
  `create_buffer(…, 720, 1600, 2880, …)`; `set_buffer_scale`/`set_destination`
  не требуются (scale 1).
- Ввод/меню: тап по меню (surface-local 52,42) даёт `wl_touch.down/up` и
  открывает in-window меню OpenCode; тап по композеру открывает in-window
  выбор модели; `wl_keyboard.enter/leave` приходит; экранной клавиатуры
  Maliit нет (F5; `audb text` требует клавиатуру).
- Память/карты: `VmRSS` ≈ 144 892 кБ (рантайм), `RssAnon` ≈ 14 868 кБ,
  15 потоков; в `/proc/<pid>/maps` только `libwayland-client.so.0.23.1`,
  `libxkbcommon.so.0.0.0` и системные библиотеки; нет
  `libvulkan`/`libEGL`/`libGLES`; в журнале нет `rune: no GPU`/`needs the
  GPU`/`panic`.
- Буфер обмена: probe подтвердил `wl_data_device.set_selection` с
  `text/plain;charset=utf-8` (композитор запрашивает data source), но чтение
  требует фокуса клиента; copy/paste в UI opencode ещё не проверен.
- Ограничения/наблюдения: в live-диалоге «Сервер OpenCode не найден» на
  360 pt текст третьей кнопки выходит за правый край диалога (вёрстка
  opencode, не Rune; fixture-сцена «session» помещается); устройство
  5.1.6/armv7hl/TrustPhone не проверялось; клиентский статусбар скрыт
  (`STATUSBAR_VISIBLE=false`), показ потребует safe-area отступа; все
  `wl_shell`-окна на Авроре (включая settings/aux) получают размер экрана;
  при будущем `wl_output.scale>=2` 2× text scale и scale окна перемножатся.
- После проверки: пакет удалён, временные probe-файлы и скриншоты удалены,
  эмулятор остановлен.

Подробности — `docs/aurora-desktop.md` §5a, `AURORA_PLAN.md`,
`AURORA_FORK.md`, `../rune-aurora/AURORA_PLAN.md`.

## 2026-12-19 — M1+: доступ к пользовательским каталогам и локальный сервер на эмуляторе

**Уровень проверки: Emulator** (AuroraOS-5.2.0.180, x86_64); для правок
`packages/desktop` — **Compiled + Tested (host)** (`cargo check -p
opencode-desktop --profile release-quick --locked` с апстрим-пином Rune,
сборка `release-quick` с форком Rune через config-патч, `guardrails: 14/14`).
Устройство (5.1.6/armv7hl/TrustPhone) не проверялось.

### Задача

Продолжить план M1+ на эмуляторе: дать приложению доступ к пользовательским
каталогам (`UserDirs`) и включить локальный сервер/`opencode-cli`/sidecar,
чтобы `opencode-desktop` работал в live-режиме в песочнице Sailjail/firejail,
а данные сохранялись между запусками.

### Разведка и решения

- На эмуляторе подтверждено, что `~/.local/share/rune-opencode` и
  `~/.local/state/rune-opencode` вне whitelist-каталогов Sailjail живут
  только внутри sandbox-сессии и исчезают на хосте после выхода; persist
  только `~/.local/share/ru.lifeteo/opencode`, `~/.config/ru.lifeteo/opencode`,
  `~/.cache/ru.lifeteo/opencode` (Org `ru.lifeteo`, App `opencode`), плюс
  данные организации/общие каталоги.
- Ошибка `GET /api/plugin ... Operation not supported (os error 95)` из
  прошлой сессии была следствием неприменённого разрешения `Internet`:
  после выдачи `Internet` и перезапуска loopback-соединение разрешено
  (вместо 95 — `Connection refused (111)` при отсутствии слушателя).
- По `aurora-docs` 5.2.0 сверено: `Permissions=Internet;UserDirs`
  (профиль `regular` допускает `UserDirs`; `user_data` — `UserDirs` даёт
  `~/Documents`, `~/Downloads`, `~/Public`, `~/Music`, `~/Pictures`,
  `~/Videos`, но не произвольные подкаталоги `~`);
  дополнительные исполняемые файлы разрешены в `/usr/libexec/<пакет>/*`
  (не в `/usr/bin` — `rpm-validator` отклонил как `Executable is in wrong
  location`); данные пакета — в `/usr/share/<пакет>/...`.
- `opencode-cli` 2.6.3 получен официальным
  `packages/desktop/scripts/fetch-cli.mjs --target linux-x64` (npm
  `@opencode/cli-linux-x64-baseline@2.6.3`, 269 670 576 байт, `GLIBC max
  2.17`), Bun single-file; версия совпадает с `packages/cli/package.json`.

### Изменения

- `packages/desktop` (общий код, только Linux+Aurora; отличия — в
  `AURORA_FORK.md`):
  - `workspace/system/dirs.rs`: локальный детект Авроры по `/etc/os-release`
    (`ID=auroraos`, `OnceLock`), `init_aurora_env` направляет XDG-корни в
    `~/.local/share/ru.lifeteo/opencode`,
    `.../state`, `~/.config/ru.lifeteo/opencode`,
    `~/.cache/ru.lifeteo/opencode` (если переменные не заданы и нет
    `RUNE_DIRS_ROOT`), `apply_aurora_child_env` пробрасывает их sidecar,
    `aurora_xdg_locked` не даёт saved-env перетереть XDG;
  - `lib.rs`: вызов `dirs::init_aurora_env()` в начале `run_native()`;
  - `workspace/servers/sidecar/shell_env.rs`: Aurora XDG-корни
    применяются после login-shell, но до `apply_service_overrides`; при
    Авроре saved-env вырезает `XDG_*`; `login_env` также получает корни;
  - `workspace/servers/sidecar/cli.rs`: поиск bundled CLI в
    `prefix/libexec/<stem>/` и (на Авроре) `prefix/libexec/`;
    версия читается из `opencode-cli.version` рядом или из `<prefix>/data/`
    (APM-перенос `/usr/share/<пакет>/`).
- `packaging/aurora`:
  - `.desktop`: `Permissions=Internet;UserDirs`;
  - `build.sh`: `AURORA_CLI_VERSION` (из `packages/cli/package.json`),
    `AURORA_CLI_DIR`, загрузка/кэш `opencode-cli`, запись
    `bin/x86_64/opencode-cli.version`, проверка `--version`/`GLIBC`,
    strip только main-бинарника, для x86_64 `rpmbuild --define "__strip
    /bin/true"` (Bun payload не стрипается);
  - spec: `opencode-cli` в `%{_libexecdir}/ru.lifeteo.opencode/`,
    `opencode-cli.version` в `%{_datadir}/ru.lifeteo.opencode/`;
  - README/план/отчёт обновлены.

### Проверки (host)

- `cargo check -p opencode-desktop --profile release-quick --locked` с
  обычным `packages/desktop/Cargo.toml`/`Cargo.lock` (апстрим Rune
  `e0f37acc…`, без config-патча форка) — OK (только существующие
  предупреждения `timeline-extras`/`plugin_host`), 1 мин 30 с;
- сборка `build.sh x86_64` (`release-quick`, форк Rune `79bcdb16`, target
  `/tmp/aurora-target-desktop`, `AURORA_BUILD_JOBS=8`,
  `AURORA_CLI_DIR=/tmp/aurora-cli-263`) — OK;
  бинарник main 231 873 504 байт (после strip; sha256
  `66b34633b3ab8c99c8f35c6838cc19ba25836ed4496e29ac5a15cf3e03043143`),
  `opencode-cli` 269 670 576 байт (sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`),
  `GLIBC max` 2.35/2.17, `main` экспортирован;
- RPM 221 155 396 байт (sha256
  `c826a052c6ba61b597ace79d64d8cd79d9c832302340fc27c288d34ec2354512`),
  подписан test regular, `rpm-validator -p regular` — OK (единственное
  warning про пустой rpath);
- `scripts/guardrails.sh` из `packages/desktop` — 14/14 passed; `file-size`
  errors 0 (`lib.rs` 789, `cli.rs` 793, `dirs.rs` 294, `shell_env.rs` 405);
  независимое ревью: blocker про зависимость от API форка Rune и замечания
  про версию CLI/порядок env/`RUNE_DIRS_ROOT` исправлены.

### Проверка на эмуляторе (Emulator x86_64)

- Установка через `audb --device emulator package install` (чистая
  установка после uninstall) → `installed: true, verified: true`; раскладка
  APM: `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode`,
  `.../libexec/opencode-cli`, `.../data/opencode-cli.version`; symlink-и
  `/usr/libexec/ru.lifeteo.opencode/opencode-cli` и
  `/usr/share/ru.lifeteo.opencode/opencode-cli.version`; sha256
  установленных файлов совпадают с локальными.
- Разрешения выданы `audb permission grant ru.lifeteo.opencode
  --all-requested --disable-prompt` (`declared/granted = Internet, UserDirs`).
- Запуск `audb app launch ru.lifeteo.opencode`: процесс desktop под
  firejail, spawn-ится `opencode-cli serve --service` pid 3163 (в sandbox —
  через staged-копию
  `.../.local/share/ru.lifeteo/opencode/rune-opencode/cli/2.6.3-x64-ad17f7241abb/opencode-cli`),
  слушает `127.0.0.1:49374`; `service.json` в
  `.../.local/share/ru.lifeteo/opencode/state/opencode/service.json`
  (version 2.6.3); `GET /api/info` и `/api/plugin?location[directory]=
  /home/defaultuser` → 200 (13869 байт), `/api/project` возвращает
  `/home/defaultuser/Documents/Проект по умолчанию` и `/home/defaultuser`.
- Все данные — в постоянных каталогах:
  `~/.local/share/ru.lifeteo/opencode/{rune-opencode,opencode,state}`,
  `~/.config/ru.lifeteo/opencode/opencode`, `~/.cache/ru.lifeteo/opencode`;
  в sandbox видны реальные `~/Documents` (создан
  `Documents/Проект по умолчанию`), `~/Downloads`, `~/Public` (mountinfo:
  rw-bind), прочие пользовательские данные не теряются; после `app stop` файлы
  оставались на хосте, `service.json` удалён; после повторного запуска
  `service.json` пересоздан (новый id/pid), проект/БД сохранились (тот же
  id, `created`), API снова отвечает.
- Память/карты: desktop `VmRSS` ≈ 158–160 МБ (17–25 потоков в зависимости от
  фазы/перезапуска); `opencode-cli` `VmRSS` ≈ 347–462 МБ (Bun, колеблется),
  11–12 потоков; в
  картах desktop только `libwayland-client.so.0.23.1`,
  `libxkbcommon.so.0.0.0` и системные библиотеки (без
  Vulkan/EGL/GLES); в журнале нет `rune: no GPU`/`needs the GPU`/`panic`;
  transient `Connection refused (111)` при старте до поднятия sidecar —
  ожидаемо, затем ошибок нет.
- Ограничения: Bun CLI только x86_64 (armv7hl не поддерживается
  сборкой Bun; ветка armv7hl остаётся MVP); staged-копия CLI в
  app data занимает ~259 МБ (плюс 270 МБ в `/opt/app`); на устройстве
  стоит проверить `noexec`/IMA для staged CLI и память; `UserDirs` не
  открывает произвольные подкаталоги `~` (проект должен быть в
  Documents/Downloads/Public и т.п.); диалог разрешений при первом запуске
  без `audb permission grant` интерактивно не проверялся; `~/Downloads`/`Export
  logs` и copy/paste в UI не проверялись; устройство 5.1.6/armv7hl/TrustPhone
  в этой сессии не проверялось; временные данные эмулятора и установленный
  пакет подлежат очистке по завершении.

## 2026-12-19 (продолжение): F5 Maliit IME и `Export logs` на эмуляторе; попытка TrustPhone T1

Уровень проверки: **Compiled + Tested (host)** (форк Rune) и **Emulator**
(AuroraOS-5.2.0.180, x86_64). Device-проверка не выполнена.

### Устройство TrustPhone T1 (USB, 192.168.2.15) — не подключилось

- Host-интерфейс `enp198s0f3u2` (`rndis_host`, `0e8d:0a02`) получил DHCP
  `192.168.2.6/24` от server identifier `192.168.2.15`; после этого
  устройство не отвечало на ARP/ICMP (`192.168.2.15 INCOMPLETE`,
  `rx_errors` росли), SSH порт 22 отсутствовал. После переподключения и
  включения «Удалённого соединения» (по `aurora-docs` 5.2.2
  `sdk/app_development/work/launch/device`) ситуация повторилась
  (DHCP/ARP/SSH недоступны, `timeout`/connection refused).
- Первый сброс `authorized` у USB-устройства привёл к `can't set config #1,
  error -71`; после физического переподключения enumeration восстановился,
  но сеть устройства не отвечала. Device-проверка 5.2/5.1.6 не выполнялась;
  пакет для TrustPhone (aarch64) не собирался.

### F5 — Maliit IME (форк `rune-aurora`, коммит `baca8d1e`, запушен)

- Протокол Maliit: peer-D-Bus `org.maliit.server` →
  `/org/maliit/server/address` (`org.maliit.Server.Address.address`) =
  `unix:path=/run/user/100000/maliit-server/dbus-socket,guid=…`; клиент
  экспортирует `/com/meego/inputmethod/inputcontext`
  (`com.meego.inputmethod.inputcontext1`) и вызывает
  `/com/meego/inputmethod/uiserver1`
  (`com.meego.inputmethod.uiserver1`) без destination; `Hello`/шина не
  используются. Эмпирически на эмуляторе: `activateContext()` →
  `updateWidgetInformation(a{sv},b)` → `showInputMethod()`;
  `hideInputMethod()` и `updateWidgetInformation({"focusState":false},
  true)` скрывают клавиатуру; `commitString(s,0,0,-1)` приходит на
  `audb text`; `keyEvent(i,i,i,s,b,i,y)` — на `processKeyEvent`/Backspace;
  `setLanguage`/`setGlobalCorrectionEnabled`/`setRedirectKeys`/
  `setDetectableAutoRepeat`/`updateInputMethodArea`/`activationLostEvent`/
  `imInitiatedHide` обрабатываются и получают ответ.
- Изменения (закоммичены `baca8d1e` и запушены в форк, docs-коммит
  `868ca7c5`; сборка проверена через локальный git-клон рабочей копии
  `file:///tmp/rune-aurora-f5`, код совпадает с `baca8d1e`; временный клон
  удалён):
  - `rune-dbus`: `Connection::connect_peer_address` (SASL `EXTERNAL` +
    `NEGOTIATE_UNIX_FD` без `Hello`);
  - `rune-window`: optional `rune-dbus` в фиче `wayland-full`; новый
    `unix/wayland/maliit/{mod.rs,machine.rs,client.rs,tests.rs}` —
    ленивый поток `rune-maliit-ime`, явная машина `Inactive/Active`
    (`PreeditState`/`PanelState`), один `step(InputEvent) -> Vec<Effect>`,
    `state_information` (cursorRectangle/QRect, hints, hiddenText,
    contentType, winId и др.), преобразование UTF-16→UTF-8 для preedit,
    Qt keyEvent→`KeyboardInput`; reconnect 500 мс, `Disabled` при обрыве/
    выходе; fallback на прямой сокет `$XDG_RUNTIME_DIR/maliit-server/
    dbus-socket` (в firejail session bus идёт через xdg-dbus-proxy);
  - `unix/wayland/{state.rs,event_loop.rs,mod.rs}`: `aurora` прогрет в
    `WaylandState::new`, bridge создаётся лениво при
    `aurora && text_input_manager.is_none()`, `Sync` только при смене
    focused-цели/сброса; `drain_maliit` через `extra_fd` `poll_fds`
    фильтрует по focus/allowed, сбрасывает `maliit_target` после
    `Disabled` (повторный показ после `Hide`/`ActivationLost`) и шлёт
    `Disabled` при закрытии воркера; обычный Linux/`wayland-core` не
    затронуты; в рабочей копии форка добавлены changelog-файлы.
  - `opencode`: `apps/desktop/src/shell/view/home.rs` — `.flex_wrap()` в
    строках кнопок `no_server_home` и `no_servers_connected_home`.
- Независимое ревью (explore-агент, без MCP): blocker'ов нет; исправлены
  major (рассинхрон `maliit_target`/повторный показ после
  `imInitiatedHide`/`activationLostEvent`) и minor: `pluginSettingsLoaded`
  (сигнатура `a(sssia(ssibva{sv}))` + декодирование), потерянный
  `rearm_wakeup` при >64 командах воркеру, `Disabled` при выходе воркера,
  учёт `requestType` в `keyEvent`, маска hints `0x47`/`0x44`, явные
  состояния машины и связи `Disconnected/Connected`, `dispatched_events`
  только при реальной доставке, массив reset-окон, `aurora` вне кадрового
  цикла, `.flex_wrap()` второй строки кнопок; добавлены тесты
  Hide/ActivationLost/Disconnected. Замечание про `WaylandState`/`File I/O`
  закрыто переносом детекта в `new()`.

### Проверки (host)

- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 129
  passed; `cargo test -p rune-dbus` — 36 passed;
- `cargo check -p rune-window` (`--features wayland-core`, `--features
  wayland,wayland-dlopen`, без фич, `--features x11`) — OK;
- `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen` —
  без новых замечаний в `rune-window`;
- `scripts/file-size.sh` — errors 0 (`state.rs` 770, `event_loop.rs` 773,
  `maliit/client.rs` 420, `machine.rs` 381, `mod.rs` 56, `tests.rs` 197);
  `scripts/folder-shape.sh` — errors 0; `packages/desktop`
  `scripts/guardrails.sh` — 14/14 passed;
- сборка `build.sh x86_64`
  (`AURORA_RUNE_FORK_URL=file:///tmp/rune-aurora-f5`,
  `AURORA_RUNE_FORK_REV=1f6366188c2daeb93bc315a9c88d1acf5716ff73`,
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop`,
  `AURORA_BUILD_JOBS=8`, `AURORA_CLI_DIR=/tmp/aurora-cli-263`) — OK:
  бинарник `ru.lifeteo.opencode` 232 052 192 байт (после strip;
  sha256 `4b610c7a42b1e6abf5568b7522d73162f170d1299a85e053b892b654f0815e09`),
  `GLIBC max 2.35`, `GLIBCXX` не требуется, `main` экспортирован;
  `opencode-cli` без изменений 269 670 576 байт (sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 221 219 022 байт (sha256
  `5c852747958f369f3664f534374358d87bdeb4809582606a0768654044f21ead`),
  подписан test regular, `rpm-validator -p regular` — OK (warning пустой
  rpath).
  RPM подписан test regular, `rpm-validator -p regular` — OK (warning
  пустой rpath). Пины обновлены на `baca8d1e…` в
  `opencode/aurora/Cargo.toml`/`Cargo.lock` и `packaging/aurora/build.sh`;
  апстрим-манифесты и `packages/desktop/Cargo.lock` не менялись.
- Форк запушен: `baca8d1e` (`feat(rune-window): Aurora OS Maliit IME
  bridge`), docs-коммит `868ca7c5` в ветку `origin/aurora`; пин форка
  обновлён на `baca8d1e9e8b0517a011b0cd6df8d738d245b01e`.

### Эмулятор (Emulator x86_64)

- Чистая установка финального RPM (`uninstall` + `install` → `installed:
  true, verified: true`), `permission grant --all-requested
  --disable-prompt`, `app launch ru.lifeteo.opencode`.
- Поток `rune-maliit-ime` создан; отладочных логов в финале нет; desktop
  `VmRSS` ≈ 157–160 МБ, потоков 20–36, в картах только
  `libwayland-client`/`libxkbcommon` и системные библиотеки.
- Клавиатура: появляется при фокусе поля, скрывается при уходе фокуса/
  открытии меню; `audb text "abc"` в поиске проектов визуально даёт `abc`;
  Backspace на клавиатуре отправляет `KeyboardInput Backspace`
  Pressed/Released и удаляет символ (`abc` → `ab`); в draft-композере
  модель обновляется (длина 0→3→4, каретка/кнопка отправки), но текст
  prompt-поля не отрисовывается — существующая проблема opencode UI
  (воспроизводилась и вне IME), вынесена в открытые пункты.
- `Help → Экспортировать журналы…`: `~/Downloads/
  opencode-debug-20261219T132420.zip` (9,5 КБ) с `perf.json`,
  `perf/rune-perf-v1.json`, `system.json`, `settings.json`, `plugins.json`,
  `servers.json`, `browser.json`, `crash.json`, `updater.json`,
  `server-1/opencode.log`, `manifest.json`; тост показывает путь; кнопка
  reveal не проверена.
- После проверки установленный пакет снят (`package uninstall`), тестовые
  данные/архив `Export logs` в эмуляторе удалены, эмулятор остановлен;
  временные файлы probe/скриншоты/локальный клон форка и target на хосте
  удалены.

## 2026-12-19 (продолжение): видимый текст prompt-композера (UI opencode) на эмуляторе

Уровень проверки: **Compiled (host)** (`guardrails.sh` 14/14,
`cargo check -p opencode-desktop --profile release-quick --locked` с
апстрим-пином Rune; автотестов в `packages/desktop` нет), **Host-run**
(headless `--snap`/`--tree` на хосте, `--scene draft`/`session`/`no-server`
360×800) и **Emulator** (AuroraOS-5.2.0.180, x86_64). Device-проверка не
выполнялась.

### Причина и исправление

- Симптом (зафиксирован в F5): в prompt-поле композера (draft и session) не
  отрисовывались ни placeholder, ни набранный текст; модель `s.composer`
  обновлялась, кнопка отправки активировалась. Воспроизведено и на хосте
  (headless `--scene draft`/`session`), т.е. это не Аврора и не Maliit.
- Причина: `packages/desktop/crates/session-view/src/composer/view.rs`
  `editor_frame` строил `editor` как
  `.shrink().grow(if held { 1.0 } else { 0.0 })`. В Rune `grow(0.0)` — это
  `flex: 0 1 0` (flex-basis 0), поэтому в auto-height композере
  scroll-viewport `editor-scroll` схлопывался в 0 pt (`--tree`: `editor` и
  `editor-scroll` rect h=0 при `editor-pad-host`/`prompt` h=45/66), и текст
  обрезался целиком. В Rune минимально воспроизведено unit-тестом (временный
  тест в `rune-aurora`, затем удалён): без `.grow(0.0)` viewport растёт по
  контенту (45→90→180 с `max_h(180)`).
- Исправление (UI opencode, общий код):
  `packages/desktop/crates/session-view/src/composer/view.rs` —
  `.grow(1.0)` вызывается только при `held` (открытая панель подсказок,
  когда у композера задана высота), иначе `editor` остаётся с `flex-basis:
  auto`; добавлен комментарий. Патчи `packages/desktop/Cargo.toml`/
  `Cargo.lock` и форк Rune не менялись.
- Проверки: `scripts/guardrails.sh` — 14/14 passed;
  `cargo check -p opencode-desktop --profile release-quick --locked` с
  апстрим-пином Rune (`e0f37acc…`, без config-патча) — OK (только
  существующие предупреждения `unused_import`/`Queued`), 1 мин 28 с;
  `--snap`/`--tree` на хосте (`--size 360x800 --scale 2`, `--scene
  draft`/`session`/`no-server`): placeholder и редактор имеют ненулевую
  высоту (66/45 pt), сцена `no-server` на 360 pt без overflow кнопок.
- Независимое explore-ревью diff: blocker/major нет; исправлены minor
  (убрано `Tested` для host-проверок `packages/desktop`, уточнены
  формулировка «не Аврора-специфично, воспроизведено на host Linux» и
  комментарий про `held`/`composer_held_height`).
- Сборка/упаковка: `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop
  AURORA_BUILD_JOBS=8 ./build.sh x86_64` — 6 мин 20 с (холодный target);
  бинарник `ru.lifeteo.opencode` 231 988 832 байт (после strip; sha256
  `5a1b6c55ee0c3970a85d4879dbbebd7bfdd30bfb66324c460304c9e43f57f7d0`),
  `opencode-cli` без изменений (269 670 576 байт, sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 4.16 221 193 628 байт (sha256
  `243ad3d0067f7f367f44c1bf1f0504d9a00ef4caac12b4737ce423a49b01d2aa`),
  подписан test regular, `rpm-validator -p regular` — OK (warning пустой
  rpath).

### Проверка на эмуляторе (Emulator x86_64)

- Чистая установка (`app stop`/`package uninstall`/`package install` →
  `installed: true, verified: true`), `permission grant --all-requested
  --disable-prompt`, запуск `audb --device emulator app launch
  ru.lifeteo.opencode`; sha256 установленного бинарника
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` совпал со
  сборкой (`5a1b6c55…`); `VmRSS` ≈ 160 856 кБ, 19 потоков.
- В draft-композере виден placeholder «Спросите что угодно, / — команды,
  @ — контекст…»; после `audb --device emulator text "abc"` текст `abc`
  отрисован в поле, кнопка отправки стала активной; после ввода длинной
  строки (`hello world this is a long prompt…`) текст переносится на две
  строки, карточка композера растёт, toolbar остаётся под редактором.
- В host-снимке `--scene session` placeholder также виден в session-
  композере; на эмуляторе live-сессия с проверкой prompt не открывалась
  (нет настроенной модели/сессии), но layout тот же путь `editor_frame`.
- Ограничения: на реальном устройстве не проверялось; live-диалог
  «Сервер OpenCode не найден» с третьей кнопкой на эмуляторе в этой сессии
  не перепроверялся (host `--scene no-server` на 360×800 помещается);
  copy/paste в UI, `reveal` `Export logs` и реальные триггеры
  `Effect`/`ElementShader`/`SlugText` остаются открытыми.

## 2026-12-20 — M1+: clipboard, no-server, реальные NeedsGpu-триггеры и OpenURI для reveal

Уровень проверки: **Compiled + Tested (host)** (форк Rune и `harness-log`,
`cargo check` с апстрим-пином, `guardrails` 14/14), **Host-run** (сборка
RPM/ELF/подпись/валидатор) и **Emulator** (AuroraOS-5.2.0.180, x86_64).
Устройство не проверялось.

### Проверки и находки на эмуляторе (до правок)

- **Copy/paste в UI:** в live-приложении `Edit → Выбрать всё → Копировать`
  в draft-композере (`abc123`) обновил буфер: клавиатура Maliit показала
  `abc123` на клавише буфера; после `Edit → Удалить → Вставить` текст
  вернулся в поле. Внешний probe (`wl_data_device.set_selection`,
  `text/plain;charset=utf-8`) установил `external-paste-42` — Maliit увидел
  новое значение, но `Вставить` в приложении не вставил его (probe не получил
  `wl_data_source.send` от приложения); чтение буфера от внешнего клиента
  остаётся не подтверждённым (probe ставил selection с `serial=0`/без фокуса).
- **Live-диалог «Сервер OpenCode не найден»** (чистые данные, временно
  убранные bundled и staged `opencode-cli`, затем восстановлены): на 360 pt
  «Повторить» и «Добавить сервер» в первой строке, «Отключить локальный
  сервер» — во второй; переполнения нет (`.flex_wrap()` из 2026-12-19
  работает в live-диалоге).
- **`Export logs` / reveal:** архив создаётся, тост с кнопкой «Открыть папку
  с файлом» показывается, но auto-reveal и кнопка падали в журнале:
  `export logs: shell reveal failed (Permission denied (os error 13)),
  trying fallback` и `export logs: reveal: Permission denied (os error 13)`.
  Причина: `harness-log::reveal` → `browser_policy::reveal_in_file_manager` →
  `xdg-open`, а в Sailjail `xdg-open` недоступен (EACCES); XDG portal и
  `org.freedesktop.FileManager1` на Авроре отсутствуют.
- **Реальный `SlugText`:** `--text-renderer slug` (а не `--font-smoothing
  slug`, который opencode игнорирует) выставлял `FontSmoothing::Slug`;
  `FontSmoothing::support()` возвращал `Yes`, т.к. `OUTLINES` оставался
  `0`/`Untried`; на эмуляторе в журнале `rune: the first frame needs the GPU
  (SlugText); it waits for the GPU...`, три неудачные GPU-попытки и
  `give_up_surface` — окно не отрисовывалось.
- **Реальный `ElementShader` (временный плагин `--plugin-dir`):** плагин с
  `Shaders.Create` + `SetWindowShader("window")` под дефолтным Aurora
  `CpuFirst::Only` даёт `cpu_first.degraded_paint`, пустые notes и отсутствие
  `needs_gpu`; с `RUNE_CPU_FIRST=auto` — `rune: a frame needs the GPU
  (ElementShader, element "rune-frame/zoom/zoomed/window-column"); starting
  GPU handover`, затем `holding the previous CPU frame`, в trace note
  `cpu_first.needs_gpu=ElementShader`. Плагин после проверки удалён.
- **`Effect`/`NativeSurface`:** в текущей release-сборке не воспроизводимы
  через штатный UI (Office/browser engine не сконфигурированы, Egg отключён
  на CPU-пути); остаются открытыми.

### Изменения

- **Форк Rune (`rune-aurora`, ветка `aurora`; коммиты `8059394c` —
  OpenURI-интенты, `c9cb91c9` — CPU-only Slug-фоллбэк, `060c7caf` —
  документация; запушены в `origin/aurora`):**
  - `crates/rune-text/src/lib.rs`: `note_outlines_unavailable()` выставляет
    `OUTLINES=2`; `crates/rune-host/src/window/linux/cpu_frame.rs` вызывает
    её для терминального CPU-only окна (`CpuFirst::Only` или `GpuJob::Failed`);
    `crates/rune-host/src/window/linux/handover.rs` — при обоих переходах
    `GpuJob::Failed` в `fail_gpu` (в т.ч. после неудачного фонового
    handover). Теперь `FontSmoothing::Slug.support()` на CPU-only — `No`,
    остальные outline-режимы — `Fallback`; opencode фоллбэкает Slug на
    `WindfoilChromium` вместо `SlugText`/`give_up_surface`;
  - `crates/rune-shell/src/aurora_intent.rs` (+ тесты): `invoke_open_uri` —
    `ru.omp.RuntimeManager` / `/ru/omp/RuntimeManager/Intents1` /
    `ru.omp.RuntimeManager.Intents1.InvokeIntent` с телом `sa{sv}a{sv}`
    (`"OpenURI"`, пустые hints, `requestData["uri"]`), ответ не
    декодируется (`call_message_with_options`);
  - `crates/rune-shell/src/open_path/freedesktop.rs`: на Linux+Aurora
    (`ID=auroraos`) `open_path`/`reveal_path` до XDG portal вызывают
    `OpenURI`; `Open` — URI пути, `Reveal` — URI каталога (для файла
    родительский каталог, `file://` + percent-encoding); обычный Linux не
    меняется;
  - `crates/rune-shell/src/open_url.rs`: `open`/`open_system`/
    `open_system_with_token` на Linux+Aurora вызывают `OpenURI` асинхронно
    (worker `portal::spawn`, UI-поток не блокируется, ошибки логируются с
    учётом `redact_logs`); `xdg-open` на Авроре не запускается;
  - `changelog/unreleased/2026-12-20-aurora-cpu-only-slug-fallback.md`,
    `2026-12-20-aurora-openuri-intents.md`;
  - документация: `aurora-docs` 5.2.0 `standard_intents` (проверено
    2026-12-20): `OpenURI` открывает URI из `uri`, для `file://` проверяет
    право чтения, ответ не требуется.
- **opencode (`crates/harness-log/src/lib.rs`, только Linux+Aurora):**
  `reveal` после проверки пути и `record` вызывает `rune::reveal_path`
  (апстрим-API есть в закреплённом Rune `e0f37acc`), ошибка маппится в
  `LocalPathError::RevealFailed`; обычные Linux/macOS/Windows/wasm не
  меняются. `rune::reveal_path` best-effort асинхронный: ошибка интента
  идёт в stderr, а не в возвращаемое значение.

### Проверки (host)

- Форк: `cargo test -p rune-shell --lib` — 36 passed (5 новых, включая
  кодирование тела `sa{sv}a{sv}` и URI для Open/Reveal); `cargo check -p
  rune-shell` и `--no-default-features --features dbus` — OK; `cargo check
  -p rune-host` — OK; `cargo check -p rune-text` (`text-full`, `lite-api`,
  `text-system-core`) — OK; `cargo test -p rune --lib open_path` — 31 passed;
  `cargo test -p rune --lib open_url` — 77 passed; `cargo clippy -p rune-shell
  --lib --all-targets` — без новых замечаний; `scripts/file-size.sh` и
  `scripts/folder-shape.sh` — errors 0.
- opencode: `cargo check -p opencode-desktop --profile release-quick --locked`
  (апстрим-пин Rune, без патча форка) — OK, 33,7 с (только существующие
  предупреждения); `scripts/guardrails.sh` — 14/14 passed.
- Независимое ревью diff: major (`fail_gpu` переводы в `GpuJob::Failed` без
  пометки outlines) исправлен; `InvokeIntent` теперь не декодирует тело
  ответа; замечание про процесс-глобальный `OUTLINES` и best-effort reveal
  зафиксированы в ограничениях.

### Сборка, RPM и эмулятор (Emulator x86_64)

- Сборка проверена с локальным клоном рабочей копии форка
  (`AURORA_RUNE_FORK_URL=file:///tmp/rune-aurora-fix`,
  `AURORA_RUNE_FORK_REV=61f43106ddf3b0fe7a9c395377da232c839bad38`,
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop`,
  `AURORA_BUILD_JOBS=8 ./build.sh x86_64`): бинарник `ru.lifeteo.opencode`
  232 027 232 байт, sha256
  `bda35dda1c2cfe334cc3483505d50538da7b974abd5c8df4a693479c155ebe57`;
  `opencode-cli` без изменений (269 670 576 байт, sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 221 228 141 байт, sha256
  `cc0f2a3edffb874a1bce046580c7765bd33c4b5362904f3529c71b155b87af36`,
  подписан test regular, `rpm-validator -p regular` — OK (warning пустой
  rpath). После проверки временный клон удалён; код закоммичен
  (`8059394c`/`c9cb91c9`) и запушен (`060c7caf`), пины
  `opencode/aurora/Cargo.toml`/`Cargo.lock` и `packaging/aurora/build.sh`
  обновлены на `060c7caf…` (код совпадает с проверенным).
- Установка на эмулятор: `installed: true, verified: true`; sha256
  установленного бинарника совпал (`bda35dda…`); `permission grant
  --all-requested --disable-prompt`; запуск `audb app launch` — окно
  открывается, live-сервер стартует.
- `Export logs` (2026-12-20): архив создан
  (`~/Downloads/opencode-debug-20261220T072722.zip`, 9,5 КБ), тост с кнопкой
  виден; в журнале RuntimeManager:
  `InvokeIntent "OpenURI" QMap() QJsonObject({"uri":"file:///home/defaultuser/Downloads"})`,
  от Rune: `rune: reveal_path(...zip): org.freedesktop.DBus.Error.Failed:
  Operation failed`; строк `export logs: shell reveal failed`/`Permission
  denied` больше нет. Кнопка тоста вызвала тот же `InvokeIntent` (повторно в
  журнале). Фактическое открытие каталога не проверено: в образе нет
  `ru.auroraos.intentresolver` и файлового менеджера (RM возвращает
  `Operation failed`); на устройстве — открытый пункт.
- `SlugText` после исправления: прямой запуск установленного бинарника с
  `--text-renderer slug --scene session --no-local-server --launch-trace
  ... --launch-trace-quit 6000`: в stderr
  `text rendering: slug draws as WindfoilChromium: Slug draws on the GPU,
  and this renderer can't build its shader`; в trace `renderer:"slug"`,
  `windows:1`, `frame.first.layout/masks/painted/presented`, `frame.first.cpu`,
  notes пусты, марок `cpu_first.needs_gpu` нет; `needs the GPU`/
  `give_up_surface`/`no GPU` отсутствуют. Обычный запуск после этого также
  рисует окно.

### Ограничения

- Устройство (MVK-T2101/armv7hl, TrustPhone T1/aarch64) не проверялось;
  реальное открытие `OpenURI` файловым менеджером/браузером на устройстве не
  проверено; `file://`-URI и семантика открытия каталога для `OpenURI`
  требуют подтверждения на файловом менеджере Авроры.
- `Effect`/`NativeSurface` через штатный UI не воспроизводились; Office/browser
  sidecar в release-сборке не сконфигурированы, Egg на CPU отключён.
- Чтение буфера обмена от внешнего клиента в UI не подтверждено (probe без
  фокуса/с валидным serial не проверялся); запись буфера из UI подтверждена
  (Maliit видит значение, paste своих данных работает).
- `OUTLINES`/`FontSmoothing::support()` — процесс-глобальное состояние;
  пометка «outline shader недоступен» концевая для CPU-only окна и влияет на
  `support()` других окон процесса до обновления GPU-рендерером (для
  одноконного opencode на Авроре приемлемо).
- Форк Rune закоммичен и запушен (`8059394c`, `c9cb91c9`, docs `060c7caf`);
  пин `060c7caf…` обновлён в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
  `packaging/aurora/build.sh`; RPM проверен с тем же кодом (временный клон
  `61f43106…`), отдельная пересборка с новым пином не запускалась.

## 2026-12-20 (продолжение) — M1+: внешний буфер обмена, NativeSurface, CPU/память и второе окно на эмуляторе

**Уровень проверки: Emulator** (AuroraOS-5.2.0.180, x86_64). Код порта и
форка Rune в этой части не менялся; сборка не пересобиралась. Устройство не
проверялось.

### Стенд

- Эмулятор поднят заново; установлен существующий RPM
  `ru.lifeteo.opencode-0.1.0-1.x86_64.rpm` (sha256 `cc0f2a3e…`):
  `installed: true, verified: true`, установленный бинарник sha256
  `bda35dda…` совпал с `packaging/aurora/bin/x86_64/ru.lifeteo.opencode`,
  `opencode-cli` — `ad17f724…`; `permission grant ru.lifeteo.opencode
  --all-requested --disable-prompt`; запуск `audb app launch` — окно
  открывается, `opencode-cli serve --service` стартует.
- Для управления эмулятором использовались QMP `screendump` и
  `input-send-event` (multitouch, тот же формат, что у `audb-core`:
  `mtt begin/data/end` + `btn touch`); `audb tap` оставлял QMP-соединение
  занятым до перезапуска эмулятора, поэтому тапы отправлялись QMP-скриптом.
  Временные файлы на хосте и эмуляторе после проверки удалены.

### Внешний буфер обмена (Emulator x86_64)

- Написан временный C-probe (`wl_data_device_manager` v1, `wl_seat` v4):
  создаёт `wl_data_source` с mimes `text/plain;charset=utf-8`,
  `text/plain;charset=UTF-8`, `text/plain`, `UTF8_STRING`, `text/html`,
  вызывает `wl_data_device.set_selection(source, serial=0)` и остаётся жив,
  отвечая на `wl_data_source.send`. QtWayland 5.2.0.180 принимает
  `serial=0`.
- Сразу после `set_selection` probe получает 5 запросов `send` (все mimes) —
  это не opencode: те же 5 запросов наблюдаются при остановленном
  приложении (qt/Maliit/сторона композитора).
- В live-приложении с открытым draft: меню `Edit (Правка) → Вставить` →
  probe получает ещё два `send` (`text/plain;charset=utf-8`, `text/html`),
  в композере появляется `external-paste-42`, Maliit показывает значение на
  клавише буфера. Это подтверждает чтение внешней selection в UI;
  предыдущая неудача была особенностью probe/его времени жизни, а не
  отсутствием чтения в Rune. Условие: владелец selection должен оставаться
  жив и обслуживать `send`.

### Реальный `NativeSurface` (Emulator x86_64)

- Прямой запуск установленного бинарника от `defaultuser`:
  `RUNE_TEXT_SCALE=1 RUNE_GPU_LOG=1 WAYLAND_DISPLAY=../../display/wayland-0
  XDG_RUNTIME_DIR=/run/user/100000 HOME=/home/defaultuser
  ru.lifeteo.opencode --fixture /tmp/fixture.json --scene browser
  --renderer gpu --zoom 0.5 --no-local-server --launch-trace /tmp/ns-trace.json
  --launch-trace-quit 5000`.
  `--zoom 0.5` + `RUNE_TEXT_SCALE=1` дают широкий layout (1440 pt), чтобы
  `browser-pane` попал в первый кадр до завершения GPU-handover.
- В stderr: `rune: the first frame needs the GPU (NativeSurface, element
  "rune-frame/.../browser-surface"); it waits for the GPU instead of showing a
  CPU frame`, затем три `rune: no GPU...` / `the window stays on the CPU
  renderer for now (try 1..3 of 3)`. В trace: mark `cpu_first.needs_gpu`,
  `notes.cpu_first.needs_gpu=NativeSurface`,
  `notes.cpu_first.needs_gpu.element=.../browser-surface`,
  `gpu.window.failed`, затем `frame.first.painted/presented` (≈264 мс).
- На обычном запуске на эмуляторе (CPU-only, `CpuFirst::Only`/
  `SoftwareCpu`) `NativeSurface` не возникает намеренно:
  `TabSurface::draw` использует `pixels_fit` при `cpu_pixels_mode=true`.

### Реальный `Effect` — в штатной release x86_64 недостижим

_(Воспроизведён 2026-12-20 в сборке с office-engine — см. следующий раздел.)_

- Egg: `features/egg/src/input.rs` не создаёт live-состояние, пока
  `gpu::on_gpu()` = false, а `ON_GPU` выставляется только в
  `EggGpu::prepare_inner` (GPU-путь композитора); на CPU-only окне
  `.effect()`-слоты egg не рисуются.
- Office: `--office-check` на установленном бинарнике вернул
  `office: lazy engine not installed (no published source pinned in this
  build) (1.0 ms)`; в release-сборке `RELEASE_SOURCE=""`, `TRUST=""`,
  runtime-переопределения `OPENCODE_OFFICE_ENGINE_*` работают только в
  debug, поэтому `pages::view`/`sheet::view` не создают `.effect`-слоты.
  `Effect` в F2 остаётся покрыт unit-тестами Rune и недостижим через штатный
  UI release x86_64 без office-engine/GPU.

### CPU, память и `wl_shm`-слоты (Emulator x86_64)

- Live-приложение (одно окно, `ru.lifeteo.opencode`, PID внутри firejail):
  `VmRSS` 149 836 кБ (~146,3 МиБ), `VmHWM` 150 004 кБ, `RssAnon` 17 552 кБ,
  `RssFile` 123 284 кБ, `RssShmem` 9 000 кБ, `VmSwap` 0, 21 поток;
  `smaps_rollup`: `Rss` 152 336 кБ, `Pss` 138 070 кБ (`Pss_Anon` 18 464,
  `Pss_File` 115 106, `Pss_Shmem` 4 500).
- `opencode-cli` (PID в песочнице): `VmRSS` 270 516 кБ (~264,2 МиБ),
  `VmHWM` 340 496 кБ, `RssAnon` 174 056 кБ, `RssFile` 94 900 кБ,
  `RssShmem` 1 560 кБ, 11 потоков; `Pss` 262 883 кБ (`Pss_Anon` 174 548,
  `Pss_File` 86 751, `Pss_Shmem` 1 584).
- Суммарно desktop+CLI: RSS 420 352 кБ (~410,5 МиБ), PSS 400 953 кБ
  (~391,6 МиБ). Desktop без Bun-сервера: `RssAnon` 17 552 кБ, `Pss`
  138 070 кБ (~134,8 МиБ) — в пределах бюджета Rune ~200 МБ (бюджет по
  private active memory; `Pss` включает разделяемые файловые страницы).
- Простой 10 с (`CLK_TCK=100`): desktop 1 тик = 10 мс (≈0,1 % CPU), CLI
  6 тиков = 60 мс (≈0,6 % CPU).
- `wl_shm` CPU-кадры Rune (`/proc/<pid>/maps`, `smaps`): одно отображение
  `rw-s ... /memfd:rune-frame (deleted)` размером 13 500 кБ =
  720×1600×4×3 (3 слота по 4 500 кБ); `Rss` 9 000 кБ — заняты 2 из 3 слотов,
  `Pss` 4 500 кБ (страницы общие с композитором). Отдельного `memfd` fd в
  `/proc/<pid>/fd` нет: fd передаётся композитору при `wl_shm.create_pool`.
- `--launch-trace` холодного запуска `--scene browser` (широкий layout,
  `--renderer gpu`): `io_first_frame.cpu_ns` 94 718 000 (≈94,7 мс),
  `io_live.cpu_ns` 95 617 000, `io_exit.cpu_ns` 260 499 000 (≈260,5 мс),
  `frame.first.presented` 263 719 001 нс (≈263,7 мс), `notes` содержали
  `cpu_first.needs_gpu=NativeSurface` и `gpu.window.why`.

### Второе окно на `wl_shell` (Emulator x86_64)

- В live-приложении `File (Файл) → Новое окно` (`Ctrl+Shift+N`) открывает
  второе полноэкранное окно в том же процессе: число потоков 21→28,
  `VmRSS` 149 836→168 336 кБ, `RssShmem` 9 000→18 000 кБ, в `/proc/<pid>/maps`
  два отображения `memfd:rune-frame` по 13 500 кБ (у каждого окна свой
  3-слотовый пул). Второе окно перекрывает первое во весь экран; transient-
  родителя/позиционирования `wl_shell` не предоставляет. После проверки
  окна/приложение остановлены.

### Ограничения и очистка

- Устройство (MVK-T2101/armv7hl, TrustPhone T1/aarch64) не проверялось;
  реальный `Effect` требует сборки с office-engine или GPU-кадром; проверка
  `OpenURI` на реальном файловом менеджере остаётся на устройстве.
- `audb tap` в этой сессии оставлял QMP-соединение занятым (повторный
  QMP/`audb tap` получал Broken pipe/`Resource temporarily unavailable`) —
  для автоматизации использован собственный QMP-скрипт с явным закрытием;
  после проверки эмулятор перезапускался.
- После проверки: пакет снят (`package uninstall` → `uninstalled: true`),
  временные файлы на эмуляторе (`/tmp/clip_probe*`, `/tmp/fixture.json`,
  `/tmp/ns*`), тестовый проект и данные приложения удалены, эмулятор
  остановлен; временные QMP/скриншот-файлы на хосте удалены.
- В `aurora-docs` 5.2.0 поиск по `BACKGROUND_VISIBLE`, `set_window_flags`,
  `STATUSBAR_VISIBLE`, `qt_surface_extension` не дал результатов
  (внутренние свойства Qt Wayland в документации не описаны); решения по
  ним не принимались.

## 2026-12-20 (продолжение 2) — M1+: реальный `Effect` на эмуляторе через office-engine

**Уровень проверки: Emulator** (AuroraOS-5.2.0.180, x86_64); сборка/RPM —
**Compiled + Host-run** (RPM, подпись, валидатор). Код порта и форка Rune
(`060c7caf…`) не менялся; устройство не проверялось.

### Задача

Закрыть оставшийся пункт M1+: воспроизвести реальный `NeedsGpu::Effect` в
release-сборке `opencode-desktop` x86_64 на эмуляторе и проверить политику F2
(`CpuFirst::Only` → деградация без эскалации; контрольный `Auto`/GPU →
`needs_gpu=Effect`).

### Сборка с office-engine

- Штатная release-сборка без env имеет `RELEASE_SOURCE=""`/`TRUST=""`
  (`features/office/src/engine/source.rs`: release без
  `OPENCODE_RUNE_BUILD_CHANNEL`; runtime-override `OPENCODE_OFFICE_ENGINE_*`
  работает только при `debug_assertions`), поэтому движок в ней недостижим.
- Собрано `./packaging/aurora/build.sh x86_64` с compile-time окружением:
  `OPENCODE_OFFICE_ENGINE_SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`,
  `OPENCODE_OFFICE_ENGINE_TRUST=sha256:cefb50080afab2d62bfbafd9b4719285810bb89554e8882760ef1359b2d04617`,
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-office`,
  `AURORA_BUILD_JOBS=8`; пересборка после смены env — 1 мин 36 с.
  dev-фид на момент проверки: версия `0.5.1-11` (`OFFICE_ENGINE_REVISION=11`),
  `linux-x64` архив 15 608 612 байт, sha256 `cefb5008…04617`.
  Вариант с `file:///home/defaultuser/...` отклонён `rpm-validator`
  (`Hardcoded path found`), поэтому для сборки использован HTTPS-источник.
- Артефакты: бинарник 232 009 824 байт после strip (sha256
  `af6652f8a3d63e791d7547f6e3b488aae677eaa0a16ab43d41eaaf4f7ec52cf5`);
  `opencode-cli` без изменений (269 670 576 байт, sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`);
  RPM 221 230 428 байт (sha256
  `a2c131170e0121a7cd2271f174a477ae5d92759b8e50b573815861d45a1cef74`),
  подписан test regular, `rpm-validator -p regular` — OK (warning пустой
  rpath).
- RPM установлен на эмулятор (`installed: true, verified: true`), sha256
  установленного бинарника совпал со сборкой; выданы разрешения
  (`permission grant --all-requested --disable-prompt`).

### Реальный `Effect` и проверка F2

- `--office-check` на установленном бинарнике (файл
  `~/Documents/office-demo/demo.docx`, минимальный валидный OOXML на 1
  страницу, 2894 байт): `office: lazy engine configured
  (https://opencode.ai/update/api/dev/office-engine/opencode)`;
  `net-trust: read 153 roots from the system store`; движок `0.5.1.11`
  скачан и установлен в
  `~/.local/share/ru.lifeteo/opencode/state/co.anomaly.opencode/office-engine/0.5.1.11`;
  `opened: 1 pages, 0 sheets (1073.0 ms)`. Локальная проба движка на хосте
  (`--self-check demo.docx`) также дала `1 pages, 0 sheets`.
- UI-сценарий: фикстура `opencode/packages/desktop/apps/desktop/assets/fixture.json`
  с проектом `~/Documents/office-demo` и файлом `demo.docx`; прямой запуск
  установленного бинарника с `--fixture ... --scene session --renderer cpu
  --no-local-server --launch-trace ... --launch-trace-quit 16000`. Прямой
  запуск открывает окно за Home — карточка приложения поднята QMP-тапом;
  затем QMP-клавиши `Ctrl+Alt+P` → `demo.docx` → Enter; плагин
  `microsoft-office` открыл `demo.docx`, office-engine ответил `Opened` с 1
  страницей, в панели видна страница файла (белая — реальный растр Vello без
  GPU не проверялся).
- **`Only` (`RUNE_CPU_FIRST=only`, `--renderer cpu`):** в trace mark
  `cpu_first.degraded_paint` (8,169 с), `notes` содержит только
  `startup.input.first=key`; `cpu_first.needs_gpu`/notes с `needs_gpu`
  отсутствуют; в stderr нет `needs the GPU`/`no GPU`/`panic`. Окно остаётся на
  CPU-кадре — F2 для `Effect` (`PaintDegraded + StayOnCpu`) подтверждена в
  реальном UI.
- **Контроль (`RUNE_CPU_FIRST=auto`, `--renderer gpu`, `RUNE_GPU_LOG=1`):**
  в trace mark `cpu_first.needs_gpu` (8,147 с),
  `notes.cpu_first.needs_gpu=Effect`,
  `notes.cpu_first.needs_gpu.element=.../office-page-0`, `gpu.window.failed`
  (старт: `no GPU gave a device`), три попытки GPU; stderr
  `rune: a frame needs the GPU (Effect, element "...office-page-0"); starting
  GPU handover`, затем `holding the previous CPU frame (no GPU handover)`.
  Причина `Effect` подтверждена через реальный элемент `office-page-0`.
- Наблюдение: `--window-script` на CPU-only окне печатает
  `rune-script-window`, но события не применялись (по коду
  `start_window_script` вызывается только в `window/host/draw/frame.rs`);
  UI-сценарий выполнен QMP-вводом, код Rune не менялся.

### Ограничения и очистка

- `Effect` проверен только в release x86_64 на эмуляторе; `build.sh` по
  умолчанию не задаёт `OPENCODE_OFFICE_ENGINE_SOURCE`/`TRUST` — для
  повторения нужны env выше (продуктовое включение office-engine в сборку
  Авроры не принималось). Реальный растр Vello/GPU, egg (`ON_GPU`), устройства
  MVK-T2101/armv7hl и TrustPhone T1/aarch64 не проверялись; `OpenURI` на
  реальном файловом менеджере остаётся открытым.
- После проверки: пакет снят (`package uninstall`), тестовые файлы/данные на
  эмуляторе и временные файлы/скриншоты/ассеты на хосте удалены, эмулятор
  остановлен.

## 2026-12-20 (продолжение 3) — TrustPhone T1 (Aurora 5.2.2.140, aarch64): aarch64-сборка и Device-проверки

**Уровень проверки: Compiled + Host-run** (сборка/RPM/подпись/валидатор
aarch64) и **Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64, 64-битный
userspace). Эмулятор в этой части не перепроверялся; устройство MVK-T2101
(5.1.6/armv7hl) не проверялось.

### Стенд

- TrustPhone T1 по USB: RNDIS-интерфейс хоста, устройство доступно по SSH
  (порт 22, `defaultuser`, ключ устройства; ICMP/SSH проверены); `audb` видит
  `phone` (physical,
  agent 0.4.2). `audb` доступны tap/swipe/key/text/screenshot/permission/
  app/package; root SSH и `audb logs`/`sandbox`/`perf` недоступны (нет
  `systemd-journal`/`sudo`), `audb clipboard` — `UNSUPPORTED`. Логи/reveal
  снимались через `Export logs` (ZIP) и прямой запуск из SSH со stderr;
  `audb-agent` ранее не работал на MVK, здесь работает.
- Устройство: Aurora `5.2.2.140 (Khabarovsk)`, ядро 4.14.186 `aarch64`,
  userspace 64-бит (`LONG_BIT=64`), glibc 2.38, 8 ядер MT6771V/CT, RAM 3,9 ГБ
  (~1,35 ГБ доступно), экран 720×1600. `theme_pixel_ratio=1.25`, `cutout_area`
  `height=80 width=63 x=31`; присутствуют `libvulkan.so.1.2.183`, `libEGL`,
  `libGLESv2` (в отличие от 5.1), при этом `/home` смонтирован `noexec`,
  а в `/proc/cmdline` — `ima_appraise=enforce`.

### Сборка aarch64 (Compiled + Host-run)

- `packaging/aurora/build.sh` получил ветку `aarch64` (реальный
  `opencode-desktop` через `cross`, `release-quick`): добавлены
  `Cross.toml`/`Dockerfile.aarch64` (Ubuntu 22.04 + GCC 12 aarch64, glibc
  2.35, образ `opencode-aurora-aarch64`), `AURORA_GHOSTTY_CACHE_DIR`
  (`~/.cache/seer/ghostty-vt`, монтируется в cross, т.к. HOME в контейнере
  `/`), `AURORA_BUILD_DIR` (config-патч и копия `Cargo.lock` вне workspace
  packages/desktop монтируются в cross), `CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc-12`
  (обход `link-order-linux.sh`, который в контейнере брал x86 `cc`),
  `rustup target add aarch64-unknown-linux-gnu --toolchain 1.99.1`.
  `opencode-cli` для aarch64 качается `fetch-cli.mjs --target linux-arm64`
  (2.6.3, 263 179 256 байт) в кэш `opencode-cli-aarch64`; spec включает CLI
  и версию для `x86_64` и `aarch64` (`%ifarch x86_64 aarch64`); для aarch64
  десктоп стрипается `aarch64-linux-gnu-strip` из кросс-образа (хостовый
  `strip` binutils 2.41 не понимает AArch64), `opencode-cli` не стрипается (Bun payload),
  `rpmbuild` получает `__strip /bin/true`.
- Сборка `./build.sh aarch64` с
  `AURORA_DESKTOP_TARGET_DIR=/tmp/.../target-aarch64`,
  `AURORA_CLI_DIR=/tmp/.../opencode-cli-arm64`: холодная сборка `cross` —
  4 мин 53 с (16 CPU, `-j12`); после правки `cli.rs` (см. ниже) — инкрементальная
  пересборка/упаковка. Хостовые проверки после правок: `bash -n
  packaging/aurora/build.sh`, `cargo check -p opencode-desktop --profile
  release-quick --locked` с апстрим-пином — OK (20,0 с, только существующие
  предупреждения), `scripts/guardrails.sh` — 14/14 passed.
- Артефакты: `bin/aarch64/ru.lifeteo.opencode` 210 151 568 байт (sha256
  `65088bc67ce87e5e5544bb98b68b0f6fde3ef527af382b9746839a9a4f941a1c`),
  ELF64 PIE AArch64, интерпретатор `/lib/ld-linux-aarch64.so.1`,
  `NEEDED` — `libgcc_s.so.1`, `libm.so.6`, `libc.so.6`, `main`
  экспортирован; `bin/aarch64/opencode-cli` 263 179 256 байт (sha256
  `66fcf3d8a575e3c49bffe409dfc6b4df77b258897ab3a1083680da54e316bc95`),
  `GLIBC max 2.17`; RPM
  `.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-0.1.0-1.aarch64.rpm`
  215 503 997 байт (sha256
  `c757115547620547cf40b8eacdb6ac9f39ea45218d0d8b28539902e4c54687b9`),
  подписан тестовым regular (Key ID `1d8521d0…`), `rpm-validator -p regular`
  — OK (warning пустой rpath). Несмотря на `[revoke-on-bind] 1d8521d0…` в
  `/etc/keys/packages/revocation.conf` TrustPhone, APM 5.2.2 принял этот RPM:
  `installed: true, verified: true`.

### Правка `cli.rs` под noexec/IMA устройства

- На TrustPhone `/home` и whitelisted-каталоги песочницы (`~/.local/share/...`,
  `~/.config/...`, `~/.cache/...`, `~/Documents`, `~/Downloads`, ...) смонтированы
  `noexec`, а IMA appraisal (`ima_appraise=enforce`) запрещает запуск
  неподписанных копий (`cp /bin/true /tmp/t; /tmp/t` → Permission denied);
  установленные APM файлы имеют `security.ima`/`security.appid`, `/opt/app/...`
  в песочнице — bind-mount без `noexec`.
- В `opencode/packages/desktop/apps/desktop/src/workspace/servers/sidecar/cli.rs`
  (`resolve_uncached`) добавлено: на Linux+Авроре не стейджить bundled CLI в
  app data (`$HOME/.../rune-opencode/cli/...` — noexec/IMA), а запускать
  подписанный bundled-бинарник напрямую (`/opt/app/ru.lifeteo.opencode/<ver>/libexec/opencode-cli`);
  обычный Linux/Windows/macOS не меняются. На устройстве подтверждено:
  процесс `opencode-cli serve --service` запускается из
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/libexec/opencode-cli`, staged-копии
  в `~/.local/share/ru.lifeteo/opencode` нет, сервер healthy (см. ниже).
  Отличие зафиксировано в `AURORA_FORK.md`; на эмуляторе новая ветка
  (прямой запуск bundled CLI) не перепроверялась. Ограничение: старые
  staged-копии CLI (созданные прежней версией до обновления) на Авроре
  автоматически не подчищаются (`staged_binary=None`).

### Устройство (Device)

- **Установка/права:** `audb --device phone package install …aarch64.rpm` →
  `installed: true, verified: true`; APM-раскладка
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/{bin,libexec,data}`, symlink
  `/usr/bin/ru.lifeteo.opencode` и `/usr/libexec/ru.lifeteo.opencode/opencode-cli`,
  `/usr/share/ru.lifeteo.opencode/opencode-cli.version`; sha256 установленных
  бинарника и CLI совпали со сборкой. До выдачи прав
  `permission list` — `declared=["Internet","UserDirs"]`, `granted=[]`,
  `showPrompt=true`; первый `app launch` показал диалог «OpenCode требует
  следующие разрешения: Интернет, Папки пользователя, Уведомления» (скриншот),
  `app launch` завершился таймаутом, после тапа «Разрешить» —
  `granted=["Internet","UserDirs"]`, `showPrompt=false`, приложение
  запустилось. В sandbox mountinfo подтверждены XDG-каталоги
  `~/.local/share/ru.lifeteo/opencode`, `~/.config/...`, `~/.cache/...` и
  `~/Documents/Downloads/Music/Pictures/Public/Videos` (rw, noexec),
  отсутствие произвольных подкаталогов `~`/Desktop/Templates; `/opt/app/...`
  доступен (rw, nosuid, nodev, без noexec).
- **F4 (окно/ввод/меню/второе окно):** окно через RuntimeManager и с иконки
  (поиск приложений → OpenCode) занимает весь экран 720×1600, UI 2×
  (layout 360×800 pt), системного статусбара-оверлея нет; в `system.json`
  `displays=[{720,1600,scale:1.0}]`, `windowScale=2.0`, `windowCount=1`.
  Прямой запуск с `WAYLAND_DEBUG=client`: `wl_output` mode 720×1600 scale 1;
  `wl_shell_surface.set_title/set_class/set_toplevel`; `qt_extended_surface`
  `set_content_orientation_mask(1)`, `update_generic_property("STATUSBAR_VISIBLE", array[6])`;
  `wl_shm_pool.create_buffer(…, 720, 1600, 2880, …)`; `xdg_wm_base` в
  реестре отсутствует. Тап/меню работают: in-window меню (OpenCode/Файл/
  Правка/Вид/Переход/Окно/Справка, подменю «Новое окно», «Экспортировать
  журналы…» и др.); `Файл → Новое окно` открывает второе полноэкранное окно
  в том же процессе (потоки 29→48, `RssShmem` 8 952→17 512 кБ, `memfd:rune-frame`
  1→2, у второго окна рабочая область `defaultuser`); закрытие окна
  возвращает системный экран задач с двумя карточками. Наблюдение: после
  закрытия/тапа по карточке один раз получен чёрный экран до `app stop/launch`
  (окно/процесс оставались живы); повторно не воспроизводилось. При
  системном оверлее IntentResolver (см. OpenURI) поверх приложения появлялся
  системный статусбар, после закрытия оверлея снова скрывался.
- **F5 (Maliit IME):** при фокусе поля создаётся поток `rune-maliit-ime`;
  клавиатура Maliit (RU) показывается при фокусе композера и скрывается при
  уходе фокуса/открытии меню; `audb text "abc123"` (commitString) визуально
  вставляет текст, тап по Backspace на экранной клавиатуре удаляет символ
  (`abc12`); после `app stop/launch` без фокуса клавиатура не показана,
  повторный тап по полю снова её открывает. Preedit/замена диапазонов и
  отдельные `imInitiatedHide`/`activationLostEvent` на устройстве отдельно
  не воспроизводились (наблюдалось только скрытие по уходу фокуса).
- **Clipboard:** `Выбрать всё → Копировать → Удалить → Вставить` в композере
  восстанавливает `abc12`; клавиша буфера Maliit показывает `abc12`
  (системный буфер). После создания заметки в `ru.omp.notes` вставка с
  клавиши буфера Maliit дала `abc12` в заметке (запись из OpenCode и вставка
  в другое приложение работают; обратное направление — из другого приложения
  в OpenCode — на устройстве не проверялось; `audb clipboard` не
  поддерживается). Тестовая заметка удалена.
- **Локальный сервер/XDG:** `opencode-cli serve --service` запущен из
  `/opt/app/.../libexec/opencode-cli`; `service.json` в
  `~/.local/share/ru.lifeteo/opencode/state/opencode/`, порт 49374; с Basic
  auth из `service.json` `/api/info` — 200, `/api/plugin?location[directory]=/home/defaultuser`
  — 200 (13 869 байт), `/api/project` — 200 и содержит
  `/home/defaultuser/Documents/Проект по умолчанию` и `/home/defaultuser`
  (id проектов сохранились после `app stop`/повторного запуска); `servers.json`
  в `Export logs` — `healthy`, `version 2.6.3`. Каталог
  `~/Documents/Проект по умолчанию` создан и пережил перезапуск; staged-копий
  CLI в app data нет.
- **Export logs/OpenURI:** `Справка → Экспортировать журналы…` создал
  `~/Downloads/opencode-debug-20261220T101403.zip` (11 879 байт; 11 файлов:
  `perf.json`, `perf/rune-perf-v1.json`, `system.json`, `settings.json`,
  `plugins.json`, `servers.json`, `browser.json`, `crash.json`,
  `updater.json`, `server-1/opencode.log`, `manifest.json`). Reveal через
  `OpenURI` дошёл до `ru.auroraos.intentresolver` (pid 2865), но файловый
  менеджер показал «Невозможно открыть файл: Файл типа 'inode/directory' не
  поддерживается» (в отличие от эмулятора 5.2.0.180, где intentresolver
  отсутствует; на T1 установлены `ru.omp.filemanager-0.3.30.2` и
  `ru.auroraos.intentresolver-1.1.5`, но открытие каталога через `OpenURI`
  не сработало). Случайный тап по пункту справки с URL открыл/вывел вперёд
  `ru.omp.browserpwa` (оранжевый splash), т.е. OpenURL-интент для браузера
  дошёл до приложения; содержимое страницы не проверялось.
- **CPU-only/память/рендер (5.2.2):** несмотря на наличие `libvulkan`/EGL/GLES,
  в картах desktop (и прямого, и sandbox-запуска) только
  `/usr/lib/libwayland-client.so.0.23.1` и `/usr/lib/libxkbcommon.so.0.0.0`;
  `libvulkan`/`libEGL`/`libGLES` отсутствуют; `system.json`:
  `renderer.gpuReady=false`, `adapter=null`, `cpuFirstNeedsGpu=null`,
  `runtimeFlags.flags={}` (без `RUNE_CPU_FIRST` — сработал Aurora-детект F3),
  `textRenderer=default`; в stderr прямого запуска
  `text rendering: default draws as WindfoilChromium: …` (CPU-only фоллбэк),
  нет `rune: no GPU`/`needs the GPU`/`panic`; в trace (`--fixture … --scene
  session --no-local-server --launch-trace`) `notes={}`, `frame.first.cpu`/
  `frame.first.presented` ≈340 мс. `memfd:rune-frame` — 13 500 кБ
  (720×1600×4×3), `Rss 9 000 кБ`, `Pss 4 500 кБ` (заняты 2 из 3 слотов); с
  вторым окном — 2 memfd. Desktop `VmRSS` 142–155 МБ, `RssAnon` 18–21 МБ,
  `Pss` ≈145 МБ (`smaps_rollup` 144 982 кБ), `RssShmem` ≈8–9 МБ, 25–29
  потоков; `opencode-cli` `VmRSS` 278–480 МБ, `RssAnon` 185–385 МБ, 12–21
  поток; суммарно ~0,4–0,6 ГБ при доступных ~1,35 ГБ. Простой 10 с:
  desktop 3 тика (~0,3 % CPU), CLI 50 тиков (~5 % CPU на телефоне; на
  эмуляторе было ~0,1 %/0,6 % — отличается, зафиксировано).
- **Ограничения:** устройство MVK-T2101 (5.1.6/armv7hl) не проверялось;
  на 5.1 нет Vulkan, рендер/условия отличаются, результаты T1 на 5.1 не
  переносятся; `OpenURI` каталога на 5.2.2 завершается ошибкой IntentResolver;
  `audb logs`/root SSH и `journalctl` недоступны (логи — `Export logs` и
  прямой stderr), поэтому `WAYLAND_DEBUG`/`maps` снимались прямым запуском
  вне sandbox; `rune-maliit-ime` поток/IME проверены в sandbox; эмулятор
  после правки `cli.rs` не перепроверялся; Windows-тест, внешний сервер и
  `Effect`/office-engine на устройстве не проверялись.
- **Очистка:** `app stop` (OpenCode, Notes), `package uninstall
  ru.lifeteo.opencode` → `uninstalled: true`; удалены данные приложения
  (`~/.local/{share,config,cache}/ru.lifeteo/opencode`), тестовый проект
  `~/Documents/Проект по умолчанию`, `~/Downloads/opencode-debug-*.zip`,
  временные файлы `/tmp/fixture.json`, `/tmp/direct*.{err,out}`,
  `/tmp/trace.json`, `/tmp/opencode-direct.pid`; временные скриншоты/архив/
  probe на хосте удалены; APM-пакет и `/opt/app/ru.lifeteo.opencode` отсутствуют.
  Артефакты сборки лежат в `packaging/aurora/bin/aarch64` и
  `.rpmbuild/RPMS/aarch64` (в `.gitignore`; на момент продолжения 3 — в
  продолжении 4 пересборка x86_64 очистила `.rpmbuild`, сейчас там только
  `RPMS/x86_64`, `bin/aarch64/*` сохранены).

## 2026-12-20 — продолжение 4: эмулятор после `cli.rs` и внешний сервер

**Уровень проверки:** Compiled + Host-run (пересборка x86_64 RPM),
**Emulator** (AuroraOS-5.2.0.180, x86_64) и **Device** (TrustPhone T1,
Aurora 5.2.2.140, aarch64). MVK-T2101 (5.1.6/armv7hl) не проверялся. Код
порта/форка не менялся.

### Сборка и установка

- `packaging/aurora/build.sh x86_64` с
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-x64`,
  `AURORA_CLI_DIR=…/.aurora-build/opencode-cli`, `AURORA_BUILD_JOBS=12`:
  бинарник 232 008 544 байт (sha256
  `06adf97bbfc74bc048a19ad37ed697e5a6eeb65dc70604f3e7ec526db8d03b6d`),
  RPM `.rpmbuild/RPMS/x86_64/ru.lifeteo.opencode-0.1.0-1.x86_64.rpm`
  221 226 106 байт (sha256
  `e1130b08479781b6cb810c3567087246475f0ca426f1deeab549efd38931ca95`),
  test regular, `rpm-validator -p regular` OK (warning пустой rpath).
- Эмулятор: `audb --device emulator package install` (`installed/verified`),
  права `Internet;UserDirs`; `opencode-cli serve --service` из
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/libexec/opencode-cli`, staged-копии
  CLI в app data нет, локальный `/api/info` — 200. Правка `cli.rs` на
  эмуляторе подтверждена.
- T1: тот же aarch64 RPM из §5h (`65088bc6…`) переустановлен (до пересборки
  x86_64; после неё `.rpmbuild` очищен `build.sh`, в дереве остались
  `bin/aarch64/*`, а в `.rpmbuild/RPMS` только x86_64; RPM пересобирается
  `./build.sh aarch64`); по просьбе оператора пакет оставлен установленным и
  приложение запущенным (локальный сервер healthy, проект «Проект по
  умолчанию»).

### Внешний сервер — стенд

- Хостовый сервер `opencode-cli 2.6.3` (`serve --hostname 0.0.0.0 --port
  4096`, `OPENCODE_SERVER_PASSWORD`, пустые `HOME`/cwd в `/tmp`): с T1 по
  RNDIS `http://192.168.2.6:4096/api/info` — 200. На хосте локальные HTTP-
  запросы к серверу зависали из-за стороннего `drweb-firewall`
  (nftables `tproxy`/`queue`), к порту opencode отношения не имеет.
- Эмулятор: отдельный сервер `opencode-cli serve --hostname 0.0.0.0 --port
  4098` внутри гостя; desktop из песочницы подключался к
  `http://10.0.2.15:4098` (non-loopback IP eth0).
- Pairing-код — `POST /api/pair` с Basic `opencode:<пароль>`; ссылка —
  `http://<адрес>:<порт>/auth/connect/<code>`.

### T1 (Device)

- Pairing-ссылка: «Добавить сервер» (метод «Ссылка сопряжения»), ввод через
  Maliit, «Добавить сервер» → зелёная карточка `192.168.2.6:4096`, заголовок
  «Серверы»; повторный `GET /auth/connect/<code>` с T1 — 401.
- «…» → «Редактировать»: URL/пароль (маска токена) предзаполнены; имя
  изменено на `HostTest`, Enter/«Сохранить» — карточка переименована.
- Health: остановка хостового сервера → через ≤12 с красная точка; запуск
  снова → зелёная.
- Мультисервер: «Другие проекты» показали проекты внешнего сервера с
  бейджем-глобусом `HostTest` (`oc-host-work`, `opencode`) рядом с
  локальным `defaultuser`; выбор `oc-host-work` переключил композер на
  проект внешнего сервера.
- Удаление: «…» → «Удалить…» → «Удалить HostTest?» → «Удалить»: тост
  «Сервер удалён», вкладки закрыты; проект `/tmp/oc-host-work` стал
  недоступен локально («Папка проекта не найдена» — ожидаемо). После
  перезапуска и выбора «Проект по умолчанию» локальный сервер healthy.
- Пароль: фокус на `SecretInput` скрывает Maliit, `audb text` даёт
  `Focus a text field and open the keyboard`.

### Эмулятор (Emulator x86_64)

- Pairing-ссылка на `http://10.0.2.15:4098/auth/connect/<code>` → зелёная
  карточка `10.0.2.15:4098`. Повторная ссылка: «Срок действия ссылки
  сопряжения истёк или она уже использована. Выполните opencode pair,
  чтобы получить новую.».
- «Использовать пароль»: неверный пароль → `Authentication failed. Check the
  password or paste a new pairing link.` (английский fallback, ключа
  `rune.dialog.server.unauthorized` в `rune/ru.json` нет); невалидный URL →
  «Введите действительный адрес сервера HTTP или HTTPS.»; корректный пароль
  (введён через временный `uinput`-хелпер под root SSH эмулятора, т.к.
  Maliit для `SecretInput` отключён) → сервер сохранён/обновлён, health
  зелёный.
- Отключение локального сервера: «…» → «Отключить локальный сервер» —
  sidecar остановлен, создан маркер `rune-opencode/no-local-server`,
  карточка disabled + «Включить локальный сервер»; включение перезапустило
  sidecar, маркер удалён, health зелёный.
- SSH-плагин: «+» → «Добавить SSH-сервер» → `defaultuser@127.0.0.1` →
  «OpenSSH не найден. Установите клиент OpenSSH и убедитесь, что ssh
  доступен в PATH.» с деталями `ssh: Permission denied (os error 13)`,
  хотя `/usr/bin/ssh` (OpenSSH 9.9p2) есть и на эмуляторе, и на T1;
  Askpass/`ControlMaster`/`-L` не проверялись.

### Блокер: secure-поле и Maliit

В `crates/rune-host/src/input/host_events/ime.rs:268`
(`ImeState::step_input`) `want_enabled = input.area.is_some() &&
!input.secure_focus && input.focused` (`ime_sync_step_inner` там же, ~396,
передаёт `secure_focus: rt.has_secure_focus()`); при фокусе secure-поля
`set_ime_allowed(false)`, Maliit-мост
(`crates/rune-window/src/unix/wayland/state.rs:414,464`:
`st.has_focus() && st.ime_allowed`) скрывает клавиатуру и не получает цель. На Авроре без аппаратной
клавиатуры пароль в «Добавить сервер»/«Редактировать сервер» с экрана не
ввести; ввод через `uinput` проходит и сохранение/health работает. Нужна
правка форка Rune (на Авроре разрешать Maliit для secure single-line полей
без публикации окружающего текста/preedit), бамп пина и пересборка RPM.

### Замечания UI/ограничения

- Диалог «Добавить сервер» (480 pt) на 360-pt экране обрезает правый край
  строки переключателя метода; в режиме пароля с открытой Maliit клавиатурой
  футер скрыт под клавиатурой (виден после ухода фокуса).
- Список серверов Rune хранит в SQLite
  `rune-opencode/opencode.sqlite` (`state`: `opencode.global.dat`, ключ
  `server`), `servers.json` — только legacy-импорт; содержимое БД на T1 не
  выгружалось (нет `sqlite3`).
- Не проверялись: HTTPS/TLS через OS root store и самоподписанный
  сертификат, pairing QR-плагин/OpenTunnel, DNS/имя хоста, создание сессии
  на внешнем сервере, MVK-T2101/5.1.6/armv7hl.
- Очистка: тестовые внешние серверы удалены на T1 и эмуляторе; хостовый
  сервер и сервер внутри эмулятора остановлены; временные каталоги,
  `uinput`-хелперы и скриншоты на хосте/эмуляторе удалены. На T1 оставлен
  установленный aarch64 RPM с запущенным приложением; на эмуляторе —
  установленный x86_64 RPM с локальным сервером. Артефакты: в
  `packaging/aurora/bin/{x86_64,aarch64}` бинарники/CLI, в
  `.rpmbuild/RPMS/x86_64` — x86_64 RPM (aarch64 RPM сохранён установленным
  на T1; в `.rpmbuild` его нет после пересборки x86_64).

## 2026-12-20 — продолжение 5: закрытие техдолгов ревью (host)

**Уровень проверки:** Compiled + Tested (host). RPM, эмулятор и устройство
не запускались; изменения лежат в рабочем дереве `opencode`/`rune-aurora`
без коммита (коммит — по явной просьбе оператора).

### Форк Rune (`rune-aurora/`, ветка `aurora`)

- `crates/rune/src/window/cpu_first_tests.rs` уменьшен с 997 до 939 строк:
  Aurora-тесты (`aurora_os_release_parser_detects_id_line_variants`,
  `aurora_defaults_auto_to_only_unless_env_is_set_or_host_is_not_aurora`,
  `resolve_effective_honors_env_overrides_regardless_of_host` и Aurora-часть
  `missing_cpu_boot_warning_only_fires_for_explicit_non_off_requests`)
  перенесены без изменения логики в новый
  `crates/rune/src/window/cpu_first_aurora_tests.rs` (64 строки), модуль
  зарегистрирован в `crates/rune/src/window/mod.rs` внутри
  `pub mod cpu_first`.
- `crates/rune-core/src/env.rs`: стилистическая заметка к `trim_matches`
  закрыта (`trim_matches(['"', '\''])`); заодно `cfg_attr` у
  `aurora_os_release` заменён с `target_arch = "wasm32"` на
  `not(target_os = "linux")` — это исправило предсуществующий провал
  `wasm_target_tests::core_production_cfgs_do_not_conflate_wasm32_with_browser`
  (bare `wasm32` в production-cfg).

### opencode (`opencode/`, ветка `avrora`)

- `packages/desktop/apps/desktop/src/workspace/servers/sidecar/cli.rs`: в
  `spawn_clean_stages` логика очистки вынесена в `clean_stages_root(root,
  current_name, ...)`; при `ConnectMode::Initial`, `resolved.bundled` без
  `staged_binary` на Linux+Авроре фоновый поток `opencode-cli-clean` теперь
  подчищает legacy-стадии `<data>/cli` (каталоги стадий и stale
  `.stage-tmp-*`/`.lock`), сохраняя adopted-стадию через
  `adopted_stage_keep`/`linux_adopted_stage`; `stage-cache.json` и файлы вне
  `<data>/cli` не трогаются, каталоги проверяются через
  `file_type().is_dir()` (symlink-safe). Обычный Linux/Windows/macOS/wasm
  не затронуты по поведению очистки (кроме более безопасной обработки
  symlink-каталогов, которые теперь не удаляются). `cli.rs` занимает 800/800 строк (жёсткий лимит guardrail) —
  при следующей правке выносить модуль.
- `packages/desktop/apps/desktop/src/workspace/system/dirs.rs`: тот же
  `trim_matches(['"', '\''])`.

### Проверки (host)

- `rune-aurora`: `cargo test -p rune --lib window::cpu_first::` — 35 passed,
  0 failed (включая 4 Aurora-теста в новом модуле); `cargo test -p rune-core
  --lib` — 406 passed, 0 failed, 1 ignored; `bash scripts/file-size.sh` —
  errors 0 (`cpu_first_tests.rs` 939, `cpu_first_aurora_tests.rs` 64);
  `bash scripts/folder-shape.sh` — errors 0.
- `opencode/packages/desktop`: `cargo check -p opencode-desktop` — OK
  (2 ранее существовавших предупреждения); `scripts/guardrails.sh` —
  ok (14/14 passed).

### Открыто

- Windows-only `crates/rune/src/window/win32/handover_tests.rs` по-прежнему
  не компилировался/не запускался на Linux (нужен Windows-таргет/стенд).
- Проверка очистки legacy-стадий CLI на эмуляторе/устройстве и сборка RPM
  не выполнялись (уровень host).

## 2026-12-20 — продолжение 6: повторный запуск на T1 (диагностика + фикс host)

**Уровень проверки:** Compiled (host); на TrustPhone T1 (Aurora 5.2.2.140,
aarch64) выполнен только сбор диагностики под `devel-su`; RPM не
пересобирался, установленный пакет не менялся. Исправление в форке не
закоммичено и в пин не входит (по явной просьбе оператора — отдельно).

### Симптом и диагностика (TrustPhone T1)

- После закрытия приложения (`app stop` или закрытие карточки) повторный
  запуск `audb app launch ru.lifeteo.opencode` или из списка приложений
  создаёт процесс, но окно не показывается: сначала экран заставки, затем
  приложение уходит в фоновую обложку Home; повторный тап по обложке снова
  показывает бесконечную заставку. На эмуляторе 5.2.0.180 сценарий
  работает. Процесс `ru.lifeteo.opencode` жив (22 потока, Wayland
  подключён, CPU-paint потоки есть), sidecar `opencode-cli serve --service`
  поднят.
- Журнал `journalctl` под `devel-su`: после `DBus::Control::Start`
  `ru.auroraos.homescreen.switcher` пишет `Minimizing is not supported on
  wl-shell. Consider using xdg-shell instead.`, других ошибок нет.
- `WAYLAND_DEBUG=client` (прямой запуск вне sandbox) показал порядок:
  окно `wl_shell_surface#18.set_toplevel`, пустой `commit`, затем кадр
  `attach/damage_buffer/commit`, и только после него — `qt_extended_surface
  onscreen_visibility(2)`, `wl_keyboard.enter` и
  `wl_shell_surface.configure(0, 720, 1600)`. После `frame` callback
  `done` приложение создаёт следующий `wl_buffer`, но не делает
  `attach/commit`: в `rune-host` `cpu_frames::wayland::present` при пустом
  `Put` пропускает commit.
- QML Home на T1 (`/usr/share/aurora-home/windowwrappers/WindowWrapper.qml`)
  для `wl_shell` использует сигнал `QWaylandSurface::redraw` как аналог
  `ack_configure`: `onWaitAck` ставит `redrawConnection.target`, а
  `configureAcked = configured && !redrawConnection.target`. Без commit
  после `configure` `redraw` не приходит, `configureAcked` остаётся
  `false`, `SplashScreenWrapper` не меняет splash на окно, а
  `StartupWatcher`/Home через таймаут сворачивает приложение в обложку.
  На холодном/медленном первом запуске `configure` успевает прийти до
  первого кадра (первый commit — уже после waitAck), поэтому окно
  появляется; после закрытия кэши тёплые, первый кадр опережает
  `configure`, и баг воспроизводится стабильно.

### Исправление (host)

- `rune-aurora/crates/rune-host/src/platform/cpu_frames/wayland.rs`:
  в `Frames::new` определяется `aurora_wl_shell = running_on_aurora() &&
  wl_shell && !xdg_wm_base`; хранится флаг `committed` (сбрасывается при
  смене пула). В `present` при пустом `Put` после первого коммита для
  этого режима слот, который `begin` уже заполнил копией/отрисовкой,
  переприкрепляется, помечается `damage(1×1)` и коммитится через
  `finish_present`; добавлен `commits_empty()`.
- `rune-aurora/crates/rune-host/src/platform/cpu_frames.rs`: проброс
  `commits_empty()` для `Frames` (X11/Mac/Fake — `false`).
- `rune-aurora/crates/rune-host/src/window/linux/cpu_frame.rs`:
  `armed = owed || !plan.is_empty() || cpu.frames.commits_empty()`, чтобы
  пустой Aurora-коммит запрашивал `wl_surface.frame` и пейсился
  композитором (замечание ревью).
- Обычный Linux, xdg-shell и не-Aurora wl-shell сохраняют прежний пропуск
  пустых кадров.
- `rune-aurora/changelog/unreleased/2026-12-20-aurora-wl-shell-configure-commit.md`.
- Проверки host: `cargo check -p rune-host --lib` — OK; `cargo clippy -p
  rune-host --lib` — только существующие предупреждения; `scripts/file-size.sh`
  — errors 0; `scripts/folder-shape.sh` — errors 0; `git diff --check` —
  чисто.
- Независимое ревью (read-only субагент): первое замечание major (пустой
  commit без frame callback давал незаторможенный цикл redraw) исправлено
  через `commits_empty()` + `armed`; повторное ревью — находок нет.
- Сборка/установка/проверка на T1 (2026-12-20, Device): для сборки
  использован временный git-коммит `81e69c6f` из рабочего дерева
  `rune-aurora` (каталог `.aurora-build/rune-fork`, URL `file://`,
  `AURORA_RUNE_FORK_REV=81e69c6f`). `./build.sh aarch64` с
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-t1-fix`,
  `AURORA_CLI_DIR` (готовый CLI 2.6.3 linux-arm64): бинарник 210 241 680
  байт (sha256 `f3aad929a5d09d92e0a14b47fafcc8d604a78ab2b884b1b158dc1e183a42ad3f`),
  RPM 215 504 546 байт (sha256
  `4e9caebc26c5643d78768a8f5402a0bea19e6a8596e49594bae93b679244e667`),
  test regular, `rpm-validator -p regular` OK (warning пустой rpath).
  APM не заменил установленный 0.1.0-1 при первом install
  (`alreadyInstalled: true, changed: false`) — выполнены `package
  uninstall` + `package install` (`changed: true, verified: true`),
  после переустановки permissions заново выданы через `audb permission
  grant --all-requested --disable-prompt`; sha256 установленного
  бинарника совпал со сборкой, CLI 2.6.3. На T1 сценарий: `app stop` →
  открыть список приложений → поиск OpenCode → тап по иконке: окно
  открылось полноэкранно за ~3 с (pid 22049), без ухода в обложку и без
  зависшей заставки. Приложение оставлено установленным и запущенным.
- Коммит/пуш/пин: исправление закоммичено в `rune-aurora` (`77f537d6`,
  дерево совпадает со сборочным `81e69c6f`) и запушено в `origin/aurora`;
  пин обновлён на `77f537d6adc4a176a14504d5fb4456b984e0cfde` в
  `opencode/aurora/Cargo.toml`, `opencode/aurora/Cargo.lock` и
  `packaging/aurora/build.sh` (пересборка после бампа пина не выполнялась,
  код тот же).
- Не выполнено: x86_64/эмулятор с этим исправлением не пересобирались.
  Очистка: на T1 удалены временные файлы
  `/tmp/{wl,wl2,direct,direct2}.log`, `/tmp/{wl,wl2,direct,direct2}.pid`,
  `/tmp/trace.json`; на хосте удалены временный скрипт диагностики,
  скриншоты, временный target-каталог, копия CLI и временный git-репозиторий
  форка.

## 2026-12-20 — продолжение 7: гигиена Rust-кода и удаление старых артефактов

**Уровень проверки: Compiled** (`cargo clippy` крейта `opencode/aurora`;
сборка RPM и проверки на устройстве/эмуляторе не запускались).

- Код: `opencode/aurora/src/main.rs` — `State` переведён на
  `#[derive(Default)]` вместо ручного `impl Default` (замечание
  `clippy::derivable_impls`; `cargo clippy --no-deps --target
  x86_64-unknown-linux-gnu -- -D warnings` до правки падал, после — OK).
- Правила: корневой `AGENTS.md` §2.6 дополнен требованием удалять временные
  артефакты сборки и проверок по завершении задачи (не трогая чужие кэши
  `~/.cargo`, `~/.cache` и общие target-каталоги других проектов без явного
  разрешения); §7 — чек-лист про target-каталоги, временные клоны, копии CLI,
  мусорные worktree и чистый `git status`; §8.5 — удалять worktree после
  слияния.
- `.gitignore`: `opencode/.gitignore` — добавлены `target-*/`, `.cross/`;
  `opencode/aurora/.gitignore` — `.cross/` (сверено `git check-ignore` для
  `.cross/x`, `aurora/target-x/x`).
- Документация: `opencode/aurora/README.md` — актуализирован пин форка Rune
  (`77f537d6adc4a176a14504d5fb4456b984e0cfde` вместо устаревшего
  `79bcdb16ec95a662943826f2fd2ac5a7f7746d03`, 3 места), добавлены команды
  минимальной проверки `cargo check` и `cargo clippy --no-deps ... -- -D
  warnings`; тем же обновлением устаревшего пина поправлены комментарий
  `opencode/aurora/Cross.toml` и `opencode/docs/aurora-mvp.md` (2 места;
  исторические записи в `AURORA_FORK.md`/`AURORA_PLAN.md`/`AURORA_HISTORY.md`
  не переписывались).
- Очистка старых артефактов (все gitignored, в git не попадали): удалены
  `rune-aurora/target` (~46 ГБ), `packages/desktop/target` (~3,4 ГБ),
  `opencode/aurora/target` (~761 МБ) и `target-cross-armv7hl` (~418 МБ),
  `opencode/packaging/aurora/{bin,.rpmbuild,.rpmtmp,.aurora-build}` (~1,4 ГБ).
  Рабочее дерево `opencode/` содержит только изменения этой задачи; в
  `rune-aurora/` остались только незакоммиченные правки текущей задачи
  secure IME (не трогались).

## 2026-12-20 — продолжение 8: F9 secure-IME на Авроре (host, Emulator, Device T1)

**Уровень проверки: Compiled + Tested (host), Emulator (AuroraOS-5.2.0.180,
x86_64) и Device (TrustPhone T1, Aurora 5.2.2.140, aarch64).** MVK-T2101
(5.1.6/armv7hl) не проверялся. Коммит форка
`b23ef826c80ad33bf7a29b7e3de8ce95368c19f2` запушен в `origin/aurora`, пин
поднят, RPM x86_64/aarch64 собраны/подписаны/провалидированы. Изменения
общего кода `opencode/packages/desktop` и пины апстрима не менялись.

### Задача

Закрыть блокер F9 из §5i (`docs/aurora-desktop.md`): на Авроре без
аппаратной клавиатуры `SecretInput`/secure-поля не показывали Maliit, потому
что `ImeSync::step_input` отключал IME при `secure_focus`, а `TextEdit::ime`
для secure-поля игнорирует `Ime::Commit` (`commitString`).

### Реализовано (форк Rune, ветка `aurora`)

- `crates/rune-host/src/input/host_events/ime/aurora_secure.rs` (новый):
  `aurora_secure_ime_policy(on_aurora, secure_single_line)` (только
  Аврора + focused editable single-line secure поле),
  `aurora_secure_ime_enabled(rt, on_aurora)` через
  `RuntimeCore::focused_editable_input()`, и на Linux
  `intercept_secure_commit(rt, ime, on_aurora, has_select)` — непустой
  `Ime::Commit` при `select.is_none()` передаёт текст в
  `RuntimeCore::commit_secure_text` (`std::mem::take`, без move out of
  `Drop`-типа `Ime`) и возвращает `None`; `Preedit`/пустой `Commit`/`Select`
  и остальные события идут прежним путём. Модуль подключён в `ime.rs`,
  `aurora_secure_ime_policy` реэкспортирован `#[doc(hidden)]`.
- `crates/rune-host/src/input/host_events/ime.rs`:
  `ImeStepInput.secure_password` (Aurora policy), в `step_input`:
  `secure_password = input.secure_focus && input.secure_password`,
  эффективный `purpose = ImePurpose::Password`, `want_enabled = input.focused
  && ((input.area.is_some() && !input.secure_focus) || secure_password)`;
  `ImeSync::step()` и `ime_sync_step_inner` обновлены; в
  `ime_sync_step_inner` `running_on_aurora()` проверяется только при
  `secure_focus` (короткое замыкание), `purpose` для обычных полей прежний;
  `cursor_area` принудительно `None` при `secure_password` (даже если
  вызывающий передал `area: Some`).
- `crates/rune-window/src/unix/wayland/state.rs`,
  `maliit/machine.rs`, `maliit/tests.rs`: `MaliitTarget` для
  `ImePurpose::Password` не получает `ime_cursor_area` (включая stale от
  предыдущего поля), а `state_information` не публикует `cursorRectangle` для
  Password (клавиатура всё так же показывается через `Show`); тест
  `password_target_never_publishes_cursor_rectangle`.
- `crates/rune-host/src/input/host_events/ime/events.rs`:
  `ime_core` на Linux вызывает `ime_core_with_aurora(..., running_on_aurora())`,
  на остальных платформах — `false`; новый `#[doc(hidden)]
  ime_core_with_aurora` перед обычной маршрутизацией применяет
  `intercept_secure_commit`, а для остальных событий сохраняет прежнее
  поведение (`Select` + `rt.ime`).
- `crates/rune-runtime/src/runtime/input/keys/focused.rs`: cfg
  `commit_secure_text` расширен на `target_os = "linux"` (существующий
  Android/test-механизм; логика/сигнатура не менялись) — secure-коммит
  идёт как `Key::Text` с `InputCause::ImeCommit`.
- Тесты: `crates/rune/src/input/host_events/ime_linux_tests.rs` — 4 новых
  теста (шаг `ImeSync` с паролем: порядок `ime_ops`, подавление cursor area
  даже при `area: Some`, переход normal→secure→normal, `clear()`; secure
  single-line commit на Авроре (`#[cfg(target_os = "linux")]`) → `Key::Text`
  с `InputCause::ImeCommit`, preedit/пустой commit/не-Aurora игнорируются;
  multiline secure не перехватывается; обычное non-secure поле на Авроре
  идёт обычной маршрутизацией); `crates/rune/src/input/host_events_ime_tests.rs`
  — тест чистой политики; `ime_win32_tests.rs` — оба литерала `ImeStepInput`
  получили `secure_password: false`. Changelog:
  `rune-aurora/changelog/unreleased/2026-12-20-aurora-secure-ime.md`.
- Обычный Linux (`running_on_aurora()=false`), Windows, macOS, wasm,
  Android/iOS и multiline secure поля по коду сохраняют прежние ветки;
  не-Linux конфигурации на этом хосте не собирались. Windows-only
  `win32/handover_tests.rs` не запускался.

### Проверки (host)

- `CARGO_TARGET_DIR=/tmp/.../rune-f9-target cargo test -p rune
  --lib input::host_events::ime` (холодная сборка 8 мин 57 с, затем
  инкрементально после исправлений ревью) — **28 passed, 0 failed**; в т.ч.
  новые `aurora_secure_password_step_enables_password_purpose_without_cursor_
  area`, `aurora_secure_single_line_commit_routes_as_ime_commit_and_ignores_
  preedit`, `aurora_secure_multiline_commit_is_not_intercepted`,
  `aurora_plain_field_commit_keeps_ordinary_ime_routing`,
  `aurora_secure_ime_policy_only_allows_aurora_secure_single_line`;
  существующий `secure_field_non_field_blur_and_window_focus_loss_disable_
  ime_strictly` (не-Аврора) прошёл.
- `CARGO_TARGET_DIR=... cargo test -p rune --lib secure_text` — **23 passed,
  0 failed**.
- `CARGO_TARGET_DIR=... cargo test -p rune-window --lib --features
  wayland,wayland-dlopen` — **130 passed, 0 failed** (включая
  `password_target_never_publishes_cursor_rectangle`);
  `CARGO_TARGET_DIR=... cargo check -p rune-window --lib --features
  wayland-core` — OK (не-Aurora Wayland-ветка без `wayland-full` собирается).
- `cargo check -p rune-host --lib` и `cargo check -p rune-runtime --lib` —
  OK (существующие предупреждения); до этого субагент получал те же OK.
- `cargo clippy -p rune-host -p rune-runtime --lib --message-format=short` и
  `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen
  --message-format=short` — без предупреждений в изменённых файлах F9 (все
  предупреждения существующие); проверка фильтром по затронутым путям —
  пусто.
- `bash scripts/file-size.sh` — errors 0 (`ime_linux_tests.rs` 897,
  `host_events_ime_tests.rs` 883, `ime.rs` 673, `aurora_secure.rs` 49,
  `events.rs` 288, `focused.rs` 765, `state.rs` 776, `machine.rs` 383,
  `maliit/tests.rs` 206); `bash scripts/folder-shape.sh` — errors 0;
  `git diff --check` — чисто.
- Источник по Авроре: `aurora-docs` 5.2.0 `guides/keyboard/keyboard`
  (системная клавиатура Silica/Qt); протокол Maliit в документации не
  описан (зафиксировано ранее, сверка локальными исходниками/записями §5c).
- Временный target-каталог `/tmp/.../rune-f9-target` удалён
  после проверок; артефакты в `rune-aurora/` не создавались (git status
  показывает только исходники/доки/новый changelog).

### Коммит/пуш/пин и RPM

- `rune-aurora`: коммит `b23ef826` (`Аврора: разрешить secure-IME на
  Авроре`, 12 файлов, +443/−33) и `git push origin aurora`
  (`77f537d6..b23ef826`).
- Пин синхронно обновлён на `b23ef826c80ad33bf7a29b7e3de8ce95368c19f2` в
  `opencode/aurora/Cargo.toml`, `opencode/aurora/Cargo.lock`,
  `opencode/packaging/aurora/build.sh`; актуальные ссылки также обновлены в
  `aurora/README.md`, `aurora/Cross.toml`, `packaging/aurora/README.md`,
  `docs/aurora-mvp.md`; исторические записи не переписывались.
- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop-f9
  AURORA_BUILD_JOBS=12 ./build.sh x86_64` (5 мин 05 с): бинарник 232 048 480
  байт (sha256 `2bb665cec38d25d3d6d5cb24066355de0eb925a9ec9e4a17c9b4d96b2d41b49d`),
  `opencode-cli` 2.6.3 269 670 576 байт (`ad17f724…`), RPM 221 236 484 байт
  (sha256 `cb480edc136659741dfc325879dd5aed1835494ef70ba414ce1aaa238253c4b1`),
  подписан test regular, `rpm-validator -p regular` OK (warning пустой rpath).
- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop-f9-aarch64
  AURORA_BUILD_JOBS=12 ./build.sh aarch64` (5 мин 03 с): бинарник 210 311 312
  байт (sha256 `a3f3373b3ec488e800b9f166987b6b87174b5acecead167799e3cfbd3b2df295`),
  `opencode-cli` 2.6.3 263 179 256 байт (`66fcf3d8…`), RPM 215 542 807 байт
  (sha256 `c5ab83aef467179b4d343acd23b216eb0a7fdce0ebe4854949fa16bb8e7007a4`),
  подписан test regular, `rpm-validator -p regular` OK.

### Проверка на эмуляторе (Emulator x86_64)

- Эмулятор в начале проверки оказался в `running=false, status=io-error`,
  QMP-сокет не отвечал (`audb emulator stop`/sfdk завершался таймаутом);
  процесс qemu остановлен, `audb emulator start --timeout 120` поднял чистый
  эмулятор AuroraOS-5.2.0.180.
- `audb --device emulator package uninstall` + `package install` нового RPM
  (`installed: true, verified: true`), права выданы
  `permission grant ru.lifeteo.opencode --all-requested --disable-prompt`
  (`Internet`, `UserDirs`), запуск `app launch` → окно открылось.
- Сценарий: `Settings › Сервер › + Добавить сервер › Добавить сервер ›
  Использовать пароль` → тап по полю «Пароль»: Maliit остаётся показанной,
  рамка фокуса на поле; `audb --device emulator text "secret123"` → поле
  показывает 9 bullets; тап Backspace на клавиатуре → 8 bullets.
  `app stop` остановил приложение; пакет оставлен установленным, эмулятор
  оставлен запущенным.

### Проверка на TrustPhone T1 (Device, Aurora 5.2.2.140, aarch64)

- `audb --device phone package uninstall` + `package install` aarch64 RPM
  (`installed: true, verified: true`), права `Internet;UserDirs` выданы.
- `app launch` (pid 27700) → после заставки открылось окно; локальный сервер
  в настройках `TrustPhoneT1` (`http://127.0.0.1:49374`) — зелёный/healthy.
- Тот же сценарий `Settings › Сервер › + Добавить сервер › Добавить сервер ›
  Использовать пароль` → тап по полю «Пароль» (физические 360,880): Maliit
  остаётся видимой и фокус на поле; `audb --device phone text "secret123"`
  (`backend: maliit`, 9 code points) → 9 bullets; тап Backspace → 8 bullets.
  `app stop` остановил приложение; пакет оставлен установленным, приложение
  остановлено, права/данные сохранены.

### Независимое ревью

- Первое ревью (read-only субагент): 2 major — тест маршрутизации
  secure-коммита не был `#[cfg(target_os = "linux")]` (упал бы на
  macOS/Windows) и инвариант «не публиковать cursor area для secure
  password» не был обеспечен (`step_input` мог отдать `Some(area)` при
  `secure_password=true`, а Maliit получал stale `ime_cursor_area`
  предыдущего поля); 2 minor — неполное покрытие ветвей (`ime_ops`,
  normal→secure→normal, `clear()` при Password, пустой commit, обычное поле
  на Aurora) и `on_aurora` не short-circuit'ился в
  `intercept_secure_commit`. Все исправлены: тест под
  `#[cfg(target_os = "linux")]`, подавление cursor area в `step_input`,
  фильтрация cursor у `MaliitTarget`/`state_information`, добавлены тесты и
  short-circuit.
- Повторное ревью: major/большинство minor закрыты; осталось одно minor —
  `clear()` проверялся уже после возврата к `Normal`. Исправлено: `clear()`
  с активным `Password` и последующее переподключение проверяются сразу
  после secure-шага; повторный прогон `input::host_events::ime` — 28 passed.

### Осталось / ограничения

- MVK-T2101 (Aurora 5.1.6.110, armv7hl) не проверялся; на нём нет Vulkan и
  другой рендер, проверка F9 на 5.2 не переносится автоматически.
- Cursor rectangle для secure-поля не публикуется (Maliit показывается без
  привязки к курсору); на эмуляторе/T1 поле «Пароль» остаётся видимым и
  ввод работает, но удобство/перекрытие поля клавиатурой на 5.1.6/armv7hl
  отдельно не проверялись.
- После проверки удалены временные target-каталоги
  `/tmp/aurora-target-desktop-f9*`, `/tmp/.../rune-f9-target`,
  артефакты `packaging/aurora/{.aurora-build,.rpmbuild,.rpmtmp,bin}` и
  скриншоты `/tmp/f9*.png`; на эмуляторе и T1 приложения остановлены,
  пакеты оставлены установленными (T1 — с выданными правами). Ключи/
  сертификаты не печатались.

## 2026-12-20 — продолжение 9: F6 — платформа только Аврора, armv7hl desktop, TLS/DNS/QR

### Правило платформы

- Корневой `AGENTS.md` (§1 и связанные пункты §2.2–2.5, §2.10, §7, §8.4,
  §8.6): целевая платформа порта — **только ОС Аврора**; если приложение или
  форк Rune из нашего дерева не собирается/не работает на других платформах
  (Windows, macOS, обычный Linux вне `ID=auroraos`, `wasm32`, Android, iOS) —
  это не проблема, не дефект и не блокер; собирать/тестировать нецелевые
  платформы не нужно. Изоляция аврорских веток под `running_on_aurora()`/cfg
  остаётся предпочтительной ради merge апстрима. Windows-only
  `win32/handover_tests.rs` переведён в «вне объёма порта» в планах,
  `AURORA_FORK.md`, `docs/aurora-desktop.md` и `rune-aurora/AURORA_PLAN.md`.

### armv7hl: реальный `opencode-desktop` (Compiled + RPM, без CLI)

- `packaging/aurora/build.sh`: ветка `armv7hl` переведена на реальный
  `opencode-desktop` (`cross`, `release-quick`), как `aarch64`:
  `BIN_SRC=$DESKTOP_TARGET_DIR/armv7-unknown-linux-gnueabihf/release-quick/opencode-desktop`,
  `DESKTOP_TARGET_DIR` по умолчанию `opencode/aurora/target-cross-armv7hl`,
  `CROSS_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_IMAGE=opencode-aurora-armv7hl`,
  `CARGO_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_LINKER=arm-linux-gnueabihf-gcc-12`,
  `AURORA_BUILD_DIR`/`GHOSTTY_VT_CACHE_DIR` экспортируются в `cross`;
  strip — `arm-linux-gnueabihf-strip` из образа; `__strip /bin/true` для
  rpmbuild на всех архитектурах; проверка `main` после strip для всех
  архитектур; `opencode-cli` для armv7hl не собирается/не входит.
- Новые `packaging/aurora/Dockerfile.armv7hl` (Ubuntu 22.04 + GCC 12 armhf,
  glibc 2.35, `libatomic1-armhf-cross`, multiarch amd64+armhf) и блок
  `[target.armv7-unknown-linux-gnueabihf]` в `packaging/aurora/Cross.toml`.
- Общий код `packages/desktop/crates/terminal/build.rs`: в `zig_target()`
  добавлен `"armv7-unknown-linux-gnueabihf" => Ok("arm-linux-gnueabihf.2.31")`;
  `libghostty-vt.a` для armv7hl собран Zig 0.17 и закэширован
  (`~/.cache/seer/ghostty-vt/ghostty-…-arm-linux-gnueabihf.2.31-releasefast`).
- Форк Rune `6a3472cc` (`Аврора: собрать rune-media-surface под armv7hl`):
  `crates/rune-media-surface/src/native_surface/linux.rs` — `fd_len:
  i64::from(len)`, `dev_ino = Some((u64::from(st.st_dev),
  u64::from(st.st_ino)))`; changelog
  `changelog/unreleased/2026-12-20-aurora-armv7hl-build.md`. Проверки:
  `cargo check -p rune-media-surface` и `--target armv7-unknown-linux-gnueabihf`
  — OK; `scripts/file-size.sh` errors 0; коммит запушен в `origin/aurora`;
  пин синхронно поднят на `6a3472cc0120e0d77a44a18d697bc9731bbfcbba` в
  `opencode/aurora/Cargo.toml`, `aurora/Cargo.lock`,
  `packaging/aurora/build.sh`.
- Сборка `AURORA_DESKTOP_TARGET_DIR=/tmp/…/target-armv7 AURORA_BUILD_JOBS=12
  ./build.sh armv7hl` — успешно: бинарник 202 884 204 байт (sha256
  `fb488bf958bb82a8d9051a205ffaa7337b01c7edb2c946ff742941ebee2fac9f`);
  ELF32 PIE ARM EABI5 hard-float, `/lib/ld-linux-armhf.so.3`, `NEEDED` —
  `libgcc_s.so.1`/`libm.so.6`/`libc.so.6`/`ld-linux-armhf.so.3` (без
  `libatomic`), `GLIBC max 2.35`, `GLIBCXX` не требуется, `main`
  экспортирован, stripped; RPM 89 413 142 байт (sha256
  `7421e695b6ed009e17aa65bb5eeab88f05be7c0ab8699df106b5079411294394`),
  test regular, `rpm-validator -p regular` OK (warning — пустой rpath);
  содержимое RPM — `/usr/bin/ru.lifeteo.opencode`, `.desktop`, иконки (без
  `opencode-cli`).
- **MVK-T2101** (`192.168.2.45`, Aurora 5.1.6.110, armv7hl) был недоступен по
  сети (ping — 100 % loss, SSH недоступен): установка/запуск на устройстве не
  выполнялись, Device-проверка остаётся открытой. Требуется developer-сертификат
  (тестовый regular на 5.1.6 отозван).

### Внешний сервер: TLS/DNS/pairing QR (Emulator x86_64 + Device T1)

- Стенд: хостовый `opencode-cli 2.6.3 serve --hostname 0.0.0.0 --port 4096`,
  `socat OPENSSL-LISTEN:4443 … TCP:127.0.0.1:4096`, CA + серверный сертификат
  с SAN `IP:192.168.2.6,IP:10.0.2.2,DNS:opencode-f6.local`.
- **T1:** самоподписанный сертификат отвергнут: `curl https://192.168.2.6:4443/api/info`
  — `curl failed to verify the legitimacy of the server` (exit 60); в
  приложении поле URL `https://192.168.2.6:4443` + пароль — «Не удалось
  подключиться к серверу».
- **Эмулятор:** CA добавлен в OS root store
  (`/etc/pki/ca-trust/source/anchors/opencode-f6-ca.crt` + `update-ca-trust
  extract`), в `/etc/hosts` гостя — `10.0.2.2 opencode-f6.local`; в
  приложении «Добавить сервер › Использовать пароль» URL
  `https://opencode-f6.local:4443` + пароль → сервер сохранён, карточка
  зелёная/healthy. Публичный DNS и внешний интернет не проверялись.
- **Pairing QR-плагин (`Settings › Pairing`, эмулятор):** `Pair device` →
  «Setting up remote access…» → QR-код, `Expires in 4:39`, кнопки
  `Edit`/`Refresh`/`Copy link`, переключатель `Remote access` включается.
  Сканирование QR другим устройством и сквозной OpenTunnel не проверялись.
- **SSH-плагин:** без изменений — «OpenSSH не найден…» (`ssh: Permission
  denied (os error 13)`); на эмуляторе подтверждено, что RuntimeManager
  запускает приложение через `firejail … --private-bin=ru.lifeteo.opencode`,
  поэтому `/usr/bin/ssh` скрыт; нужен bundled ssh или иной профиль песочницы.
- **`OpenURI`/reveal:** на T1 по-прежнему `inode/directory` для каталога
  `~/Downloads`; **создание сессии на внешнем сервере** (нужен провайдер) не
  проверялось. Источник по Авроре (`aurora-docs` MCP, index `docs`,
  2026-12-20): `doc/sdk/app_development/work/sandbox` (Firejail),
  `doc/software_development/reference/system_utils/runtime_manager/library/standard_intents`
  (`OpenURI`); `desktop_requirements` по прямому пути не открылся, новых
  разрешений `.desktop` не добавлялось.

### Проверки/ревью и очистка

- `git diff --check` в `opencode` и `rune-aurora` — чисто; форк
  `scripts/file-size.sh` — errors 0; независимое ревью diff — находки закрыты
  (пароль стенда убран из документации, активные пины/README/статусы
  обновлены, комментарии Dockerfile исправлены).
- Очистка: остановлены хостовые `socat`/`opencode-cli`, с эмулятора удалены
  CA (`/etc/pki/ca-trust/source/anchors/opencode-f6-ca.crt`, `update-ca-trust
  extract`) и запись `opencode-f6.local` в `/etc/hosts`; тестовые серверы
  удалены из списков на эмуляторе и T1; T1 приложение остановлено (как до
  проверки), эмулятор возвращён к установленному приложению; удалены
  временный каталог стенда (`$TMP/f6`), скриншоты, кэш-проверка
  `rune-check`, target-каталог `target-armv7` и артефакты
  `packaging/aurora/{bin,.rpmbuild,.rpmtmp,.aurora-build}`;
  `~/.cache/seer/ghostty-vt` (общий кэш, добавлен armv7hl-артефакт)
  оставлен. Ключи/сертификаты не печатались.

## 2026-12-20 — продолжение 10: окно подключения при отключённом локальном сервере (Device T1)

Уровень: **Compiled + guardrails** (host), **RPM/Host-run** (aarch64
cross-сборка, подпись, валидатор) и **Device** (TrustPhone T1, Aurora
5.2.2.140, aarch64). Эмулятор/MVK-T2101 не перепроверялись.

### Баг

- На T1 воспроизведено: при сохранённом `disable_local_server` (маркер
  `rune-opencode/no-local-server`) и отсутствии других серверов запуск
  показывает полноэкранный `ConnectServerScreen` («Подключиться к серверу»)
  только с pairing-ссылкой/паролем — без возможности включить локальный
  сервер; Home с кнопкой «Включить локальный сервер» перекрыт, локальная
  работа недоступна.
- Причина: `connect_screen::needs_screen` подавлялся только при
  `local_server_disabled() == false`, хотя persisted `disable_local_server`
  остаётся управляемым (не `--no-local-server`/env).

### Исправление и ревью

- `packages/desktop/apps/desktop/src/workspace/servers/connect_screen/mod.rs`:
  при пустом `registry::list` экран не открывается, если
  `has_local_server_slot() && !local_server_forced_disabled()`; для lone
  signed-out remote и принудительно отключённого/отсутствующего слота
  fallback сохранён. Модульный doc обновлён; запись добавлена в
  `AURORA_FORK.md`, технический отчёт — `docs/aurora-desktop.md` §5k,
  статус — `AURORA_PLAN.md`.
- Независимое ревью: blocker/major по коду нет; minor о сохранении lone
  signed-out remote и устаревшем doc исправлены до сборки; major о записи
  в `AURORA_FORK.md` закрыт.

### Проверки

- `scripts/guardrails.sh` — 14/14 passed; `git diff --check` — чисто.
- `AURORA_DESKTOP_TARGET_DIR=/tmp/.../target-aarch64-fix
  AURORA_BUILD_JOBS=12 ./build.sh aarch64`: холодная сборка 4 мин 59 с +
  инкрементальная после уточнения; бинарник 210 241 680 байт (sha256
  `5681fd00ef1484621b9cbc339823b10c3ba34a23e96f40f074d54fe50edb639e`),
  RPM 215 507 358 байт (sha256
  `9461fac281a29f32c53be89b1c0d3a26aed527820340ceeaa9d293c87b4ef920`),
  test regular, `rpm-validator -p regular` OK (warning пустой rpath).
- Установка на T1: APM не переустановил тот же `0.1.0-1`
  (`alreadyInstalled`, `changed: false`), поэтому после бэкапа данных
  выполнены `package uninstall` и `package install`; установленный бинарник
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` — sha256
  `5681fd00…`, права `Internet;UserDirs` выданы заново.
- Device-сценарий: до исправления — `ConnectServerScreen`; после установки
  с тем же маркером `no-local-server` — Home-карточка «Нет подключённых
  серверов» с «Добавить сервер»/«Включить локальный сервер»; нажатие
  «Включить локальный сервер» удаляет маркер, запускает
  `/opt/app/.../libexec/opencode-cli serve --service`, открывает вкладку
  «Сессия» с композером проекта «Проект по умолчанию», `/api/info` на
  `http://127.0.0.1:49374` — HTTP 200. Динамически из Settings › Сервер ›
  «…» → «Отключить локальный сервер» sidecar останавливается, приложение
  остаётся на Home-карточке (без `ConnectServerScreen`); повторное включение
  поднимает sidecar и возвращает сессию.
- Итог: T1 оставлен с установленным aarch64 RPM `0.1.0-1` (sha256
  `5681fd00…`), приложение остановлено, маркер `no-local-server`
  отсутствует. Временный target, бэкап данных T1, скриншоты и артефакты
  `packaging/aurora/{bin,.rpmbuild,.rpmtmp,.aurora-build}` удалены;
  ключи/сертификаты не печатались.

## 2026-12-21 — F8: синхронизация форка Rune с upstream (Compiled + Tested host)

Уровень: **Compiled + Tested host**. RPM, эмулятор и устройство не
пересобирались и не проверялись (по плану F8 тяжёлая сборка — только по
явной задаче оператора).

### Синхронизация

- В `rune-aurora/` добавлен remote `upstream` =
  `https://github.com/anomalyco/rune.git`; `git fetch upstream`:
  `upstream/dev` на 2026-12-21 — `cec2f02444` (+1043 коммита от базы
  `e0f37acc…`; на 2026-12-20 было +673). Merge `upstream/dev` в `aurora`:
  конфликты в 7 файлах, merge-коммит `dd132fe741b78304c1f6a14ef9cd975c38f4609d`,
  docs-коммит `f65280a202` (план форка, вычищен внутренний IP);
  запушено в `origin/aurora`.
- Разрешённые конфликты (апстрим — основа, Aurora-поведение сохранено):
  - `rune-host` `ime.rs`: апстрим заменил `has_secure_focus()` на
    `focused_ime_is_secure()`; сохранены Aurora `secure_password`,
    `aurora_secure_ime_enabled` и `ime_core_with_aurora` (F9);
  - `rune-host` `cpu_first.rs`: принята новая политика апстрима
    (`Only + Policy::Automatic` никогда не эскалирует: degradable
    non-`NativeSurface` → `PaintDegraded`, hard/`NativeSurface` →
    `GpuUnavailable`/`Unavailable`/`KeepPreviousFrame`). Она перекрывает
    прежнюю F2-правку: на Авроре дефолт `Auto -> Only` при
    `Policy::Automatic`, т.е. поведение сохраняется; Aurora-хелперы
    `aurora_os_release`, `resolve_with_aurora`, `resolve_effective`,
    `effective()` и `format_missing_cpu_boot_warning_with_aurora` сохранены;
  - `rune/src/window/cpu_first_tests.rs`, `win32/handover_tests.rs`: взяты
    upstream-версии; Aurora-тесты остались в `cpu_first_aurora_tests.rs`;
  - `rune/src/window/mod.rs`: upstream удалил тестовые модули из файла
    (shim ~18 строк); Aurora-тесты смонтированы в
    `crates/rune/tests/facade_shim/window_cpu_first.rs`
    (`mod aurora_tests`); `cpu_first_tests.rs`/`dispatch_env_tests.rs`/
    `text_scale_tests.rs`/IME-тесты подключены upstream-фасадами;
  - `rune-window` `unix/wayland/event_loop.rs`, `state.rs`: апстрим вынес
    цикл в `WaylandEventLoopCore` (`poll_once(state)` без `self.state`) и
    переименовал `sync_dirty_window_state` в
    `sync_dirty_window_state_into(qh, dirty_wins)` со scratch-вектором.
    Maliit-интеграция F5/F9 перенесена на эти сигнатуры (`state.borrow()`
    в `poll_once`, `maliit_dirty`/`maliit_resets` и итоговый `Sync`-блок в
    `sync_dirty_window_state_into`), `WindowId` возвращён в импорт; по
    замечанию ревью `impl WaylandWindow` (activation token, xdg ptrs,
    wm_state, pointer_position и др.) перенесён из `state.rs` в
    `window/mod.rs` как в upstream, с прежними Option-адаптациями
    `xdg_toplevel`/`xdg_surface`.
- Аврорский diff поверх `upstream/dev`: 62 файла, +3777/−179 (почти все —
  отдельные модули `aurora*.rs`, `maliit/`, `aurora_intent.rs`).

### Проверки форка (host)

- `cargo check -p rune-host` — OK; `cargo check -p rune-window --lib
  --features wayland,wayland-dlopen` и `--features wayland-core` — OK;
  `cargo check -p rune-wayland`, `-p rune-shell` (вкл.
  `--no-default-features`), `-p rune-dbus`, `-p rune --lib` — OK.
- `cargo test -p rune-wayland` — 16 passed; `cargo test -p rune-window --lib
  --features wayland,wayland-dlopen` — 144 passed; `cargo test -p rune-dbus` —
  36 passed; `cargo test -p rune-shell` — 49 passed (+ фильтр `aurora`:
  `aurora_intent` 5 passed); `cargo test -p rune --test host_app_input
  host_events::ime` — 28 passed; `cargo test -p rune --test window_core
  cpu_first` — 39 passed, `aurora_tests` — 4 passed, `missing_cpu_boot` —
  3 passed, `dispatch_env` — 7 passed/1 ignored;
  `cargo test -p rune --test platform_desktop text_scale` — 18 passed.
- Полный `cargo test -p rune --test window_core` — 645 passed, 1 failed:
  `window::spec::options::tests::apply_unix_app_id_sets_winit_name_with_window_precedence_and_process_fallback`
  ожидает старый Debug-формат `general:` вместо `general_name:`;
  `crates/rune/src/window/spec/options_tests.rs` побайтно совпадает с
  `upstream/dev` и не входит в аврорский diff — пре-существующий
  upstream-провал хоста, к merge отношения не имеет.
- `bash scripts/file-size.sh` — errors 0 (folder-shape errors 0); `git diff
  --check` — чисто; `git grep` по аврорским докам форка — внутренний IP
  удалён, личных путей/секретов нет.

### Opencode с новым пином (Compiled host)

- Пин `dd132fe741b78304c1f6a14ef9cd975c38f4609d` синхронно обновлён в
  `opencode/aurora/Cargo.toml`, `aurora/Cargo.lock`,
  `packaging/aurora/build.sh`; активные упоминания — в `aurora/Cross.toml`,
  `aurora/README.md`, `packaging/aurora/README.md`, `docs/aurora-mvp.md`,
  `docs/aurora-desktop.md`, `AURORA_FORK.md`, `AURORA_PLAN.md`.
- `cargo check --target x86_64-unknown-linux-gnu` в `opencode/aurora` (temp
  target) — OK, 37 с; зависимости `rune*` разрешились с rev
  `dd132fe741…`.
- `cargo check -p opencode-desktop` с тем же config-патчем Cargo
  (`[patch."https://github.com/anomalyco/rune"]` на 19 git-зависимостей +
  `lockfile-path` на копию `packages/desktop/Cargo.lock`), что делает
  `build.sh x86_64`: первая попытка выявила новое апстрим-поле
  `FastPathsReport::spatial` в `apps/desktop/src/shell/perf/scenes.rs`
  (E0063 в seeded-литералах `Gpu`/`CpuOnly`). Литералы переведены на
  `..FastPathsReport::default()` (совместимо и со старым апстрим-пином
  `e0f37acc`, значения сцен не меняются); повторный `cargo check` — OK.
  Изменение внесено в `AURORA_FORK.md` (реестр отличий).

### Ревью и очистка

- Независимое ревью разрешения merge (отдельный субагент): blocker —
  `tests/facade_shim/window_cpu_first.rs` не был добавлен в индекс
  (исправлено `git add`, проверено `git show :...`); minor — перенос
  `impl WaylandWindow` в `window/mod.rs` (исправлено); содержательных потерь
  аврорских функций не найдено.
- Очищено: `rune-aurora/target`, `/tmp/…/target-mvp-f8`,
  `/tmp/…/target-desktop-f8-check`, `/tmp/…/f8-check`; общий кэш
  cargo/git оставлен.
  Ключи/сертификаты не использовались и не печатались.
- Открытые хвосты F6 (MVK-T2101 Device, SSH-плагин, `OpenURI` каталога,
  создание сессии с провайдером, UI-мелочи) F8 не затрагивает.

## 2026-12-21 — нумерация версий RPM от апстрима opencode (Compiled)

**Уровень проверки: Compiled + сборка RPM x86_64 (host)** (эмулятор и
устройство не запускались).

### Задача

Заменить статическую версию пакета `0.1.0-1`, одинаковую для всех сборок, на
схему, которая позволяет выпускать разные сборки в пределах одной версии
апстрима и переустанавливаться через APM.

### Реализовано

- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Version: 2.6.3` (продуктовая
  версия апстрима из `opencode/package.json`), `Release: 1` (вручную
  задаваемый номер сборки порта: +1 на новую сборку, сброс в 1 при смене
  Version); правило описано комментарием в шапке spec.
- `packaging/aurora/build.sh`: читает `PRODUCT_VERSION` из
  `opencode/package.json`, `RPM_VERSION`/`RPM_RELEASE` из spec; проверяет
  формат `X.Y[.Z...]` (суффиксы вроде `-rc.1` останавливают сборку — их
  нормализация не определена), целочисленность `Release` и совпадение
  `Version` с `package.json`; для x86_64/aarch64 дополнительно сверяет версию
  `packages/cli/package.json` и итоговое `AURORA_CLI_VERSION` с
  `PRODUCT_VERSION`; формирует точный путь RPM
  `ru.lifeteo.opencode-<Version>-<Release>.<arch>.rpm` (удалён `find`-фолбэк
  на любой RPM).
- `packaging/aurora/README.md`, `AURORA_FORK.md`: актуальные примеры/состав
  переведены на `2.6.3-1`, описано правило нумерации и отказ APM
  переустанавливать пакет с тем же NEVR; исторические записи с `0.1.0-1` не
  переписывались (в README оговорено, что это тогдашние имена).

### Проверки (Compiled)

- `bash -n packaging/aurora/build.sh` — OK.
- Извлечение версий теми же `sed`-командами:
  `PRODUCT_VERSION=2.6.3`, `RPM_VERSION=2.6.3`, `RPM_RELEASE=1`,
  `CLI_PRODUCT_VERSION=2.6.3`; проверки формата/совпадения — OK.
- `git diff --check` — чисто; изменены только 4 файла: spec, `build.sh`,
  `README.md`, `AURORA_FORK.md` (плюс журнал/план родителем).
- Независимое ревью diff: blocker/major нет; два minor исправлены (путь APM
  `<version>-<release>` в README; проверка `AURORA_CLI_VERSION` ==
  `PRODUCT_VERSION`).

### Сборка RPM (host, x86_64)

Команда: `cd packaging/aurora && ./build.sh x86_64`.

- `opencode-desktop` (`release-quick`, нативно, Rune CPU-only,
  `aurora@dd132fe741…`) собран за 5 мин 46 с; бинарник после strip
  `bin/x86_64/ru.lifeteo.opencode` 233 963 008 байт, sha256
  `31517abb00f33a41950e6048fbb30509120c609a62be2a9b6c28ee6010076b4b`;
  ELF64 PIE x86-64, `GLIBC max 2.35`, `main` экспортирован.
- `opencode-cli` 2.6.3 скачан `fetch-cli.mjs --target linux-x64`:
  `bin/x86_64/opencode-cli` 269 670 576 байт, sha256
  `ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d`,
  `GLIBC max 2.17`.
- RPM из PSDK: `.rpmbuild/RPMS/x86_64/ru.lifeteo.opencode-2.6.3-1.x86_64.rpm`
  222 600 705 байт, sha256
  `6f7aaafcdd57418d6777d046ea0b8192961a8fc6b48ea05f6129365092d3f6f9`;
  имя соответствует новой схеме `Version-Release`.
- Подпись `rpmsign-external sign` (test regular, Key ID `1d8521d0…`) — OK;
  `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).
- Установка в эмулятор и проверка на устройстве не выполнялись; сборка
  aarch64/armv7hl не запускалась. Компиляторные предупреждения сборки
  (`private_interfaces`, `unused_imports`/`dead_code`, linker-messages) —
  не ошибки и к изменению нумерации не относятся.

## 2026-12-21 — safe area под вырез камеры (Compiled + Tested host, Emulator, Device T1)

**Уровень проверки: Compiled + Tested host, Emulator x86_64 и Device
TrustPhone T1 (Aurora 5.2.2.140, aarch64).**

### Причина

- На TrustPhone T1 вырез (`cutout_area`: `height=80`, `width=63`, `x=31`
  физических px) перекрывал кнопку «≡» (app menu) узкого titlebar
  (`x=8..44 pt`, `y=8..36 pt`): на Linux `Cx::safe_area()` в Rune оставался
  `[0,0,0,0]`, поэтому `root.pt(top)` в OpenCode (`shell/view/mod.rs`) не
  сдвигал UI.
- `aurora-docs` (`doc/software_development/guides/qml/screen_insets`, `latest`,
  2026-12-21) описывает `SafeZoneRect.insets` только для QML; dconf-ключи не
  документированы и взяты из локального SDK (`libsailfishsilica`/Flutter-
  эмбеддер `libaurora_embedder.so` читает
  `/desktop/sailfish/silica/cutout_area/height` через libdconf) и факта T1
  (§5h).

### Реализовано в форке Rune (`rune-aurora`, ветка `aurora`)

- Коммиты `40ebe2d5435a458da2c55a5d259e88b1f19d7a81` и
  `3ffeb932d9a5f37677eeecbaeabf8180b0e00755` (запушены в `origin/aurora`),
  пин обновлён в `opencode/aurora/Cargo.toml`, `opencode/aurora/Cargo.lock`,
  `opencode/packaging/aurora/build.sh`.
- Новый `crates/rune-host/src/platform/aurora_safe_area.rs` (+
  `aurora_safe_area_tests.rs`, регистрация в `platform.rs`): на Linux при
  `ID=auroraos` библиотеки `libdconf.so.1`/`libglib-2.0.so.0`/
  `libgobject-2.0.so.0` держатся в `OnceLock` на процесс; один раз до первого
  кадра (`preload()` в `Host::from_app`, `window/host/init.rs`) читаются
  `/desktop/sailfish/silica/cutout_area/{height,width,x,y}`; печатается
  однократный дамп `RUNE_AURORA_SAFE_AREA ... source=dconf|none`;
  `sync(rt, scale)` в `sync_chrome_with_wm_state` (`window/chrome.rs`)
  выставляет `RuntimeCore::set_safe_area([top,0,0,0])`, где
  `top = max(height + y, 0) / window_scale` (логические точки окна; OpenCode
  сам делит на `zoom` 2× → 40 pt).
- На эмуляторе выявлено: OpenCode на Авроре переопределяет
  `XDG_CONFIG_HOME` на `~/.config/ru.lifeteo/opencode`, из-за чего
  `dconf_client_read` (`user-db:user` → `$XDG_CONFIG_HOME/dconf/user`)
  возвращает NULL. `ensure_dconf_user_db()` создаёт read-through symlink
  `$XDG_CONFIG_HOME/dconf/user` → `$HOME/.config/dconf/user` (если элемента
  нет; битый symlink пересоздаёт, ошибки игнорирует, реальная БД не
  меняется).
- Changelog: `rune-aurora/changelog/unreleased/2026-12-21-aurora-cutout-safe-area.md`.
- Host-проверки: `cargo test -p rune-host --lib aurora_safe_area --features
  test-hooks` — 4 passed; `cargo check -p rune-host --all-features` — OK;
  `scripts/file-size.sh` — errors 0; `git diff --check` — чисто. Независимое
  ревью (2 раунда): major `dlclose` GLib/GObject/libdconf исправлен
  удержанием библиотек в `OnceLock`; minor формула `max(height+y,0)`,
  предзагрузка до первого кадра и обработка битого symlink/относительных
  `HOME`/`XDG_CONFIG_HOME` исправлены.

### Эмулятор (AuroraOS-5.2.0.180, x86_64)

- В dconf эмулятора записаны `cutout_area`: `height=80`, `width=63`, `x=31`,
  `y=0`; после перезапуска в journald:
  `RUNE_AURORA_SAFE_AREA cutout_height=80 width=63 x=31 y=0 window_scale=1.0 safe_area=[80.00, 0.00, 0.00, 0.00] source=dconf`.
  До записи ключей/без symlink дамп печатал `cutout_height=none ...
  safe_area=[0.00, 0.00, 0.00, 0.00] source=none error=cutout_area/height unset`.
- RPM `ru.lifeteo.opencode-2.6.3-1.x86_64.rpm` 222 617 538 байт, sha256
  `cf15f16660e79e2be8023efa9b1a555f847688b2153cc3b88a46d24bbaa9d90a`;
  бинарник 234 015 872 байт, sha256
  `57e57ca0084ab324b3d1864b19e4fa8ba47d02232c7b8cfbc38dc8989c486d10`
  (совпал с установленным), test regular, `rpm-validator -p regular` OK.
- APM не заменил установленный пакет с тем же `2.6.3-1`
  (`alreadyInstalled: true, changed: false`), поэтому выполнены
  `package uninstall` → `package install` и `permission grant`; symlink
  `~/.config/ru.lifeteo/opencode/dconf/user -> ~/.config/dconf/user` создан
  автоматически из песочницы, дамп и layout подтверждены.
- UI (скриншоты 360×800): верхняя полоса 40 pt под вырезом, titlebar и
  кнопка «≡» ниже (y≈57), меню открывается ниже зоны выреза; тап по «≡» и
  пункты меню работают.
- Очистка: тестовые ключи `cutout_area/*` в dconf сброшены, приложение
  остановлено, пакет снят (`package uninstall`), данные/конфиг приложения и
  временные файлы эмулятора/хоста удалены.

### TrustPhone T1 (Device)

- T1 подключён (Aurora 5.2.2.140, aarch64, экран 720×1600, `cutout_area`
  `height=80 width=63 x=31`). Старый `0.1.0-1` снят после tar-бэкапа данных
  приложения, установлен `ru.lifeteo.opencode-2.6.3-1.aarch64.rpm`
  (217 041 874 байт, sha256
  `55e700dcb0796dc486fe8849b41cedffd41e54d1a067f80530b0fa079143eeb1`;
  бинарник 212 566 832 байт, sha256
  `56bc521835f4f841b81fab1bd24647a6b35a1684258049a7ccac753f5ef21b01`),
  данные восстановлены, `permission grant ... --all-requested --disable-prompt`
  выдал `Internet`/`UserDirs`; установленный бинарник совпал по sha256.
- Автоматически из песочницы создан symlink
  `~/.config/ru.lifeteo/opencode/dconf/user -> ~/.config/dconf/user`; при
  прямом запуске (SSH, stderr):
  `RUNE_AURORA_SAFE_AREA cutout_height=80 width=63 x=31 y=0 window_scale=1.0 safe_area=[80.00, 0.00, 0.00, 0.00] source=dconf`.
- Запуск через `audb app launch` и скриншоты 720×1600: сверху полоса ~80 px
  (40 pt), кнопка «≡» ниже выреза (y≈122 px, вне `x=31..94, y=0..80`);
  `audb tap 68 122` открывает меню «OpenCode/Файл/Правка/Вид/Переход/Окно/
  Справка» ниже выреза — кнопка и меню работают.
- После проверки приложение и внешний `opencode-cli` остановлены, бэкап
  удалён, данные на T1 восстановлены; пакет `2.6.3-1` оставлен установленным,
  приложение не запущено.

### Сборка aarch64

- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64
  AURORA_CLI_DIR=/tmp/opencode-cli-arm64 AURORA_GHOSTTY_CACHE_DIR=$HOME/.cache/seer/ghostty-vt
  AURORA_BUILD_JOBS=12 ./build.sh aarch64` — cross-сборка; RPM/бинарник
  `ru.lifeteo.opencode-2.6.3-1.aarch64.rpm`/`bin/aarch64/ru.lifeteo.opencode`
  (sha256 выше), test regular, `rpm-validator -p regular` OK (пустой rpath —
  warning).

### Открыто

- MVK-T2101/5.1.6/armv7hl не проверялись.

## 2026-12-21 — скрытие трёх caption-кнопок окна Rune на Авроре (Compiled + guardrails, RPM aarch64, Device T1)

**Уровень проверки: Compiled + guardrails 14/14, RPM aarch64 (подпись
test regular, `rpm-validator -p regular` OK), Device TrustPhone T1
(Aurora 5.2.2.140, aarch64).**

### Причина

- На Авроре композитор не даёт серверных декораций (`wl_shell`, нет
  `xdg-decoration`/`xdg_wm_base`), поэтому Rune включает собственную
  клиентскую рамку (`own_frame`) и для окна с `App::titlebar` рисует поверх
  верхней части окна три круглые caption-кнопки (свернуть/развернуть/закрыть).
  На T1 они видны справа вверху — в полосе safe area выреза камеры над
  titlebar-строкой OpenCode. Требование оператора — скрыть все три.
- Safe area выреза камеры (`RUNE_AURORA_SAFE_AREA`, `cutout_area height=80`,
  `safe_area=[80,0,0,0]` → `Cx::safe_area()` → `root.pt(top)` в
  `shell/view/mod.rs`) уже реализована в форке Rune (`40ebe2d543`/
  `3ffeb932d9`, см. запись выше); её нужно сохранить, а titlebar/боковое меню
  («≡») не должны попадать под камеру.

### Реализовано в `opencode` (ветка `avrora`, без правок форка Rune)

- `packages/desktop/apps/desktop/src/shell/view/chrome.rs`: добавлена
  `pub(crate) fn app_titlebar() -> Titlebar` — при
  `cfg!(target_os = "linux") && crate::dirs::running_on_aurora()` возвращает
  `Titlebar::new(TITLEBAR_H).controls(false)`, иначе
  `Titlebar::new(TITLEBAR_H)`. Обычный Linux/Windows/macOS/wasm не меняются;
  `Titlebar::controls(bool)` есть и в апстрим-пине `e0f37acc`, и в форке
  `3ffeb932`.
- `packages/desktop/apps/desktop/src/lib.rs`: в `rune_app` вызов
  `.titlebar(rune::Titlebar::new(view::TITLEBAR_H))` заменён на
  `.titlebar(view::app_titlebar())` (действует для главного окна, нового окна,
  popped-out Settings и экрана подключения — все создаются через `rune_app`).
- В форке Rune `linux_caption` выставляет `Caption.hidden = hidden ||
  !titlebar.has_controls()`, `Caption::buttons()` пуст → ширина кнопок и
  `ChromeInsets.trailing` = 0; `TitlebarSet::over` сохраняет `controls(false)`
  при поframe-`cx.titlebar_height(...)`. `ChromeInsets.height` остаётся 44 pt
  (`own_frame`), поэтому `caption_row`, высота titlebar, drag/resize-полосы,
  двойной клик и `Cx::safe_area()` → `root.pt(top)` не меняются.
- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release: 1` → `2`
  (переустановка поверх `2.6.3-1` через APM). Актуальные упоминания
  `2.6.3-2`/Release 2 обновлены в `packaging/aurora/README.md` и
  `AURORA_FORK.md`; исторические записи с `2.6.3-1` не переписывались.
- `AURORA_FORK.md`: добавлена строка `shell/view/chrome.rs`, обновлена строка
  `lib.rs` и зафиксировано ограничение по окнам.

### Ревью

- Независимый ревьюер (read-only): blocker'ов нет, `git diff --check` чист,
  `chrome.rs` — 255 строк, `lib.rs` — 789 (лимит 800). Minor: неточный
  комментарий в `chrome.rs` исправлен (кнопки рисуются над titlebar-строкой,
  `controls(false)` обнуляет их trailing-инсет).
- Major (принято как ограничение, требование «скрыть все три» выполнено):
  в popped-out Settings и на экране подключения нет собственных кнопок
  закрытия/назад, поэтому после скрытия caption-кнопок их можно закрыть только
  системными средствами/остановкой процесса; системный жест закрытия на T1 в
  этой сессии не проверялся.
- Minor (вне объёма): aux-окна плагинов (`plugin_host/aux_windows/host.rs`,
  `rune::App::new` без `.titlebar`) на Авроре по-прежнему получают 36 pt
  системную полосу Rune с тремя кнопками; зафиксировано в `AURORA_FORK.md`.

### Проверки (Compiled + guardrails)

- `cd opencode/packages/desktop && cargo check -p opencode-desktop` — OK
  (только предсуществующие предупреждения `opencode-feature-timeline-extras`
  и `plugin_host`).
- `cd opencode/packages/desktop && ./scripts/guardrails.sh` — 14/14 passed
  (13.4 с).

### Сборка aarch64 (host)

- Команда:
  `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64 AURORA_GHOSTTY_CACHE_DIR=$HOME/.cache/seer/ghostty-vt AURORA_BUILD_JOBS=12 ./build.sh aarch64`
  (форк Rune `aurora@3ffeb932d9a5f37677eeecbaeabf8180b0e00755` через
  config-патч Cargo; `opencode-cli` 2.6.3 linux-arm64 загружен в
  `.aurora-build/opencode-cli-aarch64`).
- Бинарник после strip: 212 611 888 байт, sha256
  `02965eed772e1b3b263e77032761fe3f89408f7e34bfae5e75c450c490b46307`.
- RPM: `ru.lifeteo.opencode-2.6.3-2.aarch64.rpm` 217 043 343 байт, sha256
  `5266f29613c5e63d8801f550631660f404ff2a4c654b8050552bd3a168d9d53b`;
  подписан `rpmsign-external` (test regular, Key ID `1d8521d0…`);
  `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).

### TrustPhone T1 (Device)

- Установка: `audb --device phone package install ...2.6.3-2.aarch64.rpm`
  вернула ошибку SSH-таймаута, но пакет установился:
  `/opt/app/ru.lifeteo.opencode/2.6.3-2/bin/ru.lifeteo.opencode` sha256
  `02965eed…` совпал с собранным, `current -> 2.6.3-2`, права
  `Internet`/`UserDirs` и данные приложения (`~/.local/share/ru.lifeteo/opencode`)
  сохранились.
- Запуск `audb --device phone app launch ru.lifeteo.opencode` (PID 11680):
  - скриншот 720×1600 до правки: три круглые кнопки справа вверху
    (`y≈20–60 px`, в зоне выреза/статус-бара);
  - скриншот 720×1600 после правки: кнопок нет, верхняя зона справа пустая;
    titlebar-строка «≡ / Сессия / 3» на прежней высоте (`y≈123 px`, ниже
    выреза `x=31..94, y=0..80`), панель начинается на `y≈168 px` —
    safe area 40 pt (80 px) сохранена;
  - тап по «≡» (66,123) открывает боковое меню «OpenCode/Файл/Правка/Вид/
    Переход/Окно/Справка» ниже зоны выреза (верх меню `y≈160 px`), камерой не
    перекрывается, пункты видны и работают.
- После проверки приложение остановлено (`stopped: true`); новых файлов в
  `~/Pictures/Screenshots` на T1 нет.

### Очистка

- Удалены временные скриншоты/логи проверки и target-каталог
  `/tmp/aurora-target-aarch64`; пакет `2.6.3-2` оставлен установленным на T1,
  приложение не запущено. Ключи/сертификаты не печатались.

## 2026-12-21 — скрытие Maliit-клавиатуры жестом и возврат тапом (Compiled + Tested host, RPM x86_64/aarch64, Emulator x86_64, Device T1)

Уровень: **Compiled + Tested (host)**, **RPM** x86_64/aarch64 (Release 3,
подпись test regular, `rpm-validator -p regular` OK), **Emulator**
(AuroraOS-5.2.0.180, x86_64), **Device** (TrustPhone T1, Aurora 5.2.2.140).

- Причина: `imInitiatedHide` → `InputEvent::Hide` (`machine.rs`, панель
  `Hidden`, `Ime::Disabled`) → `drain_maliit` сбрасывает `maliit_target =
  None`, хост на `Ime::Disabled` инвалидирует курсор и на следующем кадре
  шлёт `set_ime_cursor_area` → `Sync(Some(target))` → машина при `panel ==
  Hidden` безусловно вызывала `showInputMethod`/`Ime::Enabled`; при уходе
  фокуса после hide `maliit_target == None` совпадал с `clean == None`, и
  `Sync(None)` не доходил до воркера.
- Форк Rune (ветка `aurora`, коммит `2ce10f6b44`, запушен; пин
  `2ce10f6b44c61ec0dfd5b4bd6a24f79ff9074afe` в
  `opencode/aurora/Cargo.toml`, `Cargo.lock`, `packaging/aurora/build.sh`):
  - `maliit/machine.rs`: при `Hidden` показ только по `reset`/смене
    `purpose`; cursor-only `Sync` → `UpdateWidget(focus_changed=false)` без
    `Show`; без изменений — без эффектов;
  - `unix/wayland/state.rs`: `maliit_sync_needed` всегда шлёт `Sync(None)`
    при пустой цели (деактивация `Active/Hidden` при потере фокуса);
  - `rune-runtime/.../selection/click.rs`, `rune-host/.../host_events/ime.rs`,
    `selection/caret.rs`: на Авроре тап/клик по редактируемому полю
    выставляет `edit.field_tap` (вкл. указатель/мышь), хост всегда потребляет
    его на Авроре и при `PlatformIme::Disabled` + `is_enabled()` форсирует
    `reset` → `set_ime_allowed(false→true)` → Maliit `reset`+`Show`; чистая
    политика `aurora_tap_reopens_keyboard`; не-Аврора не затронута;
  - тесты в `maliit/tests.rs`, `state.rs`, `ime_linux_tests.rs`; changelog
    `rune-aurora/changelog/unreleased/2026-12-21-aurora-maliit-hide-sticky.md`.
- Проверки host: `rune-window` 149 passed (`wayland,wayland-dlopen`),
  `host_app_input host_events::ime` 29 passed, `cargo check` rune-window
  (wayland-core/wayland)/rune-host/rune-runtime OK, clippy без новых
  замечаний в изменённых файлах, `file-size`/`folder-shape` errors 0,
  `packages/desktop` `guardrails.sh` 14/14; независимое ревью 2 раунда
  (major по `state.rs` и minor по тесту политики исправлены; принят minor
  об отсутствии интеграционного теста `field_tap`).
- RPM Release 3: x86_64 RPM 222 594 207 байт sha256 `6194edae…`, бинарник
  `fa0c8e1c…`; aarch64 RPM 217 028 665 байт sha256 `4eeb7e69…`, бинарник
  `7a20cd31…`; оба подписаны test regular, валидатор OK (пустой rpath).
- Эмулятор x86_64: установлен (`installed: true, verified: true`),
  permissions выданы; свайп вниз по клавиатуре (`360 600→790` логических)
  скрывает её и она остаётся скрытой (1 с и 3 с), фокус/курсор сохранены;
  тап по тому же полю снова показывает клавиатуру; `audb text "abc"`
  вставляет текст; скрытие → тап по фону (не показывается) → тап по полю
  (показывается); «Сессия» drawer → «Поиск сессий»: фокус+клавиатура,
  скрытие жестом, тап по полю возвращает клавиатуру, `audb text "test"`
  отображается.
- TrustPhone T1 (5.2.2.140/aarch64): RPM `2.6.3-3.aarch64` установлен
  (`installed: true, verified: true`, `current -> 2.6.3-3`, sha256
  установленного бинарника `7a20cd31…` совпал); permissions сохранены;
  композер: тап → клавиатура (EN), свайп `360 1200→1580` скрывает и не
  возвращается (1 с/3 с), тап по полю возвращает, `audb text "ok"` работает;
  скрытие → тап по фону (скрыта) → тап по полю (показана); «Поиск сессий»:
  фокус+клавиатура, скрытие жестом, тап по полю возвращает клавиатуру.
  Приложение остановлено.
- Ограничения: проверены композер и поиск сессий (общий Rune-путь
  `text_input`/`field_tap`); terminal/secure-поле и MVK-T2101/5.1.6/armv7hl
  отдельно не проверялись. Временные target-каталоги, логи и скриншоты
  удалены; эмулятор остановлен; пакет `2.6.3-3` оставлен установленным на
  эмуляторе и T1.

## 2026-12-21 — техдолг `cli.rs` и правило синхронизации opencode по релизным тегам (Compiled + guardrails)

Уровень: **Compiled + guardrails** (host; тесты не добавлялись и не
запускались — политика `packages/desktop`; RPM/эмулятор/устройство не
пересобирались).

- **Техдолг `cli.rs`:** `packages/desktop/apps/desktop/src/workspace/servers/
  sidecar/cli.rs` (800/800 строк, жёсткий лимит guardrails) разделён на
  каталог `sidecar/cli/`: `mod.rs` (519 строк — резолв, версии и поиск CLI)
  и `stage.rs` (298 строк — staging, stage-кэш и очистка стадий). `mod cli;`
  в `sidecar/mod.rs` не менялся; `#![forbid(unsafe_code)]` сохранён;
  поведение, cfg-ветки (включая Linux+Аврору: bundled CLI напрямую из
  `/opt/app`, фоновая очистка legacy-стадий) и `pub(super)`-API сохранены.
  Новых зависимостей, тестов и `unsafe` нет.
- **Правило апстрима opencode:** в корневом `AGENTS.md` (§1, §2.1, §6),
  `AURORA_FORK.md`, `AURORA_PLAN.md` и `packaging/aurora/README.md`
  зафиксировано: ванильный `anomalyco/opencode` забирается в `avrora`
  только по релизным тегам `vX.Y.Z` (`git fetch upstream --tags`,
  `git merge vX.Y.Z` в `avrora`), не из `dev`/`main`/`beta` и не по
  произвольным коммитам; версия тега = `package.json` = `Version` RPM =
  `AURORA_CLI_VERSION`. Правило для форка Rune (`upstream/dev`) не менялось.
  Зафиксировано расхождение: текущая база `avrora` — dev-снимок
  `c2a9b72cb3` (221 коммит в `dev` от общего предка `8ab0a0bf70` с релизным
  коммитом `v2.6.3` = `af61279cc0`, который в `dev` не входит); следующая
  синхронизация должна перевести базу на релизный тег.
- **Проверки:** `cargo check -p opencode-desktop` — OK (только
  пре-существующие предупреждения); `scripts/guardrails.sh` — 14/14, в том
  числе с `git add -N` для новых файлов (guardrails идут по `git ls-files`,
  поэтому untracked-файлы дополнительно прогнаны `file-size.sh` и
  `folder-shape.sh`: errors 0); `cli/mod.rs` 519, `cli/stage.rs` 298 строк;
  `git diff --check` чисто. Независимое ревью: blocker/major нет, 3 minor
  закрыты — перепроверка guardrails с учётом новых файлов, `executable_name`
  возвращена в приватную видимость (API не расширен), в `AURORA_FORK.md`
  `Release 2` → `Release 3`; уточнена формулировка про 221 коммит
  (`dev` от общего предка `8ab0a0bf70`, тег `v2.6.3` в `dev` не входит).
- Изменения закоммичены в ветке `avrora`; на момент записи RPM/эмулятор/
  устройство не пересобирались (Release 4 — см. запись ниже).

## 2026-12-21 — RPM Release 4 после техдолга `cli` (Compiled + RPM)

Уровень: **Compiled + RPM** (x86_64, aarch64; подпись test regular,
`rpm-validator -p regular` OK с warning пустого rpath); эмулятор/устройство
не запускались, установка не выполнялась.

- Спека поднята до `Version: 2.6.3`, `Release: 4` (новая сборка порта после
  разделения `sidecar/cli.rs` на `cli/mod.rs` + `cli/stage.rs`).
- `AURORA_BUILD_JOBS=12 ./build.sh x86_64`: бинарник 234 218 368 байт
  (sha256 `b44b3da8790c6295d9e3b41d88c772c34452d784d336962ddf46e732f9d725a5`),
  RPM `ru.lifeteo.opencode-2.6.3-4.x86_64.rpm` 222 667 873 байт
  (sha256 `0648d1b1ad95ab77a447e933529d25ca6755096cce7a8d1e2d380ea078238e37`).
- `AURORA_BUILD_JOBS=12 ./build.sh aarch64`: бинарник 212 566 832 байт
  (sha256 `fe74099d4048dbe078f3e6f7c319774a416ea17b6f9dce07c3612108eb767160`),
  RPM `ru.lifeteo.opencode-2.6.3-4.aarch64.rpm` 217 029 459 байт
  (sha256 `94fa8a04a255bae47cadb3798b86693f0f099f0e1dfc16c57f9cec6fc038da1f`).
  (После aarch64-сборки x86_64 RPM пересобран повторно — `build.sh` очищает
  `.rpmbuild` на каждый запуск; aarch64 RPM сохранён.)
- `AURORA_BUILD_JOBS=12 ./build.sh armv7hl`: **ошибка компиляции форка Rune**
  `crates/rune-staging/src/owned.rs:27` — `const assert!(size_of::<OwnedBuffer>()
  == size_of::<rune_gpu::Buffer>())` на 32-битном ARM (после F8; до F8
  armv7hl собирался). Нужна правка форка/пин; RPM не создан.
- Артефакты: `.rpmbuild/RPMS/x86_64/ru.lifeteo.opencode-2.6.3-4.x86_64.rpm`,
  `.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-2.6.3-4.aarch64.rpm`; временные
  target-каталоги, `.aurora-build`, `bin/` и логи удалены.

## 2026-12-21 — синхронизация opencode с релизным тегом v2.6.6 (Compiled + guardrails)

Уровень: **Compiled + guardrails** (host; RPM/эмулятор/устройство не
пересобирались и не запускались).

- Ветка `avrora` переведена с dev-снимка `c2a9b72cb3` (`2.6.3` + 221 коммит в
  `dev`) на релизный тег `v2.6.6` =
  `bd15a6c20e7fc1af357e209f5627f184e644c40c` (2026-12-20) через
  `git merge --no-ff` (общий предок — `c2a9b72cb3`); версия тега в
  `package.json` и `packages/cli/package.json` = `2.6.6`. Пин Rune в
  `packages/desktop/Cargo.toml`/`Cargo.lock` взят из апстрима
  (`be9106a4ece0e1b6c0dcfface706f5f8272f8732`, 23 прямые git-зависимости,
  добавлены `rune-dbus`, `rune-sha`, `rune-text-raster`, `rune-toml`).
  Форк Rune не менялся: `be9106a4ec` — предок закреплённого пина форка
  `2ce10f6b44c61ec0dfd5b4bd6a24f79ff9074afe`, нужные API в форке есть.
- 3 конфликта merge разрешены с сохранением аврорского поведения:
  - `packages/desktop/apps/desktop/src/shell/perf/scenes.rs`: оставлен
    seeded-вариант с `..FastPathsReport::default()` (эквивалент
    upstream-поля `spatial: None`, значения сцен не меняются);
  - `packages/desktop/apps/desktop/src/workspace/servers/sidecar/cli/`
    (`mod.rs` 519 строк, `stage.rs` 298): старый `cli.rs` остался удалённым;
    upstream-замены перенесены — `cli/stage.rs`: `sha2::{Digest, Sha256}` →
    `rune_sha::Sha256`, `crate::dirs::data()` → `super::super::host::data_dir()`;
    `cli/mod.rs`: `crate::dirs::official()` → `super::host::official_dirs()`;
    аврорские ветки (`running_on_aurora`, прямой запуск bundled CLI из
    `/opt/app`, очистка legacy-стадий) сохранены;
  - `packages/desktop/crates/session-view/src/composer/view.rs`: принят
    upstream `v2.6.6` — эквивалентный фикс `.grow(1.0)` только при `held`
    вошёл в апстрим, локальная правка снята (статус в `AURORA_FORK.md` —
    `заменено`).
- Авто-merge сохранил аврорские правки в остальных файлах: `apps/desktop/src/
  lib.rs` (`init_aurora_env()`, `view::app_titlebar()`; удалён комментарий
  над вызовом, чтобы уложиться в лимит guardrails — 800 строк), `shell/view/
  chrome.rs`, `shell/view/home.rs` (оба `.flex_wrap()`), `workspace/servers/
  connect_screen/mod.rs` (ветка persisted `disable_local_server` +
  upstream `is_intercepted`), `workspace/servers/sidecar/shell_env.rs`
  (Aurora XDG + upstream `host::`), `workspace/system/dirs.rs`,
  `crates/harness-log/src/lib.rs`, `crates/terminal/build.rs`.
- Версии/упаковка/доки: spec — `Version: 2.6.6`, `Release: 1`;
  `packaging/aurora/build.sh` патчит все 23 прямые Rune-зависимости (добавлены
  4 вызова `add_rune_patch`; `bash -n` OK); обновлены актуальные версии,
  база/дата и число зависимостей в `AURORA_FORK.md`, `AURORA_PLAN.md`,
  `packaging/aurora/README.md`, `docs/aurora-desktop.md`, `aurora/README.md`,
  `aurora/Cross.toml`, `docs/aurora-mvp.md` (исторические датированные записи
  не переписывались); устаревшие ссылки на `cli.rs` в актуальных разделах
  исправлены.
- Проверки: `cd packages/desktop && scripts/guardrails.sh` — 14/14 passed
  (arch-check: 39 features, 32 crates, 0 files >800; file-size: errors 0,
  9 предупреждений в upstream-файлах; folder-shape/dialog-size/tables/
  plugin-props/external-open/net-trust/engine-revision/office-engine-revision/
  cursor-allow/text-clip/private-strings/motion-check — ok);
  `cargo check -p opencode-desktop --locked` — OK (1 мин 29 с, 9
  пре-существующих предупреждений, ошибок нет); `bash -n
  packaging/aurora/build.sh` — OK; `git diff --check` — чисто по изменённым
  файлам порта (2 upstream-замечания `new blank line at EOF` в новых
  `crates/rune-drive/src/{manifest,protocol}.rs`, файлы совпадают с тегом).
- Независимое ревью: blocker нет; major (застейджить обновления/доки и
  дополнить журнал) и minor (устаревшие ссылки на `cli.rs`, версия CLI в
  актуальном описании) закрыты; `packages/desktop/Cargo.toml`/`Cargo.lock`
  совпадают с тегом, пин форка синхронен в `aurora/Cargo.toml`/`Cargo.lock`/
  `build.sh`.
- Ограничения: RPM/эмулятор/устройство после `v2.6.6` не пересобирались;
  сборка/проверка на устройстве и armv7hl (известная ошибка форка
  `rune-staging` после F8) остаются открытыми.

## 2026-12-21 — сборка и проверка v2.6.6 на эмуляторе и TrustPhone T1 (Compiled + guardrails, RPM, Emulator, Device)

Уровни: **Compiled + guardrails** (host), **RPM x86_64/aarch64**,
**Emulator** (AuroraOS-5.2.0.180, x86_64), **Device** (TrustPhone T1,
Aurora 5.2.2.140, aarch64). Host-проверки кода (`cargo check -p
opencode-desktop --locked` — OK, `scripts/guardrails.sh` — 14/14 passed)
выполнены после merge `v2.6.6` и с тех пор код не менялся — см. предыдущую
запись о синхронизации `v2.6.6`; в этой проверке собирались RPM и
проверялись эмулятор и устройство.

- **Сборка RPM:** `AURORA_BUILD_JOBS=12 ./build.sh x86_64` (target во
  временном каталоге) и `./build.sh aarch64` (`cross`, образ
  `opencode-aurora-aarch64`, 23 Rune-зависимости форка `2ce10f6b44…`, CLI
  2.6.6 скачан `fetch-cli.mjs`). Оба RPM подписаны test regular
  (`Key ID 1d8521d0…`), `rpm-validator -p regular` — OK (warning пустого
  rpath).
  - x86_64: бинарник после strip 236 377 984 байт (sha256
    `ef42ef65921e74e645370034768082ac6bfbc54c99b5a6c1b3de3b896b428e08`),
    `opencode-cli` 271 636 656 байт (sha256
    `5328c4344c275168580a3c44657079ecfa4edd5d63602cf98acd3aec76463134`,
    хост `--version` → `opencode v2.6.6`), RPM
    `ru.lifeteo.opencode-2.6.6-1.x86_64.rpm` 225 735 606 байт (sha256
    `8a635559e8e61d398b13c63da75075b688271cc5237153d8e9b9fb7f4c09e3e8`).
  - aarch64: бинарник после strip 214 368 560 байт (sha256
    `9e2a609082e5e39c9076c2c676e7254651fd3f1868c4c04281aa329be4e785fe`),
    `opencode-cli` 265 145 336 байт (sha256
    `d5eb9afd279ce040003a899e31dbd872a8cd8c48af4310d259f771623f461712`),
    RPM `ru.lifeteo.opencode-2.6.6-1.aarch64.rpm` 220 037 255 байт (sha256
    `cdc4a55b330bec9743e282c78efb96976be8d43cbcacc8b2fe6bdadd3be0ea8b`).
  - ELF-проверки: x86_64 `GLIBC max 2.35`/`main`; aarch64 ELF64 AArch64,
    `GLIBC max 2.35`, `main`, CLI AArch64 `GLIBC max 2.17`.
- **Эмулятор x86_64:** `audb --device emulator package install` →
  `installed: true, verified: true`; `current -> 2.6.6-1` (старая `2.6.3-3`
  удалена APM), permissions `Internet;UserDirs` сохранены, sha256
  установленных бинарника/CLI совпали. Запуск через `audb` и **с иконки
  Home** открывает окно (360×800 логически, caption-кнопок нет); логов
  `panic` нет. Локальный сервер запущен из
  `/opt/app/ru.lifeteo.opencode/2.6.6-1/libexec/opencode-cli serve --service`,
  `/api/info` 200 (`version: 2.6.6`, `hostname: AuroraEmul`), `/api/plugin` и
  `/api/project` 200; staged-копии CLI нет. Maliit: тап по композеру → клавиатура (RU), `audb text "test"`
  вставляет текст; свайп вниз `180 600→180 780` (фактическая QMP-геометрия
  360×800) скрывает, через 1–5 с не возвращается, тап по полю возвращает
  клавиатуру. Меню «≡» открывается. Приложение и эмулятор остановлены.
- **TrustPhone T1 (aarch64):** `audb --device phone package install` →
  `installed: true, verified: true`; `current -> 2.6.6-1`, старая `2.6.3-3`
  удалена, permissions сохранены, sha256 совпали. Запуск через `audb`,
  повторный запуск и **с иконки** (поиск «OpenCode» в сетке приложений)
  работают; окно открывает сохранённую сессию, верхняя зона выреза учтена
  (titlebar/меню ниже выреза), caption-кнопок нет. Локальный сервер —
  `/opt/app/ru.lifeteo.opencode/2.6.6-1/libexec/opencode-cli serve --service`
  (`RSS` desktop ≈171 МБ, CLI ≈307 МБ), `/api/info` 200 (`version: 2.6.6`,
  `hostname: TrustPhoneT1`), `/api/plugin` и `/api/project` 200; staged-копии
  CLI нет. Maliit: `360 1200→1580` скрывает клавиатуру (не возвращается
  через 3 с), тап по композеру `360 1410` показывает её снова, `audb text
  "ok"` вставляет текст, Backspace очищает; тап «≡» `68 122` открывает меню
  ниже выреза. Приложение остановлено, устройство возвращено на домашний
  экран; тестовый черновик очищен.
- **Не проверялось:** внешний сервер/pairing, secure-IME, Export logs/OpenURI,
  MVK-T2101/armv7hl (известная ошибка форка `rune-staging/src/owned.rs:27`
  после F8 сохраняется). Временные target-каталоги, `bin/`, `.aurora-build/`,
  логи и скриншоты удалены; итоговые RPM оставлены в
  `packaging/aurora/.rpmbuild/RPMS/{x86_64,aarch64}/`; пакет `2.6.6-1`
  оставлен установленным на эмуляторе и T1, эмулятор остановлен.

## 2026-12-21 — SSH-плагин (встроенный OpenSSH) и `OpenURI` каталогов (Compiled + Tested host, RPM, Emulator, Device T1)

Уровни: **Compiled + Tested host** (форк Rune `rune-shell` тесты; opencode
`cargo check -p opencode-desktop --locked`, `scripts/guardrails.sh` 14/14),
**RPM x86_64/aarch64** (release 2, подпись test regular,
`rpm-validator -p regular` OK), **Emulator** (AuroraOS-5.2.0.180, x86_64) и
**Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64). armv7hl: проверен
только встроенный `ssh`; полная RPM-сборка armv7hl по-прежнему
заблокирована известной ошибкой `rune-staging/src/owned.rs:27` после F8.

### Задача

Закрыть два открытых пункта F6: SSH-плагин в песочнице (`firejail
--private-bin=ru.lifeteo.opencode` скрывает `/usr/bin/ssh` → `ssh: Permission
denied (os error 13)`) и `OpenURI` каталога на T1 (`ru.omp.filemanager` на
`file://`-каталог отвечает ошибкой `inode/directory`). Рабочие правки:
субагенты A (форк Rune) и B (opencode/упаковка), независимое ревью — 2
раунда (major: reveal файла — тоже каталог; поднят `Release`; minor: контекст
`docker build`, `pipefail`/`SIGPIPE` в проверках `readelf`; закрыты), плюс
найденный при Device/Emulator-проверке баг `login_env()?` в `process.rs`.

### Изменения

- **Форк Rune** (`rune-aurora`, ветка `aurora`, коммит
  `f3b348d6b6f86adfacf059c28696c67e17c48f78`, запушен в `origin/aurora`):
  - `crates/rune-shell/src/open_path/freedesktop.rs`: `aurora_uri` для
    каталогов и `Reveal` (включая reveal файла → родительский каталог,
    `target_is_dir = is_dir || matches!(action, PathAction::Reveal)`)
    возвращает `aurora-ru.omp.filemanager:openDirectory?<percent-encoded
    absolute path>` вместо `file://`; открытие файла остаётся `file://`;
    для каталога путь валидируется (`/` и без NUL), кодируется
    `percent_encode_path_bytes`;
  - `crates/rune-shell/src/aurora_intent_tests.rs`: обновлены ожидания
    (`open_directory_uses_filemanager_open_directory_uri`,
    `reveal_directory_uses_filemanager_open_directory_uri`,
    `reveal_file_uses_parent_directory_through_filemanager`), добавлен
    `directory_uri_rejects_relative_path_and_nul`;
  - `changelog/unreleased/2026-12-21-aurora-open-directory-uri.md`.
  - Проверки: `cargo test -p rune-shell --lib path_uri_tests` — 5 passed,
    `aurora_intent` — 6 passed; `cargo check -p rune-shell --features
    dbus,desktop-shell` OK; `scripts/file-size.sh` errors 0.
  - Пин синхронно поднят на `f3b348d6b6…` в `opencode/aurora/Cargo.toml`,
    `Cargo.lock`, `packaging/aurora/build.sh` (и в активных доках/README/
    `Cross.toml`).
- **opencode `packages/desktop/apps/desktop/src/plugin_host/services/process.rs`:**
  `resolve_program` на Linux+Авроре для bare `ssh` подставляет
  `<prefix>/libexec/ssh` (от `current_exe()`); `base_env` —
  `login_env().map(...)` (в песочнице `login_env()` возвращает `None`, т.к.
  скрыт login-shell `/bin/sh`; первая версия с `?` теряла резолв и снова
  запускала системный `ssh` — исправлено). При отсутствии bundled-файла
  поведение прежнее; Windows/обычный Linux не затронуты.
- **Упаковка:**
  - новый `packaging/aurora/Dockerfile.ssh`: Ubuntu 22.04, OpenSSH portable
    `9.9p2` (tarball `cdn.openbsd.org`, sha256 закреплён), x86_64/aarch64/
    armv7hl, статические `libcrypto`/`libz` (`-Wl,-Bstatic -lcrypto -lz
    -Wl,-Bdynamic`), проверка ELF/NEEDED/GLIBC/RPATH внутри образа;
  - `packaging/aurora/build.sh`: `build_ssh` собирает/пересобирает
    `opencode-aurora-ssh-<arch>` (`AURORA_SSH_REBUILD=1` или Dockerfile
    новее), извлекает `/out/ssh` в `bin/<arch>/ssh`, проверяет
    ELF/NEEDED/GLIBC/GLIBCXX/RPATH и `ssh -V` (x86_64); Docker требуется
    теперь и для x86_64; контекст `docker build` — `$ROOT/rpm`; новые
    `readelf`-проверки без `grep -q`-пайпов под `pipefail`; `AURORA_SSH_REBUILD`
    в шапке;
  - `rpm/ru.lifeteo.opencode.spec`: `Release: 2`, `ssh` (0755) в
    `%{_libexecdir}/%{name}/ssh` для всех архитектур (`%install`/`%files`,
    `opencode-cli` остаётся только x86_64/aarch64).

### Сборка и артефакты

- x86_64: `ssh` 4 816 656 байт, sha256
  `dae9b84b5d85efaffccd041d52eca3a67f88135e16433b235220a0d7bcd10053`
  (`OpenSSH_9.9p2, OpenSSL 3.0.2`, NEEDED `libc.so.6`, GLIBC max 2.34);
  main после strip 236 372 736 байт, sha256
  `18bd9ac0ed48570fdf2e53bdb895d684398ac7b31356d6385bd9129480dacf23`;
  RPM `ru.lifeteo.opencode-2.6.6-2.x86_64.rpm` 227 759 576 байт, sha256
  `b16fb0a763d322bebfdf9dac89b718c894655a5526e06abf77ad556f5a13f468`.
- aarch64: `ssh` 4 446 664 байт, sha256
  `edd088ff3ae08164c59d28c7c817afd7886bc0d061c6305f80e51f40c76722f9`
  (NEEDED `libc.so.6`/`ld-linux-aarch64.so.1`, GLIBC max 2.34); main после
  strip 214 421 808 байт, sha256
  `d87ed7296632b101e8c12e8605592c8eb858a140e430e82d74406281952c1368`;
  `opencode-cli` без изменений (`d5eb9afd…`); RPM
  `ru.lifeteo.opencode-2.6.6-2.aarch64.rpm` 221 963 197 байт, sha256
  `cfb50358ad882a8cec95cd9739b390bb4d472343b19591c1598e674debdb85c3`.
- armv7hl `ssh`: образ `opencode-aurora-ssh-armv7hl` собран, `/out/ssh`
  2 672 436 байт, ELF32 ARM EABI5 hard-float, NEEDED
  `libc.so.6`/`ld-linux-armhf.so.3`, GLIBC max 2.34; полный armv7hl RPM не
  собирался (известный блокер `rune-staging`).

### Emulator (x86_64)

- Установка 2.6.6-2 (из-за пересборки с тем же NEVR выполнены uninstall +
  install и `permission grant --all-requested --disable-prompt`; после
  переустановки выдан диалог разрешений `Internet`/`UserDirs`); sha256
  установленных main/`ssh` совпали; `ssh -V` из
  `/opt/app/.../libexec/ssh` — `OpenSSH_9.9p2, OpenSSL 3.0.2`.
- SSH-плагин: Settings › Серверы › «+» → «Добавить SSH-сервер» →
  `defaultuser@127.0.0.1` → Askpass host key dialog (ED25519 fingerprint)
  → «Доверять и подключиться» → журнал:
  `plugin ssh: [ssh] connect failed (connection): Warning: Permanently added
  '127.0.0.1' ... defaultuser@127.0.0.1: Permission denied (publickey)`.
  Bundled `ssh` и Askpass работают внутри firejail; `OpenSSH не найден`/
  `Permission denied (os error 13)` больше нет.
- `OpenURI` каталога на эмуляторе не проверить — в образе 5.2.0.180 нет
  intentresolver/файлового менеджера.

### Device TrustPhone T1 (Aurora 5.2.2.140, aarch64)

- Установка 2.6.6-2 поверх 2.6.6-1: `installed: true, verified: true`,
  `changed: true`; sha256 main/`ssh` совпали; `ssh -V` из
  `/opt/app/.../current/libexec/ssh` — `OpenSSH_9.9p2, OpenSSL 3.0.2`;
  `/usr/libexec/ru.lifeteo.opencode/ssh` — symlink на current.
- **Export logs/reveal:** Справка → «Экспортировать журналы…» создал
  `~/Downloads/opencode-debug-20261221T133030.zip` (28 260 байт), auto-reveal
  открыл `~/Downloads` в `ru.omp.filemanager` (ZIP виден), ошибки
  `inode/directory` нет.
- **SSH-плагин:** Settings › Серверы › «+» → «Добавить SSH-сервер» →
  `defaultuser@127.0.0.1` → Askpass host key dialog → «Доверять и
  подключиться» → Askpass-запрос пароля
  `defaultuser@127.0.0.1's password:`. Вход не выполнялся (пароль не
  вводился), диалог отменён, сервер не сохранён. Ограничение: `~/.ssh` в
  песочнице не whitelisted — `known_hosts` в домашнем `.ssh` не сохранился
  после остановки приложения; ключи/конфиг из `~/.ssh` внутри песочницы
  недоступны/не переживают сессию (вход по паролю через Askpass или `-i` в
  доступном каталоге).
- Не проверялось: полный SSH-вход/туннель/`ControlMaster`/`-L`/bootstrap
  `opencode` на удалённом хосте (нужны учётные данные стенда); MVK-T2101/
  armv7hl полный RPM.

### Очистка

Тестовый ZIP в `~/Downloads` T1 удалён, приложение и файловый менеджер на T1
остановлены (SSH-сервер не сохранён); на эмуляторе приложение остановлено,
эмулятор остановлен по завершении проверки; временные target-каталоги,
скриншоты, логи и тестовые файлы удалены; итоговые RPM
`ru.lifeteo.opencode-2.6.6-2.{x86_64,aarch64}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; пакет 2.6.6-2 оставлен установленным на
эмуляторе и T1. Ключи/сертификаты подписи не печатались.

## 2026-12-21 — версия и номер сборки в About, строка о неофициальном форке (Compiled + guardrails, RPM, Emulator x86_64, Device T1)

Уровни: **Compiled + guardrails** (host), **RPM x86_64/aarch64**,
**Emulator** (AuroraOS-5.2.0.180, x86_64), **Device** (TrustPhone T1,
Aurora 5.2.2.140, aarch64).

### Причина и изменения

- About показывал `Версия 0.0.1`, потому что брал `build_version()`
  desktop-бинарника (`OPENCODE_RUNE_VERSION`, иначе `CARGO_PKG_VERSION` =
  `0.0.1`), а `packaging/aurora/build.sh` использовал `PRODUCT_VERSION`
  только для RPM/CLI и не передавал его в desktop-сборку.
- `packaging/aurora/build.sh`: экспортируются
  `OPENCODE_RUNE_VERSION="$PRODUCT_VERSION"` и
  `OPENCODE_RUNE_BUILD_NUMBER="$RPM_RELEASE"`; `Cross.toml` пропускает обе
  переменные для `aarch64-unknown-linux-gnu` и
  `armv7-unknown-linux-gnueabihf`.
- `apps/desktop/build.rs`: `rerun-if-env-changed=OPENCODE_RUNE_BUILD_NUMBER`.
  `apps/desktop/src/surfaces/updater.rs`: `build_number()` (непустой env,
  иначе `None`).
- `features/settings/src/host/dto.rs`: `AboutInfo::{build_number, aurora_fork}`;
  `apps/desktop/src/dialogs/settings/split.rs` заполняет их из
  `updater::build_number()` и `dirs::running_on_aurora()` (fallback — пусто/
  false); `features/settings/src/shell.rs` учитывает новые поля в hash
  страницы About.
- `features/settings/src/pages/about.rs`: при непустом `build_number` версия
  выводится как `{version}-{build_number}` (`Версия 2.6.6-3`; без номера —
  прежний вид); только при `aurora_fork` под лицензией показывается
  некликабельная центрированная строка
  «Неофициальный форк для ОС Аврора — неофициальная сборка от
  https://opencode.ai/» (EN-аналог). Ключ
  `rune.settings.about.auroraFork` добавлен в
  `crates/opencode-i18n/locales/rune/{en,ru}.json`.
- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release: 2` → `3`;
  `packaging/aurora/README.md`: примеры `2.6.6-2` → `2.6.6-3`.
- Политика «без тестов» и guardrails соблюдены; `unsafe`/секретов/личных
  путей нет; `updater.rs` 797 строк (лимит 800), `about.rs` 574.

### Проверки host

- `cargo check -p opencode-desktop --locked` — OK (9 пре-существующих
  предупреждений в upstream-файлах, ошибок нет).
- `scripts/guardrails.sh` — 14/14 passed; `bash -n
  packaging/aurora/build.sh` — OK; `python3 -m json.tool` для rune-локалей —
  OK; `git diff --check` — чисто.
- Независимое ревью: blocker/major нет; исправлены minor: орфография
  «неофициальная сборка» в `ru.json` и устаревший doc-комментарий `AboutInfo`;
  замечания про fallback/документацию учтены (fallback на native
  недостижим; журнал обновлён).

### Сборка и артефакты

- x86_64: main после strip 236 039 808 байт, sha256
  `a2d53b11a707754d2172d8a4bcff9145f336fb32b14ff91280f7726821cabbaf`;
  RPM `ru.lifeteo.opencode-2.6.6-3.x86_64.rpm` 227 665 008 байт, sha256
  `115d8c5a320bf87705b3e3aeb5bc273c89b37a659de6dd47f6569846d9aca141`.
- aarch64: main после strip 214 671 664 байта, sha256
  `e8c02563ab5ffe99516f64ca2f8e42c02db7192322baacc331866b2bccb31454`;
  RPM `ru.lifeteo.opencode-2.6.6-3.aarch64.rpm` 222 067 903 байта, sha256
  `7a80816bdcfbdc260734f00acd0a70a71933a711afc16370e15860bcdde1d0f1`.
- Оба RPM подписаны test regular (`Key ID 1d8521d0…`), `rpm-validator -p
  regular` — OK (warning пустого rpath); `opencode-cli` — `opencode v2.6.6`.
  После cross-сборки aarch64 (её `build.sh` очищает `.rpmbuild`) x86_64 RPM
  пересобран `./build.sh x86_64` и сохранён рядом с aarch64; main sha256
  x86_64 не изменился.

### Emulator (x86_64)

- `audb --device emulator package install` → `installed: true, verified:
  true`, `rpm: 2.6.6-3`; sha256 установленного main совпал с собранным,
  `opencode-cli --version` → `opencode v2.6.6`.
- Запуск через `audb app launch` и с иконки Home (карточка OpenCode) открывает
  окно (PID 1810); после обновления однократно показано «Примечания к
  выпуску», закрыто.
- Settings › «О нас»: `Версия 2.6.6-3`, под лицензией — строка
  «Неофициальный форк для ОС Аврора — неофициальная сборка от
  https://opencode.ai/» (3 строки). Тап по версии показывает «Скопировано»;
  глобальный clipboard эмулятора через `audb` недоступен.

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

Временные `aurora/target-desktop`, `aurora/target-cross-aarch64`,
`packaging/aurora/.aurora-build/`, `packaging/aurora/bin/`, скриншоты и логи
удалены; итоговые RPM `ru.lifeteo.opencode-2.6.6-3.{x86_64,aarch64}.rpm`
оставлены в `packaging/aurora/.rpmbuild/RPMS/`; эмулятор остановлен; ключи и
сертификаты не печатались.

## 2026-12-21: F10 — платформа локального сервера на ОС Аврора (Compiled/Tested host, RPM x86_64/aarch64, Device TrustPhone T1)

### Реализация

- `packages/util/src/aurora/`: `os-release.ts` (парсер `/etc/os-release`,
  кавычки/экранирование/комментарии), `platform.ts` + `host.node.ts`/
  `host.workerd.ts` (`runningOnAurora()` с ленивым кэшем, только Linux,
  `ID=auroraos`; workerd через `#aurora-host` без `node:fs`), `describe.ts`
  (подробное описание `PRETTY_NAME [ID=auroraos; VERSION_ID=…;
  AURORA_BUILD=…; AURORA_FLAVOUR=…; linux <arch>; kernel <release>]`,
  `currentAuroraOsDescription()`, `describePlatform()`, маппинг
  `x64→x86_64`/`arm64→aarch64`/`ia32→i686`), `uri.ts` (percent-encoding,
  `file://` для файла, `aurora-ru.omp.filemanager:openDirectory?…` для
  каталога), `dbus.ts` (Unix-сокет, SASL `EXTERNAL`, little-endian
  `InvokeIntent` `sa{sv}a{sv}` `OpenURI` через `ru.omp.RuntimeManager`,
  разбор `METHOD_RETURN`/`ERROR`, таймаут 30 c), тесты
  `os-release/describe/uri/dbus.test.ts`.
- `packages/util/src/open.ts`: `openUrl`/`openPath` на Авроре через
  `OpenURI` + best-effort fallback на `open`; вне Авроры без изменений.
- `packages/core`: `instructions/builtins.ts` (`Platform:` через
  `describePlatform()`), `tool/plugin/shell.ts` (описание shell-тула через
  подробную строку), `plugin/skill.ts` (`- OS:` подробной строкой),
  `plugin/provider/gitlab.ts` (`Aurora` в `User-Agent`); `packages/tui/src/util/system.ts`
  (`describeOS()`) + `packages/tui/test/util/system.test.ts`.
- `packages/cli/src/aurora/updater.ts` (+ тест), guarded-точки в
  `services/updater.ts` и ранние guard’ы `commands/handlers/{upgrade.ts,uninstall.ts}`:
  на Авроре `inspect` пишет `update check skipped`/`reason: "aurora-package"`,
  `check` → `unavailable`, `method`/`removal` → `undefined`,
  `latest`/`managed`/`upgrade`/`install`/`apply` → ошибка; `upgrade`
  (включая `--method curl`) и `uninstall` сразу сообщают про APM/RPM
  `ru.lifeteo.opencode`, без загрузок/удаления файлов.
- `packaging/aurora/build-cli.sh` (сборка CLI из форка `--skip-web-ui`,
  проверка Bun 1.4.4/ELF/GLIBC/`--version`, кэш по версии+git rev+dirty,
  атомарная запись), `build.sh` (локальный CLI по умолчанию; `AURORA_CLI_DIR`,
  `AURORA_CLI_FETCH=1`), `rpm/ru.lifeteo.opencode.spec` (`Release: 4`),
  `README.md`. В `packages/util/package.json` добавлено только
  `imports.#aurora-host`.

### Проверки host

- `packages/util`: `bun test` (5 файлов) — 23 pass; `bun typecheck` — OK.
- `packages/core` (`bun run script/test.ts` 5 затронутых файлов) — 167 pass /
  6 skip (с `env -u BASH_ENV`; без него тест `ripgrep` падает из-за PATH из
  `~/.bashrc` агентской оболочки); typecheck OK.
- `packages/cli`: `bun test` (4 файла updater/upgrade) — 65 pass / 5 skip;
  typecheck OK. `packages/tui`: 1 pass; typecheck OK.
- Корневой `bun run check` — lint без ошибок, turbo typecheck 35/35.
- `bash -n packaging/aurora/build.sh packaging/aurora/build-cli.sh` — OK.
- Независимое ревью: blocker/major нет; исправлены minor (cache hit до
  проверки Bun; отклонение пустого пути в `auroraOpenPathUri` + тест).
  Проверка на T1 выявила `linux arm64` вместо `linux aarch64` — добавлен
  маппинг `process.arch` и тест, CLI/RPM пересобраны.

### Сборка и артефакты

- CLI из локального форка (`build-cli.sh`, `OPENCODE_VERSION=2.6.6`,
  `OPENCODE_CHANNEL=latest`, `--skip-web-ui`):
  - x86_64: ELF64 X86-64, GLIBC max 2.17, `opencode v2.6.6`, 250 378 416
    байт, sha256 `c18810daac0f87afec2cbad2cccc1df816278958de5aea82f346bb06309ef04d`;
  - aarch64: ELF64 AArch64, `/lib/ld-linux-aarch64.so.1`, GLIBC max 2.17,
    243 846 136 байт, sha256
    `9c42d2710a6b8e3655d57957631da81a9997a234fd036610a65e0771f6c006ed`;
  - повторный запуск — cache hit для обеих архитектур.
- RPM `2.6.6-4`, оба подписаны test regular (Key ID `1d8521d0…`),
  `rpm-validator -p regular` — OK (warning пустого rpath):
  - x86_64: 206 408 095 байт, sha256
    `f6a90c4ddafc357ff54aeb550aff4102ae37dc604c1ebc15fdf7aa2f57c7cfe7`;
  - aarch64: 200 811 924 байта, sha256
    `9f4477b3e55813ecfdbd702df57476a18f4f67e9d591a008020718e4055b8748`.
- main desktop: x86_64 236 039 808 байт (sha256
  `15ed6f51848a8e9c6d64593e2a0609344de6145ff6af6ac577bc65f17a02b79b`),
  aarch64 214 671 664 байта (sha256
  `9192c08d0bcccfd8c7f43551c73b054638a5c7451c066314f192a549dfe44ad5`).

### Device TrustPhone T1 (Aurora 5.2.2.140, aarch64)

- `audb --device phone package install` aarch64 RPM → `installed: true,
  verified: true`, `rpm: 2.6.6-4`; sha256 установленных
  `/opt/app/ru.lifeteo.opencode/2.6.6-4/libexec/opencode-cli` (`9c42d271…`)
  и `.../bin/ru.lifeteo.opencode` (`9192c08d…`) совпали со сборкой;
  `opencode-cli --version` → `opencode v2.6.6`.
- Локальный сервер запущен из
  `/opt/app/ru.lifeteo.opencode/2.6.6-4/libexec/opencode-cli serve --service`;
  `/api/info` → HTTP 200 (`version: 2.6.6`, `hostname: TrustPhoneT1`).
- Новая сессия + `context/raw?includePrompt=true` содержит
  `Platform: Aurora 5.2.2.140 (Khabarovsk) [ID=auroraos; VERSION_ID=5.2.2.140;
  AURORA_BUILD=140; AURORA_FLAVOUR=release; linux aarch64; kernel 4.14.186]`;
  тестовая сессия удалена (`204`).
- `opencode-cli upgrade`, `opencode-cli upgrade --method curl`,
  `opencode-cli uninstall --dry-run`: код 1, сообщения про APM/RPM
  `ru.lifeteo.opencode`, без загрузок/удаления файлов.
- Примечание: uninstall/install через APM сбрасывает данные приложения и
  разрешения; для теста `audb permission grant ru.lifeteo.opencode Internet
  UserDirs --disable-prompt`. Эмулятор x86_64 был недоступен (broken pipe /
  `audb emulator status` требует emulator) — x86_64 RPM проверен только
  сборкой/подписью/валидацией на хосте. `OpenURI` на устройстве не
  воспроизведён end-to-end (нужен провайдер/TTY); на хосте проверены
  реальные байты D-Bus/URI unit-тестами.

### Очистка

Временные `aurora/target-desktop`, `aurora/target-cross-aarch64`,
`packaging/aurora/.aurora-build/`, `packaging/aurora/bin/`,
`packages/cli/dist/`, временные копии RPM/Bun в `/tmp` и логи удалены;
итоговые RPM `ru.lifeteo.opencode-2.6.6-4.{x86_64,aarch64}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; приложение на T1 остановлено, устройство
возвращено на Home; коммит не выполнялся.

## 2026-12-21 — клавиатура Maliit поднимает UI (`keyboard_inset`), Release 8

**Уровень проверки: Compiled + Tested (host), RPM x86_64/aarch64/armv7hl
(подпись `test regular`, `rpm-validator -p regular` — OK), Emulator
(AuroraOS-5.2.0.180, x86_64), Device (TrustPhone T1, Aurora 5.2.2.140,
aarch64). MVK-T2101/5.1.6/armv7hl не проверялся.**

### Причина и изменения

- При показе клавиатуры Maliit поле ввода в чате скрывалось под ней:
  `rune-window` игнорировал `updateInputMethodArea`, `Cx::keyboard_inset()`
  оставался `0`, окно Авроры композитором не сжимается. Документация
  Авроры: `guides/keyboard/keyboard` (у приложения уменьшается область
  окна); Qt `QInputMethod::keyboardRectangle` — геометрия в координатах
  окна.
- Форк Rune (`rune-aurora`, ветка `aurora`, коммиты `974933c79f`,
  `615a9196e5`, `1902e4a27c`):
  - `maliit/client.rs`/`machine.rs`: `updateInputMethodArea(x,y,w,h)` →
    `InputEvent::Area` → `Effect::KeyboardArea`; только
    `Active`+`PanelState::Shown`, дедуп, сброс на
    `Hide`/деактивации/`ActivationLost`/`Disconnected`/смене цели; поздняя
    `Area` при скрытой панели игнорируется.
  - `unix/wayland/state.rs`/`window/state.rs`: `drain_maliit` применяет
    `Some` только при совпадении `maliit_target`+`has_focus()`+
    `ime_allowed`, `None` — всегда; смерть воркера очищает области всех
    окон; `Disabled` старого окна не затирает новую цель; сброс в
    `remove_seat_focus`/`set_qt_visibility`; `keyboard_inset_from_area`
    обрабатывает оба формата Maliit — оконный прямоугольник с `y>0`
    (эмулятор 5.2.0: `(0,1129,720,471)`) и height-only `(0,0,w,h)(T1
    5.2.2: `(0,0,720,536)`); скрытие `(0,0,0,0)`/`None` → 0.
  - `Window::ime_keyboard_inset` (`WindowBackend` по умолчанию 0.0;
    X11/`wayland-core`/не-Аврора — 0.0).
  - `crates/rune-host/src/window/linux/aurora_keyboard.rs` +
    `about_to_wait_in_turn` (Linux + `running_on_aurora()`):
    `sync_aurora_keyboard_inset` при изменении вызывает
    `RuntimeCore::animate_keyboard_inset(inset, 0.18, EaseOut)` (dirty/
    caret-follow/снэп при Reduce Motion внутри рантайма) и просит redraw;
    без окна сбрасывает в 0.
  - `1902e4a27c`: `rune-staging/src/owned.rs` — `OwnedBuffer` на native
    `#[repr(transparent)]` вокруг `rune_gpu::Buffer` без `Option`
    (`Option`/`Drop` только `wasm32`), устранён провал `size_of` на
    32-битном ARM после F8 — armv7hl снова собирается.
  - Changelog форка: `2026-12-21-aurora-maliit-keyboard-inset.md`,
    `2026-12-21-owned-buffer-armv7-size.md`; пин `rev` в
    `opencode/aurora/Cargo.toml`/`Cargo.lock` и
    `packaging/aurora/build.sh` → `1902e4a27c…`; spec `Release: 8`.
- Проверки host: `cargo test -p rune-window --lib --features
  wayland,wayland-dlopen` — 161 passed; `cargo check -p rune-window
  --features wayland-core` — OK; `cargo check -p rune-host --lib` — OK;
  `cargo clippy -p rune-window` — без новых замечаний; `cargo clippy -p
  rune-host --lib -- -A clippy::let-underscore-must-use` — без новых
  замечаний (исходный `platform/aurora_safe_area.rs:162` не связан с
  diff); `file-size`/`folder-shape` errors 0; `cargo check -p
  opencode-desktop` — OK; `guardrails.sh` — 14/14; `git diff --check`
  чисто. `cargo check -p rune-host --tests` падает на пре-существующих
  несовпадениях тестовых фич апстрима.
- Независимое ревью: два раунда (исправлены поздняя `Area` при Hidden,
  фильтр focus/target/`ime_allowed`, очистка всех окон при смерти
  воркера, `onscreen_visibility`, dirty-путь анимации, гонка `Disabled`
  старого окна при смене цели, cfg-импорты `wayland-core`, тесты), короткое
  ревью дельты height-only `updateInputMethodArea` — OK.

### Сборка и артефакты

- RPM `ru.lifeteo.opencode-2.6.6-8` (signed test regular,
  `rpm-validator -p regular` OK, warning пустого rpath):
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
- x86_64 собирался нативно с кэшем target; aarch64/armv7hl — `cross`;
  для x86_64/aarch64 `AURORA_CLI_DIR` указывал на готовый `opencode-cli`
  2.6.6 (Bun 1.4.4 на хосте отсутствовал; CLI не менялся); armv7hl — без
  CLI.

### Emulator и Device

- Эмулятор x86_64: установлен `2.6.6-8.x86_64.rpm` (`installed: true,
  verified: true`), запущен; композер с `kb` над клавиатурой; тап по
  содержимому скрывает клавиатуру и возвращает композер вниз; тап по
  композеру снова показывает клавиатуру и поднимает поле; ввод
  `audb text "kb"` виден в поле.
- TrustPhone T1 (5.2.2.140, aarch64): установлен
  `2.6.6-8.aarch64.rpm` (`installed: true, verified: true`),
  `current -> 2.6.6-8`, sha256 установленного бинарника `399b5a73…`
  совпал; разрешения `Internet`/`UserDirs` выданы. Тап по композеру
  показывает клавиатуру Maliit, поле ввода и кнопки отправки/модели видны
  над ней; `audb text "kb"` вводит текст; тап по содержимому скрывает
  клавиатуру и возвращает композер вниз; повторный тап по композеру снова
  показывает клавиатуру и поднимает поле. На T1 Maliit шлёт height-only
  `updateInputMethodArea(0,0,720,536)`, на эмуляторе `(0,1129,720,471)` —
  оба обработаны.
- Ограничения: MVK-T2101/5.1.6/armv7hl не проверялся; диалог «Добавить
  сервер»/поиск отдельным сценарием с клавиатурой не перепроверялись (они
  используют тот же `keyboard_inset` в `opencode_ui`/Rune; в §5i футер
  диалога уходил под клавиатуру).

### Очистка

Временные target-каталоги `kb-target-*` (`~/.cache/opencode-kb`,
`/tmp`), скриншоты/логи во временном каталоге, `packaging/aurora/bin/`,
`.aurora-build/`, временные CLI-копии удалены; итоговые RPM
`ru.lifeteo.opencode-2.6.6-8.{x86_64,aarch64,armv7hl}.rpm` оставлены в
`packaging/aurora/.rpmbuild/RPMS/`; приложение на T1 и эмуляторе
остановлено, эмулятор остановлен, устройство возвращено на Home; на T1
оставлен установленным `2.6.6-8` с выданными разрешениями.

## 2026-12-22 — MVK-T2101 (Aurora 5.1.6.110, armv7hl): Device-проверка Release 8

**Уровень проверки: Device** (MVK-T2101, Aurora 5.1.6.110, userspace
`armv7hl`, ядро `aarch64`, экран 1200×2000, `theme_pixel_ratio=1`,
`audb --device mvk` по SSH: `audb-agent`/root SSH нет). Код/RPM не
пересобирались; существующий `ru.lifeteo.opencode-2.6.6-8.armv7hl.rpm`
(бинарник sha256 `3cf00e2e…`) переподписан developer-сертификатом
`lifteo.ru` (Key ID `680aef80…`; `test regular` `1d8521d0…` на 5.1.6
отозван) и прошёл `rpm-validator -p regular` — OK (только warning пустого
rpath). Подпись выполнялась оператором в своём терминале (пароль ключа в
чат/логи не попадал).

### Результаты на устройстве

- **Установка/запуск/песочница:** `audb package install` →
  `installed: true, verified: true`; sha256 установленного
  `/opt/app/ru.lifeteo.opencode/2.6.6-8/bin/ru.lifeteo.opencode` совпал;
  в пакете нет `opencode-cli` (armv7hl), есть symlink
  `/usr/libexec/ru.lifeteo.opencode/ssh`. Первый `audb app launch` показал
  `lipstick-windowprompt` (PermissionPrompt); тап по Accept реальным
  touch выдал `GetGrantedPermissions 100000 ru.lifeteo.opencode` →
  `['Internet', 'UserDirs']`, `GetShowPrompt` → `0`; повторные
  `stop/launch` идут без диалога. Процесс под `firejail --private-bin=
  ru.lifeteo.opencode` + профили `Internet/UserDirs/Base`; `mountinfo`:
  пользовательские каталоги и XDG-каталоги `ru.lifeteo/opencode` —
  `rw,nosuid,nodev,noexec`, `/opt/app/ru.lifeteo.opencode/2.6.6-8` —
  `rw,nosuid,nodev,noatime`, `~/.ssh` не примонтирован.
- **F4/геометрия:** Wayland globals `wl_compositor`/`wl_shm`/
  `qt_surface_extension`/`qt_windowmanager`/`wl_seat`/`wl_output`/
  `wl_shell`/`qt_touch_extension`, без `xdg_wm_base`; `wl_output`
  1200×2000@60 scale 1 (`geometry 144×240`); `wl_shell_surface.set_toplevel`,
  `qt_extended_surface.set_content_orientation_mask(1)`,
  `update_generic_property("STATUSBAR_VISIBLE","false")`,
  `onscreen_visibility(5)`; буфер `wl_shm` 1200×2000 stride 4800.
  `RUNE_AURORA_SAFE_AREA cutout_height=none … safe_area=[0.00, 0.00, 0.00, 0.00]
  source=none error=cutout_area/height unset` (cutout на 5.1.6 не задан);
  live-tree viewport `[600×1000]`, scale/text_scale 2.0; `system.json`:
  displays 1200×2000 scale 1, `windowScale=2.0`, `windowCount=1`,
  `arch=arm`, renderer CPU, `gpuReady=false`. RSS ≈138–157 МБ, 20–27
  потоков; в картах только `libwayland-client.so.0.21.0`/`libxkbcommon`,
  без Vulkan/EGL/GLES; в логах нет `no GPU`/`needs the GPU`/`panic`;
  строка `text rendering: default draws as WindfoilChromium…` и читаемый
  текст в live-снимках подтверждают CPU-фоллбэк SlugText. No-server
  экран (`Retry`/`Add server`/`Disable local server`) отрисован без
  переполнений. `File → New Window` открыл второе полноэкранное окно в
  том же процессе (2 окна 600×1000 pt, потоки 21→32, RSS 142→175 МБ,
  2 `memfd:rune-frame`); `File → Close Window` во втором окне закрыл его
  (одно окно, потоки 26, RSS 155 МБ), после чего `topmost=0` (системный
  экран/задачи; визуально не проверялся).
- **UI/About:** меню File/Edit/Help, `Settings` (Back to app/поиск/секции),
  `About` — `Version 2.6.6-8` и строка
  `Unofficial fork for Aurora OS — not an official build from
  https://opencode.ai/`; тап по версии → `Copied`. Заголовок окна
  `OpenCode Dev`.
- **Clipboard (in-app):** в поле Pairing link введено `abc123`,
  Ctrl+A/Ctrl+C/Backspace/Ctrl+V восстановили `abc123`.
- **Внешний сервер:** host `opencode-cli 2.6.6 serve --hostname 0.0.0.0
  --port 4096` (временный пароль; с MVK `/api/info` без пароля →
  `Unauthorized`). Pairing-ссылка (`POST /api/pair` → `/auth/connect/<code>`)
  добавила сервер `192.168.2.12:4096` (зелёная точка; экспортный
  `servers.json` из ZIP `Export logs`: remote/http/healthy, version 2.6.6). Режим «Use password»: URL +
  24-символьный пароль (24 bullet в `snap`) + имя `HostPW` → сервер
  добавлен и healthy. Меню сервера (`Edit/Terminal shell/Hide/Remove…`),
  `Remove…` → подтверждение → `Remove` удалил сервер. При остановке
  хостового сервера точка красная, после запуска снова зелёная (переходы
  с задержкой опроса ~15–35 с). Меню `Add server` → `Add SSH server`
  работает; сеть в песочнице подтверждена установленными TCP-соединениями
  `192.168.2.45 → 192.168.2.12:4096`.
- **TLS:** самоподписанный TLS (`socat OPENSSL-LISTEN:4443`) — `curl`
  на MVK exit 60; в приложении `https://192.168.2.12:4443` + пароль →
  `Could not connect to server`. TLS через OS root store не проверялся
  (нужен root для CA в `/etc/pki/ca-trust`).
- **Pairing QR-плагин:** `Settings → Pairing → Pair device` на armv7hl
  не показывает QR: `plugin pairing: [pairing] service command failed:
  get remote: opencode: No such file or directory (os error 2)`, в
  диалоге `Could not set up remote access.` (`Use an address`/`Try
  again`) — следствие отсутствия bundled CLI на armv7hl.
- **Export logs/OpenURI:** `Help → Export Logs…` создал
  `~/Downloads/opencode-debug-20261222T042100.zip` (8 304 байта, 10
  файлов; без `server-1/opencode.log`, т. к. локального CLI нет);
  тост `Logs exported` + путь + `Open containing folder`. Auto-reveal и
  кнопка тоста вызывают `reveal_path`, но на 5.1.6 —
  `ru.omp.RuntimeManager.Error.HandlerNotFound` (`ru.omp.filemanager`
  установлен, но обработчик `openDirectory`/OpenURI не зарегистрирован).
  В песочнице Export logs также создал ZIP (`…043542.zip`, 8 464 байта).
- **SSH-плагин:** встроенный `/usr/libexec/ru.lifeteo.opencode/ssh`
  (`OpenSSH_9.9p2, OpenSSL 3.0.2`) работает на armv7hl. В
  `Settings → Server → Add SSH server` `defaultuser@127.0.0.1` →
  Askpass host key `Connect to 127.0.0.1` (ED25519 SHA256
  `iJVcoGKcZ6xVTFQft1GJIX2Rh+8poJQAxmHDJufrIfs`) → `Trust and connect`
  → Askpass `defaultuser@127.0.0.1's password:`. Проверено прямо и в
  firejail-профиле; в песочнице `known_hosts` вне `~/.ssh` не изменился
  (sha256 до/после равны), после Cancel ssh-процесс завершился, сервер не
  сохранён. Полный вход/туннель/ControlMaster не проверялись.
- **Maliit/keyboard_inset (Release 8) и F9:** поток `rune-maliit-ime`
  создаётся при фокусе. Реальный touch по полю поднимает Maliit;
  `window-body` 1000→740 pt (inset 260 pt = 520 px; по
  `jolla-keyboard.qml` 5.1.6 Maliit шлёт оконный rect с верхом
  `y=1480` и `height=520` при экране 2000 px (ширина по
  `inputItems.width`) — обработан); `dialog-server` поднимается
  `347.5→163.5/217.5 pt`,
  футер `dialog-server-footer` остаётся видимым (`y≤576.5 < 740`) — на
  MVK проблема «футер под клавиатурой» не воспроизводится. Реальные
  клавиши Maliit: `q` (65,1636) вставила `q` в `Server address` и bullet
  в secure `Password`; `Backspace` (1105,1844) удалил (`abc123`→`''`,
  bullet→placeholder). Свайп вниз по клавиатуре (600,1600→600,1950)
  скрывает её (`window-body` 740→1000, фокус/текст сохранены), повторный
  тап по полю снова показывает (740). То же в поиске Settings (`q`,
  `Backspace`) и в firejail-песочнице. Secure-поле F9: `q` → 1 bullet,
  Backspace → placeholder; inspect-type 24-символьного пароля → 24
  bullets, сервер добавился. Курсорный прямоугольник secure-поля не
  публикуется (ограничение §5i).

### Ограничения/не проверено

- Полный SSH-вход/туннель/ControlMaster/Askpass-пароль (нет учётных данных).
- Создание live-сессии у провайдера, публичный DNS/интернет, сквозной
  OpenTunnel/сканирование QR другим устройством — не проверялись.
- TLS через OS root store (нужен root), pairing QR на armv7hl не работает
  без `opencode` CLI.
- `ElementShader`/`NativeSurface`/`Effect`/office-engine на MVK не
  воспроизводились (только CPU-only, отсутствие GPU-библиотек и
  SlugText-фоллбэк в логах/live-снимках).
- Запуск с иконки Home не автоматизирован (нет `audb-agent`/скриншотов);
  после закрытия второго окна экран задач визуально не проверялся.
- Внешняя вставка из другого приложения (Notes) не проверялась.
- APM после uninstall оставил пустой root-owned каталог
  `/usr/libexec/ru.lifeteo.opencode` (без root не удалить).

### Очистка

Приложение остановлено, `audb package uninstall ru.lifeteo.opencode`
(`uninstalled: true`); удалены данные `~/.local/share/ru.lifeteo/opencode`,
`~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode`, созданный
прямым запуском `~/.ssh/known_hosts`, три тестовых ZIP в `~/Downloads`,
временные скрипты/сокет/логи/снимки на устройстве; `topmost` → `(0,)`
(Home). На хосте остановлены `opencode-cli` и `socat`, удалены временный
`mvk-check` и подписанная копия RPM; исходные RPM в
`packaging/aurora/.rpmbuild/RPMS/` не менялись. Коммит не выполнялся.
MCP `aurora-docs` был доступен (`get_doc_versions` включает 5.1.6;
поиск использовался только для проверки доступности — новые решения по
документации в этой проверке не принимались, поведение наблюдалось на
устройстве). Полный отчёт — в `docs/aurora-desktop.md` §5u.

## 2026-12-22 — payload RPM переведён на zstd, Release 9

**Уровень проверки: host (PSDK `rpmbuild`/`rpm-validator`, пересборка
payload существующих бинарников Release 8); дополнительно на реальном
устройстве MVK-T2101 (Aurora 5.1.6.110, armv7hl) проверено чтение и
распаковка zstd-payload через `rpm2cpio` (это не установка пакета и не
уровень Device). Полная сборка бинарника, подпись и установка Release 9 не
выполнялись.**

### Причина

- RPM `ru.lifeteo.opencode-2.6.6-8.armv7hl.rpm` занимал 93 532 277 байт
  (89,2 МиБ) при payload gzip -9; несжатое содержимое — 208 974 860 байт,
  из которых 206 298 684 байта (98,7%) приходится на stripped-бинарник
  `ru.lifeteo.opencode` (`.text` 144,8 МБ, `.rodata` 39,6 МБ).
- Штатный `rpmbuild` PSDK использует gzip -9; для того же бинарника zstd-19
  даёт 69,7 МБ, xz -6 — 61,0 МБ. Выбран zstd: меньше размер без изменения
  кода/фич, rpm 4.16.1.3 читает zstd-payload через `librpmio`/`libzstd`
  (внешний CLI `zstd` на устройстве не нужен), а валидация на хосте не
  требует обходов.

### Изменения

- `packaging/aurora/build.sh`: в `RPM_MACROS` добавлен
  `--define "_binary_payload w19T0.zstdio"` (zstd-19 вместо штатного gzip).
- `packaging/aurora/rpm/ru.lifeteo.opencode.spec`: `Release` поднят `8` → `9`
  (следующая сборка порта; старый Release 8 остаётся историческим).
- Обновлены `packaging/aurora/README.md`, `AURORA_PLAN.md`,
  `AURORA_FORK.md`, `docs/aurora-desktop.md` §5v.

### Проверка payload (на бинарниках Release 8)

- PSDK `rpmbuild 4.16.1.3` с `_binary_payload w19T0.zstdio` собрал RPM без
  иных изменений: `PAYLOADCOMPRESSOR=zstd`, `PAYLOADFLAGS=19T0`, размер
  подписанного `test regular` RPM — 69 684 359 байт (−25,5% от 93 532 277),
  `SIZE` — те же 208 974 860 байт; содержимое совпало побайтно (sha256
  бинарника `3cf00e2e…`, `ssh` `2b8e164f…`).
- `rpm-validator -p regular` (PSDK, подпись `test regular`): код `0`, то же
  единственное предупреждение `[rpath] The rpath in binary is empty`.
- Установка в чистый `--root` инструментом PSDK `rpm 4.16.1.3` прошла;
  `rpmlib(PayloadIsZstd) <= 5.4.18-1` удовлетворяется.
- На MVK-T2101 (rpm 4.16.1.3; `ldd /usr/bin/rpm2cpio` показывает
  `librpmio.so.9` и `libzstd.so.1`, `/usr/bin/zstd` и `unzstd` отсутствуют)
  подписанный zstd-RPM прочитан и полностью распакован через
  `/usr/bin/rpm2cpio`; sha256 cpio-потока совпал с PSDK (`dc7afcd6…`).
  Отдельный CLI `zstd` не запускался. APM-установка zstd-RPM на устройстве
  не выполнялась: для неё нужен RPM, подписанный developer-сертификатом
  `lifteo.ru`.
- Для сравнения проверен xz (`w6T0.xzdio`): 61 038 411 байт (−34,7%),
  валидатор/устройство читают, но на хосте `rpm-validator` вызывает
  системный `/usr/bin/rpm2cpio` 4.13, который ошибочно читает подписанный
  xz-RPM (`cpio: преждевременный конец файла` при всё ещё коде `0`); с
  `rpm2cpio` из PSDK валидация проходит. От xz отказались в пользу zstd.

### Очистка

Временные тестовые RPM, каталоги распаковки/установки в `/tmp` и файлы на
MVK-T2101 удалены. На планшете остаётся установленный `2.6.6-8`
(developer-сертификат; после очистки §5u был переустановлен по запросу
оператора), в этой проверке пакет не менялся; приложение/устройство не
останавливались. Рабочее дерево содержит только изменения
упаковки/документации.

## 2026-12-22 — подсказка в Settings → Servers о недоступности локального сервера на armv7hl

**Уровень проверки: Compiled + guardrails (host); UI на устройстве/эмуляторе
не проверялся.**

### Причина

На MVK-T2101 (Aurora 5.1.6.110, armv7hl) локальный сервер не работает:
в armv7hl RPM нет `opencode-cli`, потому что Bun не собирает single-file
CLI для 32-битного ARM. Ранее приложение оставляло слот «This computer»,
но не объясняло пользователю причину недоступности.

### Изменения

- `apps/desktop/src/workspace/servers/mod.rs`: `local_server_unavailable()`
  (`target_arch = "arm"` && `running_on_aurora()` && `has_local_server_slot()`).
- `features/settings/src/host.rs`, `apps/desktop/src/dialogs/settings/mod.rs`:
  метод `SettingsHost::local_server_unavailable()` (дефолт `false`) и
  переопределение для `App`.
- `features/settings/src/pages/servers.rs`: баннер
  `settings-local-server-unavailable` в начале Settings → Servers;
  возможность/строка локального сервера сохранены.
- `crates/opencode-i18n/locales/rune/{en,ru}.json`: ключи
  `rune.settings.servers.localUnavailable.{title,description}`.
- Обновлены `AURORA_FORK.md`, `AURORA_PLAN.md`, `docs/aurora-desktop.md` §5w.

### Проверки

- `cd opencode/packages/desktop && cargo check -p opencode-desktop` —
  успешно (9 существовавших dead-code warnings, ошибок нет).
- `cd opencode/packages/desktop && bash scripts/guardrails.sh` —
  `guardrails: ok (14/14 passed)`.
- `git -C opencode diff --check` — успешно.
- UI на устройстве/эмуляторе не проверялся: нужна сборка RPM, подпись
  developer-сертификатом и установка на MVK. Коммит не выполнялся.

### Установка Release 9 (эмулятор x86_64 и MVK-T2101 armv7hl)

- **RPM x86_64** `ru.lifeteo.opencode-2.6.6-9.x86_64.rpm` (152 МБ, sha256
  `97e81830…`) собран с payload zstd-19, подписан test regular (Key ID
  `1d8521d0…`), `rpm-validator -p regular` — OK (предупреждение пустого
  rpath); установлен на эмулятор AuroraOS-5.2.0.180 через
  `audb -d emulator package install` (`installed: true, verified: true`),
  приложение запущено (`Pid 1216`), локальный `opencode-cli serve --service`
  поднялся, `aurora.pkg` — `2.6.6-9`, sha256 desktop совпал со сборкой.
- **RPM armv7hl** `ru.lifeteo.opencode-2.6.6-9.armv7hl.rpm` (67 МБ, sha256
  `faed8218…`) собран с payload zstd-19, подписан developer-сертификатом
  `lifteo.ru` (Key ID `680aef80…`; подпись выполнялась оператором),
  `rpm-validator -p regular` — OK (предупреждение пустого rpath);
  установлен на MVK-T2101 (Aurora 5.1.6.110) через
  `audb -d mvk package install` (`installed: true, verified: true`),
  приложение запущено (`Pid 20573`), `current -> 2.6.6-9`, sha256 desktop
  совпал со сборкой (`c281b7ad…`), бинарник содержит строки баннера
  RU/EN. Визуальная проверка баннера на экране устройства не выполнялась
  (нет `audb-agent`/скриншота).
- Ничего не удалялось: приложение и данные на эмуляторе и MVK оставлены
  установленными/запущенными; RPM Release 8 (x86_64/aarch64/armv7hl)
  сохранены в `.rpmbuild/RPMS/<arch>/`, Release 9 — там же; резервные
  копии — в `/tmp/.private/lifeteo/opencode/rpm-keep-release{8,9}`.

### ARM RPM Release 9 для публикации

- Закоммичены все изменения порта (включая предыдущую правку payload zstd:
  `Аврора: подсказка о локальном сервере armv7hl и payload zstd (Release 9)`,
  `c808a95bec`), рабочее дерево на момент сборки чистое.
- Пересобраны оба ARM RPM Release 9 из коммита `c808a95bec` (zstd-19 payload)
  и подписаны оператором developer-сертификатом `lifteo.ru` (Key ID
  `680aef80…`):
  - `packaging/aurora/.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-2.6.6-9.aarch64.rpm` —
    146 МБ, sha256 `bb5f2065b55ed76fbb3e30a3a59d023930c908cc1b251dbee2f3548f59c9e3c6`;
    `rpm-validator -p regular` — OK (warning пустого rpath), код `0`;
  - `packaging/aurora/.rpmbuild/RPMS/armv7hl/ru.lifeteo.opencode-2.6.6-9.armv7hl.rpm` —
    67 МБ, sha256 `eed2dd564e6929acd6a61feb85a82778ebe089801c440c762406f02acac822c3`;
    `rpm-validator -p regular` — OK (warning пустого rpath), код `0`.
- Бинарники в RPM: aarch64 `06c81229…`, armv7hl `c281b7ad…` (совпадает с
  установленным на MVK-T2101); оба содержат строки баннера RU/EN. Ничего не
  удалялось; старые RPM Release 8 и установленные приложения сохранены.
