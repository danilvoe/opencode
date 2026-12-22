#!/usr/bin/env bash
# Сборка приложения OpenCode (Rune) для ОС Аврора и RPM:
#   x86_64 — эмулятор AuroraOS-5.2.0.180: реальный opencode-desktop
#            (packages/desktop) с форком Rune https://github.com/danilvoe/rune.git
#            (ветка aurora, ревизия 1902e4a27c03eada3798282dd78f4b902d76a6d8) через config-патч Cargo;
#   aarch64 — устройства Aurora 5.2 (TrustPhone T1): тот же реальный opencode-desktop
#            через cross и образ opencode-aurora-aarch64 (Dockerfile.aarch64);
#   armv7hl — устройства Aurora 5.1/5.2 (MVK-T2101 и др., 32-битный userspace):
#            тот же реальный opencode-desktop через cross и образ
#            opencode-aurora-armv7hl (Dockerfile.armv7hl); без встроенного
#            opencode-cli (Bun CLI для armv7hl не собирается — только внешний сервер).
#
#   ./build.sh                 # x86_64 (по умолчанию): cargo build → rpmbuild PSDK → подпись → валидация
#   ./build.sh aarch64         # aarch64: cross build → rpmbuild PSDK → подпись → валидация
#   ./build.sh armv7hl         # armv7hl: cross build → rpmbuild PSDK → подпись → валидация
#   AURORA_SIGN=0 ./build.sh   # без подписи
#   AURORA_VALIDATE=0 ./build.sh
#   AURORA_INSTALL=1 ./build.sh  # установить RPM в запущенный эмулятор через audb
#   AURORA_RUN=1 ./build.sh      # остановить и заново запустить приложение в эмуляторе
#   AURORA_DEVICE=mvk AURORA_INSTALL=1 AURORA_RUN=1 ./build.sh armv7hl  # установка/запуск на устройстве
#
# Для aarch64 и armv7hl нужны cross (0.2.5+), Docker и rustup-target
# соответствующей архитектуры тулчейна 1.99.1
# (`rustup target add aarch64-unknown-linux-gnu --toolchain 1.99.1`,
#  `rustup target add armv7-unknown-linux-gnueabihf --toolchain 1.99.1`);
# тулчейн Rust 1.99.1 закреплён в packages/desktop/rust-toolchain.toml.
# Docker нужен на всех архитектурах (включая x86_64) для сборки встроенного
# ssh из Dockerfile.ssh (в %{_libexecdir}/%{name}/ssh, т.к. firejail скрывает
# системный /usr/bin/ssh).
# Сборка идёт в target-cross-aarch64 / target-cross-armv7hl (можно вынести
# AURORA_DESKTOP_TARGET_DIR), отдельно от нативного target/.
#
# Встроенный opencode-cli (x86_64/aarch64) по умолчанию собирается из
# локального форка: build.sh вызывает build-cli.sh (требуется Bun 1.4.4 из
# packageManager корневого package.json; путь к бинарю можно задать BUN_BIN),
# который выполняет bun install --frozen-lockfile в opencode/ и
# `bun run script/build.ts --skip-web-ui` (headless CLI без встроенного web UI
# для внешнего браузера) для linux-x64-baseline/linux-arm64. Кэш в
# .aurora-build/opencode-cli-<arch> привязан к версии и состоянию исходников
# (git rev + dirty). AURORA_CLI_DIR имеет высший приоритет, AURORA_CLI_FETCH=1
# включает явную загрузку официального CLI вместо локальной сборки.
#
# Переменные:
#   AURORA_DEVICE  устройство для audb (по умолчанию emulator; например mvk/phone)
#   PSDK_DIR       Platform SDK (по умолчанию $HOME/AuroraPlatformSDK/sdks/aurora_psdk)
#   AURORA_KEY     ключ подписи (по умолчанию $HOME/AuroraProject/regular_key.pem)
#   AURORA_CERT    сертификат (по умолчанию $HOME/AuroraProject/regular_cert.pem)
#   AURORA_SIGN    подписывать RPM (по умолчанию 1)
#   AURORA_VALIDATE проверять rpm-validator -p regular (по умолчанию 1)
#   AURORA_INSTALL устанавливать через audb (по умолчанию 0)
#   AURORA_RUN     остановить и запустить приложение через audb (по умолчанию 0)
#   AURORA_DESKTOP_TARGET_DIR  target-каталог opencode-desktop
#                   (по умолчанию opencode/aurora/target-desktop для x86_64,
#                    opencode/aurora/target-cross-aarch64 для aarch64,
#                    opencode/aurora/target-cross-armv7hl для armv7hl)
#   AURORA_BUILD_JOBS  число параллельных задач cargo (по умолчанию 8)
#   AURORA_RUNE_FORK_URL  URL форка Rune (по умолчанию https://github.com/danilvoe/rune.git)
#   AURORA_RUNE_FORK_REV  закреплённая ревизия ветки aurora форка Rune
#                   (по умолчанию 1902e4a27c03eada3798282dd78f4b902d76a6d8)
#   AURORA_CLI_VERSION  версия встроенного opencode-cli (x86_64/aarch64)
#                   (по умолчанию из opencode/packages/cli/package.json);
#                   override допустим только равный версии продукта (Version RPM)
#   AURORA_CLI_DIR  готовый каталог с opencode-cli/opencode-cli.version
#                   (опционально, высший приоритет; по умолчанию CLI собирается
#                   локально из форка через build-cli.sh в
#                   $AURORA_BUILD_DIR/opencode-cli-<arch>)
#   AURORA_CLI_FETCH=1  явно скачать официальный opencode-cli через
#                   packages/desktop/scripts/fetch-cli.mjs (нужны node 18+ и npm)
#                   вместо локальной сборки; по умолчанию молчаливой подмены на
#                   официальный бинарник нет
#   BUN_BIN         путь к бинарю Bun 1.4.4, если его нет в PATH (для локальной
#                   сборки CLI x86_64/aarch64 через build-cli.sh)
#   AURORA_GHOSTTY_CACHE_DIR  кэш Zig/Ghostty для cross-сборки (aarch64/armv7hl)
#                   (по умолчанию $HOME/.cache/seer/ghostty-vt)
#   AURORA_AARCH64_CROSS_IMAGE  Docker-образ cross для aarch64
#                   (по умолчанию opencode-aurora-aarch64 из Dockerfile.aarch64)
#   AURORA_ARMV7HL_CROSS_IMAGE  Docker-образ cross для armv7hl
#                   (по умолчанию opencode-aurora-armv7hl из Dockerfile.armv7hl)
#   AURORA_SSH_REBUILD  пересобрать Docker-образ встроенного ssh
#                   opencode-aurora-ssh-<arch> (Dockerfile.ssh) даже если он уже
#                   есть и новее Dockerfile.ssh (по умолчанию 0)
#
# Содержимое ключей и сертификатов не печатается.

set -euo pipefail
# Английский вывод readelf/file/rpmbuild: парсинг ELF-заголовка ниже рассчитан
# на нелокализованные названия полей (Class/Machine/Version5 EABI).
export LC_ALL=C

ROOT="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
OPENCODE_ROOT="$(cd "$ROOT/../.." && pwd)"
APP_DIR="$OPENCODE_ROOT/aurora"
DESKTOP_DIR="$OPENCODE_ROOT/packages/desktop"
RUNE_FORK_URL="${AURORA_RUNE_FORK_URL:-https://github.com/danilvoe/rune.git}"
RUNE_FORK_BRANCH="aurora"
RUNE_FORK_REV="${AURORA_RUNE_FORK_REV:-1902e4a27c03eada3798282dd78f4b902d76a6d8}"
AURORA_BUILD_DIR="$ROOT/.aurora-build"
BUILD_JOBS="${AURORA_BUILD_JOBS:-8}"
AARCH64_CROSS_IMAGE="${AURORA_AARCH64_CROSS_IMAGE:-opencode-aurora-aarch64}"
ARMV7HL_CROSS_IMAGE="${AURORA_ARMV7HL_CROSS_IMAGE:-opencode-aurora-armv7hl}"
GHOSTTY_CACHE_DIR="${AURORA_GHOSTTY_CACHE_DIR:-$HOME/.cache/seer/ghostty-vt}"

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

# Собирает (если нужно) Docker-образ opencode-aurora-ssh-<arch> из Dockerfile.ssh
# и извлекает встроенный ssh в $ROOT/bin/$ARCH/ssh. Образ пересобирается, если
# его нет, если Dockerfile.ssh новее образа или при AURORA_SSH_REBUILD=1.
build_ssh() {
    local ssh_image="opencode-aurora-ssh-$ARCH"
    local ssh_dockerfile="$ROOT/Dockerfile.ssh"
    local need_build=0 image_created image_epoch dockerfile_mtime
    local ssh_cid ssh_tmp="$ROOT/bin/$ARCH/.ssh.tmp"
    [ -f "$ssh_dockerfile" ] || die "не найден $ssh_dockerfile"
    if [ "${AURORA_SSH_REBUILD:-0}" = "1" ] || ! docker image inspect "$ssh_image" >/dev/null 2>&1; then
        need_build=1
    else
        image_created="$(docker image inspect --format '{{.Created}}' "$ssh_image" 2>/dev/null || true)"
        dockerfile_mtime="$(stat -c %Y "$ssh_dockerfile" 2>/dev/null || echo 0)"
        image_epoch="$(date -d "$image_created" +%s 2>/dev/null || echo 0)"
        if [ "$image_epoch" -lt "$dockerfile_mtime" ]; then
            need_build=1
            echo "==> $ssh_image старше Dockerfile.ssh — пересборка"
        fi
    fi
    if [ "$need_build" = "1" ]; then
        echo "==> сборка Docker-образа $ssh_image (Dockerfile.ssh, ARCH=$ARCH)"
        docker build --build-arg "ARCH=$ARCH" -f "$ssh_dockerfile" -t "$ssh_image" "$ROOT/rpm" \
            || die "не удалось собрать $ssh_image из $ssh_dockerfile"
    fi
    ssh_cid="$(docker create "$ssh_image")" || die "не удалось создать контейнер из $ssh_image"
    rm -f "$ssh_tmp"
    if ! docker cp "$ssh_cid:/out/ssh" "$ssh_tmp"; then
        docker rm -f "$ssh_cid" >/dev/null 2>&1 || true
        rm -f "$ssh_tmp"
        die "не удалось извлечь /out/ssh из $ssh_image"
    fi
    docker rm -f "$ssh_cid" >/dev/null 2>&1 || true
    chmod 0755 "$ssh_tmp"
    mv -f "$ssh_tmp" "$ROOT/bin/$ARCH/ssh"
}

ARCH="${1:-x86_64}"
case "$ARCH" in
    x86_64)
        RUST_TARGET="x86_64-unknown-linux-gnu"
        TARGET_DIR="$APP_DIR/target"
        DESKTOP_TARGET_DIR="${AURORA_DESKTOP_TARGET_DIR:-$APP_DIR/target-desktop}"
        ;;
    aarch64)
        RUST_TARGET="aarch64-unknown-linux-gnu"
        TARGET_DIR="$APP_DIR/target-cross-aarch64"
        DESKTOP_TARGET_DIR="${AURORA_DESKTOP_TARGET_DIR:-$APP_DIR/target-cross-aarch64}"
        ;;
    armv7hl)
        RUST_TARGET="armv7-unknown-linux-gnueabihf"
        TARGET_DIR="$APP_DIR/target-cross-armv7hl"
        DESKTOP_TARGET_DIR="${AURORA_DESKTOP_TARGET_DIR:-$APP_DIR/target-cross-armv7hl}"
        ;;
    *) die "поддерживается x86_64 (эмулятор), aarch64 (TrustPhone и др. Aurora 5.2) и armv7hl (устройства Aurora 5.1/5.2, реальный opencode-desktop), получено: $ARCH" ;;
esac

# Версия RPM: Version — продуктовая версия апстрима из opencode/package.json
# (в формате X.Y[.Z...], без суффиксов), Release — вручную задаваемый номер
# сборки порта в рамках этой версии; оба читаются из spec и проверяются здесь.
PRODUCT_PACKAGE_JSON="$OPENCODE_ROOT/package.json"
CLI_PACKAGE_JSON="$OPENCODE_ROOT/packages/cli/package.json"
SPEC_FILE="$ROOT/rpm/ru.lifeteo.opencode.spec"
[ -f "$PRODUCT_PACKAGE_JSON" ] || die "не найден $PRODUCT_PACKAGE_JSON для определения версии продукта"
[ -f "$SPEC_FILE" ] || die "не найден spec: $SPEC_FILE"
PRODUCT_VERSION="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$PRODUCT_PACKAGE_JSON" | head -n1)"
RPM_VERSION="$(sed -n 's/^Version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$SPEC_FILE" | head -n1)"
RPM_RELEASE="$(sed -n 's/^Release:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$SPEC_FILE" | head -n1)"
[ -n "$PRODUCT_VERSION" ] || die "не удалось определить версию продукта из $PRODUCT_PACKAGE_JSON"
[ -n "$RPM_VERSION" ] || die "не удалось определить Version из $SPEC_FILE"
[ -n "$RPM_RELEASE" ] || die "не удалось определить Release из $SPEC_FILE"
version_re='^[0-9]+\.[0-9]+(\.[0-9]+)*$'
if ! [[ "$PRODUCT_VERSION" =~ $version_re ]]; then
    die "версия продукта '$PRODUCT_VERSION' из $PRODUCT_PACKAGE_JSON не в формате X.Y[.Z...] (только цифры и точки); суффиксы вроде -rc.1 не поддерживаются — нормализация суффикса не определена"
fi
if ! [[ "$RPM_VERSION" =~ $version_re ]]; then
    die "Version '$RPM_VERSION' в $SPEC_FILE не в формате X.Y[.Z...] (только цифры и точки); суффиксы вроде -rc.1 не поддерживаются — нормализация суффикса не определена"
fi
if ! [[ "$RPM_RELEASE" =~ ^[1-9][0-9]*$ ]]; then
    die "Release '$RPM_RELEASE' в $SPEC_FILE должен быть целым положительным числом ([1-9][0-9]*)"
fi
if [ "$RPM_VERSION" != "$PRODUCT_VERSION" ]; then
    die "Version в spec ($RPM_VERSION) не совпадает с версией продукта из opencode/package.json ($PRODUCT_VERSION): обновите Version/Release в $SPEC_FILE"
fi
# Версия и номер сборки порта для десктопного бинарника (передаются в cargo
# через окружение; для cross — через passthrough в Cross.toml).
export OPENCODE_RUNE_VERSION="$PRODUCT_VERSION"
export OPENCODE_RUNE_BUILD_NUMBER="$RPM_RELEASE"
if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "aarch64" ]; then
    [ -f "$CLI_PACKAGE_JSON" ] || die "не найден $CLI_PACKAGE_JSON для определения версии CLI"
    CLI_PRODUCT_VERSION="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CLI_PACKAGE_JSON" | head -n1)"
    [ -n "$CLI_PRODUCT_VERSION" ] || die "не удалось определить версию CLI из $CLI_PACKAGE_JSON"
    if [ "$CLI_PRODUCT_VERSION" != "$PRODUCT_VERSION" ]; then
        die "версия CLI из packages/cli/package.json ($CLI_PRODUCT_VERSION) не совпадает с версией продукта opencode/package.json ($PRODUCT_VERSION)"
    fi
fi
case "$DESKTOP_TARGET_DIR" in
    /*) ;;
    *) DESKTOP_TARGET_DIR="$OPENCODE_ROOT/$DESKTOP_TARGET_DIR" ;;
esac

PSDK_DIR="${PSDK_DIR:-$HOME/AuroraPlatformSDK/sdks/aurora_psdk}"
KEY="${AURORA_KEY:-$HOME/AuroraProject/regular_key.pem}"
CERT="${AURORA_CERT:-$HOME/AuroraProject/regular_cert.pem}"
SIGN="${AURORA_SIGN:-1}"
VALIDATE="${AURORA_VALIDATE:-1}"
INSTALL="${AURORA_INSTALL:-0}"
RUN="${AURORA_RUN:-0}"
DEVICE="${AURORA_DEVICE:-emulator}"

psdk_rpmbuild="$PSDK_DIR/usr/bin/rpmbuild"
sign_tool="$PSDK_DIR/usr/bin/rpmsign-external"
validator="$PSDK_DIR/usr/bin/rpm-validator"
rpm_configdir="$PSDK_DIR/usr/lib/rpm"
libpath="/lib64:/usr/lib64:$PSDK_DIR/usr/lib:$PSDK_DIR/lib64:$PSDK_DIR/usr/lib64"

command -v cargo >/dev/null || die "cargo не найден в PATH"
command -v rustc >/dev/null || die "rustc не найден в PATH"
if [ "$ARCH" = "armv7hl" ] || [ "$ARCH" = "aarch64" ]; then
    command -v cross >/dev/null || die "cross не найден в PATH (нужен cross 0.2.5+: cargo install cross --version 0.2.5 --locked)"
fi
command -v docker >/dev/null || die "docker не найден в PATH (нужен для сборки встроенного ssh из Dockerfile.ssh, а также cross и aarch64/armv7hl-strip)"
if [ "$ARCH" = "aarch64" ]; then
    if ! docker image inspect "$AARCH64_CROSS_IMAGE" >/dev/null 2>&1; then
        echo "==> сборка Docker-образа $AARCH64_CROSS_IMAGE (Dockerfile.aarch64)"
        docker build -f "$ROOT/Dockerfile.aarch64" -t "$AARCH64_CROSS_IMAGE" "$ROOT/rpm" || die "не удалось собрать $AARCH64_CROSS_IMAGE из $ROOT/Dockerfile.aarch64"
    fi
fi
if [ "$ARCH" = "armv7hl" ]; then
    if ! docker image inspect "$ARMV7HL_CROSS_IMAGE" >/dev/null 2>&1; then
        echo "==> сборка Docker-образа $ARMV7HL_CROSS_IMAGE (Dockerfile.armv7hl)"
        docker build -f "$ROOT/Dockerfile.armv7hl" -t "$ARMV7HL_CROSS_IMAGE" "$ROOT/rpm" || die "не удалось собрать $ARMV7HL_CROSS_IMAGE из $ROOT/Dockerfile.armv7hl"
    fi
fi
[ -x "$psdk_rpmbuild" ] || die "не найден rpmbuild из Platform SDK: $psdk_rpmbuild (задайте PSDK_DIR)"
if [ "$SIGN" = "1" ]; then
    [ -x "$sign_tool" ] || die "не найден rpmsign-external: $sign_tool (задайте PSDK_DIR или AURORA_SIGN=0)"
    [ -f "$KEY" ] || die "нет ключа подписи: $KEY (задайте AURORA_KEY или AURORA_SIGN=0)"
    [ -f "$CERT" ] || die "нет сертификата подписи: $CERT (задайте AURORA_CERT или AURORA_SIGN=0)"
fi
if [ "$VALIDATE" = "1" ]; then
    [ -x "$validator" ] || die "не найден rpm-validator: $validator (задайте PSDK_DIR или AURORA_VALIDATE=0)"
fi

echo "==> cargo: $(cargo --version), $(rustc --version)"
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "armv7hl" ]; then
    BUILD_MODE="cross"
else
    BUILD_MODE="нативно"
fi
echo "==> сборка opencode-desktop ($RUST_TARGET, $BUILD_MODE, Rune CPU-only, форк $RUNE_FORK_BRANCH@$RUNE_FORK_REV)"
[ -f "$DESKTOP_DIR/Cargo.toml" ] || die "не найден workspace opencode-desktop: $DESKTOP_DIR/Cargo.toml"
[ -f "$DESKTOP_DIR/Cargo.lock" ] || die "не найден lock-файл opencode-desktop: $DESKTOP_DIR/Cargo.lock"
mkdir -p "$AURORA_BUILD_DIR"
# Конфиг-патч Cargo не меняет packages/desktop/Cargo.toml и Cargo.lock:
# 23 прямые git-зависимости Rune перенаправляются на форк
# $RUNE_FORK_URL (ветка $RUNE_FORK_BRANCH, закреплённая ревизия $RUNE_FORK_REV),
# а lock-файл копируется из апстрима в отдельный путь
# (resolver.lockfile-path), чтобы сохранить версии остальных зависимостей.
CONFIG="$AURORA_BUILD_DIR/cargo-aurora-desktop.toml"
: > "$CONFIG"
printf '[resolver]\nlockfile-path = "%s/Cargo.lock"\n\n' "$AURORA_BUILD_DIR" >> "$CONFIG"
printf '[patch."https://github.com/anomalyco/rune"]\n' >> "$CONFIG"
add_rune_patch() {
    local name="$1"
    printf '%s = { git = "%s", rev = "%s" }\n' "$name" "$RUNE_FORK_URL" "$RUNE_FORK_REV" >> "$CONFIG"
}
add_rune_patch rune
add_rune_patch rune-codecs
add_rune_patch rune-core
add_rune_patch rune-dbus
add_rune_patch rune-deflate
add_rune_patch rune-jpeg
add_rune_patch rune-json
add_rune_patch rune-markdown
add_rune_patch rune-text
add_rune_patch rune-text-raster
add_rune_patch rune-kit-core
add_rune_patch rune-theme-opencode
add_rune_patch rune-i18n
add_rune_patch procwatch
add_rune_patch rune-knobs
add_rune_patch rune-mac
add_rune_patch rune-notify
add_rune_patch rune-perf-monitor
add_rune_patch rune-register
add_rune_patch rune-psychoscript
add_rune_patch rune-sha
add_rune_patch rune-toml
add_rune_patch rune-update
cp "$DESKTOP_DIR/Cargo.lock" "$AURORA_BUILD_DIR/Cargo.lock"
# --export-dynamic нужен для экспорта main (silica-qt5 booster и rpm-validator).
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "armv7hl" ]; then
    # cross видит только workspace packages/desktop и пути из volumes в
    # Cross.toml: .aurora-build (config + lock) и кэш Zig/Ghostty должны
    # быть экспортированы и смонтированы по тем же абсолютным путям.
    export AURORA_BUILD_DIR
    export GHOSTTY_VT_CACHE_DIR="$GHOSTTY_CACHE_DIR"
    mkdir -p "$GHOSTTY_VT_CACHE_DIR"
    if [ "$ARCH" = "aarch64" ]; then
        export CROSS_TARGET_AARCH64_UNKNOWN_LINUX_GNU_IMAGE="$AARCH64_CROSS_IMAGE"
        export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER="aarch64-linux-gnu-gcc-12"
    else
        export CROSS_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_IMAGE="$ARMV7HL_CROSS_IMAGE"
        export CARGO_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_LINKER="arm-linux-gnueabihf-gcc-12"
    fi
    (cd "$DESKTOP_DIR" && \
        CROSS_CONFIG="$ROOT/Cross.toml" \
        CARGO_TARGET_DIR="$DESKTOP_TARGET_DIR" \
        CARGO_BUILD_JOBS="$BUILD_JOBS" \
        CARGO_TERM_COLOR=never \
        RUSTFLAGS="-C link-arg=-Wl,--export-dynamic" \
        cross build --target "$RUST_TARGET" --config "$CONFIG" -p opencode-desktop --profile release-quick)
else
    (cd "$DESKTOP_DIR" && \
        CARGO_TARGET_DIR="$DESKTOP_TARGET_DIR" \
        CARGO_BUILD_JOBS="$BUILD_JOBS" \
        CARGO_TERM_COLOR=never \
        RUSTFLAGS="-C link-arg=-Wl,--export-dynamic" \
        cargo --config "$CONFIG" build -p opencode-desktop --profile release-quick)
fi

if [ "$ARCH" = "x86_64" ]; then
    BIN_SRC="$DESKTOP_TARGET_DIR/release-quick/opencode-desktop"
else
    BIN_SRC="$DESKTOP_TARGET_DIR/$RUST_TARGET/release-quick/opencode-desktop"
fi
[ -f "$BIN_SRC" ] || die "после сборки не найден бинарник: $BIN_SRC"
mkdir -p "$ROOT/bin/$ARCH"
install -m 0755 "$BIN_SRC" "$ROOT/bin/$ARCH/ru.lifeteo.opencode"
BIN="$ROOT/bin/$ARCH/ru.lifeteo.opencode"
echo "==> бинарник: $BIN ($(stat -c%s "$BIN") байт)"

echo "==> проверка ELF (архитектура, glibc/GLIBCXX/NEEDED/main)"
file "$BIN"
elf_header="$(readelf -h "$BIN")"
if [ "$ARCH" = "armv7hl" ]; then
    elf_class="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Class: *//p')"
    elf_machine="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Machine: *//p')"
    echo "    Class: $elf_class, Machine: $elf_machine"
    [ "$elf_class" = "ELF32" ] || die "ожидается 32-битный ELF для armv7hl, readelf -h показывает: $elf_class"
    case "$elf_machine" in
        ARM*) ;;
        *) die "ожидается ARM (armv7hl), readelf -h показывает Machine: $elf_machine" ;;
    esac
    printf '%s\n' "$elf_header" | grep -q 'Version5 EABI' || die "ожидается 32-битный ARM EABI5 (Version5 EABI)"
    printf '%s\n' "$elf_header" | grep -q 'hard-float ABI' || die "ожидается ARM hard-float ABI (armv7hl)"
    readelf -l "$BIN" | grep -q 'interpreter: /lib/ld-linux-armhf.so.3' || die "ожидается интерпретатор /lib/ld-linux-armhf.so.3"
fi
if [ "$ARCH" = "aarch64" ]; then
    elf_class="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Class: *//p')"
    elf_machine="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Machine: *//p')"
    echo "    Class: $elf_class, Machine: $elf_machine"
    [ "$elf_class" = "ELF64" ] || die "ожидается 64-битный ELF для aarch64, readelf -h показывает: $elf_class"
    case "$elf_machine" in
        AArch64*) ;;
        *) die "ожидается AArch64, readelf -h показывает Machine: $elf_machine" ;;
    esac
    readelf -l "$BIN" | grep -q 'interpreter: /lib/ld-linux-aarch64.so.1' || die "ожидается интерпретатор /lib/ld-linux-aarch64.so.1"
fi
readelf -d "$BIN" | grep NEEDED || true

glibc_versions="$(readelf --version-info "$BIN" | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBC_//' | sort -u || true)"
glibcxx_versions="$(readelf --version-info "$BIN" | grep -oE 'GLIBCXX_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBCXX_//' | sort -u || true)"

check_max_version() {
    local label="$1" found="$2" limit="$3" max
    max="$(printf '%s\n' "$found" | sed '/^$/d' | sort -V | tail -n1)"
    if [ -z "$max" ]; then
        echo "    $label: не требуется"
        return 0
    fi
    echo "    $label max: $max (допустимо <= $limit)"
    if [ "$max" != "$limit" ] && [ "$(printf '%s\n%s\n' "$max" "$limit" | sort -V | tail -n1)" = "$max" ]; then
        die "$label $max новее допустимого $limit для Aurora 5.1/5.2 (glibc 2.38, libstdc++ 6.0.30); пересоберите тулчейном GCC 12 с glibc не новее 2.38 (образ Ubuntu 22.04 даёт glibc 2.35)"
    fi
}

check_max_version GLIBC "$glibc_versions" 2.38
check_max_version GLIBCXX "$glibcxx_versions" 3.4.30
readelf -Ws "$BIN" | grep -E ' main$' | head -n 3 || true

if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "aarch64" ]; then
    # Встроенный opencode-cli (Bun single-file executable): payload в конце ELF,
    # поэтому strip для него запрещён (как в upstream package-linux.sh).
    case "$ARCH" in
        x86_64) CLI_TARGET="linux-x64" ;;
        aarch64) CLI_TARGET="linux-arm64" ;;
    esac
    if [ -z "${AURORA_CLI_VERSION:-}" ]; then
        [ -f "$CLI_PACKAGE_JSON" ] || die "не найден $CLI_PACKAGE_JSON для определения версии CLI (задайте AURORA_CLI_VERSION)"
        AURORA_CLI_VERSION="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CLI_PACKAGE_JSON" | head -n1)"
    fi
    [ -n "$AURORA_CLI_VERSION" ] || die "не удалось определить AURORA_CLI_VERSION из $CLI_PACKAGE_JSON"
    if [ "$AURORA_CLI_VERSION" != "$PRODUCT_VERSION" ]; then
        die "AURORA_CLI_VERSION ($AURORA_CLI_VERSION) не совпадает с версией продукта/Version RPM ($PRODUCT_VERSION): override допустим только равный версии продукта"
    fi
    cli_default_dir="$AURORA_BUILD_DIR/opencode-cli-$ARCH"
    cli_dir="$cli_default_dir"
    cli_ready=0
    if [ -n "${AURORA_CLI_DIR:-}" ]; then
        if [ -s "$AURORA_CLI_DIR/opencode-cli" ] && [ -x "$AURORA_CLI_DIR/opencode-cli" ]; then
            cli_dir_version=""
            if [ -f "$AURORA_CLI_DIR/opencode-cli.version" ]; then
                cli_dir_version="$(tr -d '[:space:]' < "$AURORA_CLI_DIR/opencode-cli.version")"
            fi
            if [ "$cli_dir_version" = "$AURORA_CLI_VERSION" ]; then
                cli_dir="$AURORA_CLI_DIR"
                cli_ready=1
                echo "==> opencode-cli: используем $cli_dir/opencode-cli"
            else
                echo "==> opencode-cli: в AURORA_CLI_DIR=$AURORA_CLI_DIR версия '$cli_dir_version' не совпадает с $AURORA_CLI_VERSION, используем $cli_default_dir"
            fi
        else
            echo "==> opencode-cli: в AURORA_CLI_DIR=$AURORA_CLI_DIR нет готового opencode-cli, используем $cli_default_dir"
        fi
    fi
    if [ "$cli_ready" = "0" ]; then
        if [ "${AURORA_CLI_FETCH:-0}" = "1" ]; then
            cli_cached_version=""
            if [ -f "$cli_default_dir/opencode-cli.version" ]; then
                cli_cached_version="$(tr -d '[:space:]' < "$cli_default_dir/opencode-cli.version")"
            fi
            # Кэш fetch-режима — только версионный: артефакт без opencode-cli.source,
            # чтобы не путать его с локальной сборкой по состоянию исходников.
            if [ -s "$cli_default_dir/opencode-cli" ] && [ -x "$cli_default_dir/opencode-cli" ] && [ "$cli_cached_version" = "$AURORA_CLI_VERSION" ] && [ ! -f "$cli_default_dir/opencode-cli.source" ]; then
                cli_dir="$cli_default_dir"
                cli_ready=1
                echo "==> opencode-cli: AURORA_CLI_FETCH=1, кэш $cli_dir уже содержит $AURORA_CLI_VERSION"
            else
                command -v node >/dev/null || die "node не найден в PATH: нужен для scripts/fetch-cli.mjs (AURORA_CLI_FETCH=1, версия CLI $AURORA_CLI_VERSION); отключите AURORA_CLI_FETCH, положите готовый opencode-cli в AURORA_CLI_DIR или установите Bun 1.4.4 для локальной сборки"
                [ -f "$DESKTOP_DIR/scripts/fetch-cli.mjs" ] || die "не найден $DESKTOP_DIR/scripts/fetch-cli.mjs"
                echo "==> opencode-cli: AURORA_CLI_FETCH=1 — загрузка официального $AURORA_CLI_VERSION в $cli_default_dir"
                node "$DESKTOP_DIR/scripts/fetch-cli.mjs" --target "$CLI_TARGET" --dest "$cli_default_dir" --version "$AURORA_CLI_VERSION" || die "не удалось получить opencode-cli версии $AURORA_CLI_VERSION (fetch-cli.mjs, $CLI_TARGET)"
                rm -f "$cli_default_dir/opencode-cli.source"
                cli_dir="$cli_default_dir"
            fi
        else
            [ -x "$ROOT/build-cli.sh" ] || die "не найден исполняемый $ROOT/build-cli.sh для локальной сборки opencode-cli (либо задайте AURORA_CLI_DIR или AURORA_CLI_FETCH=1)"
            echo "==> opencode-cli: локальная сборка из форка ($ARCH → $cli_default_dir)"
            if ! "$ROOT/build-cli.sh" "$ARCH" "$cli_default_dir"; then
                die "не удалось собрать opencode-cli $AURORA_CLI_VERSION локально ($ARCH): требуется Bun 1.4.4 (установите Bun или задайте BUN_BIN), сеть для bun install и binutils; либо задайте AURORA_CLI_DIR=<готовый каталог с opencode-cli/opencode-cli.version>, либо включите явную загрузку официального CLI AURORA_CLI_FETCH=1 (node 18+ и npm)"
            fi
            cli_dir="$cli_default_dir"
        fi
    fi
    [ -s "$cli_dir/opencode-cli" ] || die "opencode-cli пуст или отсутствует: $cli_dir/opencode-cli"
    [ -x "$cli_dir/opencode-cli" ] || die "opencode-cli не исполняемый: $cli_dir/opencode-cli"
    install -m 0755 "$cli_dir/opencode-cli" "$ROOT/bin/$ARCH/opencode-cli"
    printf '%s\n' "$AURORA_CLI_VERSION" > "$ROOT/bin/$ARCH/opencode-cli.version"
    chmod 0644 "$ROOT/bin/$ARCH/opencode-cli.version"
    CLI_BIN="$ROOT/bin/$ARCH/opencode-cli"
    if [ "$ARCH" = "x86_64" ]; then
        cli_ver_out="$("$CLI_BIN" --version 2>&1 | head -n1 | tr -d '\r' || true)"
        case " $cli_ver_out " in
            *" v${AURORA_CLI_VERSION} "*) ;;
            *) die "opencode-cli --version: ожидается 'opencode v$AURORA_CLI_VERSION', получено: $cli_ver_out" ;;
        esac
    else
        echo "==> opencode-cli: $ARCH — запуск на хосте невозможен; ELF/GLIBC проверены, версия бинарника не проверена запуском (AURORA_CLI_VERSION=$AURORA_CLI_VERSION из version-файла/build-cli/fetch-cli)"
    fi
    echo "==> opencode-cli: $CLI_BIN ($(stat -c%s "$CLI_BIN") байт, версия $AURORA_CLI_VERSION)"
    if [ "$ARCH" = "aarch64" ]; then
        cli_header="$(readelf -h "$CLI_BIN")"
        cli_class="$(printf '%s\n' "$cli_header" | sed -n 's/^ *Class: *//p')"
        cli_machine="$(printf '%s\n' "$cli_header" | sed -n 's/^ *Machine: *//p')"
        echo "    CLI Class: $cli_class, Machine: $cli_machine"
        [ "$cli_class" = "ELF64" ] || die "opencode-cli: ожидается ELF64, получено: $cli_class"
        case "$cli_machine" in
            AArch64*) ;;
            *) die "opencode-cli: ожидается AArch64, получено: $cli_machine" ;;
        esac
        readelf -l "$CLI_BIN" | grep -q 'interpreter: /lib/ld-linux-aarch64.so.1' || die "opencode-cli: ожидается интерпретатор /lib/ld-linux-aarch64.so.1"
    fi
    cli_glibc_versions="$(readelf --version-info "$CLI_BIN" | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBC_//' | sort -u || true)"
    check_max_version GLIBC "$cli_glibc_versions" 2.38
fi

# Встроенный ssh (для всех архитектур): firejail с --private-bin=<пакет>
# скрывает системный /usr/bin/ssh, поэтому SSH-плагин запускает свой бинарь
# из %{_libexecdir}/%{name}/ssh (на устройстве /opt/app/<пакет>/<ver>/libexec/ssh).
build_ssh
SSH_BIN="$ROOT/bin/$ARCH/ssh"
[ -s "$SSH_BIN" ] || die "встроенный ssh пуст или отсутствует: $SSH_BIN"
[ -x "$SSH_BIN" ] || die "встроенный ssh не исполняемый: $SSH_BIN"
echo "==> ssh: $SSH_BIN ($(stat -c%s "$SSH_BIN") байт)"
echo "==> проверка ELF встроенного ssh (архитектура, glibc/GLIBCXX/NEEDED, без libcrypto/libssl/libz)"
file "$SSH_BIN"
ssh_header="$(readelf -h "$SSH_BIN")"
ssh_class="$(printf '%s\n' "$ssh_header" | sed -n 's/^ *Class: *//p')"
ssh_machine="$(printf '%s\n' "$ssh_header" | sed -n 's/^ *Machine: *//p')"
echo "    ssh Class: $ssh_class, Machine: $ssh_machine"
case "$ARCH" in
    x86_64)
        [ "$ssh_class" = "ELF64" ] || die "ssh x86_64: ожидается ELF64, получено: $ssh_class"
        case "$ssh_machine" in
            *X86-64*) ;;
            *) die "ssh x86_64: ожидается X86-64, получено: $ssh_machine" ;;
        esac
        ;;
    aarch64)
        [ "$ssh_class" = "ELF64" ] || die "ssh aarch64: ожидается ELF64, получено: $ssh_class"
        case "$ssh_machine" in
            AArch64*) ;;
            *) die "ssh aarch64: ожидается AArch64, получено: $ssh_machine" ;;
        esac
        ;;
    armv7hl)
        [ "$ssh_class" = "ELF32" ] || die "ssh armv7hl: ожидается ELF32, получено: $ssh_class"
        case "$ssh_machine" in
            ARM*) ;;
            *) die "ssh armv7hl: ожидается ARM, получено: $ssh_machine" ;;
        esac
        printf '%s\n' "$ssh_header" | grep -q 'Version5 EABI' || die "ssh armv7hl: ожидается ARM EABI5 (Version5 EABI)"
        printf '%s\n' "$ssh_header" | grep -q 'hard-float ABI' || die "ssh armv7hl: ожидается ARM hard-float ABI"
        ;;
esac
ssh_needed="$(readelf -d "$SSH_BIN" | grep NEEDED || true)"
printf '%s\n' "$ssh_needed"
if printf '%s\n' "$ssh_needed" | grep -Eq 'libcrypto|libssl|libz\.so|libstdc\+\+'; then
    die "ssh не должен зависеть от динамических libcrypto/libssl/libz/libstdc++: $SSH_BIN"
fi
ssh_dynamic="$(readelf -d "$SSH_BIN")"
if printf '%s\n' "$ssh_dynamic" | grep -Eq 'R(UN)?PATH'; then
    die "у ssh не должно быть RPATH/RUNPATH: $SSH_BIN"
fi
ssh_phdr="$(readelf -l "$SSH_BIN")"
case "$ARCH" in
    aarch64) printf '%s\n' "$ssh_phdr" | grep -q 'interpreter: /lib/ld-linux-aarch64.so.1' || die "ssh aarch64: ожидается интерпретатор /lib/ld-linux-aarch64.so.1" ;;
    armv7hl) printf '%s\n' "$ssh_phdr" | grep -q 'interpreter: /lib/ld-linux-armhf.so.3' || die "ssh armv7hl: ожидается интерпретатор /lib/ld-linux-armhf.so.3" ;;
esac
ssh_glibc_versions="$(readelf --version-info "$SSH_BIN" | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBC_//' | sort -u || true)"
ssh_glibcxx_versions="$(readelf --version-info "$SSH_BIN" | grep -oE 'GLIBCXX_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBCXX_//' | sort -u || true)"
check_max_version GLIBC "$ssh_glibc_versions" 2.38
check_max_version GLIBCXX "$ssh_glibcxx_versions" 3.4.30
if [ "$ARCH" = "x86_64" ]; then
    ssh_ver_out="$("$SSH_BIN" -V 2>&1 | head -n1 | tr -d '\r' || true)"
    case "$ssh_ver_out" in
        OpenSSH_*) ;;
        *) die "ssh -V: ожидается 'OpenSSH_...', получено: $ssh_ver_out" ;;
    esac
    echo "    ssh -V: $ssh_ver_out"
else
    echo "==> ssh: $ARCH — запуск на хосте невозможен; ELF/GLIBC/NEEDED проверены"
fi

# opencode-desktop стрипаем отдельно до rpmbuild (как upstream package-linux.sh
# с --export-dynamic): экспортированный main в .dynsym должен сохраниться.
if [ "$ARCH" = "x86_64" ]; then
    command -v strip >/dev/null || die "strip не найден в PATH (binutils)"
    strip --strip-unneeded "$BIN"
else
    # Хостовый strip (binutils 2.41) не поддерживает AArch64/ARM — стрипаем
    # кросс-инструментом из того же образа, что и cross-сборка.
    case "$ARCH" in
        aarch64)
            strip_image="$AARCH64_CROSS_IMAGE"
            strip_tool="aarch64-linux-gnu-strip"
            ;;
        armv7hl)
            strip_image="$ARMV7HL_CROSS_IMAGE"
            strip_tool="arm-linux-gnueabihf-strip"
            ;;
    esac
    docker run --rm --user "$(id -u):$(id -g)" \
        -v "$(dirname "$BIN"):$(dirname "$BIN")" \
        "$strip_image" \
        "$strip_tool" --strip-unneeded "$BIN"
fi
readelf -Ws "$BIN" | grep -E ' main$' >/dev/null || die "после strip у $BIN пропал экспортированный символ main"
echo "==> после strip: $BIN ($(stat -c%s "$BIN") байт), main экспортирован"

echo "==> rpmbuild (Platform SDK, $ARCH)"
rm -rf "$ROOT/.rpmbuild" "$ROOT/.rpmtmp"
mkdir -p "$ROOT/.rpmtmp"

# Пустые хуки безопасны для всех архитектур; vendor запрещён валидатором;
# __os_install_post повторяет штатную цепочку PSDK (compress/strip/note).
# Для всех архитектур __strip заменён на /bin/true: opencode-cli (Bun single-file)
# нельзя стрипать (payload в конце ELF), а opencode-desktop уже stripped выше
# (для aarch64/armv7hl — кросс-strip из соответствующего образа).
# Payload RPM сжимается zstd-19 вместо штатного gzip -9: RPM 4.16.1.3 из PSDK
# и на устройстве (5.1.6 armv7hl: ldd /usr/bin/rpm2cpio → librpmio/libzstd,
# /usr/bin/zstd отсутствует) читает его, валидатор проходит, размер RPM
# меньше примерно на 25%.
RPM_MACROS=(--define "__spec_install_custom_pre %{nil}"
            --define "__spec_check_custom_pre %{nil}"
            --define "vendor %{nil}"
            --define "__os_install_post %{_rpmconfigdir}/brp-compress %{?_prefix}; %{_rpmconfigdir}/brp-strip %{__strip}; %{_rpmconfigdir}/brp-strip-static-archive %{__strip}; %{_rpmconfigdir}/brp-strip-comment-note %{__strip} %{__objdump}"
            --define "__strip /bin/true"
            --define "_binary_payload w19T0.zstdio")

LD_LIBRARY_PATH="$libpath" RPM_CONFIGDIR="$rpm_configdir" \
    "$psdk_rpmbuild" -bb \
    --target "$ARCH" \
    "${RPM_MACROS[@]}" \
    --define "_topdir $ROOT/.rpmbuild" \
    --define "_tmpdir $ROOT/.rpmtmp" \
    --define "aurora_root $ROOT" \
    "$ROOT/rpm/ru.lifeteo.opencode.spec"

RPM="$ROOT/.rpmbuild/RPMS/$ARCH/ru.lifeteo.opencode-$RPM_VERSION-$RPM_RELEASE.$ARCH.rpm"
[ -f "$RPM" ] || die "RPM не собрался: ожидается $RPM"
echo "==> RPM: $RPM"

run_psdk() {
    local tool="$1"
    shift
    LD_LIBRARY_PATH="$libpath" \
    OPENSSL_CONF="$PSDK_DIR/etc/pki/tls/openssl.cnf" \
    OPENSSL_ENGINES="$PSDK_DIR/usr/lib/engines-1.1" \
        "$tool" "$@"
}

if [ "$SIGN" = "1" ]; then
    echo "==> подпись (rpmsign-external)"
    run_psdk "$sign_tool" sign --key "$KEY" --cert "$CERT" "$RPM" || die "rpmsign-external sign завершился с ошибкой"
    echo "==> rpmsign-external dump"
    run_psdk "$sign_tool" dump "$RPM" || die "rpmsign-external dump завершился с ошибкой"
else
    echo "==> подпись пропущена (AURORA_SIGN=0)"
fi

if [ "$VALIDATE" = "1" ]; then
    echo "==> rpm-validator -p regular"
    validator_rc=0
    run_psdk "$validator" -p regular "$RPM" || validator_rc=$?
    case "$validator_rc" in
        0) echo "==> rpm-validator: OK" ;;
        2) echo "==> rpm-validator: OK (с замечаниями)" ;;
        *) die "rpm-validator вернул код $validator_rc" ;;
    esac
else
    echo "==> валидация пропущена (AURORA_VALIDATE=0)"
fi

if [ "$INSTALL" = "1" ]; then
    command -v audb >/dev/null || die "нужен audb (cargo install audb-client --version 0.4.2 --locked)"
    echo "==> установка через audb (устройство: $DEVICE)"
    audb --device "$DEVICE" package install "$RPM"
fi

if [ "$RUN" = "1" ]; then
    command -v audb >/dev/null || die "нужен audb (cargo install audb-client --version 0.4.2 --locked)"
    echo "==> перезапуск приложения (устройство: $DEVICE)"
    audb --device "$DEVICE" app stop ru.lifeteo.opencode >/dev/null 2>&1 || true
    audb --device "$DEVICE" app launch ru.lifeteo.opencode
fi

echo
echo "RPM:      $RPM"
echo "binary:   $BIN"
echo "логи:     audb --device $DEVICE logs -n 200   (или journalctl -f по root SSH; на 5.2.0.180 нет --namespace=apps)"
