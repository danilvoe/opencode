# Упаковка OpenCode (Rune) для ОС Аврора

Каталог содержит RPM-упаковку и скрипт сборки для трёх целей:

- **x86_64** — эмулятор **AuroraOS-5.2.0.180**: реальный
  `opencode-desktop` из `opencode/packages/desktop` (нативная сборка `cargo`,
  профиль `release-quick`, дефолтные фичи, тулчейн `1.99.1`, CPU-only через
  форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`, закреплённая ревизия
  `1902e4a27c03eada3798282dd78f4b902d76a6d8`) с `Permissions=Internet;UserDirs`,
  встроенным `opencode-cli` 2.6.6 (локальный сервер), встроенным клиентом
  OpenSSH 9.9p2 `ssh` (`/usr/libexec/ru.lifeteo.opencode/ssh`, для SSH-плагина
  в песочнице firejail), XDG-путями в
  whitelisted-каталогах песочницы `~/.local/share/ru.lifeteo/opencode`,
  `~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode`;
  в форке Rune (ветка `aurora`, 2026-12-20: `8059394c`/`c9cb91c9`) добавлены
  Aurora `OpenURI`-интенты (`open_path`/`reveal_path`/`open_url`; с
  2026-12-21 `f3b348d6b6` каталоги открываются через
  `aurora-ru.omp.filemanager:openDirectory?...`), CPU-only
  Slug-фоллбэк, safe area выреза камеры через dconf (`40ebe2d543`/`3ffeb932d9`, 2026-12-21), а также Maliit IME через peer-D-Bus (`crates/rune-dbus`,
  `crates/rune-window/.../maliit`, `baca8d1e`, 2026-12-19; скрытие жестом
  остаётся скрытым до reset/смены purpose и возврат тапом по полю —
  `2ce10f6b44`, 2026-12-21), а также keyboard inset Maliit
  (`974933c79f`/`615a9196e5`, 2026-12-21) — клавиатура
  Авроры работает при `ID=auroraos` и отсутствии `zwp_text_input_manager_v3`
  (на эмуляторе проверены показ/скрытие, ввод, Backspace; `keyboard_inset`
  поднимает композер/поля над клавиатурой на эмуляторе x86_64 и TrustPhone
  T1); 32-битный `OwnedBuffer` (`1902e4a27c`, 2026-12-21) вернул сборку
  armv7hl. Форк подключается
  config-патчем Cargo в игнорируемом
  `.aurora-build/`, без правки `packages/desktop/Cargo.toml` и `Cargo.lock`;
- **aarch64** — устройства Aurora 5.2 (**TrustPhone T1, Aurora 5.2.2.140**):
  тот же реальный `opencode-desktop` через `cross` и образ
  `opencode-aurora-aarch64` (`Cross.toml`, `Dockerfile.aarch64`, Ubuntu 22.04 +
  GCC 12 aarch64, glibc 2.35), встроенный `opencode-cli` 2.6.6 для
  `linux-arm64` (по умолчанию собирается из локального форка через
  `build-cli.sh`; официальный бинарник — только явно `AURORA_CLI_FETCH=1`);
  на устройстве
  `$HOME`/app data смонтированы `noexec` + IMA appraisal, поэтому
  `sidecar/cli/` на Авроре запускает подписанный bundled CLI из
  `/opt/app/.../libexec` напрямую без staged-копии (проверено на T1, см.
  `docs/aurora-desktop.md`
  §5h); старые staged-копии CLI, созданные прежней версией, на Авроре сами
  не подчищаются (`staged_binary=None`) — учитывать при обновлении;
- **armv7hl** — реальные устройства Aurora 5.1/5.2 с 32-битным userspace:
  тот же реальный `opencode-desktop` через `cross` и образ
  `opencode-aurora-armv7hl` (`Dockerfile.armv7hl`, Ubuntu 22.04 + GCC 12
  armhf, glibc 2.35), без встроенного `opencode-cli` (Bun CLI для armv7hl не
  собирается — приложение работает с внешним сервером). Ранее здесь
  собирался MVP-крейт `opencode/aurora` (исторический спайк, на MVK-T2101
  проверен 2026-12-18); реальный desktop для armv7hl собран 2026-12-20
  (§5j `docs/aurora-desktop.md`).

Подробный отчёт по реальному `opencode-desktop` на эмуляторе и TrustPhone
T1 — [`docs/aurora-desktop.md`](../../docs/aurora-desktop.md).

Состав:

```
packaging/aurora/
  build.sh                                сборка бинарника → RPM (PSDK) → подпись → валидация → (audb)
  build-cli.sh                            локальная сборка opencode-cli из форка (Bun 1.4.4, кэш по версии+исходникам)
  README.md                               этот файл
  Cross.toml, Dockerfile.aarch64          cross-сборка opencode-desktop для aarch64 (образ opencode-aurora-aarch64)
  Dockerfile.armv7hl                      cross-сборка opencode-desktop для armv7hl (образ opencode-aurora-armv7hl)
  Dockerfile.ssh                          сборка встроенного OpenSSH 9.9p2 ssh (образ opencode-aurora-ssh-<arch>)
  rpm/ru.lifeteo.opencode.spec            spec пакета ru.lifeteo.opencode 2.6.6-9
  rpm/ru.lifeteo.opencode.desktop         .desktop приложения
  rpm/icons/{86x86,108x108,128x128,172x172}/ru.lifeteo.opencode.png
  .aurora-build/                          генерируется при сборке x86_64/aarch64/armv7hl (в git не коммитится)
```

При сборке в игнорируемом `.aurora-build/` создаются
`cargo-aurora-desktop.toml` (config для Cargo) и копия upstream-файла
`packages/desktop/Cargo.lock` в `.aurora-build/Cargo.lock`. При
aarch64/armv7hl-сборке эти же файлы монтируются в контейнер `cross` по тому
же пути (`volumes` в `Cross.toml`); туда же монтируется кэш Zig/Ghostty
(`GHOSTTY_VT_CACHE_DIR`).

Кросс-сборка armv7hl — `Cross.toml` и `Dockerfile.armv7hl` в этом каталоге
(Ubuntu 22.04 + GCC 12 armhf, glibc 2.35 — не новее 2.38 на устройстве,
добавлен `git` для загрузки git-зависимости форка, `libatomic1-armhf-cross`).

Артефакты сборки (`bin/`, `.rpmbuild/`, `.rpmtmp/`, `.aurora-build/`,
`aurora/target*/`) в git не коммитятся.

Версионирование RPM: `Version` в spec — продуктовая версия апстрима из
`opencode/package.json` (сейчас `2.6.6`), `Release` — вручную задаваемый номер
сборки порта в рамках этой версии (целое `1, 2, 3…`, сейчас `9`): на новую
сборку он увеличивается на 1, при смене `Version` сбрасывается в `1`.
`build.sh` читает `Version`/`Release` из spec, сверяет `Version` с
`opencode/package.json` (а для x86_64/aarch64 также с
`packages/cli/package.json`) и ожидает файл
`ru.lifeteo.opencode-<Version>-<Release>.<arch>.rpm`. APM не переустанавливает
пакет с тем же NEVR (имя/версия/релиз), поэтому для переустановки сборки нужно
поднять `Release` или предварительно удалить пакет. В датированных исторических
отчётах ниже, а также в `AURORA_HISTORY.md` и `docs/aurora-desktop.md`,
сохранены тогдашние имена `0.1.0-1`.

Ванильный апстрим `anomalyco/opencode` синхронизируется в `avrora` только по
релизным тегам `vX.Y.Z` (не из `dev`/`main`/`beta`); версия тега, `package.json`,
`Version` в spec и `AURORA_CLI_VERSION` должны совпадать (правило — корневой
`AGENTS.md` §6).

## Требования

- Docker нужен для всех архитектур (включая `x86_64`): из `Dockerfile.ssh`
  собирается встроенный `ssh` (`opencode-aurora-ssh-<arch>`, кэшируется;
  пересборка — `AURORA_SSH_REBUILD=1` или если `Dockerfile.ssh` новее образа).
- Rust-тулчейн `1.99.1` (`opencode/packages/desktop/rust-toolchain.toml` —
  для реального `opencode-desktop`; `opencode/aurora/rust-toolchain.toml` —
  для MVP-крейта) и `cargo`/`rustc`.
- Форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`,
  закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8` (локальный клон не обязателен; нужен
  доступ к GitHub/cargo-кэшу форка):
  - для `x86_64` и `aarch64` 23 прямые git-зависимости Rune (включая
    `rune-kit-core` и `rune-theme-opencode`) перенаправляются на форк через
    `[patch."https://github.com/anomalyco/rune"]` в сгенерированном
    config-файле (`{ git = URL, rev = REV }`);
  - для `armv7hl` реальный `opencode-desktop` подключает форк тем же
    config-патчем, что x86_64/aarch64 (исторический MVP-крейт `opencode/aurora`
    зависит от форка git-зависимостью в своих `Cargo.toml`/`Cargo.lock`).
- Для `x86_64`: свободное место под target-каталог (~3,4 ГБ для холодной
  сборки; при нехватке места на диске домашнего каталога задайте
  `AURORA_DESKTOP_TARGET_DIR` на внешний каталог). Внешняя зависимость
  `crates/terminal/build.rs` при холодном кэше скачивает Zig 0.17 и Ghostty
  для `libghostty-vt.a` (кэш `~/.cache/seer/ghostty-vt`). Холодная сборка в
  сессии 2026-12-19 заняла 8 мин 03 с (16 CPU, `AURORA_BUILD_JOBS=8`), после
  перехода на git-пин форка пересборка — 5 мин 56 с.
- Для `aarch64`: `cross` 0.2.5+, Docker и rustup-target
  `aarch64-unknown-linux-gnu` для тулчейна `1.99.1`
  (`rustup target add aarch64-unknown-linux-gnu --toolchain 1.99.1`); образ
  `opencode-aurora-aarch64` собирается из `Dockerfile.aarch64`, если его нет
  (`docker build -f Dockerfile.aarch64 -t opencode-aurora-aarch64 rpm`).
  Переиспользуется кэш Zig/Ghostty (`AURORA_GHOSTTY_CACHE_DIR`, по умолчанию
  `~/.cache/seer/ghostty-vt`); для холодной `cross`-сборки нужен target
  ~3,4 ГБ (удобно вынести `AURORA_DESKTOP_TARGET_DIR` в `/tmp`). В контейнере
  `cross` HOME=`/`, поэтому кэш явно монтируется; линкер для aarch64 —
  `aarch64-linux-gnu-gcc-12` (обход `link-order-linux.sh`, который в
  контейнере брал бы хостовый `cc`). Холодная сборка 2026-12-20 — 4 мин 53 с
  (16 CPU, `-j12`).
- Для `x86_64` и `aarch64` встроенный `opencode-cli` 2.6.6 (x86_64 ~270 МБ,
  aarch64 ~263 МБ, Bun single-file) по умолчанию собирается локально из
  исходников форка: нужен **Bun 1.4.4** (`packageManager` корневого
  `package.json`; путь к бинарю можно задать `BUN_BIN`) и доступ в сеть для
  первой `bun install --frozen-lockfile` в `opencode/` (lockfile не меняется).
  `build.sh` вызывает `build-cli.sh <arch> .aurora-build/opencode-cli-<arch>`
  (кэш по версии и состоянию исходников). Исключения: готовый каталог в
  `AURORA_CLI_DIR` (высший приоритет) или явная загрузка официального
  бинарника `AURORA_CLI_FETCH=1` (тогда нужны `node` 18+ и доступ к npm для
  `packages/desktop/scripts/fetch-cli.mjs`, версионный кэш в том же каталоге).
  В RPM попадают `opencode-cli` и файл версии. Хостовый `strip` (binutils 2.41)
  не понимает AArch64 — для aarch64 десктоп стрипается
  `aarch64-linux-gnu-strip` из образа; CLI не стрипается.
- Для `armv7hl`: `cross` 0.2.5+, Docker и rustup-target
  `armv7-unknown-linux-gnueabihf` для тулчейна `1.99.1`
  (`rustup target add armv7-unknown-linux-gnueabihf --toolchain 1.99.1`);
  образ `opencode-aurora-armv7hl` собирается из `Dockerfile.armv7hl`, если
  его нет. Нужны доступ к GitHub/cargo-кэшу форка, кэш Zig/Ghostty
  (`AURORA_GHOSTTY_CACHE_DIR`; `libghostty-vt.a` для armv7hl собирается при
  первой сборке) и target ~3,4 ГБ. `opencode-cli` для armv7hl не нужен и не
  собирается.
- Platform SDK Авроры: `rpmbuild`, `rpmsign-external`, `rpm-validator`
  (по умолчанию `$HOME/AuroraPlatformSDK/sdks/aurora_psdk`, переопределяется `PSDK_DIR`).
  Хостовый `rpmbuild` (ALT) не используется: он пишет заголовок, несовместимый
  с RPM 4.16 из PSDK и устройством.
- Ключ и сертификат подписи: по умолчанию тестовые `regular` —
  `$HOME/AuroraProject/regular_key.pem` и `regular_cert.pem`
  (`AURORA_KEY`, `AURORA_CERT`). Они подходят для эмулятора и `rpm-validator`,
  но на MVK-T2101 (Aurora 5.1.6.110) Key ID тестового `regular` отозван
  (`/etc/keys/packages/revocation.conf`), поэтому для установки на него нужен
  developer-сертификат (`~/AuroraProject/sign/lifteo-csr-cert.pem` и
  `key.pem`, пароль зашифрованного ключа — через `KEY_PASSPHRASE`).
  Содержимое ключей не печатается и в репозиторий не попадает.
- Для установки/запуска: `audb` (`cargo install audb-client --version 0.4.2 --locked`),
  выбранное устройство (`AURORA_DEVICE`, по умолчанию `emulator`, для планшета
  `mvk` или адрес в конфиге `audb`).

## Локальная сборка `opencode-cli`

`build-cli.sh <x86_64|aarch64> <dest-dir>` собирает headless CLI из текущих
исходников форка (работает из любого cwd, корень `opencode/` определяет от
своего пути) и вызывается `build.sh` для `x86_64`/`aarch64`:

```sh
./packaging/aurora/build-cli.sh x86_64 /tmp/opencode-cli-x64
./packaging/aurora/build-cli.sh aarch64 /tmp/opencode-cli-arm64
```

- Перед сборкой проверяет `bun --version` = `1.4.4` (версия из
  `packageManager` корневого `package.json`; при необходимости
  `BUN_BIN=/путь/к/bun`), выполняет `bun install --frozen-lockfile` в
  `opencode/` (lockfile не меняется; первая установка требует сеть), затем в
  `packages/cli` запускает с `OPENCODE_VERSION=<версия из opencode/package.json>`,
  `OPENCODE_CHANNEL=latest` и `OPENCODE_TARGET=linux-x64-baseline` (x86_64)
  или `linux-arm64` (aarch64): `bun run script/build.ts --skip-web-ui`.
- Ожидаемый артефакт:
  `packages/cli/dist/cli-linux-x64-baseline/bin/opencode` или
  `packages/cli/dist/cli-linux-arm64/bin/opencode`; результат кладётся в
  `<dest-dir>/opencode-cli` (0755), `<dest-dir>/opencode-cli.version` и
  `<dest-dir>/opencode-cli.source` (ключ состояния: версия, архитектура,
  target, `git rev HEAD`, dirty-признак и sha256 diff/неотслеживаемых файлов).
- Кэш: если в `<dest-dir>` уже есть непустой исполняемый `opencode-cli`,
  `opencode-cli.version` совпадает с версией, а `opencode-cli.source` равен
  текущему ключу — сборка пропускается (`cache hit`). Любая правка исходников,
  даже без коммита, меняет dirty-хеш и вызывает пересборку; при ошибке
  имеющийся `<dest-dir>` не затирается (копирование атомарное через временные
  файлы после успешной проверки артефакта).
- Проверки результата: ELF64 нужной архитектуры (`readelf -h`, для aarch64 —
  интерпретатор `/lib/ld-linux-aarch64.so.1`), `GLIBC <= 2.38`
  (`readelf --version-info`), для x86_64 — запуск `<binary> --version` и
  проверка `opencode v<версия>`. Для aarch64 запуск на x86_64-хосте
  невозможен: ELF/GLIBC проверяются, версия берётся из `OPENCODE_VERSION`.
- `--skip-web-ui` даёт **headless CLI без встроенного web UI** для внешнего
  браузера; локальному серверу Rune-десктопа web UI не нужен.
- `build.sh` по умолчанию использует `build-cli.sh` (кэш в
  `.aurora-build/opencode-cli-<arch>`); `AURORA_CLI_DIR` — готовый каталог с
  `opencode-cli`/`opencode-cli.version` (высший приоритет, без пересборки);
  `AURORA_CLI_FETCH=1` — явный режим загрузки официального CLI через
  `packages/desktop/scripts/fetch-cli.mjs` (с версионным кэшем в том же
  каталоге; артефакт fetch не содержит `opencode-cli.source` и не смешивается
  с локальным кэшем по состоянию исходников). Без явного `AURORA_CLI_FETCH=1`
  молчаливой подмены на официальный бинарник нет: если локальная сборка
  невозможна (например, нет Bun 1.4.4), `build.sh` завершается ошибкой с
  подсказкой про `BUN_BIN`/`AURORA_CLI_DIR`/`AURORA_CLI_FETCH=1`.

## Сборка

```sh
cd packaging/aurora
./build.sh            # x86_64, эмулятор: реальный opencode-desktop (по умолчанию)
./build.sh aarch64    # aarch64, TrustPhone T1/Aurora 5.2: реальный opencode-desktop (cross)
./build.sh armv7hl    # armv7hl, устройства Aurora 5.1/5.2: реальный opencode-desktop (cross, без CLI)
```

Шаги `build.sh`:

1. Проверяет `cargo`/`rustc`, инструменты PSDK и (при подписи) наличие
   ключа/сертификата; Docker — для всех архитектур (для `aarch64`/`armv7hl`
   также `cross`; `docker build`/strip и сборка встроенного `ssh` из
   `Dockerfile.ssh`); при отсутствии образа `opencode-aurora-aarch64`
   собирает его из `Dockerfile.aarch64`, а `opencode-aurora-armv7hl` — из
   `Dockerfile.armv7hl`.
2. Собирает бинарник:
   - `x86_64` — реальный `opencode-desktop` из `packages/desktop` (дефолтные
     фичи, профиль `release-quick`, тулчейн `1.99.1`):
     - проверяет `packages/desktop/Cargo.toml` и `packages/desktop/Cargo.lock`;
     - создаёт `.aurora-build/cargo-aurora-desktop.toml` с секциями
       `[resolver] lockfile-path = ".aurora-build/Cargo.lock"` и
       `[patch."https://github.com/anomalyco/rune"]` с `git = https://github.com/danilvoe/rune.git`,
       `rev = 1902e4a27c03eada3798282dd78f4b902d76a6d8` для 23 прямых git-зависимостей Rune (включая
       `rune-kit-core` и `rune-theme-opencode`) и копирует upstream
       `Cargo.lock` в `.aurora-build/Cargo.lock`;
     - из рабочей директории `packages/desktop` запускает
       `cargo --config <config> build -p opencode-desktop --profile release-quick`
       с `RUSTFLAGS="-C link-arg=-Wl,--export-dynamic"` (экспорт `main` для
       `silica-qt5`/`rpm-validator`), `CARGO_TARGET_DIR=$AURORA_DESKTOP_TARGET_DIR`
       (по умолчанию `opencode/aurora/target-desktop`) и
       `CARGO_BUILD_JOBS=$AURORA_BUILD_JOBS` (по умолчанию 8), без
       `--locked`; `packages/desktop/Cargo.toml` и `Cargo.lock` не меняются;
     - артефакт — `<target>/release-quick/opencode-desktop`;
   - `aarch64` — тот же реальный `opencode-desktop` через `cross`
     (`CROSS_CONFIG=Cross.toml`, `CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc-12`,
     `AURORA_BUILD_DIR`/`GHOSTTY_VT_CACHE_DIR` в volumes, `--config <config>`
     внутри контейнера); артефакт —
     `<target>/aarch64-unknown-linux-gnu/release-quick/opencode-desktop`;
   - `armv7hl` — тот же реальный `opencode-desktop` через `cross`
     (`CROSS_CONFIG=Cross.toml`, `CARGO_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_LINKER=arm-linux-gnueabihf-gcc-12`,
     `AURORA_BUILD_DIR`/`GHOSTTY_VT_CACHE_DIR` в volumes, `--config <config>`);
     артефакт — `<target>/armv7-unknown-linux-gnueabihf/release-quick/opencode-desktop`.
3. Копирует бинарник в `packaging/aurora/bin/<arch>/ru.lifeteo.opencode`.
3a. Для `x86_64`/`aarch64` получает `opencode-cli` 2.6.6: `AURORA_CLI_DIR`
   (высший приоритет) → `AURORA_CLI_FETCH=1` (официальный `fetch-cli.mjs`,
   версионный кэш) → по умолчанию `build-cli.sh "$ARCH"
   "$AURORA_BUILD_DIR/opencode-cli-$ARCH"` (локальная сборка из форка, кэш по
   версии + состоянию исходников); копирует его в
   `bin/<arch>/opencode-cli`, а версию — в `bin/<arch>/opencode-cli.version`.
4. Проверяет ELF: `file`, `readelf -d` (`NEEDED`), `readelf --version-info`
   (максимум `GLIBC_*` ≤ 2.38, `GLIBCXX_*` ≤ 3.4.30 — если `GLIBCXX`
   вообще требуется), экспорт символа `main`; для `armv7hl` дополнительно
   `ELF32`, `Machine: ARM`, `Version5 EABI`, `hard-float ABI` и интерпретатор
   `/lib/ld-linux-armhf.so.3`; для `aarch64` — `ELF64`, `Machine: AArch64`,
   интерпретатор `/lib/ld-linux-aarch64.so.1`. Для `x86_64`/`aarch64` также
   проверяется встроенный `opencode-cli` (`GLIBC <= 2.38`, для aarch64 —
   `ELF64`/`AArch64`/интерпретатор; `--version` запускается только на
   x86_64-хосте) и десктоп стрипается (`strip`/`aarch64-linux-gnu-strip`),
   `opencode-cli` не стрипается; для armv7hl десктоп стрипается
   `arm-linux-gnueabihf-strip` из образа, `opencode-cli` в пакет не входит.
4a. Собирает/извлекает встроенный OpenSSH 9.9p2 `ssh` (`Dockerfile.ssh`,
   образ `opencode-aurora-ssh-<arch>`; пересборка при `AURORA_SSH_REBUILD=1`
   или если `Dockerfile.ssh` новее) в `bin/<arch>/ssh` и проверяет его ELF,
   `NEEDED` (без динамических libcrypto/libssl/libz/libstdc++), `GLIBC`,
   отсутствие RPATH/RUNPATH, `ssh -V` на x86_64.
5. Собирает RPM инструментом `rpmbuild` из Platform SDK (не хостовым) с
   `LD_LIBRARY_PATH`, `RPM_CONFIGDIR`, `_topdir`, `_tmpdir`, `aurora_root`,
   `--target "$ARCH"`, `_binary_payload w19T0.zstdio`: payload сжимается
   zstd-19 вместо штатного gzip -9; rpm 4.16.1.3 из PSDK и на устройстве
   (5.1.6 armv7hl: `ldd /usr/bin/rpm2cpio` показывает `librpmio`/`libzstd`,
   `/usr/bin/zstd` отсутствует) читает и распаковывает его без запуска CLI
   zstd. На бинарниках Release 8 armv7hl RPM уменьшился с 93 532 277 до
   69 684 359 байт (подписанный `test regular`, −25,5%);
   `rpm-validator -p regular` — OK. Результат:
   `packaging/aurora/.rpmbuild/RPMS/<arch>/ru.lifeteo.opencode-2.6.6-9.<arch>.rpm`.
   Для всех архитектур `__strip` заменён на `/bin/true` (десктоп уже stripped
   выше, Bun CLI не стрипается).
6. Подписывает `rpmsign-external sign --key ... --cert ...` с `OPENSSL_CONF`/
   `OPENSSL_ENGINES` из PSDK и печатает `rpmsign-external dump`.
7. Валидирует `rpm-validator -p regular` (обязательно для уровней
   RPM/Emulator/Device, см. корневой `AGENTS.md` §6–§7; код `0`/`2` — OK).
   Минимальный гейт финальной сдачи — сборка и валидация RPM на **aarch64**
   и **armv7hl**, даже без подключённого устройства.

### Флаги и переменные окружения

| Переменная | По умолчанию | Действие |
|---|---|---|
| `PSDK_DIR` | `$HOME/AuroraPlatformSDK/sdks/aurora_psdk` | Platform SDK с `rpmbuild`/`rpmsign-external`/`rpm-validator` |
| `AURORA_KEY` | `$HOME/AuroraProject/regular_key.pem` | ключ подписи (PEM), не коммитить |
| `AURORA_CERT` | `$HOME/AuroraProject/regular_cert.pem` | сертификат подписи (PEM), не коммитить |
| `AURORA_SIGN=0` | `1` | отключить подпись |
| `AURORA_VALIDATE=0` | `1` | отключить `rpm-validator -p regular` (только локальная отладка spec/ELF; не для сборки, заявляемой как RPM/Emulator/Device) |
| `AURORA_INSTALL=1` | `0` | `audb --device "$AURORA_DEVICE" package install <rpm>` |
| `AURORA_RUN=1` | `0` | `audb --device "$AURORA_DEVICE" app stop` + `app launch ru.lifeteo.opencode` |
| `AURORA_DEVICE` | `emulator` | устройство в конфиге `audb` (например `mvk`/`phone`) |
| `AURORA_DESKTOP_TARGET_DIR` | `opencode/aurora/target-desktop` (x86_64), `opencode/aurora/target-cross-aarch64` (aarch64), `opencode/aurora/target-cross-armv7hl` (armv7hl) | target-каталог `opencode-desktop`; относительный путь нормализуется от корня `opencode/`, можно задать внешний каталог при нехватке места |
| `AURORA_BUILD_JOBS` | `8` | число параллельных задач `cargo` (`CARGO_BUILD_JOBS`) |
| `AURORA_RUNE_FORK_URL` | `https://github.com/danilvoe/rune.git` | URL форка Rune для config-патча x86_64/aarch64/armv7hl |
| `AURORA_RUNE_FORK_REV` | `f3b348d6…` | закреплённая ревизия ветки `aurora` форка Rune |
| `AURORA_SSH_REBUILD` | `0` | пересобрать Docker-образ встроенного `ssh` `opencode-aurora-ssh-<arch>` (`Dockerfile.ssh`), даже если он есть и новее Dockerfile |
| `AURORA_CLI_VERSION` | версия из `packages/cli/package.json` (`2.6.6`) | версия встраиваемого `opencode-cli` (x86_64/aarch64); override допустим только равный версии продукта/`Version` RPM, иначе сборка останавливается |
| `AURORA_CLI_DIR` | `$AURORA_BUILD_DIR/opencode-cli-<arch>` | готовый каталог с `opencode-cli`/`opencode-cli.version` нужной архитектуры (опционально, высший приоритет; иначе локальная сборка из форка через `build-cli.sh`, либо `AURORA_CLI_FETCH=1`) |
| `AURORA_CLI_FETCH` | `0` | `=1` — явно скачать официальный `opencode-cli` через `packages/desktop/scripts/fetch-cli.mjs` (нужны `node` 18+ и npm) вместо локальной сборки; действует версионный кэш каталога |
| `BUN_BIN` | `bun` из `PATH` | путь к бинарю Bun 1.4.4 для локальной сборки `opencode-cli` (`build-cli.sh`); каталог бинаря добавляется в `PATH` |
| `AURORA_GHOSTTY_CACHE_DIR` | `$HOME/.cache/seer/ghostty-vt` | кэш Zig/Ghostty для aarch64/armv7hl `cross` (монтируется в контейнер) |
| `AURORA_AARCH64_CROSS_IMAGE` | `opencode-aurora-aarch64` | Docker-образ `cross` для aarch64 (из `Dockerfile.aarch64`) |
| `AURORA_ARMV7HL_CROSS_IMAGE` | `opencode-aurora-armv7hl` | Docker-образ `cross` для armv7hl (из `Dockerfile.armv7hl`) |

Для office-просмотра (офисных документов) x86_64-сборку можно выполнить с
compile-time переменными Cargo
`OPENCODE_OFFICE_ENGINE_SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`
и `OPENCODE_OFFICE_ENGINE_TRUST=sha256:<sha256-архива-linux-x64>` (передаются
в окружении `build.sh`; по умолчанию не заданы, release-сборка без них движок
не загружает). Проверено 2026-12-20 с office-engine `0.5.1-11` — см.
`docs/aurora-desktop.md` §5g и `AURORA_HISTORY.md`.

Полный цикл для эмулятора:

```sh
cd packaging/aurora
AURORA_INSTALL=1 AURORA_RUN=1 ./build.sh
```

Полный цикл для планшета MVK-T2101 (Aurora 5.1.6.110, `armv7hl`): собрать
RPM, подписать developer-сертификатом (`AURORA_KEY`/`AURORA_CERT` или вручную
`rpmsign-external sign` с `KEY_PASSPHRASE`) и установить/запустить:

```sh
AURORA_DEVICE=mvk AURORA_INSTALL=1 AURORA_RUN=1 ./build.sh armv7hl
```

Только проверка RPM без эмулятора:

```sh
./build.sh
```

Без подписи (локальная проверка spec/ELF):

```sh
AURORA_SIGN=0 AURORA_VALIDATE=0 ./build.sh
```

## Установка, запуск и проверка в эмуляторе

```sh
audb --device emulator package install packaging/aurora/.rpmbuild/RPMS/x86_64/ru.lifeteo.opencode-2.6.6-9.x86_64.rpm
audb --device emulator app launch ru.lifeteo.opencode
audb --device emulator logs -n 200      # stderr/stdout приложения в journald
# или живой хвост по root SSH: ssh -p 2223 -i ~/AuroraOS/vmshare/ssh/private_keys/sdk root@localhost 'journalctl -f'
```

На эмуляторе AuroraOS-5.2.0.180 нет `journalctl --namespace=apps` (namespace
появился с 5.2.1) — используйте обычный журнал.

Для x86_64-сборки это реальный `opencode-desktop`: окно открывается как через
`audb app launch` (RuntimeManager/firejail), так и тапом по иконке Home-экрана.
В пакет входит локальный сервер `opencode-cli` 2.6.6:
`/usr/libexec/ru.lifeteo.opencode/opencode-cli` (APM:
`/opt/app/ru.lifeteo.opencode/<ver>/libexec/opencode-cli`) и
`/usr/share/ru.lifeteo.opencode/opencode-cli.version` (APM:
`.../data/opencode-cli.version`); desktop запускает его в песочнице, порт
`127.0.0.1:49374`, `service.json` —
`~/.local/share/ru.lifeteo/opencode/state/opencode/service.json`. XDG-корни
на Авроре направлены в `~/.local/share/ru.lifeteo/opencode`,
`~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode` (whitelisted
Sailjail), а `Permissions=Internet;UserDirs` открывает сеть и стандартные
пользовательские каталоги (`~/Documents`, `~/Downloads`, `~/Public` и др.;
произвольные подкаталоги `~` — нет). Без `RUNE_CPU_FIRST` на Авроре Rune сам
выбирает CPU-only (F3), в журнале нет `rune: no GPU`/`needs the GPU`, в
картах процесса нет `libvulkan`/`libEGL`/`libGLES`.
Для всех архитектур в пакет входит клиент OpenSSH 9.9p2
`/usr/libexec/ru.lifeteo.opencode/ssh` (APM:
`/opt/app/ru.lifeteo.opencode/<ver>/libexec/ssh`, статические libcrypto/zlib,
NEEDED только libc/ld-linux): `process.rs` на Linux+Авроре резолвит bare
`ssh` SSH-плагина в этот файл (системный `/usr/bin/ssh` скрыт
`firejail --private-bin=<пакет>`); на эмуляторе и T1 плагин доходит до
Askpass-диалогов host key/пароля. `OpenURI` каталогов (включая `reveal`
файла → родительский каталог) идёт через
`aurora-ru.omp.filemanager:openDirectory?<percent-encoded path>`, поэтому
`Export logs` на T1 открывает `~/Downloads` в файловом менеджере (без
ошибки `inode/directory`).

Для armv7hl это реальный `opencode-desktop` без `opencode-cli`: в журнале нет
`rune: no GPU`/`needs the GPU`/`RUNE_AURORA_MVP_*`, локальный сервер не
запускается (экран «Сервер OpenCode не найден» или подключение к внешнему
серверу); маркеры MVP-крейта `RUNE_AURORA_MVP_*` относятся только к
историческому `opencode/aurora`.

Установка через APM кладёт пакет в `/opt/app/ru.lifeteo.opencode/<version>-<release>/`
(например, `2.6.6-9`);
`rpm -q` пакет не увидит. Отдельно проверяется запуск с иконки
(лончер/сплэш), а не только через `audb`.

### TrustPhone T1 (Aurora 5.2.2.140, aarch64) — Device, 2026-12-20

```sh
AURORA_DESKTOP_TARGET_DIR=/tmp/aurora-target-aarch64 \
AURORA_CLI_DIR=/tmp/opencode-cli-arm64 AURORA_GHOSTTY_CACHE_DIR=$HOME/.cache/seer/ghostty-vt \
AURORA_BUILD_JOBS=12 ./build.sh aarch64
audb --device phone package install \
  packaging/aurora/.rpmbuild/RPMS/aarch64/ru.lifeteo.opencode-2.6.3-1.aarch64.rpm
# неинтерактивный вариант выдачи прав (подавляет диалог разрешений;
# при первом запуске без него app launch показывает диалог «Разрешить»)
audb --device phone permission grant ru.lifeteo.opencode --all-requested --disable-prompt
audb --device phone app launch ru.lifeteo.opencode
```

На T1 подтверждено: RPM с тестовым regular принят APM (`installed: true,
verified: true`), sha256 установленных бинарников совпали; первый запуск
(без предварительного `permission grant`) показал диалог разрешений, после
«Разрешить» `granted=["Internet","UserDirs"]` (в рецепте выше `permission
grant` — неинтерактивный вариант для повторных запусков);
окно 720×1600/UI 2×/без статусбара, тач, in-window меню, второе окно; Maliit
IME (показ/скрытие по фокусу, `audb text`, Backspace); XDG-пути/`UserDirs` в
песочнице и локальный сервер `opencode-cli` healthy (`/api/info`,
`/api/plugin` 200, `/api/project`), проекты сохраняются после перезапуска;
clipboard (внутренний copy/paste и вставка из OpenCode в `ru.omp.notes`);
CPU-only при наличии libvulkan/EGL/GLES на 5.2.2 (в картах только
`libwayland-client`/`libxkbcommon`, `system.json` `gpuReady=false`,
`windowScale=2.0`); `Export logs` создаёт ZIP; `sidecar/cli/` на Авроре
запускает bundled CLI из `/opt/app/.../libexec` напрямую (`$HOME` noexec +
IMA appraisal, staged-копия не создаётся). `OpenURI` каталога (`~/Downloads`)
завершается ошибкой IntentResolver «Файл типа 'inode/directory' не
поддерживается». Подробности и ограничения — `docs/aurora-desktop.md` §5h,
`AURORA_HISTORY.md` (2026-12-20, продолжение 3).

## Соответствие требованиям Авроры

Сверено с документацией aurora-docs версии **5.2.0** (проверено 2026-12-18;
в сессии 2026-12-19 MCP работал в начале, затем истекал, позже восстановлен —
`get_doc_versions`, `search`, `get_document` для `desktop_requirements` и
`user_data`):

- `doc/5.2.0/software_development/guidelines/rpm_requirements/desktop_requirements`
  — раздел `.desktop`: `Type=Application`, `X-Nemo-Application-Type=silica-qt5`,
  `Icon=ru.lifeteo.opencode`, `Exec=/usr/bin/ru.lifeteo.opencode`,
  `Name`/`Name[ru]=OpenCode`, `Comment`/`Comment[ru]` («OpenCode (Rune)» /
  «OpenCode (Rune) для ОС Аврора»), обязательная секция `[X-Application]` с
  `OrganizationName`/`ApplicationName` (`ru.lifeteo` + `opencode` = имя
  пакета), `[X-Aurora-Application] Orientation=Portrait`. В `.desktop`
  указано `Permissions=Internet;UserDirs`: сверено с `aurora-docs` 5.2.0,
  `doc/5.2.0/software_development/guidelines/rpm_requirements/desktop_requirements`
  (раздел «Список разрешений»: `Internet` — профиль «Все»; `UserDirs` —
  профиль «Все»), `doc/5.2.0/software_development/guidelines/security_profiles`
  (профиль `regular` допускает `UserDirs`) и
  `doc/5.2.0/software_development/reference/user_data` (`UserDirs` покрывает
  `~/Documents`, `~/Downloads`, `~/Public`, `~/Music`, `~/Pictures`,
  `~/Videos`, но не произвольные подкаталоги `~`).
- `doc/5.2.0/software_development/guidelines/rpm_requirements` §«Пути файлов»
  — дополнительные исполняемые файлы допускаются в `/usr/libexec/<пакет>/*`,
  прочие файлы — в `/usr/share/<пакет>/*`; `/usr/bin/opencode-cli` валидатор
  отклонил (`Executable is in wrong location`), файл версии в
  `/usr/libexec` — `bad executable format`. Итоговая раскладка
  (`/usr/libexec/ru.lifeteo.opencode/opencode-cli`,
  `/usr/share/ru.lifeteo.opencode/opencode-cli.version`) принята
  `rpm-validator -p regular` (единственное warning — пустой rpath).
- `doc/5.2.0/software_development/guidelines/rpm_requirements/spec_requirements`
  — преамбула spec: `Name`, `Version`, `Release`, `Summary`, `License`, `URL`,
  `Group`, без `Epoch`; иконки 86/108/128/172 в `/usr/share/icons/hicolor/*/apps/`,
  `.desktop` в `/usr/share/applications/`, бинарник в `/usr/bin/<имя пакета>`.
  `Summary`/`Description` обновлены под реальный `opencode-desktop` (x86_64) и
  MVP (armv7hl).
- `doc/5.2.0/sdk/tools/rpm_validator` — профиль `regular`: запрещено прямое
  владение `/usr/bin`, обязательны `main()` в ELF (экспортируется через
  `--export-dynamic`), иконки нужных размеров, нет скриптов (`%pre`/`%post`/...),
  нет `Vendor`/`Obsoletes`/`Conflicts`, `OrganizationName.ApplicationName`
  образуют имя пакета; `[X-Application]` обязательна.

Особенности упаковки:

- `AutoReqProv: no` — ELF собран вне сборочного окружения Авроры; нужные
  `libc`/`libgcc` есть в системе. `libwayland-client.so.0`/`libxkbcommon.so.0`
  загружаются через `dlopen` и не попадают в автоматические `Requires`.
- `/manifest.json` в пакет не кладётся: на 5.2 он не обязателен, на 5.1
  корневой манифест отвергается валидатором. Один RPM подходит для 5.1/5.2.
- Для бустера `silica-qt5` ELF экспортирует `main` (`RUSTFLAGS` с
  `-Wl,--export-dynamic` в `build.sh`, `build.rs` в MVP).
- Payload RPM сжимается zstd-19 (`_binary_payload w19T0.zstdio`): нужен
  rpm/librpmio с поддержкой zstd (`rpmlib(PayloadIsZstd) <= 5.4.18-1`;
  проверено на rpm 4.16.1.3 PSDK и MVK-T2101/5.1.6; на устройстве
  `ldd /usr/bin/rpm2cpio` показывает `librpmio`/`libzstd`, `/usr/bin/zstd`
  и `unzstd` отсутствуют). На хосте с
  системным `/usr/bin/rpm2cpio` 4.13 `rpm-validator` ошибочно читает
  подписанный RPM с xz-payload (`cpio: преждевременный конец файла` при коде
  `0`), поэтому выбран zstd.

## Статус проверок

### 2026-12-21 — v2.6.6: сборка RPM и проверка на эмуляторе и TrustPhone T1

Уровни: **Compiled + guardrails (host)**, **RPM x86_64/aarch64**, **Emulator**
(AuroraOS-5.2.0.180, x86_64), **Device** (TrustPhone T1, Aurora 5.2.2.140,
aarch64). Подробности — `docs/aurora-desktop.md` §5p и `AURORA_HISTORY.md`.

- Собраны и подписаны (test regular, `rpm-validator -p regular` OK, warning
  пустого rpath) `ru.lifeteo.opencode-2.6.6-1.x86_64.rpm` (225 735 606 байт,
  sha256 `8a635559…`) и `ru.lifeteo.opencode-2.6.6-1.aarch64.rpm`
  (220 037 255 байт, sha256 `cdc4a55b…`); `build.sh` патчит 23 Rune-зависимости,
  `opencode-cli` 2.6.6 встроен в оба RPM.
- **Эмулятор:** установлен (`installed: true, verified: true`), `current ->
  2.6.6-1`, permissions сохранены, sha256 совпали; запуск через `audb` и с
  иконки, `/api/info` → 200 (`2.6.6`), Maliit показ/скрытие/возврат и
  `audb text` работают, меню и отсутствие caption-кнопок проверены; приложение
  и эмулятор остановлены.
- **TrustPhone T1:** установлен (`installed: true, verified: true`), `current
  -> 2.6.6-1`, permissions сохранены, sha256 совпали; запуск через `audb`,
  повторный запуск и с иконки работают, `/api/info` → 200 (`2.6.6`), Maliit
  hide/tap и ввод/Backspace работают, меню открывается ниже выреза камеры;
  приложение остановлено, устройство на домашнем экране.
- Известные ограничения: armv7hl не собирается после F8 (ошибка форка Rune
  `rune-staging/src/owned.rs:27`); внешний сервер/pairing, secure-IME,
  Export logs/OpenURI и MVK-T2101 в этой проверке не перепроверялись.
  Host-проверки (`cargo check`, `guardrails.sh` 14/14) — в записи о
  синхронизации v2.6.6. Артефакты RPM оставлены в
  `packaging/aurora/.rpmbuild/RPMS/{x86_64,aarch64}/`; временные target-каталоги,
  `bin/`, `.aurora-build/`, логи и скриншоты удалены.

### 2026-12-20 (продолжение 8) — F9 secure-IME: поле пароля на эмуляторе и T1

Уровни: **Compiled + Tested (host)**, **Emulator** (AuroraOS-5.2.0.180,
x86_64) и **Device** (TrustPhone T1, Aurora 5.2.2.140, aarch64). Коммит
форка `b23ef826` запушен в `origin/aurora`, пин поднят на
`b23ef826c80ad33bf7a29b7e3de8ce95368c19f2` в `aurora/Cargo.toml`,
`aurora/Cargo.lock`, `packaging/aurora/build.sh`.

- x86_64 RPM: бинарник 232 048 480 байт (sha256 `2bb665ce…`),
  `opencode-cli` 269 670 576 байт (`ad17f724…`), RPM 221 236 484 байт
  (sha256 `cb480edc…`), test regular, `rpm-validator -p regular` OK;
  установлен на эмулятор (`installed: true, verified: true`), права
  `Internet;UserDirs`.
- aarch64 RPM: бинарник 210 311 312 байт (sha256 `a3f3373b…`),
  `opencode-cli` 263 179 256 байт (`66fcf3d8…`), RPM 215 542 807 байт
  (sha256 `c5ab83ae…`), test regular, `rpm-validator -p regular` OK;
  установлен на T1 (`installed: true, verified: true`), права
  `Internet;UserDirs`.
- Сценарий на эмуляторе и T1: `Settings › Сервер › + Добавить сервер ›
  Добавить сервер › Использовать пароль` → тап по полю «Пароль»: Maliit
  остаётся показанной/фокус на поле; `audb text "secret123"` → 9 bullets;
  Backspace → 8 bullets. Приложения остановлены, пакеты оставлены
  установленными; MVK-T2101/5.1.6/armv7hl не проверялся; cursor rectangle
  для secure-поля не публикуется (клавиатура без привязки к курсору).
  Подробности — `AURORA_HISTORY.md` (продолжение 8), `docs/aurora-desktop.md`
  §5i.

### 2026-12-20 (продолжение 6) — повторный запуск после закрытия (Device T1)

TrustPhone T1/Aurora 5.2.2.140, aarch64. Исправление в форке Rune (коммит
`77f537d6`, запушен, пин поднят): после `app stop` запуск из списка
приложений (поиск OpenCode → иконка) открывает окно полноэкранно, без
фоновой обложки и зависшей заставки. RPM 215 504 546 байт (sha256
`4e9caebc…`), бинарник 210 241 680 байт (sha256 `f3aad929…`), test regular,
`rpm-validator -p regular` OK; установлен через `package uninstall` +
`package install` (APM не заменяет уже установленный 0.1.0-1 с тем же
Release), permissions заново выданы `audb permission grant`. Подробности —
`AURORA_HISTORY.md` (продолжение 6).

### 2026-12-20 (продолжение 4) — эмулятор после `cli.rs` и внешний сервер (Emulator + Device)

Compiled + Host-run (пересборка x86_64 RPM) и **Emulator** (AuroraOS-5.2.0.180,
x86_64) + **Device** (TrustPhone T1/5.2.2, aarch64). x86_64: бинарник
232 008 544 байт (sha256 `06adf97b…`), RPM 221 226 106 байт (sha256
`e1130b08…`), test regular, `rpm-validator -p regular` OK; на эмуляторе
подтверждён прямой запуск bundled `opencode-cli` из `/opt/app/.../libexec`
и локальный `/api/info` 200. Внешний сервер: проверены pairing-ссылка
(T1 и эмулятор), адрес+пароль (эмулятор, в т.ч. ошибки), health red↔green
(T1), мультисервер/проекты (T1), отключение/включение локального сервера
(эмулятор), удаление/переименование. Выявлены блокеры: secure-поля Rune
отключают Maliit на Авроре (пароль с сенсорного экрана не ввести; нужна
правка форка) и SSH-плагин в песочнице получает
`ssh: Permission denied (os error 13)`. T1 по просьбе оператора оставлен с
установленным aarch64 RPM. Подробности —
[`docs/aurora-desktop.md`](../../docs/aurora-desktop.md) §5i,
`AURORA_HISTORY.md`.

### 2026-12-20 (продолжение 3) — TrustPhone T1 (Aurora 5.2.2.140, aarch64): real Device

Compiled + Host-run (aarch64 cross/RPM/подпись/валидатор) и **Device**.
Добавлены `./build.sh aarch64`, `Cross.toml`, `Dockerfile.aarch64`, CLI
`linux-arm64` в spec; `cli.rs` на Авроре запускает bundled CLI из
`/opt/app/.../libexec` напрямую (noexec/IMA). Артефакты: бинарник
210 151 568 байт (sha256 `65088bc6…`), CLI 263 179 256 байт (sha256
`66fcf3d8…`), RPM 215 503 997 байт (sha256 `c7571155…`), test regular,
`rpm-validator -p regular` OK; APM TrustPhone принял RPM. На устройстве
подтверждены диалог разрешений, F4 (720×1600/UI 2×/`qt_surface_extension`/
меню/второе окно), F5 Maliit (показ/скрытие/ввод/Backspace), локальный
сервер `opencode-cli` (health/API/проекты), clipboard (в т.ч. вставка в
Notes), CPU-only (нет libvulkan/EGL/GLES в картах), память/`memfd:rune-frame`,
`Export logs`; `OpenURI` каталога на 5.2.2 даёт ошибку `inode/directory`.
Эмулятор и MVK-T2101 не перепроверялись. Подробности —
[`docs/aurora-desktop.md`](../../docs/aurora-desktop.md) §5h,
`AURORA_HISTORY.md`.

### 2026-12-20 (продолжение 2) — реальный `Effect` через office-engine (Emulator)

AuroraOS-5.2.0.180 (x86_64); сборка/RPM/R-подпись/валидатор — host
(Compiled + Host-run); устройство не проверялось; код порта и форка Rune
(`060c7caf…`) не менялся. Подробности — [`docs/aurora-desktop.md`](../../docs/aurora-desktop.md)
§5g, `AURORA_HISTORY.md`.

- Сборка `./build.sh x86_64` с compile-time
  `OPENCODE_OFFICE_ENGINE_SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`
  и `OPENCODE_OFFICE_ENGINE_TRUST=sha256:cefb5008…04617` (dev-фид:
  `0.5.1-11`, архив 15 608 612 байт); бинарник 232 009 824 байт (sha256
  `af6652f8…`), RPM 221 230 428 байт (sha256 `a2c13117…`), подписан test
  regular, `rpm-validator -p regular` OK; `file:///home/defaultuser/...`
  источник отклонён валидатором (`Hardcoded path found`).
- Приложение скачало/установило office-engine `0.5.1-11`;
  `--office-check` на минимальном `demo.docx` → `opened: 1 pages, 0 sheets`.
  В UI (`Ctrl+Alt+P` → `demo.docx` → Enter) получен реальный `.effect`-слот
  `office-page-0`: `Only` → mark `cpu_first.degraded_paint` без
  `needs_gpu`; `Auto`/`--renderer gpu` → `notes.cpu_first.needs_gpu=Effect`,
  `gpu.window.failed`, три GPU-попытки. `build.sh` по умолчанию source/trust
  не задаёт; растр Vello/GPU и устройства не проверялись.

### 2026-12-20 — OpenURI/Slug, внешний буфер, NativeSurface, CPU/память и второе окно (Emulator)

AuroraOS-5.2.0.180 (x86_64); устройство не проверялось; код порта/форка в
продолжении не менялся, использован существующий RPM `cc0f2a3e…`
(установленный бинарник `bda35dda…`, CLI `ad17f724…`). Подробности —
[`docs/aurora-desktop.md`](../../docs/aurora-desktop.md) §5e/§5f,
`AURORA_HISTORY.md`.

- `OpenURI`: `Export logs`/reveal вызывает `ru.omp.RuntimeManager.Intents1.InvokeIntent`
  (`file:///home/defaultuser/Downloads`), но в образе нет
  intentresolver/файлового менеджера (`Operation failed`); `SlugText`
  фоллбэкает на `WindfoilChromium` (CPU-only `note_outlines_unavailable`).
- Внешний буфер обмена: `wl_data_source`-probe с постоянным источником →
  `Edit → Вставить` в live-приложении → probe получил `send`
  (`text/plain;charset=utf-8`, `text/html`), в композере появился
  `external-paste-42`. Запись буфера из UI и внешняя вставка подтверждены.
- Реальный `NativeSurface`: прямой запуск с `--renderer gpu --scene browser
  --zoom 0.5` и `RUNE_TEXT_SCALE=1` → `the first frame needs the GPU
  (NativeSurface, element ".../browser-surface")`, trace notes
  `cpu_first.needs_gpu=NativeSurface` + mark `cpu_first.needs_gpu` +
  `gpu.window.failed`, затем CPU-кадр (≈264 мс). В штатном CPU-only
  `NativeSurface` намеренно не возникает (`cpu_pixels_mode=true`,
  `pixels_fit`).
- Реальный `Effect` в штатной release x86_64 (без source/trust) недостижим:
  egg требует GPU-кадр, office — движок (`--office-check`: `lazy engine not
  installed (no published source pinned in this build)`); воспроизведён
  2026-12-20 отдельной сборкой с office-engine `0.5.1-11` (см. раздел выше).
- CPU/память live: desktop `VmRSS` 149 836 кБ / `Pss` 138 070 кБ, CLI
  `VmRSS` 270 516 кБ / `Pss` 262 883 кБ (суммарно RSS ≈ 410,5 МиБ / PSS
  ≈ 391,6 МиБ); простой 10 с ≈0,1 %/0,6 % CPU; `wl_shm`: один
  `memfd:rune-frame` 13 500 кБ (720×1600×4×3 слота), заняты 2 из 3 слотов
  (`Rss` 9 000 кБ, `Pss` 4 500 кБ).
- Второе окно: `File → Новое окно` — второе полноэкранное окно в том же
  процессе (21→28 потоков, `VmRSS` →168 336 кБ, два `memfd:rune-frame`),
  без transient-родителя/позиционирования `wl_shell`; после проверки пакет
  снят, временные файлы/данные удалены, эмулятор остановлен.

### 2026-12-19 — видимый текст prompt-композера (Emulator)

AuroraOS-5.2.0.180 (x86_64); устройство не проверялось. Подробности —
[`docs/aurora-desktop.md`](../../docs/aurora-desktop.md) §5d и
`AURORA_HISTORY.md`.

- Причина невидимого placeholder/текста композера — `.grow(0.0)` в
  `packages/desktop/crates/session-view/src/composer/view.rs`
  (`editor_frame`): в Rune `grow(0)` задаёт `flex: 0 1 0`, scroll-viewport
  редактора сжимался до 0 pt. Исправлено: `.grow(1.0)` только при `held`;
  это общий UI-фикс, не зависящий от форка Rune (воспроизводился и в
  host-снимках `--scene draft`/`session`).
- Проверки: `guardrails.sh` — 14/14; `cargo check -p opencode-desktop
  --profile release-quick --locked` с апстрим-пином — OK; host-снимки
  `--scene draft`/`session`/`no-server` 360×800; x86_64 RPM 221 193 628 байт
  (sha256 `243ad3d0067f7f367f44c1bf1f0504d9a00ef4caac12b4737ce423a49b01d2aa`),
  test regular + `rpm-validator -p regular` OK; на эмуляторе видны
  placeholder, `abc`, перенос длинной строки и рост карточки (`VmRSS` ≈ 160 МБ,
  19 потоков).

### 2026-12-19 — `UserDirs`, XDG-пути песочницы и локальный сервер (Emulator)

AuroraOS-5.2.0.180 (x86_64); устройство не проверялось. Подробности —
[`docs/aurora-desktop.md`](../../docs/aurora-desktop.md) §5b и
`AURORA_HISTORY.md`.

- `.desktop`: `Permissions=Internet;UserDirs`; при установке/запуске
  `audb permission grant … --all-requested --disable-prompt` (диалог
  отключён; без grant первый запуск показывает диалог разрешений).
- XDG-корни на Авроре: `~/.local/share/ru.lifeteo/opencode`,
  `~/.config/ru.lifeteo/opencode`, `~/.cache/ru.lifeteo/opencode`
  (state — `.../state`), sidecar получает те же значения; при
  `RUNE_DIRS_ROOT` редирект не применяется. `packages/desktop` не зависит от
  API форка Rune: `cargo check -p opencode-desktop --profile release-quick
  --locked` с апстрим-пином — OK; `guardrails.sh` — 14/14.
- x86_64 RPM: 221 155 396 байт (sha256
  `c826a052c6ba61b597ace79d64d8cd79d9c832302340fc27c288d34ec2354512`),
  подписан test regular, `rpm-validator -p regular` OK; `opencode-cli`
  2.6.3 (269 670 576 байт) в `/usr/libexec/ru.lifeteo.opencode/` + версия в
  `/usr/share/ru.lifeteo.opencode/`; после чистой установки
  `installed/verified: true`.
- На эмуляторе: `opencode-cli serve --service` слушает `127.0.0.1:49374`,
  `service.json` в `state/opencode`, `GET /api/info` и `/api/plugin` → 200,
  `/api/project` создаёт `~/Documents/Проект по умолчанию`; данные и проект
  сохраняются после перезапуска; `VmRSS` desktop ≈ 158 МБ (17 потоков),
  `opencode-cli` ≈ 350–460 МБ (11–12 потоков); Vulkan/EGL/GLES не загружены.
- Ограничения: Bun CLI только x86_64 (armv7hl — MVP); staged-копия CLI
  ~259 МБ в app data; `UserDirs` не открывает произвольные подкаталоги `~`;
  `~/Downloads`/`Export logs`, copy/paste и первый диалог разрешений
  интерактивно не проверялись.

### 2026-12-19 — реальный `opencode-desktop` на эмуляторе (Emulator)

Проверено на **AuroraOS-5.2.0.180 (x86_64)**; устройство в этой сессии не
проверялось. Подробный отчёт — [`docs/aurora-desktop.md`](../../docs/aurora-desktop.md).

- Сборка `./build.sh` (x86_64): `opencode-desktop` собран из
  `packages/desktop` (профиль `release-quick`, дефолтные фичи, тулчейн
  `1.99.1`, `AURORA_BUILD_JOBS=8`, target в внешнем каталоге через
  `AURORA_DESKTOP_TARGET_DIR`), холодная сборка 8 мин 03 с (после перехода на
  git-пин форка пересборка 5 мин 56 с), target ~3,4 ГБ,
  `packages/desktop/Cargo.toml`/`Cargo.lock` не менялись. Бинарник
  286 058 920 байт (sha256 `278e2046…`), x86_64 ELF PIE, `GLIBC max 2.35`,
  `GLIBCXX` не требуется,
  `NEEDED` — `libgcc_s.so.1`, `libm.so.6`, `libc.so.6`,
  `ld-linux-x86-64.so.2`, `main` экспортирован.
- RPM 4.16 из PSDK: 100 123 611 байт, sha256
  `892cde654b0b5e96ae0c7e3b25495c2e2dd544de6708c98b4ba797cf41e90987`,
  подписан тестовым `regular`-сертификатом (`rpmsign-external dump`: `Noname
  developer`, Group developer, Subgroup regular, Key ID `1d8521d0…`);
  `rpm-validator -p regular` — OK (единственное замечание — пустой `rpath`).
- Установка `audb emulator package install`:
  `installed: true, verified: true`; установленный бинарник
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
  `/usr/bin/ru.lifeteo.opencode` → `/opt/app/.../current/bin/ru.lifeteo.opencode`),
  sha256 `d446ad9c093007bfddba0d2bbfe2c46813b0a2a8ba18ba25e1ecd13986a8bbc0`.
- Запуск `audb --device emulator app launch ru.lifeteo.opencode` и запуск
  тапом по иконке Home открывают окно (после первого запуска через
  RuntimeManager, чтобы лончер обновил плитку). Процесс работает без
  `RUNE_CPU_FIRST` в окружении (`WAYLAND_DISPLAY=../../display/wayland-0`,
  `XDG_RUNTIME_DIR=/run/user/100000`); в `/proc/<pid>/maps` только
  `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
  библиотеки, нет `libvulkan`/`libEGL`/`libGLES`; `VmRSS` ≈ 143 580 кБ,
  `VmSize` ≈ 1 576 384 кБ, 17 потоков (после добавления `Permissions=Internet`
  первый запуск показал диалог разрешений «Интернет»/«Уведомления»; после
  «Разрешить» окно открылось); в журнале нет `rune: no GPU` и
  `needs the GPU` (только безвредный xkbcommon Compose и сообщения про
  отсутствие локального `opencode` CLI/sidecar).
- Live-режим без локального CLI показывает экран «Сервер OpenCode не найден».
  Прямой запуск установленного бинарника из SSH без `RUNE_CPU_FIRST` с
  `--fixture ... --scene session --launch-trace` и `RUNE_GPU_LOG=1`: без
  ошибок/`needs the GPU`/`no GPU`, в trace только марки
  `cpu.side`/`frame.first.cpu`, notes пусты, сцена сессии отрисовывается.
- NeedsGpu-скан (до F2/F3): на `opencode-desktop` прогнаны все 367 сцен из
  `--list-scenes` на эмуляторе с
  `RUNE_CPU_FIRST=only RUNE_GPU_LOG=1 --renderer cpu --fixture ... --launch-trace`
  (2 воркера; 197 имён без `/` и 144 стори с `/` — имена файлов
  санитизированы; всего 367 логов, из них 221 trace-JSON). В логах 0 строк
  `needs the GPU`, 0 `panic`, 0 `no GPU`; в trace-JSON 0 марок
  `cpu_first.needs_gpu`/`cpu_first.degraded_paint`, notes пусты, только
  `cpu.side`/`frame.first.cpu`.
- Патч форка Rune F2/F3 (Compiled + Tested host; форк `https://github.com/danilvoe/rune.git`,
  ветка `aurora`, закреплённая ревизия `060c7caff9fbdfeffa1469702dfec713bd363206`; F1 выполнен): F2 — в `needs_gpu_policy` для `CpuFirst::Only` в
  `Waiting | Building` все `degradable` причины кроме `NativeSurface`
  (`Effect`, `ElementShader`, `LayerMask`, `LinearBlend` и косметика)
  возвращают `PaintDegraded + StayOnCpu` на первом кадре и mid-session при
  `Policy::Automatic` и `Pinned`; `NativeSurface` и недеградируемые
  (`SlugText`, `OutlineGlyph`, `UnknownKind`, `Target`) по-прежнему
  эскалируют; `Auto`/`Gpu`/`Off`/`SoftwareDeferred`/`Failed`/`HandingOver`
  не менялись. F3 — `aurora_os_release()` парсит `/etc/os-release`
  (`ID=auroraos`, кавычки/пробелы, комментарии игнорируются),
  `running_on_aurora()` (`OnceLock`, только `cfg(target_os = "linux")`) и
  `resolve_with_aurora`/`resolve_effective`: при не заданном `RUNE_CPU_FIRST`
  и `CpuFirst::Auto` на Авроре выбирается `Only`, на обычном Linux/ином
  режиме/заданном env — без изменений. Дополнительно `warm.rs` использует
  `resolve_effective`, чтобы на Авроре не запускать спекулятивный
  GPU-prewarm, `feature_warn.rs` учитывает Aurora-дефолт.
  Проверки: `cargo test -p rune --lib window::cpu_first::tests` — 27 passed;
  `window::dispatch_env_tests` — 7 passed, 1 ignored (child-тест прошёл);
  `cargo check -p rune-host` — OK; `cargo clippy -p rune-host --lib` — новых
  замечаний в затронутых файлах нет; `scripts/file-size.sh` — errors 0
  (`cpu_first.rs` 799 строк, `cpu_first_tests.rs` 997).
- После F2/F3 финальный RPM установлен заново (`installed: true,
  verified: true`), запуск без `RUNE_CPU_FIRST` через `audb` и с иконки
  открывает окно без `rune: no GPU`/`needs the GPU` (до исправления `warm.rs`
  на эмуляторе при запуске без env было `rune: no GPU...`).
- F4 (2026-12-19, Emulator x86_64; форк `79bcdb16`): окно
  `opencode-desktop` во весь экран 720×1600, UI 2× (layout 360×800 pt,
  узкая раскладка), `qt_surface_extension` `set_content_orientation_mask(1)`
  + `update_generic_property("STATUSBAR_VISIBLE", QVariant(false))`;
  WAYLAND_DEBUG подтверждает `set_toplevel` без `set_maximized/fullscreen`,
  буфер 720×1600 и оба qt-запроса до первого commit; тач и in-window меню
  работают; `VmRSS` ≈ 144 892 кБ, 15 потоков, без Vulkan/EGL/GLES. Новый RPM:
  бинарник 286 049 784 байт (sha256
  `032b7673c54c71e84cdfea9999235f6194a4ec71e268befb90643a807e722bc7`),
  RPM 100 126 369 байт (sha256
  `dea8b7770ace415f98c72f039aca8555061f620783c7b183273bf7dc9d74ae63`),
  сборка 5 мин 37 с, подпись/валидатор OK.
- Ограничения/блокеры (на момент F4; `UserDirs` и локальный сервер закрыты
  в разделе §5b): для `.desktop` добавлено `Permissions=Internet`; доступ к
  файлам пользователя/`UserDirs` и локальный сервер/`opencode-cli` тогда не
  входили в пакет (sidecar в firejail писал `GET /api/plugin ... Operation
  not supported (os error 95)`); F4 на эмуляторе закрыт, но live-диалог
  «Сервер OpenCode не найден» на 360 pt имеет overflow текста третьей кнопки
  (UI opencode), copy/paste в UI не проверен (probe подтвердил `set_selection`
  и запрос data source), статусбар скрыт (`STATUSBAR_VISIBLE=false`, показ
  потребует safe-area отступа);
  реальные триггеры `Effect`/`ElementShader`/`SlugText`
  в UI на эмуляторе не воспроизведены; Windows-only тест обновлён, но не
  компилировался/не запускался (нецелевая платформа, вне объёма порта);
  armv7hl-реальный `opencode-desktop` тогда не собирался (собран 2026-12-20,
  см. §5j `docs/aurora-desktop.md`); устройство не проверялось.

### 2026-12-18 — MVP на эмуляторе AuroraOS-5.2.0.180 (x86_64), Emulator

Проверено 2026-12-18 на эмуляторе **AuroraOS-5.2.0.180 (x86_64)** — уровень
**Emulator** (MVP-крейт `opencode/aurora`, ветка `armv7hl` его и использует):

- сборка `./build.sh` прошла: бинарник 38 137 400 байт, `GLIBC max 2.35`,
  `GLIBCXX` не требуется, `NEEDED` — только `libc`/`libm`/`libgcc_s`/`ld-linux`;
- RPM 4.16 из PSDK собран, подписан `regular`-сертификатом
  (`rpmsign-external dump`: `Noname developer`, `Subgroup: regular`),
  `rpm-validator -p regular` — OK (единственное замечание: пустой `rpath`);
- `audb --device emulator package install` → `installed: true, verified: true`;
- `audb --device emulator app launch ru.lifeteo.opencode` → окно открылось:
  заголовок `Rune on Aurora`, подпись `OpenCode MVP / CPU renderer`, кнопка
  `Taps: 0`; два тапа по кнопке дали `Taps: 2` на скриншоте и
  `RUNE_AURORA_MVP_TAP 1`, `RUNE_AURORA_MVP_TAP 2` в журнале;
- запуск с иконки Home-экрана также открыл окно (новый PID и
  `RUNE_AURORA_MVP_START` в журнале);
- в карте процесса загружены только `libwayland-client.so.0` и
  `libxkbcommon.so.0`, нет `libvulkan`/`libEGL`/`libGLES`; `VmRSS` ≈ 39 МБ —
  рендер действительно CPU-only.

### 2026-12-18 — MVP на устройстве MVK-T2101 (armv7hl), Device

Проверено 2026-12-18 на реальном устройстве **MVK-T2101 (Aurora 5.1.6.110,
android-подобный armv7hl userspace, ядро aarch64, glibc 2.38)** — уровень
**Device**:

- `./build.sh armv7hl`: cross-сборка через `Dockerfile.armv7hl` (Ubuntu 22.04,
  GCC 12 armhf), бинарник 33 205 512 байт, ELF32 ARM EABI5 hard-float,
  `GLIBC max 2.35`, `NEEDED` — `libgcc_s.so.1`, `libm.so.6`, `libc.so.6`,
  `ld-linux-armhf.so.3`; RPM 15 090 691 байт, sha256
  `52198b2093faa4dd4ffd4d79d5346da7404045e0879c215b6d94c41424dcd11e`;
- тестовый `regular` на MVK отозван, RPM подписан developer-сертификатом
  `lifteo.ru` (`Subgroup: regular`, Key ID `680aef80…`) и принят
  `rpm-validator -p regular`; `audb --device mvk package install` →
  `installed: true, verified: true`, файлы в
  `/opt/app/ru.lifeteo.opencode/0.1.0-1/`, `/usr/bin/ru.lifeteo.opencode`;
  sha256 установленного бинарника `8aa09184…` совпадает со сборкой;
- запуск через `audb --device mvk app launch ru.lifeteo.opencode` (RuntimeManager,
  firejail/Sailjail) открывает окно: внутренний PID становится topmost-окном
  (`privateTopmostWindowProcessId`), `VmRSS` ≈ 30 МБ, в картах только
  системные библиотеки (`libwayland-client.so.0.21.0`, `libxkbcommon`,
  glib/gio/libstdc++ и т. п.), **нет** `libvulkan`/`libEGL`/`libGLES`;
- прямой запуск `/usr/bin/ru.lifeteo.opencode` из SSH с захватом stderr:
  маркеры `RUNE_AURORA_MVP_START version=0.1.0 window=360x640
  renderer=cpu-only`, `RUNE_AURORA_MVP_ENV ...`; три тапа через
  `/dev/input/event3` в точку (180, 366) дали `RUNE_AURORA_MVP_TAP 1/2/3`
  (окно 360×640 с кнопкой-счётчиком действительно отрисовано и принимает
  касания; `xkbcommon: ERROR: couldn't find a Compose file` безвредно);
- замечание: окно 360×640 с scale 1 на экране 1200×2000 выглядит мелким —
  отдельная задача масштаба/геометрии (F4);
- ограничения проверки: скриншот не снимался (нет `audb-agent`/root SSH, а
  `org.nemomobile.lipstick.saveScreenshot` требует группу `privileg`);
  запуск тапом по иконке Home-экрана не автоматизирован (проверен запуск
  через RuntimeManager); после проверки пакет удалён, временные файлы удалены.

Подробные отчёты и ограничения — в `opencode/docs/aurora-desktop.md`
(реальный клиент, 2026-12-19) и `opencode/docs/aurora-mvp.md` (MVP,
2026-12-18), а также `opencode/AURORA_HISTORY.md` и
`opencode/AURORA_FORK.md`.

## Замечания ревью 2026-12-19

- Исправлено: спекулятивный GPU-prewarm на Авроре (`warm.rs`), учёт
  Aurora-дефолта в `warn_missing_cpu_boot`, независимость `dispatch_env_tests`
  от ОС хоста, нормализация относительного `AURORA_DESKTOP_TARGET_DIR`.
- Открыто/блокеры (историческое состояние на момент F4): `Permissions=Internet`
  добавлен и сверен с `aurora-docs`; доступ к файлам/`UserDirs` и локальный
  сервер/`opencode-cli` закрыты в §5b (2026-12-19); `ElementShader`/`SlugText`
  проверены, `NativeSurface` воспроизведён, реальный `Effect` воспроизведён
  2026-12-20 в сборке с office-engine `0.5.1-11` (egg — GPU; код не
  менялся); Windows-only
  `win32/handover_tests.rs` не компилировался/не запускался (нецелевая
  платформа, вне объёма порта);
  `cpu_first_tests.rs` — 997/1000 строк; стилистическая заметка к
  `trim_matches` (clippy новых замечаний не дал); F1 выполнен: форк
  `danilvoe/rune`, ветка `aurora`, ревизия закреплена.
