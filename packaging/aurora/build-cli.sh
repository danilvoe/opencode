#!/usr/bin/env bash
# Воспроизводимая сборка opencode-cli из локального форка opencode для ОС Аврора.
#
#   ./build-cli.sh <x86_64|aarch64> <dest-dir>
#
# Скрипт работает из любого cwd (корень opencode определяет от своего пути) и
# собирает headless CLI (--skip-web-ui, без встроенного web UI для внешнего
# браузера) из packages/cli текущего дерева:
#   x86_64  -> OPENCODE_TARGET=linux-x64-baseline
#              (packages/cli/dist/cli-linux-x64-baseline/bin/opencode)
#   aarch64 -> OPENCODE_TARGET=linux-arm64
#              (packages/cli/dist/cli-linux-arm64/bin/opencode)
# с OPENCODE_VERSION из корневого package.json и OPENCODE_CHANNEL=latest.
#
# Требуется Bun 1.4.4 (версия из packageManager корневого package.json). Путь к
# бинарю Bun можно задать BUN_BIN (каталог бинаря добавляется в PATH, чтобы
# внутренние вызовы `bun` в script/build.ts брали тот же Bun). Перед сборкой
# выполняется `bun install --frozen-lockfile` в корне opencode (lockfile не
# меняется; сеть нужна для первой установки/после изменения lockfile).
#
# Результат в <dest-dir>:
#   opencode-cli            собранный бинарник (0755)
#   opencode-cli.version    версия продукта (например, 2.6.6)
#   opencode-cli.source     ключ состояния исходников: версия, архитектура,
#                           target, git rev HEAD и dirty-признак с sha256 diff
#                           и неотслеживаемых файлов
#
# Кэш: если в <dest-dir> уже есть непустой исполняемый opencode-cli,
# opencode-cli.version совпадает с версией, а opencode-cli.source равен
# текущему ключу состояния исходников — сборка пропускается (cache hit). Любая
# правка исходников, даже без коммита, меняет dirty-ключ и вызывает пересборку.
# При ошибке сборки/проверки <dest-dir> не меняется: готовый бинарник
# подменяется только после успешной проверки артефакта, атомарно через
# временные файлы в <dest-dir>.
#
# Проверки артефакта: ELF64 нужной архитектуры (readelf -h), для aarch64 —
# интерпретатор /lib/ld-linux-aarch64.so.1; максимальная GLIBC <= 2.38
# (readelf --version-info); для x86_64 — запуск `<binary> --version` и
# проверка `opencode v<версия>`. Для aarch64 запуск на x86_64-хосте невозможен:
# ELF/GLIBC проверяются, версия берётся из OPENCODE_VERSION.

set -euo pipefail
# Английский вывод readelf: парсинг Class/Machine ниже рассчитан на
# нелокализованные названия полей.
export LC_ALL=C

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

usage() {
    printf 'Использование: %s <x86_64|aarch64> <dest-dir>\n' "$(basename "$0")" >&2
}

if [ "$#" -eq 1 ] && { [ "$1" = "-h" ] || [ "$1" = "--help" ]; }; then
    usage
    exit 0
fi
if [ "$#" -ne 2 ]; then
    usage
    die "ожидаются архитектура и каталог назначения"
fi

SHIM_DIR=""
TMP_BIN=""
TMP_VER=""
TMP_SRC=""
cleanup() {
    if [ -n "$TMP_BIN" ]; then rm -f "$TMP_BIN" || true; fi
    if [ -n "$TMP_VER" ]; then rm -f "$TMP_VER" || true; fi
    if [ -n "$TMP_SRC" ]; then rm -f "$TMP_SRC" || true; fi
    if [ -n "$SHIM_DIR" ]; then rm -rf "$SHIM_DIR" || true; fi
    return 0
}
trap cleanup EXIT

SCRIPT_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
OPENCODE_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PRODUCT_PACKAGE_JSON="$OPENCODE_ROOT/package.json"
CLI_PACKAGE_JSON="$OPENCODE_ROOT/packages/cli/package.json"
CLI_DIR="$OPENCODE_ROOT/packages/cli"

ARCH="$1"
DEST_DIR="$2"
case "$ARCH" in
    x86_64)
        CLI_TARGET="linux-x64-baseline"
        ;;
    aarch64)
        CLI_TARGET="linux-arm64"
        ;;
    *)
        usage
        die "поддерживаются только x86_64 и aarch64 (Bun CLI для armv7hl не собирается), получено: '$ARCH'"
        ;;
esac
[ -n "$DEST_DIR" ] || die "пустой путь <dest-dir>"

[ -f "$PRODUCT_PACKAGE_JSON" ] || die "не найден $PRODUCT_PACKAGE_JSON: build-cli.sh должен лежать в packaging/aurora репозитория opencode"
[ -f "$CLI_PACKAGE_JSON" ] || die "не найден $CLI_PACKAGE_JSON"
[ -f "$CLI_DIR/script/build.ts" ] || die "не найден $CLI_DIR/script/build.ts"

version="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$PRODUCT_PACKAGE_JSON" | head -n1)"
[ -n "$version" ] || die "не удалось определить версию продукта из $PRODUCT_PACKAGE_JSON"
[[ "$version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)*$ ]] || die "версия продукта '$version' из $PRODUCT_PACKAGE_JSON не в формате X.Y[.Z...]"
cli_version="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CLI_PACKAGE_JSON" | head -n1)"
[ -n "$cli_version" ] || die "не удалось определить версию CLI из $CLI_PACKAGE_JSON"
[ "$cli_version" = "$version" ] || die "версия CLI из packages/cli/package.json ($cli_version) не совпадает с версией продукта opencode/package.json ($version)"

expected_bun="$(sed -n 's/.*"packageManager"[[:space:]]*:[[:space:]]*"bun@\([^"]*\)".*/\1/p' "$PRODUCT_PACKAGE_JSON" | head -n1)"
[ -n "$expected_bun" ] || die "не удалось определить требуемую версию Bun из packageManager в $PRODUCT_PACKAGE_JSON"

command -v git >/dev/null 2>&1 || die "git не найден в PATH: нужен для ключа состояния исходников"
command -v sha256sum >/dev/null 2>&1 || die "sha256sum не найден в PATH (coreutils)"

git -C "$OPENCODE_ROOT" rev-parse --verify HEAD >/dev/null 2>&1 || die "не удалось определить HEAD git в $OPENCODE_ROOT"
git_rev="$(git -C "$OPENCODE_ROOT" rev-parse HEAD)"
dirty=0
diff_sha="-"
untracked_sha="-"
if [ -n "$(git -C "$OPENCODE_ROOT" status --porcelain --untracked-files=normal 2>/dev/null)" ]; then
    dirty=1
    diff_sha="$(git -C "$OPENCODE_ROOT" diff HEAD --binary | sha256sum | awk '{print $1}')"
    untracked_sha="$({
        cd "$OPENCODE_ROOT" || exit 1
        git ls-files --others --exclude-standard -z | sort -z | xargs -0 -r sha256sum --
    } | sha256sum | awk '{print $1}')"
fi
if [ "$dirty" = "1" ]; then
    dirty_label="dirty"
else
    dirty_label="clean"
fi
source_state="$(printf 'version=%s\narch=%s\ntarget=%s\ngit_rev=%s\ndirty=%s\ndiff_sha256=%s\nuntracked_sha256=%s' \
    "$version" "$ARCH" "$CLI_TARGET" "$git_rev" "$dirty" "$diff_sha" "$untracked_sha")"

if [ -f "$DEST_DIR/opencode-cli" ] && [ -s "$DEST_DIR/opencode-cli" ] && [ -x "$DEST_DIR/opencode-cli" ] \
    && [ -f "$DEST_DIR/opencode-cli.version" ] \
    && [ "$(tr -d '[:space:]' < "$DEST_DIR/opencode-cli.version")" = "$version" ] \
    && [ -f "$DEST_DIR/opencode-cli.source" ] \
    && [ "$(cat "$DEST_DIR/opencode-cli.source")" = "$source_state" ]; then
    echo "==> opencode-cli $ARCH: cache hit — $DEST_DIR/opencode-cli (версия $version, git ${git_rev:0:12} $dirty_label)"
    exit 0
fi

BUN_BIN="${BUN_BIN:-bun}"
if [ "$BUN_BIN" = "bun" ]; then
    command -v bun >/dev/null 2>&1 || die "Bun $expected_bun не найден в PATH (установите Bun 1.4.4 или задайте BUN_BIN=/путь/к/bun)"
    bun_bin="$(command -v bun)"
else
    [ -f "$BUN_BIN" ] && [ -x "$BUN_BIN" ] || die "BUN_BIN=$BUN_BIN не найден или не исполняемый"
    bun_bin="$(realpath "$BUN_BIN")"
fi
bun_version="$("$bun_bin" --version 2>/dev/null | head -n1 | tr -d '[:space:]' || true)"
[ "$bun_version" = "$expected_bun" ] || die "требуется Bun $expected_bun (packageManager в package.json), найден: ${bun_version:-неизвестно} ($bun_bin)"

if [ "$(basename "$bun_bin")" = "bun" ]; then
    PATH="$(dirname "$bun_bin"):$PATH"
else
    # script/build.ts вызывает `bun install` через PATH: подставляем ссылку bun
    # на указанный BUN_BIN во временном каталоге.
    SHIM_DIR="$(mktemp -d "${TMPDIR:-/tmp}/opencode-bun-shim.XXXXXX")" || die "не удалось создать временный каталог для bun"
    ln -s "$bun_bin" "$SHIM_DIR/bun" || die "не удалось создать ссылку bun -> $bun_bin"
    PATH="$SHIM_DIR:$PATH"
fi
export PATH
command -v readelf >/dev/null 2>&1 || die "readelf не найден в PATH (binutils)"

echo "==> opencode-cli $ARCH: локальная сборка версии $version из форка ($CLI_TARGET, --skip-web-ui, git ${git_rev:0:12} $dirty_label)"
echo "==> bun install --frozen-lockfile ($OPENCODE_ROOT)"
(cd "$OPENCODE_ROOT" && "$bun_bin" install --frozen-lockfile) || die "bun install --frozen-lockfile завершился с ошибкой"

echo "==> bun run script/build.ts --skip-web-ui (OPENCODE_VERSION=$version, OPENCODE_CHANNEL=latest, OPENCODE_TARGET=$CLI_TARGET)"
(cd "$CLI_DIR" && \
    OPENCODE_VERSION="$version" \
    OPENCODE_CHANNEL="latest" \
    OPENCODE_TARGET="$CLI_TARGET" \
    "$bun_bin" run script/build.ts --skip-web-ui) || die "сборка opencode-cli завершилась с ошибкой (bun run script/build.ts --skip-web-ui, $CLI_TARGET)"

artifact="$CLI_DIR/dist/cli-$CLI_TARGET/bin/opencode"
echo "==> проверка opencode-cli: $artifact"
[ -f "$artifact" ] || die "артефакт не найден: $artifact (ожидался packages/cli/dist/cli-$CLI_TARGET/bin/opencode)"
[ -s "$artifact" ] || die "артефакт пуст: $artifact"
[ -x "$artifact" ] || die "артефакт не исполняемый: $artifact"

elf_header="$(readelf -h "$artifact")" || die "readelf -h не смог прочитать $artifact"
cli_class="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Class: *//p')"
cli_machine="$(printf '%s\n' "$elf_header" | sed -n 's/^ *Machine: *//p')"
echo "    Class: $cli_class, Machine: $cli_machine"
[ "$cli_class" = "ELF64" ] || die "opencode-cli $ARCH: ожидается ELF64, readelf -h показывает Class: $cli_class"
case "$ARCH" in
    x86_64)
        case "$cli_machine" in
            *X86-64*) ;;
            *) die "opencode-cli x86_64: ожидается X86-64, readelf -h показывает Machine: $cli_machine" ;;
        esac
        ;;
    aarch64)
        case "$cli_machine" in
            AArch64*) ;;
            *) die "opencode-cli aarch64: ожидается AArch64, readelf -h показывает Machine: $cli_machine" ;;
        esac
        phdr="$(readelf -l "$artifact")" || die "readelf -l не смог прочитать $artifact"
        case "$phdr" in
            *"interpreter: /lib/ld-linux-aarch64.so.1"*) ;;
            *) die "opencode-cli aarch64: ожидается интерпретатор /lib/ld-linux-aarch64.so.1" ;;
        esac
        echo "    Interpreter: /lib/ld-linux-aarch64.so.1"
        ;;
esac

check_max_glibc() {
    local label="$1" found="$2" limit="$3" max
    max="$(printf '%s\n' "$found" | sed '/^$/d' | sort -V | tail -n1)"
    if [ -z "$max" ]; then
        echo "    $label: не требуется"
        return 0
    fi
    echo "    $label max: $max (допустимо <= $limit)"
    if [ "$max" != "$limit" ] && [ "$(printf '%s\n%s\n' "$max" "$limit" | sort -V | tail -n1)" = "$max" ]; then
        die "$label $max новее допустимого $limit для Aurora 5.1/5.2 (glibc 2.38); пересоберите CLI тулчейном с glibc не новее 2.38"
    fi
}
glibc_versions="$(readelf --version-info "$artifact" | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' | sed 's/^GLIBC_//' | sort -u || true)"
check_max_glibc GLIBC "$glibc_versions" 2.38

if [ "$ARCH" = "x86_64" ]; then
    ver_out="$("$artifact" --version 2>&1 | head -n1 | tr -d '\r' || true)"
    case "$ver_out" in
        *"opencode v${version}"*)
            echo "    --version: $ver_out"
            ;;
        *)
            die "opencode-cli --version: ожидается 'opencode v$version', получено: ${ver_out:-<пусто>}"
            ;;
    esac
else
    echo "==> opencode-cli aarch64: запуск на хосте невозможен; ELF/GLIBC проверены, версия $version проверена по OPENCODE_VERSION (не запуском)"
fi

mkdir -p "$DEST_DIR" || die "не удалось создать каталог назначения: $DEST_DIR"
TMP_BIN="$DEST_DIR/.opencode-cli.tmp.$$"
TMP_VER="$DEST_DIR/opencode-cli.version.tmp.$$"
TMP_SRC="$DEST_DIR/opencode-cli.source.tmp.$$"
install -m 0755 "$artifact" "$TMP_BIN" || die "не удалось скопировать opencode-cli в $DEST_DIR"
[ -s "$TMP_BIN" ] || die "скопированный opencode-cli пуст: $TMP_BIN"
[ -x "$TMP_BIN" ] || die "скопированный opencode-cli не исполняемый: $TMP_BIN"
printf '%s\n' "$version" > "$TMP_VER"
chmod 0644 "$TMP_VER"
printf '%s\n' "$source_state" > "$TMP_SRC"
chmod 0644 "$TMP_SRC"
mv -f "$TMP_BIN" "$DEST_DIR/opencode-cli"
TMP_BIN=""
mv -f "$TMP_VER" "$DEST_DIR/opencode-cli.version"
TMP_VER=""
mv -f "$TMP_SRC" "$DEST_DIR/opencode-cli.source"
TMP_SRC=""

echo "==> opencode-cli $ARCH: готово — $DEST_DIR/opencode-cli ($(stat -c%s "$DEST_DIR/opencode-cli") байт, версия $version, git ${git_rev:0:12} $dirty_label)"
