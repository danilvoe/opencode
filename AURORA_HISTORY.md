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
