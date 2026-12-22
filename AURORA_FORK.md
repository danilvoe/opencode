# AURORA_FORK — отличия аврорского порта от апстрима

Рабочая ветка порта — `avrora` в `opencode/`. Документ ведётся по мере
появления отличий; статусы: `нет`, `появилось — перейти`, `заменено`,
`оставляем: причина`.

Политика синхронизации ванильного апстрима `opencode`: только по релизным
тегам `anomalyco/opencode` вида `vX.Y.Z` (`git fetch upstream --tags`,
`git merge vX.Y.Z` в `avrora`); ветки `dev`/`main`/`beta` и произвольные
коммиты не вливаются (`../AGENTS.md` §2.1, §6). Версия из тега должна
совпадать с `package.json`, `Version` RPM и `AURORA_CLI_VERSION`. Текущая
база `avrora` на 2026-12-21 — релизный тег `v2.6.6` =
`bd15a6c20e7fc1af357e209f5627f184e644c40c` (2026-12-20), влитый в `avrora`
merge-коммитом; предыдущая база — dev-снимок `c2a9b72cb3` (`2.6.3` + 221
коммит в `dev`, см. `AURORA_HISTORY.md`).

Обновлено: 2026-12-22 (payload RPM zstd, Release 9).
`packaging/aurora/build.sh` собирает payload RPM с `_binary_payload
w19T0.zstdio` (zstd-19 вместо штатного gzip -9), `Release` в spec поднят
`8` → `9`. На бинарниках Release 8 проверено: armv7hl RPM 93 532 277 →
69 684 359 байт (−25,5%), `rpm-validator -p regular` OK, rpm 4.16.1.3 на
MVK-T2101 читает и полностью распаковывает zstd-payload; полная сборка,
подпись и установка Release 9 не выполнялись. Также 2026-12-22: в
Settings → Servers добавлено предупреждение для Авроры/armv7hl о
недоступности локального сервера (в RPM нет `opencode-cli`), слот и строка
«This computer» сохранены; уровень — Compiled + guardrails, UI на
устройстве не проверялся.
Ранее: 2026-12-21 (Maliit keyboard inset, Release 8).
Экранная клавиатура Авроры больше не перекрывает поле ввода: форк Rune
`aurora` (`974933c79f`/`615a9196e5`) декодирует Maliit
`updateInputMethodArea` (оконный прямоугольник `y>0` на эмуляторе 5.2.0 и
высота-only `(0,0,w,h)` на TrustPhone T1 5.2.2), хранит область на
focused-окно, сбрасывает её при скрытии/деактивации/обрыве/смене цели/потере
фокуса и отдаёт `Window::ime_keyboard_inset`; `rune-host` на Авроре
передаёт вставку в `RuntimeCore::animate_keyboard_inset` (0.18 c ease-out,
снэп при Reduce Motion). Коммит `1902e4a27c` дополнительно чинит
`OwnedBuffer` для 32-битного ARM (`#[repr(transparent)]` без `Option` на
native, `Option`/`Drop` только на `wasm32`), чем разблокирована сборка
armv7hl после F8. Пин обновлён на `1902e4a27c03eada3798282dd78f4b902d76a6d8`
в `opencode/aurora/Cargo.toml`/`Cargo.lock` и `packaging/aurora/build.sh`;
RPM `2.6.6-8` собраны, подписаны и прошли `rpm-validator -p regular` для
x86_64, aarch64 и armv7hl; проверено на эмуляторе AuroraOS-5.2.0.180
(x86_64) и TrustPhone T1 (5.2.2.140, aarch64) — композер/текст поднимаются
над клавиатурой и возвращаются при скрытии, тап снова показывает её.
Подробности — `docs/aurora-desktop.md` §5t и `AURORA_HISTORY.md`.
Ранее: 2026-12-21 (F10 — платформа локального сервера на ОС Аврора).
Локальный `opencode-cli` определяет Аврору по `/etc/os-release`
(`ID=auroraos`), сообщает подробное описание ОС в `<env>`/shell/skill/TUI/
GitLab User-Agent, открывает URL/пути через `OpenURI` (D-Bus RuntimeManager
собственным Unix-сокет-транспортом), блокирует self-update/upgrade/uninstall
(APM/RPM `ru.lifeteo.opencode`) и собирается в RPM из локального форка
(`build-cli.sh`, кэш по версии+git rev+dirty, `Release: 4`). Проверено:
Compiled/Tested host, RPM x86_64/aarch64 собраны/подписаны/провалидированы,
Device TrustPhone T1 (Aurora 5.2.2.140) — подробный `Platform: Aurora ...`,
`/api/info` 200, `upgrade`/`upgrade --method curl`/`uninstall` заблокированы;
подробности — `docs/aurora-local-server-platform.md` и `AURORA_HISTORY.md`.
Ранее: 2026-12-21 (Release 3: About показывает версию desktop-сборки с
номером сборки порта `2.6.6-3` — `build.sh` экспортирует
`OPENCODE_RUNE_VERSION=$PRODUCT_VERSION` и
`OPENCODE_RUNE_BUILD_NUMBER=$RPM_RELEASE` (обе прокинуты в `Cross.toml`),
`apps/desktop/build.rs` отслеживает env, `updater::build_number()` и
`AboutInfo::{build_number, aurora_fork}` заполняются из сборки и
`running_on_aurora()`; только на Авроре в About добавлена неофициальная
строка о форке для ОС Аврора (RU/EN в `locales/rune`); проверено на
эмуляторе x86_64 и TrustPhone T1, RPM 2.6.6-3 подписаны/провалидированы).
Ранее: 2026-12-21 (Release 2: в пакет для всех архитектур добавлен
встроенный OpenSSH `ssh` в `%{_libexecdir}/%{name}/ssh` — `Dockerfile.ssh`,
`build.sh` собирает/извлекает `bin/<arch>/ssh` и проверяет ELF/NEEDED/GLIBC,
`process.rs` на Linux+Авроре резолвит `ssh` в `<prefix>/libexec/ssh` даже
при недоступном `login_env()`; форк Rune `f3b348d6b6` переводит `open_path`/
`reveal_path` каталогов (включая reveal файла → родительский каталог) на
`aurora-ru.omp.filemanager:openDirectory?<percent-encoded path>` вместо
`file://`; проверено на эмуляторе x86_64 и TrustPhone T1 — SSH-плагин
дошёл до Askpass-диалогов, `Export logs` открывает `~/Downloads` без
`inode/directory`, RPM 2.6.6-2 подписаны/провалидированы). Ранее: 2026-12-21
(синхронизация `opencode` с релизным тегом `v2.6.6` =
`bd15a6c20e…`: 3 конфликта merge разрешены с сохранением аврорских правок,
`Version` RPM/`AURORA_CLI_VERSION` 2.6.6, Release 1, `build.sh` патчит 23
Rune-зависимости; Maliit-клавиатура после жеста скрытия остаётся скрытой
до reset/смены purpose, а тап по редактируемому полю возвращает её на
Авроре — коммит форка `2ce10f6b44`, пин обновлён на `2ce10f6b44…`, Release 3,
проверено на эмуляторе x86_64 и TrustPhone T1; скрытие caption-кнопок Rune
на Авроре
`Titlebar::controls(false)` в `shell/view/chrome.rs`/`lib.rs`, Release 2,
проверено на TrustPhone T1; safe area выреза камеры по dconf — коммиты форка
`40ebe2d543`/`3ffeb932d9`, пин обновлён на `2ce10f6b44…`, проверено на эмуляторе x86_64 и TrustPhone T1; F8 — синхронизация
форка Rune с `upstream/dev` `cec2f02444`, merge-коммит `dd132fe741`;
нумерация RPM `ru.lifeteo.opencode`: Version 2.6.6 из `opencode/package.json`,
Release 1 вручную — номер сборки порта (для 2.6.3 последней была Release 4);
ранее 2026-12-20 — реальный `opencode-desktop` на эмуляторе
AuroraOS-5.2.0.180: патч форка Rune F2/F3 и F4 — окно 720×1600, UI 2×,
`qt_surface_extension`; доступ к пользовательским каталогам `UserDirs`,
XDG-пути песочницы в whitelisted-каталогах и встроенный `opencode-cli`
2.6.6 для локального сервера; F5 — Maliit IME через peer-D-Bus в форке
(`baca8d1e`), `Export logs`, перенос кнопок no-server и видимый текст
prompt-композера — фикс `.grow(0.0)` в UI opencode; 2026-12-20 — Aurora
`OpenURI` интенты для reveal/open_path/open_url, CPU-only Slug-фоллбэк и
`harness-log` на `rune::reveal_path` (коммиты форка `8059394c`/`c9cb91c9`,
форк `060c7caf` запушен); 2026-12-20 (продолжение) на эмуляторе
подтверждена внешняя вставка буфера обмена, воспроизведён `NativeSurface`
в переходном `render_tier=None`, измерены CPU/память/`wl_shm`-слоты и
проверено второе окно на `wl_shell`; реальный `Effect` воспроизведён
2026-12-20 в release-сборке с office-engine `0.5.1-11` (`Only` →
`degraded_paint`, `Auto/gpu` → `needs_gpu=Effect`; код форка не менялся,
подробности — `docs/aurora-desktop.md` §5g); 2026-12-20 TrustPhone T1
(Aurora 5.2.2.140, aarch64) — **Device**: aarch64-сборка/RPM, F4/F5/
Permissions/XDG/локальный сервер/clipboard/CPU-only/`Export logs`, правка
`cli.rs` (bundled CLI напрямую из `/opt/app` из-за noexec+IMA), ограничение
`OpenURI` каталога (`inode/directory`); подробности — `docs/aurora-desktop.md`
§5h); 2026-12-20 (продолжение 4) — эмулятор перепроверен после `cli.rs`,
на эмуляторе/T1 проверен внешний сервер (pairing, адрес+пароль, health,
мультисервер, отключение локального сервера, SSH-плагин); выявлен блокер
secure-IME: `rune-host` отключает IME при `secure_focus`, поэтому Maliit не
показывается для `SecretInput` — требуется правка форка (подробности —
`docs/aurora-desktop.md` §5i); 2026-12-20 (продолжение 8, F9, **Compiled +
Tested host, Emulator x86_64 и Device TrustPhone T1**): добавлена
Aurora-only политика secure-IME — для focused editable single-line secure
полей разрешён Maliit с `ImePurpose::Password` без публикации cursor area/
surrounding text/preedit, непустой `Ime::Commit` идёт через `Key::Text` +
`InputCause::ImeCommit`; обычный Linux/другие платформы и multiline secure
поля не менялись; коммит `b23ef826` запушен в форк, пин поднят,
x86_64/aarch64 RPM собраны/подписаны/провалидированы, на эмуляторе и T1
проверены клавиатура в поле пароля, ввод `commitString` (9 bullets) и
Backspace (8 bullets); ранее — MVP-спайк Rune на эмуляторе
AuroraOS-5.2.0.180 и устройстве MVK-T2101, Aurora 5.1.6.110, armv7hl); 2026-12-20 (продолжение
10, Compiled + Device TrustPhone T1): исправлен баг окна подключения при
отключённом локальном сервере без других серверов — `needs_screen` не
перекрывает native Home, где есть кнопка «Включить локальный сервер»
(подробности — `docs/aurora-desktop.md` §5k).

## 1. Код `opencode` (ветка `avrora`)

Ядро апстрима (`packages/desktop`, `packages/*`) изменено минимально и только
для Linux с `/etc/os-release` `ID=auroraos`: `packages/desktop/Cargo.toml` и
`Cargo.lock` не меняются (подключение форка Rune для x86_64-сборки
выполняется config-патчем Cargo в игнорируемом `.aurora-build/`), а правки
общего кода не зависят от API форка Rune (обычный `cargo check -p
opencode-desktop --locked` с апстрим-пином проходит). Остальное — отдельные
аврорские каталоги/файлы:

| Путь | Назначение | Статус |
|---|---|---|
| `aurora/` | Отдельный Cargo-крейт `opencode-aurora-mvp` (`[workspace]`, вне workspace `packages/desktop`): минимальное Rune-приложение с CPU-рендером (`CpuFirst::Only`); исторический MVP-спайк/smoke-крейт (ветка `armv7hl` `build.sh` с 2026-12-20 собирает реальный `opencode-desktop`); зависит от форка `danilvoe/rune` (ветка `aurora`, rev `1902e4a27c03eada3798282dd78f4b902d76a6d8`). | появилось — спайк MVP (обновлено 2026-12-21) |
| `aurora/Cross.toml`, `aurora/Dockerfile.armv7hl` | Кросс-сборка armv7hl через `cross`: образ Ubuntu 22.04 + GCC 12 armhf (glibc 2.35); с 2026-12-19 добавлен `git` для git-зависимости форка Rune, mount `AURORA_REPO_ROOT` убран. С 2026-12-20 веткой `armv7hl` не используется (реальный desktop собирается через `packaging/aurora/Cross.toml` + `packaging/aurora/Dockerfile.armv7hl`). | появилось — спайк MVP (обновлено 2026-12-20) |
| `packaging/aurora/` | `build.sh`: для **x86_64** собирает реальный `opencode-desktop` из `packages/desktop` (`release-quick`, дефолтные фичи, тулчейн 1.99.1) через config-патч Cargo в `.aurora-build/` (`[patch."https://github.com/anomalyco/rune"]` на 23 прямые git-зависимости Rune + `resolver.lockfile-path` на копию upstream `Cargo.lock`), с `AURORA_DESKTOP_TARGET_DIR`, `AURORA_BUILD_JOBS` и `RUSTFLAGS=-C link-arg=-Wl,--export-dynamic`; для **aarch64** и **armv7hl** — тот же реальный `opencode-desktop` через `cross` (`Cross.toml`, `Dockerfile.aarch64`/`Dockerfile.armv7hl`, образы `opencode-aurora-aarch64`/`opencode-aurora-armv7hl`; linker `aarch64-linux-gnu-gcc-12`/`arm-linux-gnueabihf-gcc-12`, `AURORA_BUILD_DIR`/`GHOSTTY_VT_CACHE_DIR` в volumes; `rustup target add aarch64-unknown-linux-gnu|armv7-unknown-linux-gnueabihf`, для armv7hl — `arm-linux-gnueabihf-strip`); подтягивает/кэширует `opencode-cli` 2.6.6 по архитектуре только для x86_64/aarch64 (`fetch-cli.mjs --target linux-x64|linux-arm64`, `AURORA_CLI_DIR`/`AURORA_CLI_VERSION`, кэш `opencode-cli-<arch>`), strip-ает только main (Bun payload не трогается; aarch64/armv7hl — кросс-strip в образе); на **armv7hl** `opencode-cli` не входит (Bun CLI для armv7hl не собирается — только внешний сервер). С 2026-12-21 для всех архитектур (включая x86_64) требуется Docker: `Dockerfile.ssh` собирает OpenSSH 9.9p2 (`ssh`, статические libcrypto/zlib, NEEDED только libc/ld-linux, GLIBC max 2.34), `build_ssh` извлекает `bin/<arch>/ssh` (кэш образа `opencode-aurora-ssh-<arch>`, `AURORA_SSH_REBUILD=1`), `build.sh` проверяет ELF/NEEDED/GLIBC/RPATH и `ssh -V` на x86_64. spec `ru.lifeteo.opencode` (Version 2.6.6 — продуктовая версия из `opencode/package.json`, Release — вручную задаваемый номер сборки порта: +1 на новую сборку, сброс в 1 при смене Version; `build.sh` сверяет Version с `opencode/package.json` и для x86_64/aarch64 с `packages/cli/package.json`), `.desktop` (`Permissions=Internet;UserDirs`), иконки 86/108/128/172 — сборка RPM с payload zstd-19 (`_binary_payload w19T0.zstdio`, Release 9+), подпись и валидация PSDK; в RPM для x86_64/aarch64 входит `opencode-cli` в `/usr/libexec/ru.lifeteo.opencode/` и `opencode-cli.version` в `/usr/share/ru.lifeteo.opencode/`, для всех архитектур — `ssh` в `/usr/libexec/ru.lifeteo.opencode/ssh`. | появилось — спайк MVP (2026-12-18); расширено 2026-12-19 (x86_64 = `opencode-desktop` + локальный сервер, Emulator); 2026-12-20 — aarch64 `opencode-desktop` + CLI (Device: TrustPhone T1), armv7hl `opencode-desktop` (RPM без CLI, см. `docs/aurora-desktop.md` §5j); 2026-12-21 — нумерация RPM: Version из `opencode/package.json`, Release вручную (номер сборки порта); Release 2 — скрытие caption-кнопок, Device T1; Release 3 — Maliit hide/tap (эмулятор x86_64 и Device T1); Release 4 — пересборка после разделения `cli` (техдолг), x86_64/aarch64 RPM собраны/подписаны/провалидированы; синхронизация с `v2.6.6` (merge, Version 2.6.6, Release 1, `build.sh` патчит 23 Rune-зависимости) — RPM/эмулятор/устройство не пересобирались; Release 2 (2026-12-21, `v2.6.6`) — встроенный `ssh` для SSH-плагина (x86_64/aarch64 RPM собраны/подписаны/провалидированы, Emulator + Device T1), `OpenURI` каталога через `openDirectory` (форк `f3b348d6b6`), Emulator + Device T1; Release 3 (2026-12-21, `v2.6.6`) — версия и номер сборки порта в About (`OPENCODE_RUNE_VERSION`/`OPENCODE_RUNE_BUILD_NUMBER`, `passthrough` в `Cross.toml`), строка о неофициальном форке только на Авроре (x86_64/aarch64 RPM собраны/подписаны/провалидированы, Emulator + Device T1) |
| `packaging/aurora/Dockerfile.ssh` | Сборка встроенного клиента OpenSSH 9.9p2 (`ssh`) для x86_64/aarch64/armv7hl в Ubuntu 22.04 (GCC 12, glibc 2.35): статическая линковка `libcrypto`/`libz` из multiarch `libssl-dev`/`zlib1g-dev`, tarball закреплён по sha256, проверка ELF/NEEDED/GLIBC/RPATH внутри образа; результат `/out/ssh`, извлекается `build.sh` в `bin/<arch>/ssh`. | появилось — 2026-12-21 (Compiled/RPM: x86_64/aarch64 RPM, armv7hl ssh собран и ELF/NEEDED проверены; Emulator x86_64 + Device T1) |
| `docs/aurora-mvp.md` | Технический отчёт по MVP и ограничениям. | появилось — спайк MVP |
| `docs/aurora-desktop.md` | Технический отчёт по сборке/запуску реального `opencode-desktop` на эмуляторе и TrustPhone T1 (aarch64), NeedsGpu-скану, патчу F2/F3/F4, путям песочницы/`UserDirs`, локальному серверу, Effects и Device-проверкам. | появилось — 2026-12-19 (обновлено 2026-12-20, §5e/§5f, §5g, §5h Device T1/5.2.2; §5i — Emulator + Device: внешний сервер, secure-IME) |
| `AURORA_PLAN.md`, `AURORA_HISTORY.md`, `AURORA_FORK.md` | План, журнал и этот реестр отличий. | появилось (обновлено 2026-12-20) |

Правки в общем коде `packages/desktop` (кроме явно отмеченного фикса
композера в `session-view`, все — только Linux+Aurora, `/etc/os-release`
`ID=auroraos`; обычный Linux/Windows/macOS/wasm и `RUNE_DIRS_ROOT` не
меняются):

| Путь | Что изменено | Статус |
|---|---|---|
| `apps/desktop/src/workspace/system/dirs.rs` | Локальный детект Авроры (`running_on_aurora`, `OnceLock`, парсер `/etc/os-release` с `trim_matches(['"', '\''])`), `init_aurora_env`: при незаданных `XDG_DATA_HOME`/`XDG_CONFIG_HOME`/`XDG_CACHE_HOME`/`XDG_STATE_HOME` направляет их в whitelisted-каталоги `~/.local/share/ru.lifeteo/opencode`, `~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode`, `~/.local/share/ru.lifeteo/opencode/state` (кроме `RUNE_DIRS_ROOT`-запуска); `apply_aurora_child_env` пробрасывает их sidecar; `aurora_xdg_locked` запрещает saved-env перетирать эти XDG-переменные. | появилось — 2026-12-19 (Emulator x86_64); стиль `trim_matches` — 2026-12-20 |
| `apps/desktop/src/lib.rs` | В начале `run_native()` вызывается `dirs::init_aurora_env()` до первого обращения к `dirs`/sidecar (no-op вне Авроры). В `rune_app` titlebar задаётся через `view::app_titlebar()` (на Авроре `controls(false)` — скрытие caption-кнопок Rune, см. `shell/view/chrome.rs`). | появилось — 2026-12-19; дополнено 2026-12-21 (скрытие кнопок, Compiled + Device T1) |
| `apps/desktop/src/shell/view/chrome.rs` | `app_titlebar()`: для Linux с `ID=auroraos` (`crate::dirs::running_on_aurora()`) возвращает `Titlebar::new(TITLEBAR_H).controls(false)`, иначе `Titlebar::new(TITLEBAR_H)`. На Авроре Rune в собственной клиентской рамке (Wayland без серверных декораций, `wl_shell`) рисует три caption-кнопки над titlebar-строкой; `controls(false)` скрывает их и обнуляет их отступ, сохраняя высоту titlebar (44 pt), drag/resize-полосы и safe area выреза камеры (`Cx::safe_area()` → `root.pt(top)`). Обычный Linux/Windows/macOS/wasm не меняются. | появилось — 2026-12-21 (Compiled + guardrails 14/14; Device TrustPhone T1/Aurora 5.2.2.140: кнопок нет, titlebar/«≡»/меню ниже выреза) |
| `apps/desktop/src/workspace/servers/sidecar/shell_env.rs` | В `service_env`/`cached_service_env` после login-shell применяются Aurora XDG-корни, затем `apply_service_overrides` (isolated `XDG_STATE_HOME` сохраняет приоритет); в `login_env` — после слияния shell env; `saved_service_env` на Авроре вырезает все четыре `XDG_*`. | появилось — 2026-12-19 |
| `apps/desktop/src/workspace/servers/sidecar/cli/{mod.rs,stage.rs}` | `find_bundled_cli`: на Linux добавлен generic `prefix/libexec/<stem>/opencode-cli`, на Авроре — `prefix/libexec/opencode-cli` (APM-раскладка `/opt/app/<pkg>/<ver>/libexec/opencode-cli`); `read_bundled_version_file` читает `opencode-cli.version` рядом или из `<prefix>/data/` (APM-перенос `/usr/share/<pkg>/...`); `resolve_uncached`: на Linux+Авроре bundled CLI не стейджится в app data (`$HOME` смонтирован `noexec` + IMA appraisal), а запускается напрямую из `/opt/app/.../libexec/opencode-cli`; `spawn_clean_stages`: при прямом bundled CLI на Linux+Авроре фоново очищает legacy-стадии `<data>/cli` (с сохранением adopted-стадии); очистка не следует по symlink-каталогам (`entry.file_type()`), в остальном обычный Linux/Windows/macOS/wasm не меняются. Техдолг 2026-12-21: staging/очистка вынесены из `cli.rs` (800/800 строк) в подмодуль `cli/stage.rs`, резолв/поиск остались в `cli/mod.rs`; поведение и `pub(super)`-API не менялись. После `v2.6.6` адаптированы upstream-замены: `cli/stage.rs` использует `rune_sha::Sha256` и `super::super::host::data_dir()`, `cli/mod.rs` — `super::host::official_dirs()`; аврорские ветки сохранены. | появилось — 2026-12-19; дополнено 2026-12-20 (Device: TrustPhone T1/5.2.2; очистка legacy-стадий); 2026-12-21 — разделён на `cli/mod.rs` + `cli/stage.rs`; адаптирован к `v2.6.6` |
| `apps/desktop/src/shell/view/home.rs` | В `no_server_home` и `no_servers_connected_home` строки кнопок получили `.flex_wrap()` (перенос кнопок на 360 pt; широкая вёрстка не меняется). | появилось — 2026-12-19 (Compiled + guardrails; host-снимок `--scene no-server` 360×800 без overflow; live-диалог не перепроверялся) |
| `apps/desktop/src/workspace/servers/connect_screen/mod.rs` | `needs_screen`: при persisted `disable_local_server` и пустом списке серверов на native с управляемым локальным сервером (`has_local_server_slot()` и не `--no-local-server`/env) полноэкранный `ConnectServerScreen` не открывается — остаётся Home с карточкой no-servers и кнопкой «Включить локальный сервер»; fallback сохранён для web, explicit server/`OPENCODE_SERVER_URL`, принудительно отключённого локального сервера и lone signed-out remote. Модульный doc обновлён. | появилось — 2026-12-20 (Compiled + guardrails 14/14; Device TrustPhone T1/Aurora 5.2.2.140: отключение локального сервера из Settings → Home-карточка с «Включить локальный сервер» → включение, sidecar `/api/info` 200) |
| `crates/session-view/src/composer/view.rs` | `editor_frame`: `.grow(1.0)` только при `held` вместо `.grow(if held {1.0} else {0.0})`. В Rune `grow(0.0)` задаёт `flex: 0 1 0` (basis 0), из-за чего `editor-scroll` сжимался в 0 pt и текст/placeholder композера не отрисовывались. | заменено — эквивалентный фикс вошёл в апстрим `v2.6.6` (локальная правка снята при merge, 2026-12-21) |
| `apps/desktop/src/plugin_host/services/process.rs` | `resolve_program`: на Linux+Авроре (`running_on_aurora()`) для bare `ssh` подставляет bundled `<prefix>/libexec/ssh` (от `current_exe()`; APM-раскладка `/opt/app/ru.lifeteo.opencode/<ver>/libexec/ssh`) — firejail с `--private-bin=<пакет>` скрывает `/usr/bin/ssh`; `base_env` берётся из `login_env()`, если он доступен (в песочнице `login_env()` может быть `None` из-за скрытого `/bin/sh`, но подмена пути сохраняется); при отсутствии bundled `ssh` — прежнее поведение. Обычный Linux/Windows/`opencode` не затрагиваются. | появилось — 2026-12-21 (Compiled + guardrails; Emulator x86_64 + Device T1: SSH-плагин запускает bundled ssh, Askpass-диалоги host key/пароля) |
| `crates/harness-log/src/lib.rs` | На Linux+Авроре (`ID=auroraos` в `/etc/os-release`, локальный `OnceLock`-детект) `reveal` после `verify_local_path`/`record` вызывает `rune::reveal_path` вместо `browser_policy::reveal_in_file_manager`; ошибка маппится в `LocalPathError::RevealFailed`. `rune::reveal_path` есть в закреплённом апстриме `be9106a4ec` (и ранее `e0f37acc`), обычные Linux/macOS/Windows/wasm не меняются. Нужно, чтобы auto-reveal и кнопка тоста `Export logs` на Авроре шли через `OpenURI`, а не `xdg-open` (EACCES в Sailjail). Reveal асинхронный/best-effort: ошибка интента идёт в лог. | появилось — 2026-12-20 (Compiled + Host-проверка; Emulator x86_64: вызов `InvokeIntent` в журнале; 2026-12-21 Device T1: `Export logs` открывает `~/Downloads` в файловом менеджере через `openDirectory`) |
| `crates/terminal/build.rs` | `zig_target()`: добавлен `armv7-unknown-linux-gnueabihf` → `arm-linux-gnueabihf.2.31`, чтобы `libghostty-vt.a` собирался для реального `opencode-desktop` на armv7hl (F6); остальные цели не меняются. | появилось — 2026-12-20 (Compiled: cross armv7hl) |
| `apps/desktop/src/shell/perf/scenes.rs` | `FastPathsSeed::report`: seeded-литералы `FastPathsReport` в `Gpu`/`CpuOnly` используют `..FastPathsReport::default()` вместо явных `None`-полей — совместимо с новым полем `spatial` в Rune `cec2f02444` (F8), `v2.6.6` (`spatial: None` в апстриме эквивалентно `Default`) и со старым апстрим-пином `e0f37acc`; значения сцен не меняются. | появилось — 2026-12-21 (F8, Compiled: `cargo check -p opencode-desktop` с config-патчем форка); сверено при merge `v2.6.6` |
| `apps/desktop/build.rs`, `apps/desktop/src/surfaces/updater.rs` | `build.rs` отслеживает `OPENCODE_RUNE_BUILD_NUMBER`; `updater::build_number()` возвращает непустое значение env сборки порта (иначе `None`). | появилось — 2026-12-21 (Compiled + guardrails; RPM/Emulator + Device T1) |
| `apps/desktop/src/dialogs/settings/split.rs`, `features/settings/src/host/dto.rs`, `features/settings/src/pages/about.rs`, `features/settings/src/shell.rs`, `crates/opencode-i18n/locales/rune/{en,ru}.json` | `AboutInfo` получил `build_number` и `aurora_fork` (заполняются из `updater::build_number()` и `dirs::running_on_aurora()`); About показывает `Версия {version}-{build_number}` (`2.6.6-3`), а только на Авроре — центрированную строку «Неофициальный форк для ОС Аврора — неофициальная сборка от https://opencode.ai/» (EN-аналог); hash страницы About учитывает новые поля; ключ `rune.settings.about.auroraFork` в rune-локалях. Обычный Linux/Windows/macOS/wasm строку не показывают. | появилось — 2026-12-21 (Compiled + guardrails; Emulator x86_64 + Device T1: `Версия 2.6.6-3`, строка видна) |
| `apps/desktop/src/workspace/servers/mod.rs`, `apps/desktop/src/dialogs/settings/mod.rs`, `features/settings/src/host.rs`, `features/settings/src/pages/servers.rs`, `crates/opencode-i18n/locales/rune/{en,ru}.json` | `local_server_unavailable()` = `cfg!(target_arch = "arm") && running_on_aurora() && has_local_server_slot()`; `SettingsHost::local_server_unavailable` (метод с дефолтом `false`) и его переопределение для `App`; в Settings → Servers (`servers::view`) при этом условии в начало страницы добавляется предупреждающий баннер `settings-local-server-unavailable` с объяснением, что в armv7hl RPM нет `opencode-cli` (Bun не поддерживает 32-битный ARM) и нужно подключиться к внешнему серверу; строка/слот локального сервера и возможность включения не отключаются. Ключи `rune.settings.servers.localUnavailable.{title,description}` в en/ru. Обычные Linux/Windows/macOS/wasm, эмулятор x86_64 и aarch64 не затрагиваются. | появилось — 2026-12-22 (Compiled: `cargo check -p opencode-desktop`; guardrails 14/14; UI на устройстве/эмуляторе не проверялся) |
| `packaging/aurora/{build-cli.sh,build.sh,README.md}`, `packaging/aurora/rpm/ru.lifeteo.opencode.spec` (F10) | `build-cli.sh <x86_64\|aarch64> <dest-dir>` собирает headless CLI из локального форка (`bun install --frozen-lockfile`, `OPENCODE_VERSION` из `opencode/package.json`, `OPENCODE_CHANNEL=latest`, `OPENCODE_TARGET=linux-x64-baseline/linux-arm64`, `bun run script/build.ts --skip-web-ui`), проверяет Bun 1.4.4/ELF/GLIBC/`--version` и атомарно пишет `opencode-cli`, `.version`, `.source` (ключ: версия+arch+target+git rev+dirty-sha256 diff/untracked); кэш проверяется до требования Bun. `build.sh` по умолчанию использует `build-cli.sh`, сохраняет `AURORA_CLI_DIR` и явный `AURORA_CLI_FETCH=1` (официальный `fetch-cli.mjs`, версионный кэш); `Release: 4`; README описывает локальную сборку, `BUN_BIN`/`AURORA_CLI_FETCH`, headless `--skip-web-ui` и обновлённые примеры. | появилось — 2026-12-21 (Compiled: `bash -n`; Docker/Python не требовались; RPM x86_64/aarch64 собраны/подписаны/провалидированы, CLI x86_64/aarch64 собраны с `opencode v2.6.6`, cache hit проверен; Device T1 — установленный CLI из локальной сборки) |

### TS-слой локального сервера (F10, 2026-12-21)

Новые аврорские модули и минимальные guarded-вставки; вне Linux+`ID=auroraos`
поведение не меняется (workerd получает `#aurora-host`-заглушку без `node:fs`):

| Путь | Назначение | Статус |
|---|---|---|
| `packages/util/src/aurora/{os-release.ts,platform.ts,host.node.ts,host.workerd.ts}`, `packages/util/package.json` (`imports.#aurora-host`) | Чистый парсер `/etc/os-release` (кавычки/экранирование/комментарии); `runningOnAurora()` — ленивый кэш, только Linux читает `/etc/os-release` и проверяет `ID=auroraos`; workerd-вариант всегда `false` без `node:fs`; `host.node.ts` читает файл и `os.release()`. | появилось — 2026-12-21 (Tested host: `os-release.test.ts`; Device T1) |
| `packages/util/src/aurora/describe.ts` | `describeAuroraOS(content, arch, kernelRelease)` — подробная строка `PRETTY_NAME [ID=auroraos; VERSION_ID=…; AURORA_BUILD=…; AURORA_FLAVOUR=…; linux <arch>; kernel <release>]` (не-Аврора → `undefined`), `currentAuroraOsDescription()` с ленивым кэшем, `describePlatform()` (`process.platform` вне Авроры), `linuxArchitecture()` (`x64→x86_64`, `arm64→aarch64`, `ia32→i686`). | появилось — 2026-12-21 (Tested host; Device T1: `linux aarch64`) |
| `packages/util/src/aurora/{dbus.ts,uri.ts}` | Минимальный D-Bus-клиент без зависимостей/FFI: адрес сессионной шины (`unix:path`/`abstract`, percent-unescape, fallback XDG/`/run/user/<uid>/bus`), SASL `EXTERNAL` (fallback `AUTH EXTERNAL`/`DATA`), little-endian `InvokeIntent` `sa{sv}a{sv}` в `ru.omp.RuntimeManager` `/ru/omp/RuntimeManager/Intents1` `ru.omp.RuntimeManager.Intents1` с телом `("OpenURI", {}, {"uri": …})`, ожидание `METHOD_RETURN`/`ERROR` и таймаут 30 c. URI: percent-encoding как в Rune, файл — `file://`, каталог — `aurora-ru.omp.filemanager:openDirectory?…`, отклонение пустого/относительного/NUL пути. | появилось — 2026-12-21 (Tested host: `dbus.test.ts` на реальном Unix-сокете + `uri.test.ts`; Device T1 — D-Bus-слой не воспроизведён end-to-end) |
| `packages/util/src/open.ts` | `openUrl`/`openPath` (сигнатуры сохранены): на Авроре динамически загружают `dbus`/`uri`, вызывают `OpenURI`, при ошибке — best-effort fallback на пакет `open`; вне Авроры прежний путь; проверка http/https остаётся до ветки Авроры. | появилось — 2026-12-21 (Tested host: `open.test.ts`) |
| `packages/core/src/instructions/builtins.ts` | В `<env>` поле `Platform:` использует `describePlatform()`; на обычном Linux остаётся `linux`, на Авроре — подробная строка. | появилось — 2026-12-21 (Tested host: `builtins.test.ts`; Device T1: `Platform: Aurora 5.2.2.140…`) |
| `packages/core/src/tool/plugin/shell.ts` | Описание shell-тула лениво подставляет `currentAuroraOsDescription() ?? OS` (`Commands run on Aurora … using <shell>`), иначе прежние macOS/Windows/Linux. | появилось — 2026-12-21 (Tested host) |
| `packages/core/src/plugin/skill.ts` | Диагностика `- OS:` в report-скилле на Авроре — подробная строка, иначе прежний формат `os.type()/release/platform/arch`. | появилось — 2026-12-21 (Tested host) |
| `packages/core/src/plugin/provider/gitlab.ts` | В `User-Agent` фрагмент ОС на Авроре — `Aurora` вместо `os.platform()`; остальной формат не меняется. | появилось — 2026-12-21 (Tested host) |
| `packages/tui/src/util/system.ts`, `packages/tui/test/util/system.test.ts` | `describeOS()` на Авроре возвращает `currentAuroraOsDescription()`, иначе прежний формат; тест проверяет оба случая без моков. | появилось — 2026-12-21 (Tested host: `bun test`, 1 pass) |
| `packages/cli/src/aurora/updater.ts` (+ `updater.test.ts`), `packages/cli/src/services/updater.ts`, `packages/cli/src/commands/handlers/{upgrade.ts,uninstall.ts}` | На Авроре `Updater.Service`: `inspect` → `update check skipped` (`reason: "aurora-package"`), `check` → `unavailable`, `method`/`removal` → `undefined`, `latest`/`managed`/`upgrade`/`install`/`apply` → ошибка; `upgrade` handler (включая `--method curl`) и `uninstall` handler (до чтения файлов/кэша, даже с `--force`) рано возвращают ошибку с направлением на APM/RPM `ru.lifeteo.opencode`. Вне Авроры ветки не срабатывают. | появилось — 2026-12-21 (Tested host: 65 pass/5 skip; Device T1: `upgrade`, `upgrade --method curl`, `uninstall --dry-run` → код 1 и сообщение; self-download/удаление не выполнялись) |

Ограничение правки: `controls(false)` действует для окон, создаваемых через
`rune_app` (главное окно, новое окно, popped-out Settings, экран подключения).
Aux-окна плагинов (`plugin_host/aux_windows/host.rs`, `rune::App::new` без
`.titlebar`) на Авроре по-прежнему получают 36 pt системную полосу Rune с
тремя кнопками и в эту правку не входят. В popped-out Settings и на экране
подключения своих кнопок закрытия нет — после скрытия caption-кнопок их
закрытие остаётся системным средствам/остановке процесса.

`aurora/Cargo.toml` и config-патч в `packaging/aurora/build.sh` используют
форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (ветка `aurora`,
закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8`, F1–F7,
F9, правки 2026-12-20, F8 — синхронизация с `upstream/dev` `cec2f02444` —,
safe area выреза камеры 2026-12-21 `40ebe2d543`/`3ffeb932d9`, Maliit
hide/tap `2ce10f6b44`, keyboard inset Maliit `974933c79f`/`615a9196e5`,
`OwnedBuffer` 32-битного ARM `1902e4a27c`;
туда же входят фикс `wl_shell configure` и сборка `rune-media-surface` под
armv7hl); пины/манифесты `packages/desktop` не меняются (F1 выполнен).

## 2. Форк Rune (`https://github.com/danilvoe/rune.git`, ветка `aurora`)

- Модель: **тонкий живой форк** от `anomalyco/rune` (не отвязанный mainline).
  При каждом бампе пина Rune в `opencode` (и минимум раз в месяц) ветка
  `aurora` синхронизируется с `upstream/dev` merge-коммитом; конфликты
  решаются в пользу апстрима с сохранением аврорского поведения под
  `running_on_aurora()`/`cfg`, новый аврорский код — отдельными модулями,
  продуктовые решения — в аврорском слое `opencode`. Пин форка меняется
  синхронно в `opencode/aurora/Cargo.toml`, `opencode/aurora/Cargo.lock` и
  `packaging/aurora/build.sh`. Ритуал — `../rune-aurora/AURORA_PLAN.md` §2,
  правило — корневой `AGENTS.md` §2.10. **F8 закрыт 2026-12-21:** в `aurora`
  влит `upstream/dev` `cec2f02444` (+1043 коммита от `e0f37acc…`) merge-коммитом
  `dd132fe741`; 7 конфликтов разрешены в пользу апстрима с сохранением
  Aurora-поведения (новая политика `Only + Policy::Automatic` перекрывает
  прежнюю F2-правку, `focused_ime_is_secure` + Aurora `secure_password`,
  Maliit на `sync_dirty_window_state_into`/`poll_once(state)`, `impl
  WaylandWindow` в `window/mod.rs` как в upstream; Aurora-тесты смонтированы
  в `tests/facade_shim/window_cpu_first.rs`); проверки host зелёные (см.
  `../rune-aurora/AURORA_PLAN.md`, F8). Аврорский diff поверх `upstream/dev` —
  62 файла, +3777/−179.
- Расположение: `rune-aurora/` рядом с `opencode/` — локальный клон форка
  [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (вне git-репозитория
  `opencode`), чтобы не коммитить кодовую базу Rune в форк opencode.
- Исходная база форка: `anomalyco/rune` ревизия `e0f37acc7267c784780ba8839719d49ec5fa2c67`
  (совпадает с пином `anomalyco/rune` в `packages/desktop/Cargo.toml`).
  База синхронизации F8 (2026-12-21): `upstream/dev` `cec2f02444`.
- Рабочая ветка: **`aurora`** (запушена в форк 2026-12-19, `origin` =
  `https://github.com/danilvoe/rune.git`). Коммиты: `98b49f21` (wl_shell), `61754083` (F2/F3),
  `79bcdb16` (F4: окно/масштаб/qt_surface_extension на Авроре),
  `baca8d1e` (F5: Maliit IME через peer-D-Bus),
  `8059394c` (OpenURI-интенты на Авроре), `c9cb91c9` (CPU-only Slug-фоллбэк),
  `77f537d6` (коммит кадра после `wl_shell configure` на Авроре),
  `b23ef826` (F9: Aurora secure-IME и cursor-фильтр Maliit),
  `6a3472cc` (armv7hl: `rune-media-surface` `fd_len`/`dev_ino` для 32-бит),
  `62276728`/`032693b8`/`ce0e208a`/`030456cc`/`868ca7c5`/`060c7caf`
  (документация),
  `dd132fe741` (F8: merge `upstream/dev` `cec2f02444`), `f65280a202` (план F8),
  `40ebe2d543`/`3ffeb932d9` (safe area выреза камеры, 2026-12-21),
  `2ce10f6b44` (Maliit hide/tap, 2026-12-21), `f3b348d6b6` (`OpenURI`
  каталогов через `openDirectory`, 2026-12-21),
  `974933c79f`/`615a9196e5` (Maliit keyboard inset, 2026-12-21),
  `1902e4a27c` (`OwnedBuffer` без `Option` на 32-битном ARM, 2026-12-21);
  закреплённая ревизия — `1902e4a27c03eada3798282dd78f4b902d76a6d8`
  (F1–F7, F9 + правки 2026-12-20 + фикс `wl_shell configure` + armv7hl +
  F8 + safe area + Maliit hide/tap + `openDirectory` + keyboard inset +
  32-bit `OwnedBuffer`; запушена в `origin`).
  Пин в `opencode/aurora/Cargo.toml`/`aurora/Cargo.lock`/
  `packaging/aurora/build.sh` обновлён на `1902e4a27c…` (ранее
  `f3b348d6b6…`, `2ce10f6b44…`, `3ffeb932d9…`, до него `40ebe2d543…`).
  Предыдущие aarch64
  сборки RPM проверялись с локальных клонов (`81e69c6f…`, затем коммит
  `77f537d6…`; временные клоны после сборки удалены).
- Контекст, правила и backlog задач форка (для передачи между сессиями):
  [`../rune-aurora/AURORA_PLAN.md`](../rune-aurora/AURORA_PLAN.md).
- Требование F9 к форку (2026-12-20, §5i `docs/aurora-desktop.md`):
  на Авроре без аппаратной клавиатуры `SecretInput`/secure-поля были
  недоступны, т.к. `rune-host` (`crates/rune-host/src/input/host_events/ime.rs`,
  `ImeSync::step_input`) отключал IME при `secure_focus`, а Maliit-мост
  (`crates/rune-window/src/unix/wayland/state.rs:414,464`) требует
  `st.has_focus() && st.ime_allowed`. **Реализовано 2026-12-20, коммит
  `b23ef826c80ad33bf7a29b7e3de8ce95368c19f2` запушен в `origin/aurora`,
  пин поднят (Compiled + Tested host, Emulator x86_64, Device TrustPhone T1):**
  на Linux при `running_on_aurora()` для focused editable single-line secure
  поля разрешён IME с `ImePurpose::Password` без публикации cursor area/
  surrounding text/preedit; непустой `Ime::Commit` (Maliit `commitString`)
  маршрутизируется через существующий secure-путь `Key::Text` +
  `InputCause::ImeCommit`, т.к. `TextEdit::ime` для secure-полей игнорирует
  IME-события; в Maliit `MaliitTarget`/`state_information` не публикуют
  `cursorRectangle` для Password. RPM x86_64/aarch64 собраны, подписаны
  test regular, `rpm-validator -p regular` OK; на эмуляторе
  AuroraOS-5.2.0.180 и TrustPhone T1 (Aurora 5.2.2.140) клавиатура остаётся
  видимой в поле «Пароль», `audb text "secret123"` даёт 9 bullets,
  Backspace — 8 bullets. Подробности — `docs/aurora-desktop.md` §5i и
  `AURORA_HISTORY.md` (продолжение 8).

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
| `crates/rune/src/window/win32/handover_tests.rs` | Обновлён под F2; Windows-only, не компилировался/не запускался (нецелевая платформа — вне объёма порта, см. корневой `AGENTS.md` §1), проверен rustfmt-парсингом. | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune-media-surface/src/native_surface/linux.rs` | armv7hl: `fd_len` (`i64::from(len)`) и `dev_ino` (`u64::from(st_dev/st_ino)`) приведены к типам `PlaneMeta`, чтобы Linux native-surface компилировался на 32-битном ARM; на 64-битных целях поведение не меняется. | появилось — 2026-12-20 (Compiled: host + armv7 target; коммит `6a3472cc`) |
| `changelog/unreleased/2026-12-19-aurora-cpu-only.md` | Changelog изменений F2/F3. | появилось — в форке (ветка `aurora`, `61754083`) |
| `crates/rune-core/src/env.rs` | F4: общий детект Авроры `aurora_os_release` (парсер `ID=auroraos`, `trim_matches(['"', '\''])`, `cfg_attr(not(target_os = "linux"), allow(dead_code))`) и `running_on_aurora` (`OnceLock`, `/etc/os-release`, только Linux; off-Linux/wasm — false); `rune-host` `cpu_first`/`feature_warn` делегируют сюда. | появилось — в форке (ветка `aurora`, `79bcdb16`); стиль/`cfg_attr` — 2026-12-20 |
| `crates/rune/src/window/cpu_first_tests.rs`, `cpu_first_aurora_tests.rs`, `mod.rs` | Aurora-тесты CPU-политики/F3 вынесены в отдельный `cpu_first_aurora_tests.rs` (64 строки), `cpu_first_tests.rs` — 939/1000 строк; модуль зарегистрирован в `window/mod.rs`; логика тестов не менялась. | появилось — 2026-12-20 (Compiled + Tested host) |
| `crates/rune-host/src/platform/text_scale.rs` | F4: на Linux для Авроры `platform_current`/`platform_cached` возвращают `AURORA_UI_SCALE = 2.0` без portal/GSettings (даёт UI 2× в opencode через `effective_zoom`); `RUNE_TEXT_SCALE`/test overrides выше приоритетом; `set_linux_display` прогревает детект Авроры. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-window/src/unix/wayland/aurora.rs`, `aurora_tests.rs`, `mod.rs` | F4: хелперы Aurora+`wl_shell`: логический размер вывода (transform/scale), выбор наибольшего монитора, режим `Toplevel`/`Maximized`/`Fullscreen`, начальный размер по монитору только на Авроре; `configure_qt_extended_surface` — `set_content_orientation_mask(PortraitOrientation)` и `update_generic_property("STATUSBAR_VISIBLE", QVariant(false) [0,0,0,1,0,0])`; 5 unit-тестов. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-window/src/unix/wayland/event_loop.rs` | F4: в ветке `wl_shell` при `running_on_aurora()` начальный `size`/`floating_size` окна = размер наибольшего `wl_output` (обычное окно остаётся `set_toplevel`, не превращается в maximized/fullscreen); qt-запросы до первого `wl_surface.commit()`; xdg-ветка и не-Aurora Linux без изменений. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune/src/platform/text_scale_tests.rs` | F4: тест `aurora_linux_scale_is_two_x_without_os_probe_and_keeps_override_precedence` (14 passed в `platform::text_scale`). | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-dbus/src/connection.rs` | F5: публичный `Connection::connect_peer_address` — SASL `EXTERNAL` + `NEGOTIATE_UNIX_FD` без `org.freedesktop.DBus.Hello` для peer-to-peer D-Bus (обычные bus-соединения не меняются). | появилось — в форке (ветка `aurora`, `baca8d1e`; 2026-12-19) |
| `crates/rune-window/Cargo.toml` | F5: `rune-dbus` как optional-зависимость в фиче `wayland-full`; на не-Wayland/`wayland-core`/других платформах не подключается. | появилось — в форке (ветка `aurora`, `baca8d1e`; 2026-12-19) |
| `crates/rune-window/src/unix/wayland/maliit/{mod.rs,machine.rs,client.rs,tests.rs}` | F5: Maliit IME-мост для Авроры: ленивый поток `rune-maliit-ime` (peer-D-Bus без `Hello`, адрес через `org.maliit.server` или fallback `$XDG_RUNTIME_DIR/maliit-server/dbus-socket`), экспорт `/com/meego/inputmethod/inputcontext` (`com.meego.inputmethod.inputcontext1`), явная машина `Inactive/Active` с `PreeditState`/`PanelState`, `state_information` (cursorRectangle/QRect, hints, hiddenText и т.д.), `commitString`/`updatePreedit`/`keyEvent`/`imInitiatedHide`/`activationLostEvent`/`pluginSettingsLoaded` и остальные callback'и, `activateContext`/`updateWidgetInformation`/`showInputMethod`/`hideInputMethod`/`reset`, reconnect и `Disabled` при обрыве; скрытие сервером (`Hide`) оставляет панель `Hidden` до `reset`/смены purpose, рутинные `Sync` обновляют только `UpdateWidget` без `Show`; 14 unit-тестов (149 passed в `rune-window`). | появилось — в форке (ветка `aurora`, `baca8d1e`; 2026-12-19; Emulator x86_64; hide/tap — `2ce10f6b44`, 2026-12-21, Emulator x86_64 + Device T1) |
| `crates/rune-window/src/unix/wayland/{state.rs,event_loop.rs,mod.rs}` | F5: `aurora` прогревается в `WaylandState::new`; при `aurora && text_input_manager.is_none()` dirty IME-состояние создаёт `MaliitBridge` и шлёт `Sync(Some/None)` только при смене цели/сброса (пустая цель всегда доходит до воркера, чтобы `Active/Hidden` после hide деактивировался при потере фокуса); `drain_maliit` через `extra_fd` `poll_fds` фильтрует по focus/allowed, сбрасывает `maliit_target` после `Disabled` (повторная активация после `ActivationLost`/обрыва) и шлёт `Disabled` при закрытии воркера; `dispatched_events` только при реальной доставке. Обычный Linux/`wayland-core`/не-Aurora не затронуты. | появилось — в форке (ветка `aurora`, `baca8d1e`; 2026-12-19; Emulator x86_64; hide/tap — `2ce10f6b44`, 2026-12-21) |
| `changelog/unreleased/2026-12-21-aurora-maliit-hide-sticky.md` | Changelog Maliit hide/tap. | появилось — в форке (ветка `aurora`, `2ce10f6b44`; 2026-12-21) |
| `crates/rune-host/src/input/host_events/ime.rs`, `crates/rune-runtime/src/runtime/selection/{click.rs,caret.rs}` | Аврора-only возврат клавиатуры тапом: на Авроре тап/клик по редактируемому полю выставляет существующий `edit.field_tap` (включая указатель/мышь), `ime_sync_step_inner` всегда потребляет его на Авроре и при `PlatformIme::Disabled` + `ime_state.is_enabled()` форсирует `reset=true` → `set_ime_allowed(false→true)` → Maliit `reset`+`Show`; чистая политика `aurora_tap_reopens_keyboard`; на не-Авроре `take_field_tap` не вызывается (Windows/Android не затронуты). | появилось — в форке (ветка `aurora`, `2ce10f6b44`; 2026-12-21; Compiled + Tested host, Emulator x86_64, Device T1) |
| `changelog/unreleased/2026-12-19-aurora-maliit-ime.md`, `2026-12-19-rune-dbus-peer-connect.md` | F5: changelog для Maliit-моста и peer-конструктора rune-dbus. | появилось — в форке (ветка `aurora`, `baca8d1e`; 2026-12-19) |
| `changelog/unreleased/2026-12-19-aurora-wl-shell-window.md` | F4: changelog изменений окна/масштаба/qt_surface_extension. | появилось — в форке (ветка `aurora`, `79bcdb16`) |
| `crates/rune-text/src/lib.rs`, `crates/rune-host/src/window/linux/{cpu_frame.rs,handover.rs}` | CPU-only Авроры: `note_outlines_unavailable()` выставляет `OUTLINES=2` для терминального CPU-only окна (`CpuFirst::Only` или `GpuJob::Failed`, включая оба перехода `fail_gpu`), поэтому `FontSmoothing::Slug.support()` = `No` (остальные outline-режимы — `Fallback`) и opencode фоллбэкает Slug на `WindfoilChromium`; GPU-путь и `SlugText` в `rune-cpu-boot` не меняются. Источник поведения — воспроизведённый на эмуляторе `SlugText` (`give_up_surface`). | появилось — 2026-12-20 (Compiled + Tested host; Emulator x86_64; коммит `c9cb91c9`) |
| `crates/rune-host/src/platform/cpu_frames/wayland.rs`, `platform/cpu_frames.rs`, `window/linux/cpu_frame.rs` | Повторный запуск на TrustPhone T1: `WindowWrapper.qml` Авроры использует `redraw` wl-shell-поверхности как ack-configure. Если `wl_shell_surface.configure` пришёл после первого кадра, `RedrawRequested` рисовал неизменённый кадр, `present` получал пустой `Put` и пропускал commit, поэтому `redraw` не приходил, `configureAcked` навсегда оставался `false`, splash не сменялся окном. На Авроре при `wl_shell` без `xdg_wm_base` пустой `present` после первого коммита теперь запрашивает frame callback (`armed`), переприкрепляет уже отрисованный слот и коммитит его с damage 1×1; xdg-shell и остальные композиторы не затронуты. | появилось — 2026-12-20 (Compiled host + Device T1, RPM `f3aad929…`/`4e9caebc…`; коммит `77f537d6`, запушен, пин поднят) |
| `crates/rune-shell/src/aurora_intent.rs`, `aurora_intent_tests.rs`, `lib.rs`, `open_path/freedesktop.rs`, `open_url.rs` | Aurora `OpenURI`: на Linux при `ID=auroraos` `open_path`/`reveal_path`/`open_url` вызывают `ru.omp.RuntimeManager.Intents1.InvokeIntent` (`sa{sv}a{sv}`, `requestData["uri"]`) вместо XDG portal/FileManager1/`xdg-open`; `Reveal` открывает URI каталога (родителя для файла), `open_url` — асинхронно через `portal::spawn`; ошибки логируются, ответ не декодируется (`call_message_with_options`); обычный Linux и другие платформы не меняются. `aurora-docs` 5.2.0 `standard_intents` (2026-12-20): `OpenURI` принимает `uri`, для `file://` проверяет права чтения. С 2026-12-21 (`f3b348d6b6`) для каталогов (`is_dir` или `Reveal`, т.к. reveal файла целится в родительский каталог) URI — `aurora-ru.omp.filemanager:openDirectory?<percent-encoded absolute path>` (штатный `OpenURI`-обработчик `ru.omp.filemanager`, вместо `file://`, который даёт `inode/directory`); открытие файла остаётся `file://`. Схема не описана в `aurora-docs`, подтверждена на TrustPhone T1 (QML filemanager, Emulator T1: `Export logs` открывает Downloads). | появилось — 2026-12-20 (Compiled + Tested host; Emulator x86_64: `InvokeIntent "OpenURI"` с `file:///home/defaultuser/Downloads`, `Operation failed` из-за отсутствия intentresolver; коммит `8059394c`); 2026-12-21 — `openDirectory` для каталогов (`f3b348d6b6`, Compiled + Tested host, Device T1) |
| `changelog/unreleased/2026-12-20-aurora-cpu-only-slug-fallback.md`, `2026-12-20-aurora-openuri-intents.md` | Changelog правок 2026-12-20. | появилось — в форке (ветка `aurora`, `8059394c`/`c9cb91c9`) |

| `crates/rune-host/src/input/host_events/ime.rs`, `ime/events.rs`, `ime/aurora_secure.rs` (новый) | F9: Aurora-only (Linux + `running_on_aurora()`) политика secure-IME: `ImeStepInput.secure_password` разрешает IME для focused editable single-line secure поля с `ImePurpose::Password` и `cursor_area=None`; `ime_sync_step_inner` проверяет политику только при `secure_focus`; `ime_core_with_aurora` перехватывает непустой `Ime::Commit` для такого поля до `TextEdit::ime` и вызывает `RuntimeCore::commit_secure_text` (`Key::Text` + `InputCause::ImeCommit`); `Preedit`, пустой `Commit`, `Select`, multiline secure поля и обычный Linux/другие платформы идут прежним путём. | появилось — 2026-12-20 (Compiled + Tested host; Emulator x86_64 + Device T1; коммит `b23ef826`, запушен, пин поднят) |
| `crates/rune-runtime/src/runtime/input/keys/focused.rs` | F9: cfg `commit_secure_text` расширен на `target_os = "linux"`, чтобы Aurora-путь переиспользовал существующий secure-коммит (`Key::Text` + `InputCause::ImeCommit`); сигнатура/логика/другие платформы не менялись. | появилось — 2026-12-20 (Compiled + Tested host; Emulator x86_64 + Device T1; коммит `b23ef826`) |
| `crates/rune-window/src/unix/wayland/{state.rs,maliit/machine.rs,maliit/tests.rs}` | F9: `MaliitTarget` не получает `ime_cursor_area` для `ImePurpose::Password` (включая stale-курсор предыдущего поля), а `state_information` не публикует `cursorRectangle` для password-цели; клавиатура по-прежнему показывается через `Show`; новый тест `password_target_never_publishes_cursor_rectangle`. | появилось — 2026-12-20 (Compiled + Tested host: `rune-window` 130 passed с `wayland,wayland-dlopen`, `wayland-core` check OK; Emulator x86_64 + Device T1; коммит `b23ef826`) |
| `crates/rune/src/input/host_events/ime_linux_tests.rs`, `ime_win32_tests.rs`, `crates/rune/src/input/host_events_ime_tests.rs` | F9: host-тесты политики/шага `ImeSync` (пароль на Авроре, отказ без политики, отсутствие cursor area даже при заданном `area`, порядок `ime_ops`, переход normal→secure→normal, `clear()`, отказ/возврат purpose), маршрутизации secure-коммита как `ImeCommit` и игнора preedit/пустого commit/не-Aurora/multiline, обычного non-secure поля на Aurora; Windows-тесты дополнены `secure_password: false`. | появилось — 2026-12-20 (Compiled + Tested host: 28 passed в `input::host_events::ime`, 23 passed `secure_text`) |
| `changelog/unreleased/2026-12-20-aurora-secure-ime.md` | F9: changelog Aurora secure-IME политики. | появилось — 2026-12-20 (в форке, коммит `b23ef826`) |

| `crates/rune-host/src/platform/aurora_safe_area.rs`, `aurora_safe_area_tests.rs`, `platform.rs` | Safe area выреза камеры: на Linux при `ID=auroraos` однократно (до первого кадра, `preload` в `Host::from_app`) через dlopen `libdconf.so.1`/`libglib-2.0.so.0`/`libgobject-2.0.so.0` читает `/desktop/sailfish/silica/cutout_area/{height,width,x,y}` (библиотеки держатся в `OnceLock` на процесс), печатает дамп `RUNE_AURORA_SAFE_AREA ... source=dconf|none`, считает `top = max(height + y, 0) / window_scale`; при переопределённом приложением `XDG_CONFIG_HOME` создаёт read-through symlink `$XDG_CONFIG_HOME/dconf/user` → `$HOME/.config/dconf/user`. 4 unit-теста. | появилось — 2026-12-21 (Compiled + Tested host; Emulator x86_64 и Device T1: `height=80` → `safe_area top=80`, кнопка/меню ниже выреза; коммиты `40ebe2d543`/`3ffeb932d9`, запушены, пин поднят) |
| `crates/rune-host/src/window/chrome.rs`, `window/host/init.rs` | Вызов `aurora_safe_area::preload()` до первого кадра и `aurora_safe_area::sync(rt, scale)` в `sync_chrome_with_wm_state` (только Linux+Aurora; обычный Linux/нецелевые платформы не меняются); `RuntimeCore::set_safe_area` получает `[top, 0, 0, 0]` в логических точках окна. | появилось — 2026-12-21 (Compiled + Tested host; Emulator x86_64 + Device T1) |
| `changelog/unreleased/2026-12-21-aurora-cutout-safe-area.md` | Changelog safe area выреза камеры. | появилось — 2026-12-21 (в форке, коммиты `40ebe2d543`/`3ffeb932d9`) |
| `crates/rune-window/src/unix/wayland/maliit/{client.rs,machine.rs,mod.rs,tests.rs}`, `unix/wayland/{state.rs,event_loop.rs,window/state.rs}`, `window.rs`, `backend.rs`, `unix/backend.rs` | Maliit keyboard inset: `updateInputMethodArea(x,y,w,h)` → `InputEvent::Area` → `Effect::KeyboardArea` → `Window::ime_keyboard_inset` (логическая нижняя вставка в точках окна). Область обновляется только у `Active`+`Shown`, дедуплицируется и сбрасывается на `Hide`/деактивации/обрыве/смене цели/потере фокуса (`remove_seat_focus`, `set_qt_visibility`) и при смерти воркера (все окна); `drain_maliit` принимает `Some` только при совпадении `maliit_target`, focus и `ime_allowed`, `None` — всегда; `should_clear_maliit_target` не затирает новую цель при `Disabled` старого окна. `keyboard_inset_from_area` понимает и оконный прямоугольник с `y>0` (эмулятор 5.2.0: `(0,1129,720,471)`), и height-only `(0,0,w,h)` (T1 5.2.2: `(0,0,720,536)`), скрытие `(0,0,0,0)`/`None` → 0. `WindowBackend::ime_keyboard_inset` по умолчанию `0.0`, Wayland/X11-изоляция, без фичи `wayland-full` — `0.0`. 161 unit-тест `rune-window`. | появилось — 2026-12-21 (Compiled + Tested host; Emulator x86_64 + Device T1; коммиты `974933c79f`/`615a9196e5`) |
| `crates/rune-host/src/window/linux/aurora_keyboard.rs`, `window/linux.rs`, `window/host/any_host/turn.rs` | `Host::sync_aurora_keyboard_inset` в `about_to_wait_in_turn` (только Linux + `running_on_aurora()`): читает `Window::ime_keyboard_inset`, санитизирует/клампит, при изменении вызывает `RuntimeCore::animate_keyboard_inset(inset, 0.18, EaseOut)` (снэп при Reduced Motion/0 c, dirty/caret-follow внутри рантайма) и запрашивает redraw; при пропавшем окне сбрасывает в 0 через animate(0.0). Обычный Linux/другие платформы не затронуты. | появилось — 2026-12-21 (Compiled + Tested host; Emulator x86_64 + Device T1; коммит `974933c79f`) |
| `crates/rune-staging/src/owned.rs` | 32-битный ARM: `OwnedBuffer` на native — `#[repr(transparent)]` вокруг `rune_gpu::Buffer` (без `Option`, zero size overhead; `into_inner`/`Deref` учитывают cfg), `Option` и `Drop` с `retire_buffer` — только `wasm32`; снимает падение `const assert!(size_of::<OwnedBuffer>() == size_of::<rune_gpu::Buffer>())` на armv7hl после F8. | появилось — 2026-12-21 (Compiled host/armv7; armv7hl RPM `2.6.6-8` собран/подписан/провалидирован; коммит `1902e4a27c`) |
| `changelog/unreleased/2026-12-21-aurora-maliit-keyboard-inset.md`, `2026-12-21-owned-buffer-armv7-size.md` | Changelog keyboard inset и 32-bit `OwnedBuffer`. | появилось — 2026-12-21 (в форке, `974933c79f`/`615a9196e5`/`1902e4a27c`) |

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

Проверки форка 2026-12-20 (F9, коммит `b23ef826`; Compiled + Tested host):

- `cargo test -p rune --lib input::host_events::ime` — 28 passed, 0 failed
  (включая `aurora_secure_password_step_enables_password_purpose_without_cursor_area`,
  `aurora_secure_single_line_commit_routes_as_ime_commit_and_ignores_preedit`
  (`#[cfg(target_os = "linux")]`), `aurora_secure_multiline_commit_is_not_intercepted`,
  `aurora_plain_field_commit_keeps_ordinary_ime_routing`,
  `aurora_secure_ime_policy_only_allows_aurora_secure_single_line`);
- `cargo test -p rune --lib secure_text` — 23 passed, 0 failed;
- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 130
  passed (включая `password_target_never_publishes_cursor_rectangle`);
  `cargo check -p rune-window --lib --features wayland-core` — OK;
- `cargo check -p rune-host --lib` и `cargo check -p rune-runtime --lib` — OK
  (только существующие предупреждения);
- `cargo clippy -p rune-host -p rune-runtime --lib --message-format=short` и
  `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen
  --message-format=short` — без предупреждений в изменённых файлах F9
  (только существующие warnings);
- `bash scripts/file-size.sh` — errors 0 (`ime_linux_tests.rs` 897,
  `host_events_ime_tests.rs` 883, `state.rs` 776, `machine.rs` 383,
  `maliit/tests.rs` 206); `bash scripts/folder-shape.sh` — errors 0;
  `git diff --check` — чисто. Хост — обычный Linux (`running_on_aurora()=false`),
  Aurora-ветка покрыта явными `ime_core_with_aurora(..., true)` и
  `ImeStepInput.secure_password`; не-Linux cfg (Windows/macOS/wasm) не
  собирались.

Проверка F9 на эмуляторе x86_64 и TrustPhone T1 (2026-12-20, Emulator + Device):

- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop-f9
  AURORA_BUILD_JOBS=12 ./build.sh x86_64` — 5 мин 05 с; бинарник 232 048 480
  байт (sha256 `2bb665cec38d25d3d6d5cb24066355de0eb925a9ec9e4a17c9b4d96b2d41b49d`),
  `opencode-cli` 269 670 576 байт (`ad17f724…`), RPM 221 236 484 байт (sha256
  `cb480edc136659741dfc325879dd5aed1835494ef70ba414ce1aaa238253c4b1`),
  test regular, `rpm-validator -p regular` OK (warning пустой rpath);
  `audb --device emulator package uninstall` + `package install`
  (`installed: true, verified: true`), permissions `Internet;UserDirs`.
- Эмулятор AuroraOS-5.2.0.180 (после перезапуска зависшего `io-error`
  эмулятора): `Settings › Сервер › Добавить сервер › Использовать пароль`
  → тап по полю «Пароль» — Maliit остаётся показанной (фокусная рамка на
  поле), `audb text "secret123"` → 9 bullets, тап Backspace → 8 bullets;
  `app stop` — процесс остановлен.
- `AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-desktop-f9-aarch64
  AURORA_BUILD_JOBS=12 ./build.sh aarch64` — 5 мин 03 с; бинарник 210 311 312
  байт (sha256 `a3f3373b3ec488e800b9f166987b6b87174b5acecead167799e3cfbd3b2df295`),
  `opencode-cli` 263 179 256 байт (`66fcf3d8…`), RPM 215 542 807 байт (sha256
  `c5ab83aef467179b4d343acd23b216eb0a7fdce0ebe4854949fa16bb8e7007a4`),
  test regular, `rpm-validator -p regular` OK.
- TrustPhone T1 (Aurora 5.2.2.140, aarch64, Device): `package uninstall` +
  `package install` (`installed: true, verified: true`), permissions
  `Internet;UserDirs`, локальный сервер `TrustPhoneT1` healthy; тот же
  сценарий `Settings › Сервер › Добавить сервер › Использовать пароль` —
  в поле «Пароль» Maliit остаётся видимой, `audb text "secret123"` → 9
  bullets, Backspace → 8 bullets; `app stop` (приложение остановлено,
  пакет оставлен установленным). Эмулятор оставлен запущенным, пакет
  установлен, приложение остановлено; временные target-каталоги, RPM-сборка
  и скриншоты удалены.

Проверки форка 2026-12-19 (Compiled + Tested, host, F2/F3):

- `cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
- `cargo test -p rune --lib window::dispatch_env_tests` — 7 passed, 1 ignored
  (child-тест `effective_env_child` прошёл);
- `cargo check -p rune-host` — OK (существующие предупреждения);
- `cargo clippy -p rune-host --lib` — новых замечаний в затронутых файлах нет;
- `bash scripts/file-size.sh` — errors 0 (`cpu_first.rs` 799 строк,
  `cpu_first_tests.rs` 997);
- `crates/rune/src/window/win32/handover_tests.rs` обновлён, но Windows-only
  тест не компилировался/не запускался (проверен rustfmt-парсингом);
  нецелевая платформа — вне объёма порта (`AGENTS.md` §1).

Проверки форка 2026-12-19 (F5, коммит `baca8d1e`; Compiled + Tested host):

- `cargo test -p rune-window --lib --features wayland,wayland-dlopen` — 129
  passed (10 тестов Maliit-машины);
- `cargo test -p rune-dbus` — 36 passed;
- `cargo check -p rune-window` (`--features wayland-core`,
  `--features wayland,wayland-dlopen`, без фич, `--features x11`) — OK;
- `cargo clippy -p rune-window --lib --features wayland,wayland-dlopen` — без
  замечаний в `rune-window`;
- `scripts/file-size.sh`, `scripts/folder-shape.sh` — errors 0 (`state.rs`
  770, `event_loop.rs` 773, `maliit/client.rs` 420, `machine.rs` 381,
  `mod.rs` 56, `tests.rs` 197);
- независимое ревью: blocker'ов нет; исправлены major (сброс
  `maliit_target` после `Disabled` от `Hide`/`ActivationLost`) и minor
  (`pluginSettingsLoaded`, `rearm_wakeup` >64 команд, `Disabled` при
  выходе воркера, `requestType`, hints `0x47`/`0x44`, явные состояния
  машины/связи, `dispatched_events`, массив reset-окон, `aurora` вне кадра,
  `.flex_wrap()` второй строки кнопок).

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
  для `.desktop` исторически сверено и добавлено `Permissions=Internet`
  (доступ к файлам/`UserDirs` закрыт в эмуляторной части 2026-12-19 — см.
  `docs/aurora-desktop.md` §5b).

Проверено на эмуляторе (Emulator, 2026-12-20, продолжение, x86_64; код
порта/форка не менялся, использован существующий RPM `cc0f2a3e…` /
установленный бинарник `bda35dda…`):

- внешняя вставка из буфера обмена: `wl_data_source`-probe (mimes
  `text/plain;charset=utf-8`/`text/plain`/`UTF8_STRING`/`text/html`,
  `set_selection(..., 0)`, постоянный источник) → `Edit → Вставить` в
  live-приложении → probe получил `send` для `text/plain;charset=utf-8` и
  `text/html`, в композере появился `external-paste-42` (Maliit видит
  значение); подробности — `docs/aurora-desktop.md` §5f;
- реальный `NativeSurface`: прямой запуск с `--renderer gpu --scene browser
  --zoom 0.5` и `RUNE_TEXT_SCALE=1` (широкий layout, первый кадр до
  GPU-handover) → stderr `the first frame needs the GPU (NativeSurface,
  element ".../browser-surface")`, trace notes
  `cpu_first.needs_gpu=NativeSurface` + mark `cpu_first.needs_gpu` +
  `gpu.window.failed`, затем CPU-кадр (`frame.first.presented` ≈ 264 мс);
- реальный `Effect` воспроизведён 2026-12-20 в release-сборке с compile-time
  `OPENCODE_OFFICE_ENGINE_SOURCE`/`TRUST` и office-engine `0.5.1-11`
  (`--office-check`: `opened: 1 pages, 0 sheets`; UI `microsoft-office` открыл
  `demo.docx`): `Only` → `cpu_first.degraded_paint` без `needs_gpu`,
  `Auto/gpu` → `notes.cpu_first.needs_gpu=Effect`, элемент `office-page-0`
  (`docs/aurora-desktop.md` §5g); штатная release-сборка без source/trust
  движок не видит, egg по-прежнему требует GPU-кадр;
- CPU/память/`wl_shm`: desktop `VmRSS` 149 836 кБ / `Pss` 138 070 кБ,
  `opencode-cli` `VmRSS` 270 516 кБ / `Pss` 262 883 кБ (суммарно RSS
  420 352 кБ / PSS 400 953 кБ), простой 10 с ≈0,1 %/0,6 % CPU; один
  `memfd:rune-frame` 13 500 кБ (720×1600×4×3 слота), заняты 2 из 3
  слотов (`Rss` 9 000 кБ, `Pss` 4 500 кБ);
- второе окно: `File → Новое окно` — второе полноэкранное окно в том же
  процессе (21→28 потоков, `VmRSS` →168 336 кБ, два `memfd:rune-frame`),
  без transient-родителя/позиционирования `wl_shell`;
  `BACKGROUND_VISIBLE`/`set_window_flags` не отправляются (семантика в
  `aurora-docs` 5.2.0 не описана).

Замечания ревью 2026-12-19 (зафиксированы):

- Исправлено (коммит `61754083`): prewarm GPU на Авроре (`warm.rs` →
  `resolve_effective`), `warn_missing_cpu_boot` с Aurora-дефолтом,
  независимость `dispatch_env_tests` от ОС хоста, нормализация
  `AURORA_DESKTOP_TARGET_DIR` в `opencode/packaging/aurora/build.sh`.
- Закрыто 2026-12-20 (Compiled + Tested host): `cpu_first_tests.rs`
  вынесены Aurora-тесты в `cpu_first_aurora_tests.rs` (939 строк),
  `trim_matches` упрощён в `rune-core/src/env.rs` и opencode `dirs.rs`,
  `cfg_attr` в `env.rs` исправлен под `wasm_target_tests`; добавлена
  фоновая очистка legacy-стадий CLI на Авроре (`cli`; 2026-12-21 — `cli/mod.rs`
  + `cli/stage.rs`).
- Нецелевые платформы вне объёма порта (`AGENTS.md` §1): Windows-only
  `win32/handover_tests.rs` не компилировался/не запускался и не является
  блокером; `ElementShader`/`SlugText`/`NativeSurface`/`Effect` проверены в
  реальном UI на эмуляторе (2026-12-20, §5e–§5g; `Effect` — в сборке с
  office-engine); `Permissions=Internet` добавлен и сверен с `aurora-docs`
  5.2.0 (доступ к файлам/`UserDirs` — отдельная задача).

Ограничения спайка/патчей:

- F4 (2026-12-19) закрыл геометрию/масштаб на эмуляторе x86_64: окно
  `opencode-desktop` 720×1600, UI 2×; copy/paste в UI и внешняя вставка
  подтверждены 2026-12-20, второе окно открывается полноэкранным без
  transient-родителя; остаётся проверка на устройстве
  5.1.6/armv7hl/TrustPhone (другой `theme_pixel_ratio`/высота статусбара);
  скриншот на устройстве не снимался (нет `audb-agent`/root SSH,
  `lipstick.saveScreenshot` требует `privileg`), запуск с иконки на
  устройстве не автоматизирован;
- Maliit/экранная клавиатура через D-Bus реализована в форке (`baca8d1e`)
  и проверена на эмуляторе x86_64; на устройстве/armv7hl/5.1.6 и в других
  песочницах не проверялась; `zwp_text_input_v3` на Авроре отсутствует;
- `xdg-popup`/transient/меню (`set_wayland_parent` на `wl_shell` возвращает
  `false`; `wayland_wm_state` — `None`; `set_minimized`/`show_window_menu` —
  no-op);
- `qt_surface_extension`: `set_content_orientation_mask(Portrait)` и
  `update_generic_property("STATUSBAR_VISIBLE", false)` отправляются перед
  первым commit (F4); `BACKGROUND_VISIBLE`/`set_window_flags` не
  отправляются (семантика в `aurora-docs` 5.2.0 не описана); входящий
  `set_generic_property` Rune игнорирует;
- Linux GPU-бэкенд Rune на этой ревизии — прямой Vulkan (wgpu удалён, `gles`
  — no-op), поэтому на Авроре 5.1 без Vulkan используется CPU-рендер
  (`CpuFirst::Only`/F3); UI, требующий GPU-эффектов, на CPU не поддерживается
  — на 2026-12-19 деградируемые причины (кроме `NativeSurface`, а также
  недеградируемые `SlugText`/`OutlineGlyph`) в `CpuFirst::Only` переводятся в
  `PaintDegraded + StayOnCpu` (F2). На 2026-12-20 реальный `ElementShader`
  воспроизведён плагином (`Only`: `cpu_first.degraded_paint`; `auto`:
  `cpu_first.needs_gpu=ElementShader`), реальный `SlugText` воспроизведён и
  закрыт CPU-only фоллбэком (`FontSmoothing::support()` → `No` для Slug,
  opencode рисует `WindfoilChromium`); `NativeSurface` воспроизведён
  2026-12-20 в переходном `render_tier=None` (`--renderer gpu --scene
  browser`, широкий layout); `Effect` воспроизведён 2026-12-20 в
  release-сборке с office-engine `0.5.1-11` (`Only` → `degraded_paint`,
  `Auto/gpu` → `needs_gpu=Effect`, элемент `office-page-0`);
- `Export logs`/reveal на Авроре: на 2026-12-20 `harness-log` и форк Rune
  используют `OpenURI` (`InvokeIntent "OpenURI"`, `requestData["uri"]`) —
  на эмуляторе вызов доходит до RuntimeManager, но в образе 5.2.0.180 нет
  `ru.auroraos.intentresolver`/файлового менеджера (`Operation failed`);
  с 2026-12-21 на каталоги (включая reveal файла → родительский каталог)
  шлётся `aurora-ru.omp.filemanager:openDirectory?<percent-encoded path>`
  (`f3b348d6b6`), на TrustPhone T1 `Export logs` открывает `~/Downloads` в
  файловом менеджере (ZIP виден, ошибки `inode/directory` нет); `OpenURI`
  не умеет «выделить файл», открывается каталог; `rune::reveal_path`
  асинхронный/best-effort — ошибка в логе, не в UI;
- SSH-плагин на Авроре: в пакет встроен OpenSSH 9.9p2 `ssh`
  (`/usr/libexec/ru.lifeteo.opencode/ssh` → `/opt/app/.../libexec/ssh`,
  статические libcrypto/zlib), `process.rs` резолвит bare `ssh` в него на
  Linux+Авроре; проверено на эмуляторе x86_64 и TrustPhone T1 до
  Askpass-диалогов host key и пароля (полный вход/туннель/ControlMaster/
  bootstrap сервера не проверялись — пароль/ключ стенда не использовались);
  `~/.ssh` пользователя в песочнице не whitelisted (ключи/known_hosts из
  домашнего `.ssh` не переживают сессию) — входить по паролю через Askpass
  или `-i` в доступном каталоге (например `~/Documents`);
- форк опубликован: `https://github.com/danilvoe/rune.git`, ветка
  `aurora`, закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8` (F1–F7, F9 + правки 2026-12-20 + фикс `wl_shell configure` + armv7hl + F8/upstream `cec2f02444` + safe area `40ebe2d543`/`3ffeb932d9` + Maliit hide/tap `2ce10f6b44` + keyboard inset `974933c79f`/`615a9196e5` + 32-bit `OwnedBuffer` `1902e4a27c`); Windows-only
  `handover_tests.rs` не компилировался/не запускался — нецелевая платформа,
  вне объёма порта (`AGENTS.md` §1);
- на 2026-12-19 MCP `aurora-docs` был недоступен, затем восстановлен: для
  `.desktop` к тому моменту сверено разрешение `Internet` (сеть;
  `Permissions=Internet`), позже в тот же день добавлены `UserDirs`,
  XDG-пути песочницы и локальный сервер (`opencode-cli` 2.6.3) — см.
  `opencode/docs/aurora-desktop.md` §5b;
  произвольные подкаталоги `~` вне стандартных пользовательских каталогов
  песочницей не открываются; устройство в этой сессии не проверялось.
  С 2026-12-20 armv7hl-реальный desktop собран (§5j `docs/aurora-desktop.md`:
  `terminal/build.rs` + форк `6a3472cc` `rune-media-surface` arm32; RPM без
  CLI; MVK-T2101 был недоступен по сети); целевая платформа — только ОС
  Аврора, нецелевые платформы (Windows/macOS/обычный Linux/wasm/мобильные)
  вне объёма порта (`AGENTS.md` §1).
