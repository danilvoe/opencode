# `opencode/aurora` — MVP Rune-приложения для ОС Аврора

Отдельный Cargo-крейт (собственный `[workspace]`), минимальное приложение на
фреймворке **Rune** для проверки порта OpenCode на ОС Аврора. Не входит в
корневой workspace `opencode` и не меняет десктопные/веб-сборки апстрима.

С 2026-12-19 `packaging/aurora/build.sh` для x86_64 собирает реальный
`opencode-desktop` из `opencode/packages/desktop` (форк Rune
[https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`, закреплённая ревизия `6a3472cc0120e0d77a44a18d697bc9731bbfcbba`,
подключается config-патчем Cargo в игнорируемом `.aurora-build/`, без правки
`Cargo.toml`/`Cargo.lock` апстрима; см. [`../packaging/aurora/README.md`](../packaging/aurora/README.md)
и [`../docs/aurora-desktop.md`](../docs/aurora-desktop.md)). С 2026-12-20
ветка `armv7hl` также собирает реальный `opencode-desktop`; этот MVP-крейт
остаётся историческим спайком и smoke-проверкой Rune (в `build.sh` больше не
используется).

## Назначение

Проверяемый результат на эмуляторе AuroraOS-5.2.0.180 (x86_64) и устройствах
Aurora 5.1/5.2 (armv7hl, проверено на MVK-T2101, Aurora 5.1.6.110):

- окно открывается через форк Rune (`https://github.com/danilvoe/rune.git`, ветка `aurora`) с `wl_shell`, без `xdg-shell`;
- фон, заголовок `Rune on Aurora`, подпись `OpenCode MVP / CPU renderer` и
  крупная контрастная кнопка-счётчик;
- тап/клик по кнопке увеличивает счётчик: текст меняется `Taps: N`;
- рендер идёт только CPU-растеризатором Rune (`CpuFirst::Only`), без GPU/Vulkan;
- в stderr (журнал `audb logs -n 200`, `journalctl -f` по root SSH или
  перенаправленный stderr при прямом запуске) печатаются маркеры:
  `RUNE_AURORA_MVP_START ...`, `RUNE_AURORA_MVP_ENV ...` и на каждое нажатие
  `RUNE_AURORA_MVP_TAP <N>`.

## Зависимость от форка Rune

В `Cargo.toml` подключён форк Rune
[https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (ветка `aurora`,
закреплённая ревизия `6a3472cc0120e0d77a44a18d697bc9731bbfcbba`):

```toml
rune = { git = "https://github.com/danilvoe/rune.git", rev = "6a3472cc0120e0d77a44a18d697bc9731bbfcbba", default-features = false, features = [
    "cpu-boot",
    "text-full",
    "embedded-sans",
] }
```

Минимальные фичи дают pure-Rust
сборку без C/C++ зависимостей: `cpu-boot` включает `full-runtime`,
`embedded-sans` включает `text-full` и встраивает шрифт Inter. На Linux
`libwayland-client.so.0` и `libxkbcommon.so.0` загружаются в рантайме через
`dlopen`; Vulkan при CPU-only не используется.

`build.rs` добавляет `-Wl,--export-dynamic`, чтобы ELF экспортировал `main`
(требование бустера `silica-qt5` и `rpm-validator`). Профиль `release`:
`opt-level = 2`, `debug = false`, `strip = true`, без LTO (быстрая сборка).
Тулчейн — `rust-toolchain.toml` (`1.99.1`).

## Сборка и запуск на хосте

```sh
cd opencode/aurora
cargo build --release --target x86_64-unknown-linux-gnu
./target/x86_64-unknown-linux-gnu/release/opencode-aurora-mvp
```

Минимальная проверка изменений крейта (до сборки/запуска, не тяжёлая):

```sh
cd opencode/aurora
cargo check --target x86_64-unknown-linux-gnu
cargo clippy --no-deps --target x86_64-unknown-linux-gnu -- -D warnings
```

**Запуск на хосте — не проверка ОС Аврора.** Хост-сессия Wayland/X11 не
повторяет `wl_shell`/`qt_surface_extension` композитора Lipstick; уровень
проверки порта — **Emulator** (RPM собран, подписан, установлен и проверен на
эмуляторе AuroraOS-5.2.0.180) или **Device** (проверено на MVK-T2101,
Aurora 5.1.6.110, armv7hl). Автотестов в `opencode/aurora` нет (политика
апстрима «application code is truth»: `#[test]`, `tests/`, моки запрещены).

Для хост-сборки нужен установленный тулчейн `1.99.1` и доступ к форку
(ревизия закреплена в `Cargo.toml`/`Cargo.lock`, локальный клон не требуется);
кросс-сборка armv7hl (`Cross.toml` + `Dockerfile.armv7hl`), упаковка и запуск
на эмуляторе/устройстве — см.
[`../packaging/aurora/README.md`](../packaging/aurora/README.md).

## Ограничения CPU-рендера Rune

`CpuFirst::Only` включается только кодом (`App::new(...).cpu_first(CpuFirst::Only).run()`);
флага `--renderer cpu` у Rune нет. CPU-растеризатор (`rune-cpu-boot`) не
поддерживает элементы, которым нужен GPU (при их использовании окно
завершается с `NeedsGpu`):

- `El::blur`, `El::shader`, `El::mask_linear`, `El::motion_blur`,
  `El::drop_shadow`, `El::backdrop_blur` (и вложенный `backdrop_blur`);
- повороты слоёв не на 90°;
- `FontSmoothing::Slug`;
- `El::native_surface`, кастомный `Compositor`/effect.

В MVP используются только базовые `col`/`el`/`text`, заливка, скругление,
`Rect`-клипы, `.on_press`, `.size`, `.padding`, `.gap`, `.center`. Сложные
виджеты `rune-kit` не подключаются. Переменные окружения вроде
`RUNE_SYSTEM_FONTS` не выставляются: встроенного Inter достаточно.
