# MVP Rune на ОС Аврора: технический отчёт

Дата проверки: 2026-12-18. Уровень: **Emulator** (AuroraOS-5.2.0.180,
x86_64) и **Device** (MVK-T2101, Aurora 5.1.6.110, 32-битный userspace
armv7hl при ядре aarch64). aarch64-устройство (TrustPhone T1) не проверялось.

Статус на 2026-12-19: MVP остаётся проверенным спайком Rune/оконного слоя
(его использует ветка `armv7hl` в `packaging/aurora/build.sh`), но реальный
`opencode-desktop` уже собран из `packages/desktop` и запущен на эмуляторе
AuroraOS-5.2.0.180 (x86_64) — см. [`aurora-desktop.md`](aurora-desktop.md) и
запись 2026-12-19 в `AURORA_HISTORY.md`; F4 (окно 720×1600, UI 2×,
`qt_surface_extension`) закрыт на эмуляторе. Устройство в сессии 2026-12-19 не
проверялось.

## Что проверялось

Можно ли минимальным приложением на фреймворке Rune открыть окно, отрисовать
интерфейс и принять ввод на ОС Аврора. MVP: окно 360×640, тёмный фон,
заголовок `Rune on Aurora`, подпись `OpenCode MVP / CPU renderer` и
кнопка-счётчик `Taps: N`; тап увеличивает счётчик и пишет
`RUNE_AURORA_MVP_TAP <N>` в stderr (journald).

## Два ограничения Rune и их решение

### 1. Оконный слой требует `xdg-shell`, которого нет в Авроре

`rune-window` на Linux — первый-party Wayland-клиент (`rune-wayland`,
`dlopen("libwayland-client.so.0")` без `wayland-client`/`smithay`):

- в `event_loop.rs` `create_window` берёт `state.xdg_wm_base` и создаёт
  `xdg_surface` + `xdg_toplevel`; без глобала —
  `Wayland xdg_wm_base global unavailable`;
- `from_connection` проверяет `compositor && xdg_wm_base`;
- `rune-wayland` генерирует протоколы из XML, причём `wl_shell` и
  `wl_shell_surface` были явно исключены (`SKIP_CORE`), а
  `surface-extension.xml` (Qt) не входил в список.

Композитор Авроры (Lipstick/QtWayland) не предоставляет `xdg_wm_base`; есть
`wl_shell` v1 и на практике (см. референсы PhotoCraft/yamusic)
`qt_surface_extension`.

**Решение (аддитивный патч в форке [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git), ветка `aurora`):**

- генератор перегенерировал `proto/shell.rs` с `wl_shell*` и новый
  `proto/qt.rs` с `qt_surface_extension`/`qt_extended_surface` (итого 31
  протокол / 97 интерфейсов: 8 core / 40, 23 extended / 57);
- `WaylandState` опционально биндит `wl_shell` и `qt_surface_extension`;
- `create_window`: если `xdg_wm_base` есть — прежняя xdg-ветка без изменений;
  иначе создаётся `wl_shell_surface`: `set_title`, `set_class` (из
  `attrs.wayland.app_id`), затем `set_fullscreen`/`set_maximized`/`set_toplevel`
  до первого `wl_surface.commit()`; `initial_configure_done = true` сразу
  (у wl_shell нет начального configure; иначе frame callback и redraw
  заблокированы);
- dispatch: `wl_shell_surface.ping` → `pong`; `configure` с
  `width>0 && height>0` обновляет размер и шлёт `Resized`; `qt_extended_surface`
  `close` → `CloseRequested`, `onscreen_visibility` → `Focused` (0 и 3 — не
  фокус, 1/2/4/5 — фокус);
- методы окна для wl_shell: `set_title`, `set_maximized`/`is_maximized`,
  `set_fullscreen`/`fullscreen`, drag move/resize, decorations=false, no-op
  minimize/show_window_menu, `set_wayland_parent` → `false`,
  `wayland_wm_state` → `None`; `xdg_surface`/`xdg_toplevel` стали `Option`;
- уничтожение `qt_extended_surface`/`wl_shell_surface` через
  `backend.destroy_object` до `wl_surface.destroy()`.

Проверки форка: `cargo check`/`cargo test` для `rune-wayland` (16 тестов) и
`rune-window` (112 тестов) на хосте — успешно; desktop Wayland-ветка (xdg)
не изменена по смыслу.

### 2. GPU Rune на Linux — Vulkan-only, а на Авроре 5.1 Vulkan нет

На ревизии Rune `e0f37acc7267` wgpu/hal/naga удалены; `rune-gpu` на Linux
использует прямой Vulkan через `rune-vk-ffi` (`dlopen("libvulkan.so.1")`),
фича `gles` — deprecated no-op. На Aurora 5.1 Vulkan ICD отсутствует; в 5.2
Vulkan API появился (см. `doc/5.2.0/software_development/guides/vulkan_api`),
но наличие рабочего ICD на эмуляторе/устройстве не проверялось.

У Rune есть полноценный CPU-рендер (`rune-cpu-boot`, фича `cpu-boot`):

- включается только кодом: `App::new(spec).cpu_first(CpuFirst::Only).run()`
  (или `RUNE_CPU_FIRST=only`); флага `--renderer cpu` в этой ревизии нет;
- на Linux окно открывается сразу на CPU (`rune-host/src/window/linux/cpu_frame.rs`),
  кадры рисуются в `wl_shm`-буферы (3 слота) и attach/commit'ятся в
  `wl_surface` (`platform/cpu_frames/wayland.rs`); GPU-устройство и Vulkan
  не создаются, `libvulkan` не dlopen'ится;
- поддерживается: `Rect` (скругления, границы, клипы), `shadow`, `inset`,
  `gradient`, `radial`, `segment`, `triangle`, dashed, `Image` (`Pixels`),
  `Glyph` (Windfoil-маски, при `text-full`), обычные слои/opacity/blend;
- **не поддерживается** (hard `NeedsGpu` → окно завершится без GPU):
  `El::blur`, `El::shader`, `El::mask_linear`, `El::motion_blur`,
  `El::drop_shadow`, `El::backdrop_blur` (вложенный в слой), повороты слоёв
  не на 90°, `FontSmoothing::Slug`, `El::native_surface`, кастомный
  Compositor/effect и др. Верхнеуровневый `El::shadow` и простые эффекты
  работают.

### Минимальная сборка Rune

`opencode/aurora/Cargo.toml`:

```toml
rune = { git = "https://github.com/danilvoe/rune.git", rev = "dd132fe741b78304c1f6a14ef9cd975c38f4609d", default-features = false, features = [
    "cpu-boot", "text-full", "embedded-sans",
] }
```

`cpu-boot` включает `full-runtime`; `embedded-sans` включает `text-full` и
встраивает Inter (запасной шрифт). Выключены `x11`, `dbus`, `accessibility`,
`desktop-shell`, `devtools`, `media`, `spellcheck`, GPU-фичи. Граф — pure Rust
(без C/C++, pkg-config, bindgen). В рантайме загружаются
`libwayland-client.so.0` (обязательно), `libxkbcommon.so.0` (клавиатура),
опционально fontconfig/ICU; Vulkan при `CpuFirst::Only` не трогается.

## Сборка и упаковка

- `opencode/packaging/aurora/build.sh`: `cargo build --release --target
  x86_64-unknown-linux-gnu` → копия бинарника в `bin/x86_64/ru.lifeteo.opencode`
  → проверка ELF (`GLIBC <= 2.38`, `GLIBCXX <= 3.4.30`, `main` экспортирован
  через `build.rs` `-Wl,--export-dynamic`) → RPM 4.16 из Platform SDK (не
  хостовый ALT rpmbuild) → `rpmsign-external sign` (regular) → `rpmsign-external
  dump` → `rpm-validator -p regular`.
- Фактический результат: бинарник 38 137 400 байт, `GLIBC max 2.35`,
  `GLIBCXX` не требуется; RPM 15 807 401 байт; подпись regular; валидатор OK
  (только warning про пустой rpath).
- `.desktop`: `X-Nemo-Application-Type=silica-qt5`, `OrganizationName=ru.lifeteo`,
  `ApplicationName=opencode` (имя пакета `ru.lifeteo.opencode`), без
  разрешений; `/manifest.json` не кладётся (универсальность 5.1/5.2).

## Результат на эмуляторе AuroraOS-5.2.0.180 (x86_64)

- `audb package install` → `installed: true, verified: true`.
- `audb app launch` и запуск с иконки Home-экрана открывают окно; виден
  заголовок, подпись и кнопка `Taps: 0`.
- Два тапа → `Taps: 2` на скриншоте и `RUNE_AURORA_MVP_TAP 1/2` в journald.
- В карте процесса только `libwayland-client.so.0` и `libxkbcommon.so.0`;
  нет `libvulkan`/`libEGL`/`libGLES`; `VmRSS` ≈ 39 МБ.
- Наблюдение: окно отрисовано в левом верхнем углу с клиентской рамкой Rune;
  в QMP-кадре 360×800 оно занимает ~180×320 (масштаб/логический размер —
  уточнить отдельно).

## Результат на устройстве MVK-T2101 (Aurora 5.1.6.110, armv7hl) — Device

Устройство: MVK-T2101, Aurora 5.1.6.110, ядро `aarch64` 5.4.161,
пользовательское окружение 32-битное (`getconf LONG_BIT=32`, `lipstick` —
ARM EABI5 hard-float), glibc 2.38, libstdc++ 6.0.30, экран 1200×2000,
`libwayland-client.so.0.21.0` и `libxkbcommon.so.0` есть, Vulkan отсутствует.
Обращения по SSH (`defaultuser`) и `audb --device mvk`.

Сборка и упаковка:

- добавлены `opencode/aurora/Cross.toml` и `Dockerfile.armv7hl` (Ubuntu 22.04,
  GCC 12 armhf, glibc 2.35): штатный образ cross 0.2.5 на Ubuntu 16.04
  (glibc 2.23) не линкует Rune из-за отсутствия `gettid`/`memfd_create`;
  на 2026-12-18 `AURORA_REPO_ROOT` монтировал корень `OpenCodeAurora` для
  path-зависимости `../../rune-aurora/crates/rune` (с 2026-12-19 — git-зависимость
  форка, mount убран);
- `build.sh armv7hl` собрал бинарник 33 205 512 байт: ELF 32-bit ARM EABI5
  hard-float, интерпретатор `/lib/ld-linux-armhf.so.3`, `GLIBC max 2.35`,
  `GLIBCXX` не требуется, `NEEDED` — `libgcc_s.so.1`, `libm.so.6`,
  `libc.so.6`, `ld-linux-armhf.so.3`, `main` экспортирован;
- RPM 4.16 из Platform SDK (`--target armv7hl`): 15 090 691 байт, sha256
  `52198b2093faa4dd4ffd4d79d5346da7404045e0879c215b6d94c41424dcd11e`.
  Тестовый `regular`-ключ на MVK отозван
  (`/etc/keys/packages/revocation.conf`, Key ID `1d8521d0…`), поэтому RPM
  подписан developer-сертификатом `lifteo.ru` (`Subgroup: regular`, Key ID
  `680aef80…`) и прошёл `rpm-validator -p regular`.

Установка и запуск:

- `audb --device mvk package install` → `installed: true, verified: true`,
  APM установил `/opt/app/ru.lifeteo.opencode/0.1.0-1/` и symlink
  `/usr/bin/ru.lifeteo.opencode`; sha256 установленного бинарника
  `8aa0918426db030f3f6277e5ae7a853b959fcfe7f7e4fd9050e365da5f9bc40f`
  совпадает с локальной сборкой;
- `audb --device mvk app launch ru.lifeteo.opencode` (RuntimeManager) →
  процесс под firejail/Sailjail, внутренний PID 7136 становится topmost-окном
  (`org.nemomobile.compositor.privateTopmostWindowProcessId` → `(7136,)`);
  `VmRSS` 30 368 кБ, в картах `libwayland-client.so.0.21.0`,
  `libxkbcommon.so.0.0.0` и системные glib/gio/libstdc++ и т. п.;
  `libvulkan`/`libEGL`/`libGLES` не загружены;
- прямой запуск `/usr/bin/ru.lifeteo.opencode` из SSH с захватом stderr:
  `RUNE_AURORA_MVP_START version=0.1.0 window=360x640 renderer=cpu-only`,
  `RUNE_AURORA_MVP_ENV WAYLAND_DISPLAY=../../display/wayland-0`,
  `XDG_RUNTIME_DIR=/run/user/100000`, `HOME=/home/defaultuser`;
  три тапа, инжектированные в `/dev/input/event3` в экранную точку (180, 366),
  дали `RUNE_AURORA_MVP_TAP 1/2/3` (кнопка-счётчик отрисована и принимает
  касания; `xkbcommon: ERROR: couldn't find a Compose file for locale "C"` —
  безвредное предупреждение); PID 6958, topmost `(6958,)`, `VmRSS` 30 696 кБ,
  `VmSize` 68 652 кБ, 9 потоков;
- окно 360×640 с scale 1 на экране 1200×2000 выглядит мелким — для
  `opencode-desktop` это исправлено в F4 на эмуляторе (окно 720×1600, UI 2×);
  MVP-крейт по-прежнему 360×640; на устройстве F4 не проверялся;
- ограничения проверки: скриншот не снимался — `audb-agent`/root SSH на
  устройстве не настроены, а `org.nemomobile.lipstick.saveScreenshot`
  возвращает `AccessDenied` (нет группы `privileg`); запуск тапом по иконке
  Home-экрана не автоматизирован (проверен запуск через RuntimeManager);
  после проверки пакет удалён, `/opt/app/ru.lifeteo.opencode`, symlink в
  `/usr/bin` и временные файлы в `/run/user/100000` удалены, устройство
  возвращено на Home-экран.

## Ограничения и что дальше

- Полный `opencode-desktop` на 2026-12-18 ещё не собирался и не запускался:
  его UI содержит GPU-эффекты/медиа, часть которых на CPU-рендере недоступна.
  На 2026-12-19 он уже собран из `packages/desktop` и запущен на эмуляторе
  x86_64 (CPU-only через форк Rune, NeedsGpu-скан сцен и F2/F3 — см.
  [`aurora-desktop.md`](aurora-desktop.md)); armv7hl-реальный desktop собран
  2026-12-20 (F6, см. [`aurora-desktop.md`](aurora-desktop.md) §5j; этот
  MVP-крейт — исторический спайк, дальше не используется в `build.sh`).
- Нет Maliit IME (экранная клавиатура) — Rune использует `zwp_text_input_v3`,
  которого на Авроре нет; нужен мост на D-Bus Maliit.
- `wl_shell` не поддерживает xdg-popup/transient/меню, minimize, wm-state;
  `qt_surface_extension` generic properties (статусбар) и ориентация не
  отправляются.
- Патч Rune живёт в форке [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
  ветка `aurora` (от `e0f37acc7267`), актуальная закреплённая ревизия —
  `dd132fe741b78304c1f6a14ef9cd975c38f4609d` (см. `AURORA_FORK.md`);
  локальный клон — `rune-aurora/`.
- История: armv7hl (MVK-T2101, Aurora 5.1.6) проверен на уровне Device для
  MVP (см. выше); aarch64 (TrustPhone T1, Aurora 5.2.2) и реальный
  `opencode-desktop` на x86_64/T1/armv7hl проверены позже — см.
  [`aurora-desktop.md`](aurora-desktop.md) §5h, §5j; окно 360×640/800 требует
  настройки масштаба/геометрии (F4, закрыто для эмулятора/T1).
- На 2026-12-19 MCP `aurora-docs` работал с перерывами; для `.desktop`
  реального клиента сверено и добавлено `Permissions=Internet` (сеть); доступ
  к пользовательским файлам/`UserDirs` — отдельная задача (см. `aurora-desktop.md`).

## Источники

- `aurora-docs` MCP, версия документации 5.2.0 (проверено 2026-12-18):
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
- Локальные референсы: `photocraft/docs/aurora-port.md` (§0.1),
  `photocraft/docs/aurora-winit-port.md`, `yamusic-rs/aurora/README.md`.
- В сессии проверки на устройстве 2026-12-18 MCP `aurora-docs` был недоступен
  (`Сессия не найдена или истекла` на `echo`/`get_doc_versions`/`search`) —
  это зафиксированный блокер для новых решений по Авроре; факты устройства
  получены через SSH/`audb`, кроссплатформенные детали — по локальным
  референсам и SDK, без подмены документации догадками.
- Исходники Rune `e0f37acc7267` (в т. ч. `crates/rune/Cargo.toml`,
  `crates/rune-gpu/Cargo.toml`, `crates/rune-host/src/platform/cpu_frames/wayland.rs`,
  `crates/rune-host/src/window/linux/cpu_frame.rs`,
  `crates/rune-cpu-boot/src/lib.rs`, `crates/rune-cpu-boot/src/needs_gpu.rs`).
