# Реальный `opencode-desktop` на ОС Аврора: технический отчёт

Дата проверки: 2026-12-19. Уровень: **Emulator** (эмулятор
AuroraOS-5.2.0.180, x86_64). Реальное устройство в этой сессии не
проверялось; armv7hl-реальный `opencode-desktop` не собирался (armv7hl в
`packaging/aurora/build.sh` пока собирает MVP-крейт `opencode/aurora`).

Дополнительные уровни для частей работы:

- **Compiled + Tested (host)** — патч форка Rune F2/F3 (юнит-тесты Rune на
  хосте; форк закоммичен локально 2026-12-19: `98b49f21`, `61754083`).
- **Host-run** — проверка сборки/ELF и подготовка RPM на хосте.

## 1. Сборка реального `opencode-desktop` (x86_64, host)

`packaging/aurora/build.sh` для `x86_64` теперь собирает `opencode-desktop`
из `packages/desktop`:

- профиль `release-quick`, дефолтные фичи, тулчейн `1.99.1` из
  `packages/desktop/rust-toolchain.toml`;
- подключение локального форка Rune (`rune-aurora/`) без правки
  `packages/desktop/Cargo.toml`/`Cargo.lock`: `build.sh` генерирует в
  игнорируемом `.aurora-build/` конфиг Cargo с
  `[patch."https://github.com/anomalyco/rune"]` на 19 прямых git-зависимостей
  Rune (включая `rune-kit-core` из `crates/rune-kit-core` и
  `rune-theme-opencode` из `themes/opencode`) и
  `[resolver] lockfile-path` на копию upstream `Cargo.lock` в
  `.aurora-build/Cargo.lock`; Cargo не меняет upstream-манифесты/лок, сборка
  без `--locked`;
- флаги/переменные:
  - `AURORA_DESKTOP_TARGET_DIR` — target-каталог `opencode-desktop`
    (по умолчанию `opencode/aurora/target-desktop`; относительный путь
    нормализуется от корня `opencode/`);
  - `AURORA_BUILD_JOBS` — число параллельных задач (по умолчанию 8);
  - `RUSTFLAGS="-C link-arg=-Wl,--export-dynamic"` — экспорт `main` для
    `silica-qt5`/`rpm-validator`.

Результаты холодной сборки в этой сессии (16 CPU, `-j8`, target в `/tmp`
через `AURORA_DESKTOP_TARGET_DIR`):

- время — 8 мин 03 с, объём target — ~3,4 ГБ;
- внешняя зависимость `crates/terminal/build.rs` при холодном кэше скачивает
  Zig 0.17 и Ghostty для `libghostty-vt.a` (кэш `~/.cache/seer/ghostty-vt`);
- на диске `/home` свободно ~9 ГБ — для полной сборки может требоваться
  вынесенный target-каталог (`AURORA_DESKTOP_TARGET_DIR`).

Бинарник до упаковки: 286 018 848 байт, x86_64 ELF PIE, `GLIBC max 2.35`,
`GLIBCXX` не требуется, `NEEDED` — только `libgcc_s.so.1`, `libm.so.6`,
`libc.so.6`, `ld-linux-x86-64.so.2`, символ `main` экспортирован.

## 2. RPM, подпись, установка

- RPM: 100 142 122 байт, sha256
  `6245efab4ff644549fc2e0ef83d2057a94d556c098e2cfdbfc4d6cc6147a6ba8`.
- Подписан тестовым regular-сертификатом (`rpmsign-external dump`: `Noname
  developer`, Group developer, Subgroup regular, Key ID `1d8521d0…`).
- `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).
- Установка: `audb emulator package install` →
  `installed: true, verified: true`.
- Установленный бинарник:
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
  `/usr/bin/ru.lifeteo.opencode` →
  `/opt/app/.../current/bin/ru.lifeteo.opencode`), sha256
  `7309886a283c3908db624c47a997ce77518f50b78c000e618ef817e40182aaa3`.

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

Состояние: **Compiled + Tested (host)**; форк закоммичен локально в ветке
`aurora/mvp` (`98b49f21` — wl_shell, `61754083` — F2/F3), но не опубликован и
path/config-патч не заменён на git-пин — F1 выполнен частично.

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
- Процесс без `RUNE_CPU_FIRST` в окружении (`WAYLAND_DISPLAY=../../display/wayland-0`,
  `XDG_RUNTIME_DIR=/run/user/100000`); в `/proc/<pid>/maps` только
  `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
  библиотеки, нет `libvulkan`/`libEGL`/`libGLES`.
- Память/потоки: `VmRSS` ≈ 142 696 кБ, `VmSize` ≈ 1 572 216 кБ, 16 потоков.
- В journal нет `rune: no GPU`/`needs the GPU` (только безвредный xkbcommon
  Compose и сообщения про отсутствие локального `opencode` CLI/sidecar).
- Live-режим без CLI показывает экран «Сервер OpenCode не найден» (ожидаемо,
  приложение работает).
- Прямой запуск установленного бинарника из SSH без `RUNE_CPU_FIRST` с
  `--fixture /tmp/fixture.json --scene session --launch-trace` и
  `RUNE_GPU_LOG=1`: без ошибок/`needs the GPU`/`no GPU`, marks только
  `cpu.side`/`frame.first.cpu`, notes пусты; сцена сессии отрисовывается.

## 6. Ограничения и блокеры

- **MCP `aurora-docs`:** в начале сессии работал (`get_doc_versions`,
  `search`, `get_document` для `desktop_requirements`), но позже стал
  отвечать `Сессия не найдена или истекла`. Список разрешений `Permissions`
  для `.desktop` по документации не сверен → `.desktop` пока с
  `Permissions=` пустым (как у MVP), хотя реальному клиенту для live-режима
  нужна сеть/возможно файлы. Это блокер и следующая задача; имена разрешений
  не выдумывались.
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
- Файлы форка Rune закоммичены локально (`98b49f21`, `61754083`), но форк не
  опубликован и path/config-патч не заменён на git-пин — F1 выполнен частично.

## 7. Замечания ревью 2026-12-19 (зафиксированы)

- **Исправлено:** спекулятивный GPU-prewarm на Авроре (`warm.rs` →
  `resolve_effective`; на эмуляторе исчезло `rune: no GPU...` без env);
  `warn_missing_cpu_boot` с учётом Aurora-дефолта; независимость
  `dispatch_env_tests` от ОС хоста; нормализация относительного
  `AURORA_DESKTOP_TARGET_DIR`.
- **Открыто/блокеры:** `Permissions=` в `.desktop` не сверен по `aurora-docs`
  (MCP истёк); реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI не
  воспроизведены; Windows-only `win32/handover_tests.rs` обновлён, но не
  компилировался/не запускался; `cpu_first_tests.rs` — 997/1000 строк
  (следующие тесты выносить в отдельный файл); стилистическая заметка к
  `trim_matches` (clippy новых замечаний не дал); armv7hl-реальный desktop не
  собирался; форк не опубликован (F1 частично).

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
  `rune-aurora/` (включая `crates/rune-host/src/window/cpu_first.rs`,
  `crates/rune-host/src/render/warm.rs`,
  `crates/rune-host/src/window/cpu_first/feature_warn.rs`).
- Локальные референсы: `photocraft/docs/aurora-port.md`,
  `yamusic-rs/aurora/README.md`.
