#!/usr/bin/env bash
# Сборка приложения OpenCode (Rune) для ОС Аврора и RPM:
#   x86_64 — эмулятор AuroraOS-5.2.0.180: реальный opencode-desktop
#            (packages/desktop) с локальным форком Rune через config-патч Cargo;
#   armv7hl — устройства Aurora 5.1/5.2 (MVK-T2101 и др., 32-битный userspace):
#            пока MVP-крейт opencode/aurora (cross build).
#
#   ./build.sh                 # x86_64 (по умолчанию): cargo build → rpmbuild PSDK → подпись → валидация
#   ./build.sh armv7hl         # armv7hl: cross build → rpmbuild PSDK → подпись → валидация
#   AURORA_SIGN=0 ./build.sh   # без подписи
#   AURORA_VALIDATE=0 ./build.sh
#   AURORA_INSTALL=1 ./build.sh  # установить RPM в запущенный эмулятор через audb
#   AURORA_RUN=1 ./build.sh      # остановить и заново запустить приложение в эмуляторе
#   AURORA_DEVICE=mvk AURORA_INSTALL=1 AURORA_RUN=1 ./build.sh armv7hl  # установка/запуск на устройстве
#
# Для armv7hl нужны cross (0.2.5+) и Docker; тулчейн Rust 1.99.1 закреплён в
# aurora/rust-toolchain.toml. Сборка идёт в target-cross-armv7hl, отдельно от
# нативного target/.
#
# Переменные:
#   AURORA_DEVICE  устройство для audb (по умолчанию emulator; например mvk)
#   PSDK_DIR       Platform SDK (по умолчанию $HOME/AuroraPlatformSDK/sdks/aurora_psdk)
#   AURORA_KEY     ключ подписи (по умолчанию $HOME/AuroraProject/regular_key.pem)
#   AURORA_CERT    сертификат (по умолчанию $HOME/AuroraProject/regular_cert.pem)
#   AURORA_SIGN    подписывать RPM (по умолчанию 1)
#   AURORA_VALIDATE проверять rpm-validator -p regular (по умолчанию 1)
#   AURORA_INSTALL устанавливать через audb (по умолчанию 0)
#   AURORA_RUN     остановить и запустить приложение через audb (по умолчанию 0)
#   AURORA_DESKTOP_TARGET_DIR  target-каталог opencode-desktop для x86_64
#                   (по умолчанию opencode/aurora/target-desktop)
#   AURORA_BUILD_JOBS  число параллельных задач cargo (по умолчанию 8)
#
# Содержимое ключей и сертификатов не печатается.

set -euo pipefail
# Английский вывод readelf/file/rpmbuild: парсинг ELF-заголовка ниже рассчитан
# на нелокализованные названия полей (Class/Machine/Version5 EABI).
export LC_ALL=C

ROOT="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
OPENCODE_ROOT="$(cd "$ROOT/../.." && pwd)"
REPO_ROOT="$(cd "$OPENCODE_ROOT/.." && pwd)"
APP_DIR="$OPENCODE_ROOT/aurora"
DESKTOP_DIR="$OPENCODE_ROOT/packages/desktop"
RUNE_FORK="$REPO_ROOT/rune-aurora"
AURORA_BUILD_DIR="$ROOT/.aurora-build"
DESKTOP_TARGET_DIR="${AURORA_DESKTOP_TARGET_DIR:-$APP_DIR/target-desktop}"
BUILD_JOBS="${AURORA_BUILD_JOBS:-8}"
case "$DESKTOP_TARGET_DIR" in
    /*) ;;
    *) DESKTOP_TARGET_DIR="$OPENCODE_ROOT/$DESKTOP_TARGET_DIR" ;;
esac

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

ARCH="${1:-x86_64}"
case "$ARCH" in
    x86_64)
        RUST_TARGET="x86_64-unknown-linux-gnu"
        TARGET_DIR="$APP_DIR/target"
        ;;
    armv7hl)
        RUST_TARGET="armv7-unknown-linux-gnueabihf"
        TARGET_DIR="$APP_DIR/target-cross-armv7hl"
        ;;
    *) die "поддерживается x86_64 (эмулятор) и armv7hl (устройства Aurora 5.1/5.2), получено: $ARCH" ;;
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
if [ "$ARCH" = "armv7hl" ]; then
    command -v cross >/dev/null || die "cross не найден в PATH (нужен cross 0.2.5+: cargo install cross --version 0.2.5 --locked)"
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
if [ "$ARCH" = "armv7hl" ]; then
    echo "==> cross: $(cross --version 2>/dev/null | head -n1 || true)"
    echo "==> сборка opencode/aurora ($RUST_TARGET, cross, Rune CPU-only)"
    # opencode/aurora зависит от ../../rune-aurora/crates/rune (локальный форк
    # Rune вне workspace): Cross.toml монтирует корень OpenCodeAurora по тому же
    # пути, чтобы относительный path-путь работал в контейнере.
    AURORA_REPO_ROOT="$(cd "$APP_DIR/../.." && pwd)"
    [ -d "$AURORA_REPO_ROOT/rune-aurora/crates/rune" ] || die "не найден локальный форк Rune: $AURORA_REPO_ROOT/rune-aurora/crates/rune"
    export AURORA_REPO_ROOT
    (cd "$APP_DIR" && CARGO_TARGET_DIR="$TARGET_DIR" cross build --release --target "$RUST_TARGET")
else
    echo "==> сборка opencode-desktop ($RUST_TARGET, нативно, Rune CPU-only через локальный форк)"
    [ -d "$RUNE_FORK/crates/rune" ] || die "не найден локальный форк Rune: $RUNE_FORK/crates/rune"
    [ -f "$DESKTOP_DIR/Cargo.toml" ] || die "не найден workspace opencode-desktop: $DESKTOP_DIR/Cargo.toml"
    [ -f "$DESKTOP_DIR/Cargo.lock" ] || die "не найден lock-файл opencode-desktop: $DESKTOP_DIR/Cargo.lock"
    mkdir -p "$AURORA_BUILD_DIR"
    # Конфиг-патч Cargo не меняет packages/desktop/Cargo.toml и Cargo.lock:
    # 19 прямых git-зависимостей Rune перенаправляются на локальный форк, а
    # lock-файл копируется из апстрима в отдельный путь (resolver.lockfile-path),
    # чтобы сохранить версии остальных зависимостей.
    CONFIG="$AURORA_BUILD_DIR/cargo-aurora-desktop.toml"
    : > "$CONFIG"
    printf '[resolver]\nlockfile-path = "%s/Cargo.lock"\n\n' "$AURORA_BUILD_DIR" >> "$CONFIG"
    printf '[patch."https://github.com/anomalyco/rune"]\n' >> "$CONFIG"
    add_rune_patch() {
        local name="$1" rel="$2" path="$RUNE_FORK/$2"
        [ -f "$path/Cargo.toml" ] || die "в форке Rune нет крейта $name: $path/Cargo.toml"
        printf '%s = { path = "%s" }\n' "$name" "$path" >> "$CONFIG"
    }
    add_rune_patch rune crates/rune
    add_rune_patch rune-codecs crates/rune-codecs
    add_rune_patch rune-core crates/rune-core
    add_rune_patch rune-deflate crates/rune-deflate
    add_rune_patch rune-jpeg crates/rune-jpeg
    add_rune_patch rune-json crates/rune-json
    add_rune_patch rune-markdown crates/rune-markdown
    add_rune_patch rune-text crates/rune-text
    add_rune_patch rune-kit-core crates/rune-kit-core
    add_rune_patch rune-theme-opencode themes/opencode
    add_rune_patch rune-i18n crates/rune-i18n
    add_rune_patch procwatch crates/procwatch
    add_rune_patch rune-knobs crates/rune-knobs
    add_rune_patch rune-mac crates/rune-mac
    add_rune_patch rune-notify crates/rune-notify
    add_rune_patch rune-perf-monitor crates/rune-perf-monitor
    add_rune_patch rune-register crates/rune-register
    add_rune_patch rune-psychoscript crates/rune-psychoscript
    add_rune_patch rune-update crates/rune-update
    cp "$DESKTOP_DIR/Cargo.lock" "$AURORA_BUILD_DIR/Cargo.lock"
    # --export-dynamic нужен для экспорта main (silica-qt5 booster и rpm-validator).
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
    BIN_SRC="$TARGET_DIR/$RUST_TARGET/release/opencode-aurora-mvp"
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

echo "==> rpmbuild (Platform SDK, $ARCH)"
rm -rf "$ROOT/.rpmbuild" "$ROOT/.rpmtmp"
mkdir -p "$ROOT/.rpmtmp"

# Пустые хуки безопасны для всех архитектур; vendor запрещён валидатором;
# __os_install_post повторяет штатную цепочку PSDK (compress/strip/note).
# Для armv7hl хост-команда strip не понимает ARM-ELF и печатает предупреждение
# "Unable to recognise the format", но бинарник уже stripped профилем cargo
# (strip = true), поэтому на содержимое RPM это не влияет.
RPM_MACROS=(--define "__spec_install_custom_pre %{nil}"
            --define "__spec_check_custom_pre %{nil}"
            --define "vendor %{nil}"
            --define "__os_install_post %{_rpmconfigdir}/brp-compress %{?_prefix}; %{_rpmconfigdir}/brp-strip %{__strip}; %{_rpmconfigdir}/brp-strip-static-archive %{__strip}; %{_rpmconfigdir}/brp-strip-comment-note %{__strip} %{__objdump}")

LD_LIBRARY_PATH="$libpath" RPM_CONFIGDIR="$rpm_configdir" \
    "$psdk_rpmbuild" -bb \
    --target "$ARCH" \
    "${RPM_MACROS[@]}" \
    --define "_topdir $ROOT/.rpmbuild" \
    --define "_tmpdir $ROOT/.rpmtmp" \
    --define "aurora_root $ROOT" \
    "$ROOT/rpm/ru.lifeteo.opencode.spec"

RPM="$ROOT/.rpmbuild/RPMS/$ARCH/ru.lifeteo.opencode-0.1.0-1.$ARCH.rpm"
if [ ! -f "$RPM" ]; then
    RPM="$(find "$ROOT/.rpmbuild/RPMS" -name 'ru.lifeteo.opencode-*.rpm' | head -n1 || true)"
fi
[ -n "$RPM" ] && [ -f "$RPM" ] || die "RPM не собрался"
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
