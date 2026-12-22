# AURORA_PLAN — план портирования OpenCode (Rune) на ОС Аврора

Обновлено: 2026-12-22. Рабочая ветка — `avrora` в `opencode/`.

**Обновление (2026-12-22, подсказка о локальном сервере на armv7hl):** в
Settings → Servers для Авроры/armv7hl добавлен предупреждающий баннер:
локальный сервер недоступен, потому что в armv7hl RPM нет `opencode-cli`
(Bun не собирает 32-битный ARM), нужно подключаться к внешнему серверу.
Слот/строка «This computer» и возможность включения сохранены. Условие
показывается только на Авроре с `target_arch = "arm"`; уровень — Compiled
(`cargo check -p opencode-desktop`) + guardrails 14/14, UI на
устройстве/эмуляторе не проверялся (нужна сборка/установка RPM).
Подробности — `AURORA_FORK.md`, `AURORA_HISTORY.md` 2026-12-22.

**Обновление (2026-12-22, payload RPM → zstd, Release 9):** payload RPM в
`packaging/aurora/build.sh` переведён со штатного gzip -9 на zstd-19
(`_binary_payload w19T0.zstdio`), `Release` в spec поднят `8` → `9`.
Проверка payload на существующих бинарниках Release 8 (PSDK `rpmbuild`
4.16.1.3, подпись `test regular`): armv7hl RPM 93 532 277 → 69 684 359 байт
(−25,5%), `rpm-validator -p regular` — OK; rpm 4.16.1.3 на MVK-T2101 читает
и полностью распаковывает zstd-payload (sha256 совпал). На планшете остаётся
установленный Release 8 (developer-подпись; переустановлен после §5u), в этой
проверке пакет не менялся. Полная сборка, подпись и установка Release 9 не
выполнялись; подробности — `docs/aurora-desktop.md` §5v и
`AURORA_HISTORY.md` 2026-12-22.

**Обновление (2026-12-22, Device MVK-T2101 / Aurora 5.1.6.110,
armv7hl):** планшет MVK-T2101 снова на связи (`audb --device mvk` по SSH);
Release 8 armv7hl (`ru.lifeteo.opencode-2.6.6-8.armv7hl.rpm`, бинарник
`3cf00e2e…`) переподписан developer-сертификатом `lifteo.ru` (тестовый
`regular` на 5.1.6 отозван), прошёл `rpm-validator -p regular` и проверен на
уровне **Device** (подробно — `docs/aurora-desktop.md` §5u,
`AURORA_HISTORY.md` 2026-12-22). Закрыты ранее открытые Device-пункты MVK:
установка/запуск через RuntimeManager, диалог разрешений (реальный touch →
`Internet, UserDirs`), песочница/XDG-пути/noexec, F4 (окно 1200×2000,
viewport 600×1000 pt, UI 2×, safe area 0, второе окно в том же процессе),
Maliit/keyboard_inset на 5.1.6 (inset 260 pt, оконный rect с `y=1480`,
`height=520`, диалог «Add server»/его футер, поиск Settings,
secure-поле F9, свайп-скрытие/возврат тапом), внешний сервер
(pairing-ссылка, адрес+пароль, health, удаление, отказ самоподписанного
TLS), SSH-плагин (встроенный OpenSSH armv7hl, Askpass host key/пароль,
в песочнице `~/.ssh` не меняется), `Export logs` (ZIP в `~/Downloads`;
reveal на 5.1.6 — `ru.omp.RuntimeManager.Error.HandlerNotFound`), About
(`Version 2.6.6-8` + строка форка), in-app copy/paste. Остаются:
полный SSH-вход/туннель/ControlMaster, live-сессия у провайдера/публичный
DNS/интернет/QR-туннель (pairing QR на armv7hl не работает без `opencode`
CLI), TLS через OS root store (нужен root), запуск с иконки Home (нет
`audb-agent`/скриншотов), внешняя вставка из другого приложения,
`ElementShader`/`NativeSurface`/`Effect`/office-engine на MVK; APM после
uninstall оставил пустой root-owned `/usr/libexec/ru.lifeteo.opencode`.
Коммит не выполнялся; см. `docs/aurora-desktop.md` §5u.

**Обновление (2026-12-21, клавиатура Maliit):** экранная клавиатура
больше не перекрывает поле ввода чата и другие поля — `rune-window` читает
Maliit `updateInputMethodArea` (форматы `y>0` на эмуляторе 5.2.0 и
высота-only `(0,0,w,h)` на TrustPhone T1 5.2.2) и отдаёт `keyboard_inset`
через `Window::ime_keyboard_inset`; `rune-host` на Авроре передаёт его в
`RuntimeCore::animate_keyboard_inset` (0.18 c ease-out, мгновенно при Reduce
Motion). Форк `danilvoe/rune` `aurora` закреплён на
`1902e4a27c03eada3798282dd78f4b902d76a6d8` (`974933c79f`, `615a9196e5`,
`1902e4a27c`: keyboard inset + `OwnedBuffer` без `Option` на 32-битном ARM);
пин обновлён в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
`packaging/aurora/build.sh`. RPM `2.6.6-8` собран, подписан `test regular` и
прошёл `rpm-validator -p regular` для **x86_64, aarch64 и armv7hl**
(armv7hl снова собирается после F8; MVK-T2101/5.1.6 на устройстве не
проверялся). Проверено на эмуляторе AuroraOS-5.2.0.180 (x86_64) и
TrustPhone T1 (Aurora 5.2.2.140, aarch64): композер и вводимый текст
поднимаются над клавиатурой, при скрытии клавиатуры раскладка возвращается,
тап по полю снова поднимает её; подробности — `docs/aurora-desktop.md` §5t
и `AURORA_HISTORY.md`.

**F10 (2026-12-21): платформа локального сервера на ОС Аврора реализована и
проверена** — Compiled/Tested host, RPM `2.6.6-4` x86_64/aarch64 собраны,
подписаны и провалидированы, Device TrustPhone T1 (Aurora 5.2.2.140):
подробный `Platform: Aurora …`, локальный сервер из
`/opt/app/ru.lifeteo.opencode/2.6.6-4/libexec/opencode-cli`, `/api/info` 200,
self-update/uninstall заблокированы (эмулятор недоступен, `OpenURI`
end-to-end на устройстве не воспроизводился); подробности —
[`docs/aurora-local-server-platform.md`](docs/aurora-local-server-platform.md),
[`AURORA_HISTORY.md`](AURORA_HISTORY.md).
Статус: **M0 — done** (MVP Rune на эмуляторе и устройстве); **M1 — выполнен
в объёме эмулятора x86_64 и TrustPhone T1 (Aurora 5.2.2.140, aarch64)**;
**F6 (2026-12-20): реальный `opencode-desktop` для armv7hl собран (RPM
без CLI), TLS/DNS/pairing QR проверены, целевая платформа зафиксирована
только ОС Аврора** (остаются MVK-T2101/5.1.6/armv7hl Device, SSH-плагин в
песочнице, `OpenURI` каталога, создание сессии на внешнем сервере, UI-мелочи;
secure-IME для пароля закрыт F9): реальный `opencode-desktop` собран из
`packages/desktop` и проверен на эмуляторе AuroraOS-5.2.0.180 (x86_64),
NeedsGpu-скан сцен выполнен, форк Rune дополнен F2/F3/F4 (окно 720×1600,
UI 2×, `qt_surface_extension`); 2026-12-19 добавлены `Permissions=
Internet;UserDirs`, перенаправление XDG-путей в whitelisted-каталоги
песочницы и встроенный `opencode-cli` 2.6.6 (локальный сервер в live-режиме
на эмуляторе), F5 Maliit IME (форк `baca8d1e`, сборка/проверка
на эмуляторе), `Export logs` в `~/Downloads`, перенос кнопок no-server и
видимый текст prompt-композера (UI-фикс `.grow(0.0)`); 2026-12-20 проверены
copy/paste в UI (в приложении), live-диалог no-server, реальный триггер
`ElementShader` (плагин) и `SlugText` (исправлен фоллбэк на CPU-only в
форке); `reveal` `Export logs` переведён на Aurora `OpenURI` в форке
(`aurora_intent`) и `harness-log`; в продолжение 2026-12-20 на эмуляторе
подтверждена внешняя вставка из буфера обмена (постоянный
`wl_data_source`-probe), воспроизведён реальный `NativeSurface` (переходный
`render_tier=None` при `--renderer gpu --scene browser`), измерены
CPU/память и `wl_shm`-слоты (2 из 3 заняты), проверено второе окно на
`wl_shell` (`File → Новое окно`); реальный `Effect` воспроизведён
2026-12-20 в release x86_64 с compile-time `OPENCODE_OFFICE_ENGINE_SOURCE`/
`TRUST` и реальным office-engine `0.5.1-11` (`Only` → `degraded_paint`;
`Auto/gpu` → `needs_gpu=Effect`; egg по-прежнему требует GPU). Форк
[https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git),
ветка `aurora`, закреплённая ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8`
(F1–F7, F9, правки 2026-12-20, F8: влит `upstream/dev` `cec2f02444` —
`8059394c`/`c9cb91c9`/`77f537d6`/`b23ef826`/`6a3472cc`/`dd132fe741` —,
safe area выреза камеры 2026-12-21: `40ebe2d543`/`3ffeb932d9`, Maliit
hide/tap: `2ce10f6b44`; keyboard inset Maliit `974933c79f`/`615a9196e5` и
`OwnedBuffer` 32-битного ARM `1902e4a27c`; проверено на эмуляторе x86_64 и
TrustPhone T1; 2026-12-21 скрыты все три
caption-кнопки Rune на Авроре (`Titlebar::controls(false)` в
`shell/view/chrome.rs`/`lib.rs`), Release 2, RPM `2.6.3-2` проверен на T1:
кнопок нет, titlebar/«≡» и боковое меню ниже выреза камеры;
Maliit-клавиатура после жеста скрытия не возвращается сама (таймер/курсор
обновляют только `UpdateWidget`), а тап по полю возвращает её через
`field_tap`→`reset`, Release 3; Compiled + Tested host; `avrora` запушена в
`origin`, `aurora` — в форк).
Устройство в сессии 2026-12-19 не проверялось (TrustPhone T1 по USB получил
DHCP, но не отвечал на ARP/ICMP, SSH был недоступен); 2026-12-20 TrustPhone
T1 (Aurora 5.2.2.140, aarch64) доступен и проверен на уровне **Device**
(§5h `docs/aurora-desktop.md`, `AURORA_HISTORY.md`): добавлена aarch64-сборка
реального `opencode-desktop` (`build.sh aarch64`, `Cross.toml`,
`Dockerfile.aarch64`, `opencode-cli` linux-arm64), подтверждены
`Permissions=Internet;UserDirs`/XDG-пути песочницы/локальный сервер,
F4 (окно 720×1600, UI 2×, `qt_surface_extension`, тач, меню, второе окно),
F5 Maliit IME (показ/скрытие, ввод, Backspace), clipboard (внутренний и
запись в Notes), CPU-only рендер на 5.2.2 (без libvulkan/EGL/GLES),
`Export logs` (ZIP); выявлены и зафиксированы ограничения: на устройстве
`/home` noexec + IMA appraisal (staged CLI не исполняется — `cli.rs` на
Авроре запускает bundled CLI из `/opt/app/.../libexec` напрямую),
`OpenURI` каталога в `ru.omp.filemanager`/IntentResolver 5.2.2 даёт ошибку
`inode/directory`; в продолжении 3 эмулятор после правки `cli.rs` и
MVK-T2101 не перепроверялись. 2026-12-20 (продолжение 4) эмулятор
перепроверен на x86_64 RPM с `cli.rs` (прямой bundled CLI, локальный
сервер 200; MVK-T2101 по-прежнему не проверялся), а на эмуляторе/T1
проверен внешний сервер: pairing-ссылка,
health, переименование, мультисервер/проекты, отключение/включение
локального сервера, удаление; на эмуляторе — адрес+пароль (через
`uinput`), ошибки неверного пароля/URL, повторная pairing-ссылка;
выявлены блокеры: secure-поля Rune не показывают Maliit (пароль нельзя
ввести с экрана, нужна правка форка), SSH-плагин в песочнице получает
`ssh: Permission denied (os error 13)` (§5i `docs/aurora-desktop.md`).
2026-12-20 (продолжение 8, F9, **Compiled + Tested host, Emulator x86_64,
Device TrustPhone T1**): Aurora secure-IME политика реализована в форке
Rune (Maliit с `ImePurpose::Password` для focused editable single-line
secure полей без публикации cursor area/окружающего текста/preedit; непустой
`Ime::Commit` идёт через `Key::Text` + `InputCause::ImeCommit`; для
Password-цели `MaliitTarget`/`state_information` не отправляют
`cursorRectangle`); `input::host_events::ime` — 28 passed, `secure_text` — 23
passed, `rune-window` — 130 passed, clippy без новых замечаний в изменённых
файлах; коммит `b23ef826` запушен, пин поднят; RPM x86_64/aarch64 собраны,
подписаны (`test regular`) и провалидированы; на эмуляторе и T1 в поле
«Пароль» Maliit остаётся видимой, `audb text "secret123"` даёт 9 bullets,
Backspace — 8 bullets.

2026-12-20 (продолжение 9, F6, **Compiled/RPM**, **Emulator**, **Device T1**):
зафиксировано правило «целевая платформа — только ОС Аврора» (`AGENTS.md`
§1; нецелевые платформы, включая Windows-only тест, вне объёма порта);
`packaging/aurora/build.sh armv7hl` переведён на реальный
`opencode-desktop` через `cross` (`packaging/aurora/Dockerfile.armv7hl`,
`Cross.toml`, `arm-linux-gnueabihf-strip`, без `opencode-cli` — Bun CLI для
armv7hl не собирается); в общем коде `packages/desktop/crates/terminal/build.rs`
добавлена цель `armv7-unknown-linux-gnueabihf` → `arm-linux-gnueabihf.2.31`,
в форке `6a3472cc` исправлен `rune-media-surface` для 32-битного ARM
(`fd_len`/`dev_ino`), пин поднят в трёх файлах; armv7hl RPM
`.rpmbuild/RPMS/armv7hl/ru.lifeteo.opencode-0.1.0-1.armv7hl.rpm` 89 413 142
байт (sha256 `7421e695…`), бинарник 202 884 204 байт (sha256 `fb488bf9…`),
ELF32 ARM hard-float, `GLIBC max 2.35`, без `libatomic`, `main` экспортирован,
test regular, `rpm-validator -p regular` OK; **MVK-T2101 был недоступен по
сети** — Device-проверка осталась открытой. По внешнему серверу на
эмуляторе проверены TLS через OS root store + имя хоста
(`https://opencode-f6.local:4443`, зелёный health) и pairing QR-плагин
(`Pair device`, QR, `Remote access`), на T1 — отказ самоподписанного
сертификата; SSH-плагин (`firejail --private-bin` скрывает `/usr/bin/ssh`),
`OpenURI` каталога (`inode/directory`) и создание сессии с провайдером
остаются открытыми (§5j `docs/aurora-desktop.md`).

2026-12-20 (продолжение 10, **Compiled + guardrails, RPM, Device T1**):
исправлен баг окна подключения при отключённом локальном сервере без других
серверов — `connect_screen::needs_screen` больше не перекрывает native Home
при persisted `disable_local_server` с управляемым локальным сервером, поэтому
доступна кнопка «Включить локальный сервер»; fallback сохранён для web,
explicit server, `--no-local-server`/env и lone signed-out remote. Проверено
на TrustPhone T1 (Aurora 5.2.2.140): отключение локального сервера из Settings
→ Home-карточка «Нет подключённых серверов» → включение → sidecar
`/api/info` 200 и рабочая сессия; RPM/бинарник и подробности — §5k
`docs/aurora-desktop.md`, `AURORA_HISTORY.md`.

2026-12-21 (**F8, Compiled + Tested host**): форк Rune синхронизирован с
апстримом — `upstream/dev` `cec2f02444` (+1043 коммита от `e0f37acc…`) влит
в `aurora` merge-коммитом `dd132fe741`, 7 конфликтов разрешены в пользу
апстрима с сохранением Aurora F2–F5/F9/OpenURI/armv7hl (новая политика
`Only + Policy::Automatic` перекрывает прежнюю F2-правку; Maliit перенесён на
`sync_dirty_window_state_into`/`poll_once(state)`; `impl WaylandWindow` — в
`window/mod.rs` как в upstream). Пин `dd132fe741…` обновлён в
`aurora/Cargo.toml`, `aurora/Cargo.lock`, `packaging/aurora/build.sh` и
активных README/Cross/доках. Host-проверки форка и opencode с новым пином
пройдены (подробности — `AURORA_HISTORY.md`); RPM/эмулятор/устройство не
пересобирались.

2026-12-21 (нумерация RPM, **Compiled**): `ru.lifeteo.opencode` переведён с
`0.1.0-1` на `Version: 2.6.3` (продуктовая версия апстрима из
`opencode/package.json`) и `Release: 1` (вручную задаваемый номер сборки
порта: +1 на новую сборку, сброс в 1 при смене Version); `build.sh` читает
Version/Release из spec, сверяет Version с `package.json` (и для
x86_64/aarch64 с `packages/cli/package.json`), проверяет формат и формирует
точный путь RPM `ru.lifeteo.opencode-2.6.3-1.<arch>.rpm`. Собран,
подписан (test regular) и провалидирован x86_64 RPM
`ru.lifeteo.opencode-2.6.3-1.x86_64.rpm`; установка в эмулятор/на устройство
не выполнялась, сборка aarch64/armv7hl не запускалась; подробности —
`AURORA_HISTORY.md`.

2026-12-21 (техдолг + правило апстрима, **Compiled + guardrails**): `cli.rs`
(800/800 строк) разделён на `sidecar/cli/mod.rs` (резолв/поиск) и
`sidecar/cli/stage.rs` (staging/очистка) без изменения поведения и
`pub(super)`-API; в корневом `AGENTS.md` (§1, §2.1, §6) и `AURORA_FORK.md`
зафиксировано: ванильный `anomalyco/opencode` синхронизируется только по
релизным тегам `vX.Y.Z` (`git fetch upstream --tags`, `git merge vX.Y.Z` в
`avrora`), не из `dev`/`main`/`beta`; версия тега = `package.json` =
`Version` RPM = `AURORA_CLI_VERSION`. Текущая база `avrora` (до правила) —
dev-снимок `c2a9b72cb3` (`2.6.3` + 221 коммит в `dev` от общего предка
`8ab0a0bf70` с тегом `v2.6.3` = `af61279cc0`; сам тег в `dev` не входит);
следующая синхронизация — на релизный тег; подробности — `AURORA_HISTORY.md`.

2026-12-21 (RPM Release 4, **Compiled + RPM**): после разделения `cli.rs`
пересобраны x86_64 и aarch64 RPM (`ru.lifeteo.opencode-2.6.3-4`), оба
подписаны test regular и прошли `rpm-validator -p regular`; эмулятор и
устройства не запускались. armv7hl после F8 не собирается: в форке Rune
`crates/rune-staging/src/owned.rs:27` const-assert
`size_of::<OwnedBuffer>() == size_of::<rune_gpu::Buffer>()` падает на
32-битном ARM — нужна правка форка/пин; подробности — `AURORA_HISTORY.md`.

2026-12-21 (синхронизация opencode с `v2.6.6`, **Compiled + guardrails**):
`avrora` переведена с dev-снимка `c2a9b72cb3` на релизный тег `v2.6.6` =
`bd15a6c20e7fc1af357e209f5627f184e644c40c` (2026-12-20), merge-коммит в
`avrora`. 3 конфликта (`shell/perf/scenes.rs`, разделённый
`sidecar/cli/mod.rs`, `session-view/src/composer/view.rs`) разрешены с
сохранением аврорских правок; `cli/stage.rs` адаптирован к
`rune_sha::Sha256`/`super::super::host::data_dir()`, `cli/mod.rs` — к
`super::host::official_dirs()`; `composer/view.rs` принят из апстрима
(эквивалентный фикс `grow(1.0)` вошёл в `v2.6.6`). `Version` RPM и
`AURORA_CLI_VERSION` = 2.6.6, Release 1; `packaging/aurora/build.sh` патчит
23 прямые Rune-зависимости (добавлены `rune-dbus`, `rune-sha`,
`rune-text-raster`, `rune-toml`). Собраны x86_64/aarch64 RPM
`2.6.6-1` и проверены на эмуляторе (x86_64) и TrustPhone T1 (aarch64):
установка/версия/sha256, запуск через `audb` и с иконки, локальный сервер
`opencode-cli` 2.6.6 (`/api/info` 200), Maliit hide/tap, ввод текста и меню;
подробности — `AURORA_HISTORY.md`, `docs/aurora-desktop.md` §5p.

2026-12-21 (Release 2, **Compiled + Tested host, RPM, Emulator x86_64,
Device TrustPhone T1**): закрыты открытые пункты F6 по SSH-плагину и
`OpenURI` каталога. В пакет для всех архитектур добавлен встроенный клиент
OpenSSH 9.9p2 `ssh` (`packaging/aurora/Dockerfile.ssh`, статические
libcrypto/zlib, NEEDED только libc/ld-linux, GLIBC max 2.34;
`/usr/libexec/ru.lifeteo.opencode/ssh`), `build.sh` собирает/извлекает
`bin/<arch>/ssh` и проверяет ELF, `process.rs` на Linux+Авроре резолвит bare
`ssh` в `<prefix>/libexec/ssh` (включая случай, когда `login_env()` в
песочнице `None`). Форк Rune `f3b348d6b6` (`open_path/freedesktop.rs`):
`open_path`/`reveal_path` каталогов (включая reveal файла → родительский
каталог) шлют `OpenURI` с `aurora-ru.omp.filemanager:openDirectory?<path>`
вместо `file://` (ошибка `inode/directory` на T1), открытие файла остаётся
`file://`; пин поднят в `aurora/Cargo.toml`, `Cargo.lock`, `build.sh`.
RPM `ru.lifeteo.opencode-2.6.6-2.{x86_64,aarch64}.rpm` собраны/подписаны/
провалидированы; на эмуляторе и T1 SSH-плагин доходит до Askpass-диалогов
host key и пароля, на T1 `Export logs` открывает `~/Downloads` в файловом
менеджере (ZIP виден). Ограничения: полный SSH-вход/туннель/ControlMaster/
bootstrap не проверялись (пароль не вводился), `~/.ssh` в песочнице не
whitelisted (ключи/known_hosts из домашнего `.ssh` не используются/не
переживают сессию); armv7hl `ssh` собран и проверен, но полный armv7hl RPM
по-прежнему заблокирован `rune-staging/src/owned.rs:27` после F8;
`Export logs` на эмуляторе не проверить (нет intentresolver/файлового
менеджера); подробности — `AURORA_HISTORY.md`, `docs/aurora-desktop.md`
§5q.

2026-12-21 (Release 3, **Compiled + guardrails, RPM x86_64/aarch64, Emulator
x86_64, Device TrustPhone T1**): исправлен вывод версии в Settings › About.
Причина `0.0.1`: About брал `build_version()` desktop-бинарника
(`OPENCODE_RUNE_VERSION` или `CARGO_PKG_VERSION`), а `build.sh` передавал
`PRODUCT_VERSION` только в RPM/CLI. Теперь `build.sh` экспортирует
`OPENCODE_RUNE_VERSION=$PRODUCT_VERSION` и
`OPENCODE_RUNE_BUILD_NUMBER=$RPM_RELEASE` (обе добавлены в `passthrough`
`Cross.toml` для aarch64/armv7hl), `build.rs` отслеживает новую env,
`updater::build_number()` отдаёт номер сборки, `AboutInfo` получил
`build_number` и `aurora_fork` (из `updater::build_number()` и
`dirs::running_on_aurora()`). About показывает `Версия 2.6.6-3` (без номера
сборки — прежний формат) и только на Авроре некликабельную строку
«Неофициальный форк для ОС Аврора — неофициальная сборка от
https://opencode.ai/» (EN-аналог; ключ `rune.settings.about.auroraFork` в
rune-локалях); hash страницы About учитывает новые поля. Release в spec
поднят `2`→`3`; RPM `ru.lifeteo.opencode-2.6.6-3.{x86_64,aarch64}.rpm`
собраны/подписаны/провалидированы и проверены на эмуляторе и TrustPhone T1
(About, копирование, запуск через `audb` и с иконки); подробности —
`AURORA_HISTORY.md`, `docs/aurora-desktop.md` §5r.

## Цель этапа M0 (спайк)

Ответить на вопрос: работает ли фреймворк Rune на ОС Аврора вообще, и можно
ли собрать минимальный GUI-MVP, который открывает окно, рисует интерфейс и
принимает ввод. Уровни проверки по согласованию с оператором: **Emulator**
(эмулятор AuroraOS-5.2.0.180, x86_64) и **Device** (MVK-T2101, Aurora
5.1.6.110, armv7hl; 2026-12-20 — также TrustPhone T1, Aurora 5.2.2.140,
aarch64).

## Что выяснено (2026-12-18)

1. Оконный слой Rune (`rune-window`/`rune-wayland`) — первый-party Wayland,
   требующий `xdg_wm_base`. В композиторе Авроры (Lipstick/QtWayland) его
   нет: есть `wl_shell` v1 (и на устройстве/эмуляторе — по референсам
   PhotoCraft/yamusic). Нужен аддитивный fallback на `wl_shell`.
2. GPU-слой Rune на Linux — только прямой Vulkan (wgpu/hal/naga удалены,
   фича `gles` — no-op). На Авроре 5.1 Vulkan нет; на 5.2 Vulkan API есть
   (документация 5.2.0), но наличие рабочего ICD на конкретном образе не
   проверялось. Для спайка выбран гарантированный CPU-путь Rune
   (`CpuFirst::Only`, `cpu-boot`) с выводом кадров через `wl_shm`.
3. Минимальные фичи Rune для CPU-окна: `default-features = false` +
   `cpu-boot`, `text-full`, `embedded-sans`. Граф — pure Rust, без C/C++;
   в рантайме dlopen `libwayland-client.so.0` (обязательно) и
   `libxkbcommon.so.0` (клавиатура), Vulkan не загружается. Сборка под
   x86_64 нативная, `GLIBC <= 2.38`, `GLIBCXX` не требуется.
4. Упаковка: RPM 4.16 из Platform SDK, подпись `regular`-сертификатом
   (`rpmsign-external`), `rpm-validator -p regular`, установка через APM
   (`audb package install`) — рабочий путь для эмулятора. На MVK-T2101
   (Aurora 5.1.6.110) тестовый `regular` Key ID `1d8521d0…` отозван
   (`revocation.conf`), поэтому для устройства нужна подпись
   developer-сертификатом (`lifteo.ru`, `Subgroup: regular`).
5. Реальное устройство MVK-T2101: ядро `aarch64`, но userspace 32-битный
   (`armv7hl`, `LONG_BIT=32`), glibc 2.38, libstdc++ 6.0.30, экран 1200×2000,
   `libwayland-client.so.0.21.0`, `libxkbcommon.so.0`, Vulkan нет. Сборка —
   `cross` + `opencode/aurora/Dockerfile.armv7hl` (Ubuntu 22.04/GCC 12,
   glibc 2.35: штатный образ cross 0.2.5 на Ubuntu 16.04 не линкует
   `gettid`/`memfd_create`).

## Сделано в M0

- [x] Разведка Rune: минимальные фичи CPU-сборки, ограничения `CpuNeedsGpu`,
      точки патча Wayland-бэкенда.
- [x] Форк Rune [https://github.com/danilvoe/rune.git](https://github.com/danilvoe/rune.git) (ветка `aurora` от
      `e0f37acc7267`): аддитивный `wl_shell` + `qt_surface_extension` fallback.
- [x] MVP-крейт `opencode/aurora` (`CpuFirst::Only`, окно, текст, кнопка-счётчик).
- [x] Упаковка `opencode/packaging/aurora`: spec, `.desktop`, иконки, `build.sh`.
- [x] Проверка на эмуляторе AuroraOS-5.2.0.180: RPM собран/подписан/валидирован,
      установлен, окно открылось, тапы меняют `Taps: N`, логи идут в journald,
      запуск с иконки работает, процесс без Vulkan/EGL (CPU-only).
- [x] Device-проверка на MVK-T2101 (Aurora 5.1.6.110, armv7hl): cross-сборка
      `build.sh armv7hl` (Cross.toml + Dockerfile.armv7hl), RPM подписан
      developer-сертификатом и прошёл валидатор, установлен через APM
      (`installed/verified`), запуск через RuntimeManager (firejail) и прямой
      запуск открывают topmost-окно; три касания через `/dev/input/event3`
      дали `RUNE_AURORA_MVP_TAP 1/2/3`; `VmRSS` ≈ 30 МБ, Vulkan/EGL/GLES не
      загружены; пакет и временные файлы после проверки удалены. Подробности —
      `AURORA_HISTORY.md`, `docs/aurora-mvp.md`.

## Сделано в M1 (2026-12-19)

**Текущий прогресс:** M1 в объёме эмулятора x86_64 закрыт — сборка
`opencode-desktop`, NeedsGpu-скан 367 сцен, F1 (форк/ветка/пин), F2/F3
(CPU-деградация + Aurora Auto→Only и prewarm), F4 (окно 720×1600, UI 2×,
`qt_surface_extension`, in-window меню/ввод), F5 Maliit IME,
`Permissions=Internet;UserDirs`, XDG-пути песочницы, встроенный
`opencode-cli` 2.6.3/локальный сервер, `Export logs`, видимый prompt-
композер (фикс `editor_frame` в `session-view`), RPM/подпись/валидация,
запуск через RuntimeManager/иконку. На 2026-12-20 (продолжение, см. M1+
ниже) закрыты copy/paste/внешняя вставка, `ElementShader`, `SlugText`,
`NativeSurface` и реальный `Effect` (release-сборка с office-engine
`0.5.1-11`, см. M1+ ниже); F6: armv7hl-реальный desktop собран 2026-12-20,
открыты MVK-T2101 Device, SSH-плагин, `OpenURI` каталога и сессия с
провайдером; открыта F7 (гигиена); нецелевые платформы (Windows,
macOS, обычный Linux вне `ID=auroraos`, `wasm32`, мобильные) в объём порта не
входят — целевая платформа только ОС Аврора (корневой `AGENTS.md` §1).

- [x] **Сборка реального `opencode-desktop` (x86_64, host):**
      `packaging/aurora/build.sh` для x86_64 собирает `packages/desktop`
      (`release-quick`, дефолтные фичи, тулчейн 1.99.1) через config-патч
      Cargo в `.aurora-build/` (`[patch."https://github.com/anomalyco/rune"]`
      на 23 прямые git-зависимости Rune + `lockfile-path` на копию
      upstream `Cargo.lock`); `packages/desktop/Cargo.toml`/`Cargo.lock` не
      менялись. Холодная сборка 8 мин 03 с (пересборка с git-пином форка —
      5 мин 56 с; 16 CPU, `-j8`, target ~3,4 ГБ);
      `crates/terminal/build.rs` тянет Zig 0.17/Ghostty. Бинарник
      286 058 920 байт (x86_64 ELF PIE, `GLIBC max 2.35`, `NEEDED` только
      `libgcc_s`/`libm`/`libc`/`ld-linux`, `main` экспортирован); RPM
      100 123 611 байт, подписан test regular, `rpm-validator -p regular` OK
      (warning пустой rpath). armv7hl-ветка `build.sh` по-прежнему собирает
      MVP-крейт `opencode/aurora` cross-ом.
- [x] **NeedsGpu-скан на эмуляторе (до F2/F3):** прогон 367 сцен
      `--list-scenes` с `RUNE_CPU_FIRST=only RUNE_GPU_LOG=1 --renderer cpu
      --fixture ... --launch-trace` (2 воркера; 197 имён без `/` + 144 стори
      с `/` с санитизированными именами; 367 логов, 221 trace-JSON): 0
      `needs the GPU`, 0 `panic`, 0 `no GPU`; 0 марок
      `cpu_first.needs_gpu`/`cpu_first.degraded_paint`, notes пусты. Базовый
      UI/сцены на CPU идут без блокеров; статически потенциальные триггеры —
      `Effect` (Office pages/sheets и egg), `ElementShader` (плагины
      `ui.shader`), `SlugText` (при выборе Slug-сглаживания),
      `NativeSurface` (browser-pane уже переключается на CPU-пиксели в
      software-tier); `LayerMask`/`LinearBlend` не используются.
- [x] **F2/F3 в форке Rune (Compiled + Tested host; ветка `aurora`, ревизия
      `ce0e208a5208ce1375e5fcc551b8bf42ffc414cd`):**
      - F2 (`crates/rune-host/src/window/cpu_first.rs`): для
        `CpuFirst::Only` в `Waiting | Building` все `degradable` причины кроме
        `NativeSurface` (`Effect`, `ElementShader`, `LayerMask`,
        `LinearBlend`, косметика) → `PaintDegraded + StayOnCpu` на первом
        кадре и mid-session при `Policy::Automatic` и `Pinned`;
        `NativeSurface` и недеградируемые (`SlugText`, `OutlineGlyph`,
        `UnknownKind`, `Target`) эскалируют; `Auto`/`Gpu`/`Off`/
        `SoftwareDeferred`/`Failed`/`HandingOver` не менялись;
      - F3: `aurora_os_release()` (парсер `/etc/os-release`, `ID=auroraos`),
        `running_on_aurora()` (`OnceLock`, только `cfg(target_os = "linux")`),
        `resolve_with_aurora`/`resolve_effective`: при незаданном
        `RUNE_CPU_FIRST` и `CpuFirst::Auto` на Авроре → `Only`, иначе без
        изменений; `warm.rs` использует `resolve_effective` (на Авроре
        `Auto`+пустой env не запускает спекулятивный GPU-prewarm),
        `feature_warn.rs` учитывает Aurora-дефолт;
      - тесты: `cpu_first::tests` — 27 passed; `dispatch_env_tests` — 7
        passed, 1 ignored (child прошёл); `cargo check -p rune-host` OK;
        `cargo clippy -p rune-host --lib` без новых замечаний в затронутых
        файлах; `scripts/file-size.sh` errors 0 (`cpu_first.rs` 799 строк,
        `cpu_first_tests.rs` 997); Windows-only `win32/handover_tests.rs`
        обновлён, но не компилировался/не запускался (проверен
        rustfmt-парсингом) — нецелевая платформа, вне объёма порта
        (`AGENTS.md` §1); changelog
        `rune-aurora/changelog/unreleased/2026-12-19-aurora-cpu-only.md`;
      - оговорки: реальные триггеры `Effect`/`ElementShader`/`SlugText` в UI
        на эмуляторе не воспроизводились; F2 покрыт unit-тестами и
        существующими degraded-render тестами.
- [x] **Эмулятор после F2/F3 (финальный RPM):** `audb emulator package
      install` → `installed: true, verified: true`; установленный бинарник
      `/opt/app/ru.lifeteo.opencode/0.1.0-1/bin/ru.lifeteo.opencode` (symlink
      `/usr/bin/ru.lifeteo.opencode`), sha256
      `d446ad9c093007bfddba0d2bbfe2c46813b0a2a8ba18ba25e1ecd13986a8bbc0`;
      запуск через `audb app launch` и тапом по иконке Home открывает окно;
      процесс без `RUNE_CPU_FIRST`, в картах только
      `libwayland-client.so.0.23.1`, `libxkbcommon.so.0.0.0` и системные
      библиотеки (нет `libvulkan`/`libEGL`/`libGLES`), `VmRSS` ≈ 143 580 кБ,
      `VmSize` ≈ 1 576 384 кБ, 17 потоков; после добавления `Permissions=Internet`
      первый запуск показал диалог разрешений («Интернет», «Уведомления»),
      после «Разрешить» окно открылось; в journal нет `rune: no GPU`/
      `needs the GPU`; live-режим без CLI показывает «Сервер OpenCode не
      найден»; прямой запуск с `--fixture ... --scene session --launch-trace`
      и `RUNE_GPU_LOG=1` рисует сцену без ошибок, marks только
      `cpu.side`/`frame.first.cpu`, notes пусты.
- [x] **F4 — окно 720×1600, UI 2×, `qt_surface_extension`, меню/ввод
      (Compiled + Tested host; Emulator x86_64; коммит форка `79bcdb16`):**
      probe-клиент на эмуляторе подтвердил `wl_output` 720×1600 `scale=1`,
      `set_toplevel` без configure, `set_fullscreen`/`set_maximized` →
      `configure(720,1600)`, `STATUSBAR_VISIBLE=false` (`[0,0,0,1,0,0]`)
      скрывает системный статусбар, `set_content_orientation_mask(1)`
      принимается. В форке: общий `rune-core::env` детект Авроры,
      `rune-host` `text_scale` 2.0 на Авроре без portal/GSettings (UI 2× через
      `effective_zoom`), `rune-window` в `wl_shell` на Авроре задаёт размер
      окна по наибольшему `wl_output` и шлёт portrait-orientation +
      `STATUSBAR_VISIBLE=false` до первого commit; xdg-ветка и обычный Linux
      не менялись. Проверки: rune-window 118 passed, `platform::text_scale`
      14 passed, `window::cpu_first::tests` 27 passed, `file-size.sh` errors 0.
      Сборка `opencode-desktop` с `79bcdb16` — 5 мин 37 с; бинарник
      286 049 784 байт (sha256
      `032b7673c54c71e84cdfea9999235f6194a4ec71e268befb90643a807e722bc7`),
      RPM 100 126 369 байт (sha256
      `dea8b7770ace415f98c72f039aca8555061f620783c7b183273bf7dc9d74ae63`),
      подписан test regular, валидатор OK. На эмуляторе: RPM установлен
      (`installed: true, verified: true`), запуск через RuntimeManager и с
      иконки Home — окно во весь экран 720×1600, UI 2× (layout 360×800 pt),
      статусбара-оверлея нет; WAYLAND_DEBUG: `set_content_orientation_mask(1)`,
      `update_generic_property("STATUSBAR_VISIBLE", array[6])`, буфер
      720×1600; тач (`wl_touch`) и in-window меню работают; `VmRSS` ≈ 144 892
      кБ, 15 потоков, только `libwayland-client`/`libxkbcommon`, без
      Vulkan/EGL/GLES; в journal нет `rune: no GPU`/`needs the GPU`/`panic`.
      Ограничения: live-диалог «Сервер OpenCode не найден» на 360 pt — текст
      третьей кнопки выходит за край диалога (UI opencode); copy/paste в UI не
      проверен (probe подтвердил `set_selection` + запрос data source);
      устройство 5.1.6/armv7hl/TrustPhone не проверялось; если
      `wl_output.scale>=2`, 2× text scale и scale окна перемножатся.

- [x] **Доступ к пользовательским каталогам и локальный сервер (Emulator
      x86_64, 2026-12-19):** `.desktop` получил `Permissions=Internet;UserDirs`
      (сверено с `aurora-docs` 5.2.0: `desktop_requirements`, `user_data`,
      `security_profiles`); XDG-корни на Авроре направлены в whitelisted
      `~/.local/share/ru.lifeteo/opencode`, `~/.config/ru.lifeteo/opencode`,
      `~/.cache/ru.lifeteo/opencode` (state — `.../state`), sidecar получает
      те же корни; в x86_64 RPM встроен `opencode-cli` 2.6.3 в
      `/usr/libexec/ru.lifeteo.opencode/` + версия в
      `/usr/share/ru.lifeteo.opencode/` (валидатор не пускает второй
      исполняемый файл в `/usr/bin`). На эмуляторе: `/api/plugin` → 200,
      `/api/project` создаёт `~/Documents/Проект по умолчанию`, данные и
      проект сохраняются после перезапуска; desktop `VmRSS` ≈ 155–160 МБ,
      `opencode-cli` ≈ 350–460 МБ; staged-копия CLI ~259 МБ в app data.
      Ограничения: Bun CLI только x86_64; `UserDirs` не открывает
      произвольные подкаталоги `~`; устройство не проверялось.

- [x] **F5 — Maliit IME и `Export logs` (Emulator x86_64, 2026-12-19):** в
      форке Rune (`rune-aurora`, ветка `aurora`, коммит `baca8d1e`; запушен)
      добавлены
      `rune-dbus::Connection::connect_peer_address` и Maliit-мост в
      `rune-window`: при `running_on_aurora() && text_input_manager.is_none()`
      ленивый поток `rune-maliit-ime` подключается к peer-D-Bus Maliit
      (адрес через session bus `org.maliit.server` либо напрямую
      `$XDG_RUNTIME_DIR/maliit-server/dbus-socket`), экспортирует
      `/com/meego/inputmethod/inputcontext` и маппит
      `activateContext`/`updateWidgetInformation`/`showInputMethod`/
      `hideInputMethod`/`reset`, `commitString`/`updatePreedit`/`keyEvent`
      в `WindowEvent::Ime`/`KeyboardInput`; явная машина состояний, pollable
      wake-каналы, тесты 129 passed в `rune-window`, 36 в `rune-dbus`, clippy
      чист; `cargo check` для wayland-core/wayland/без фич/x11 OK. На
      эмуляторе: клавиатура показывается/скрывается по фокусу, ввод
      `audb text "abc"` визуально появляется в поиске проектов, Backspace
      (`keyEvent`) удаляет символ; `Help → Экспортировать журналы…` пишет
      `~/Downloads/opencode-debug-…zip` с диагностикой и показывает тост;
      `.flex_wrap()` добавлен строкам кнопок no-server в `home.rs`.
      Ограничения/открыто: TrustPhone T1 (5.2) по USB не подключился
      (ARP/SSH не отвечали), устройства 5.1.6/5.2 не проверены; форк
      закоммичен `baca8d1e` (docs-коммит `868ca7c5`) и запушен, пин обновлён
      на `baca8d1e…`; `reveal` кнопки `Export logs` визуально не проверен
      (перенос кнопок no-server проверен host-снимком 360×800 без overflow).

- [x] **Prompt-композер: видимый placeholder/текст (Emulator x86_64,
      2026-12-19):** причина — `.grow(0.0)` в
      `packages/desktop/crates/session-view/src/composer/view.rs`
      (`editor_frame`) в Rune задаёт `flex: 0 1 0`, scroll-viewport
      `editor-scroll` схлопывался в 0 pt; `.grow(1.0)` теперь только при
      `held`. Проверено на хосте (`--snap`/`--tree` `draft`/`session`/
      `no-server` 360×800), `guardrails` 14/14, `cargo check` с апстрим-пином
      OK, сборка/RPM/подпись/валидатор OK; на эмуляторе видны placeholder,
      `abc`, перенос длинной строки и рост карточки (`VmRSS` ≈ 160 МБ).
      Подробности — `AURORA_HISTORY.md`, `docs/aurora-desktop.md` §5d.

## Сделано в M1+ (2026-12-20, эмулятор x86_64)

- [x] **Clipboard/no-server/reveal/NeedsGpu-проверки:** в live-приложении
      copy/paste через меню работает (`abc123`: копировать → Maliit видит
      значение → удалить → вставить); live-диалог «Сервер OpenCode не найден»
      на 360 pt без переполнения (кнопки переносятся, `.flex_wrap()`);
      реальный `SlugText` (`--text-renderer slug`) воспроизведён (окно не
      рисовалось: GPU-попытки → `give_up_surface`), реальный `ElementShader`
      воспроизведён плагином `Shaders.Create`/`SetWindowShader("window")`
      (`Only`: `cpu_first.degraded_paint` без `needs_gpu`; `RUNE_CPU_FIRST=auto`:
      `needs_gpu` note `ElementShader`); `Export logs` создаёт архив/тост, но
      `reveal` падал на `xdg-open` (EACCES в Sailjail). На момент этой части
      внешнее чтение буфера обмена не было подтверждено, а `Effect`/
      `NativeSurface` через штатный UI не воспроизводились (см. продолжение
      2026-12-20 ниже: внешняя вставка подтверждена, `NativeSurface`
      воспроизведён, `Effect` воспроизведён в сборке с office-engine).
- [x] **Исправления (Compiled + Tested host; Emulator x86_64; форк Rune не
      закоммичен):** в форке `note_outlines_unavailable()` +
      `rune-host` Linux CPU-путь/`fail_gpu` → `FontSmoothing::Slug.support()`
      `No` на терминальном CPU-only окне (opencode фоллбэкает Slug на
      `WindfoilChromium`, окно рисуется); `rune-shell` `aurora_intent`
      (`OpenURI` через `ru.omp.RuntimeManager.Intents1.InvokeIntent`,
      `sa{sv}a{sv}`, `requestData["uri"]`) для `open_path`/`reveal_path`/
      `open_url` на Linux+Aurora; `harness-log::reveal` на Linux+Aurora
      вызывает `rune::reveal_path`. На эмуляторе `Export logs`/кнопка тоста
      доходят до RuntimeManager с `uri=file:///home/defaultuser/Downloads`
      (в журнале `InvokeIntent "OpenURI" ...`), без `Permission denied` от
      `xdg-open`; ошибка `Operation failed` — в образе нет
      `ru.auroraos.intentresolver`/файлового менеджера. Сборка/RPM: бинарник
      sha256 `bda35dda…`, RPM sha256 `cc0f2a3e…`, подпись/валидатор OK,
      установлен и проверен на эмуляторе. Источник: `aurora-docs` 5.2.0
      `standard_intents` (2026-12-20). Подробности — `AURORA_HISTORY.md`,
      `docs/aurora-desktop.md` §5e.

- [x] **Проверки M1+ на эмуляторе (2026-12-20, продолжение; Emulator x86_64,
      RPM `cc0f2a3e…` / установленный бинарник `bda35dda…`):**
      - **Внешний буфер обмена:** C-probe на `wl_data_device_manager` v1 /
        `wl_seat` v4 / `wl_data_source` (mimes `text/plain;charset=utf-8`,
        `text/plain;charset=UTF-8`, `text/plain`, `UTF8_STRING`, `text/html`)
        выставил selection с `serial=0` (QtWayland 5.2.0.180 принимает) и
        остался жив; после `Edit → Вставить` в live-приложении probe получил
        `wl_data_source.send` для `text/plain;charset=utf-8` и `text/html`,
        в композере появился `external-paste-42` (Maliit видит значение).
        Условия: источник selection должен жить и отвечать на `send`;
        немедленные 5 `send` после `set_selection` идут не от opencode (видны
        и при остановленном приложении).
      - **Реальный `NativeSurface`:** прямой запуск установленного бинарника
        с `RUNE_TEXT_SCALE=1 RUNE_GPU_LOG=1 --fixture fixture.json --scene
        browser --renderer gpu --zoom 0.5 --no-local-server --launch-trace …
        --launch-trace-quit 5000` (широкий layout, `browser-pane` в первом
        кадре, `render_tier=None` до handover): в stderr `rune: the first
        frame needs the GPU (NativeSurface, element ".../browser-surface");
        it waits for the GPU instead of showing a CPU frame`, в trace
        `notes.cpu_first.needs_gpu=NativeSurface` + mark `cpu_first.needs_gpu`
        + `gpu.window.failed`; после 3 неудачных GPU-попыток CPU-кадр
        отрисован (`frame.first.presented` ≈ 264 мс). В штатном CPU-only
        режиме `NativeSurface` не возникает намеренно (`cpu_pixels_mode=true`,
        `El::pixels_fit`).
      - **Реальный `Effect`:** в штатной release x86_64 без source/trust
        недостижим: egg требует GPU-кадр, office — движок (`--office-check`:
        `office: lazy engine not installed (no published source pinned in this
        build)`); воспроизведён 2026-12-20 в release-сборке с compile-time
        office-engine (см. M1+ выше и `docs/aurora-desktop.md` §5g).
      - **CPU/память и `wl_shm` (live, эмулятор):** desktop `VmRSS` 149 836 кБ
        (~146,3 МиБ; `VmHWM` 150 004 кБ; `RssAnon` 17 552 кБ, `RssFile`
        123 284 кБ, `RssShmem` 9 000 кБ; `Pss` 138 070 кБ, 21 поток);
        `opencode-cli` `VmRSS` 270 516 кБ (~264,2 МиБ; `VmHWM` 340 496 кБ;
        `RssAnon` 174 056 кБ, `RssFile` 94 900 кБ, `RssShmem` 1 560 кБ;
        `Pss` 262 883 кБ, 11 потоков); суммарно RSS 420 352 кБ (~410,5 МиБ)
        / PSS 400 953 кБ (~391,6 МиБ). В покое за 10 с (100 Гц): desktop
        10 мс CPU (≈0,1 %), CLI 60 мс (≈0,6 %). CPU-кадры Rune: один
        `memfd:rune-frame` (`mmap`) размером 13 500 кБ = 720×1600×4×3
        (3 слота), `Rss` 9 000 кБ = заняты 2 слота (≈4 500 кБ/слот), `Pss`
        4 500 кБ (слоты общие с композитором). `--launch-trace` холодного
        запуска `--scene browser`: `io_first_frame.cpu_ns` ≈ 94,7 мс,
        `io_exit.cpu_ns` ≈ 260,5 мс, `frame.first.presented` ≈ 263,7 мс.
      - **Второе окно на `wl_shell`:** `File → Новое окно` открывает второе
        полноэкранное окно в том же процессе (21→28 потоков, `VmRSS`
        149 836→168 336 кБ, `RssShmem` 9 000→18 000 кБ, два `memfd:rune-frame`
        по 13 500 кБ); transient-родителя/позиционирования `wl_shell` не даёт,
        оба окна во весь экран. `BACKGROUND_VISIBLE`/`set_window_flags` не
        отправляются (семантика в `aurora-docs` 5.2.0 не описана).

- [x] **Реальный `Effect` (Emulator x86_64, 2026-12-20; сборка
      `release-quick` с compile-time `OPENCODE_OFFICE_ENGINE_SOURCE`/
      `TRUST` + реальный office-engine `0.5.1-11`):** собрано
      `build.sh x86_64` с `SOURCE=https://opencode.ai/update/api/dev/office-engine/opencode`,
      `TRUST=sha256:cefb5008…04617`, target `/tmp/aurora-target-office`
      (пересборка 1 мин 36 с); бинарник 232 009 824 байт (sha256
      `af6652f8a3d63e791d7547f6e3b488aae677eaa0a16ab43d41eaaf4f7ec52cf5`),
      RPM 221 230 428 байт (sha256
      `a2c131170e0121a7cd2271f174a477ae5d92759b8e50b573815861d45a1cef74`),
      подписан test regular, `rpm-validator -p regular` OK; `file://`
      источник с `/home/defaultuser/...` отклонён валидатором (`Hardcoded
      path found`). Движок `0.5.1-11` (архив 15 608 612 байт) установлен
      приложением; `--office-check` на минимальном `demo.docx` (1 страница) →
      `opened: 1 pages, 0 sheets (1073.0 ms)`. В UI (`Ctrl+Alt+P` →
      `demo.docx` → Enter, плагин `microsoft-office`) получен реальный
      `.effect`-слот `office-page-0`: при `RUNE_CPU_FIRST=only`/`--renderer
      cpu` — mark `cpu_first.degraded_paint` (8,169 с), notes без
      `needs_gpu`, stderr без `needs the GPU`/`no GPU`/`panic`; в контроле
      `RUNE_CPU_FIRST=auto`/`--renderer gpu` — mark `cpu_first.needs_gpu`,
      `notes.cpu_first.needs_gpu=Effect`,
      `notes.cpu_first.needs_gpu.element=.../office-page-0`,
      `gpu.window.failed`, stderr `a frame needs the GPU (Effect, element
      ".../office-page-0"); starting GPU handover` и `holding the previous
      CPU frame`. Код порта/форка не менялся; `build.sh` по умолчанию
      source/trust не задаёт; растр Vello/GPU и устройства не проверялись.
      Подробности — `AURORA_HISTORY.md` (2026-12-20, продолжение 2),
      `docs/aurora-desktop.md` §5g.

- [x] **TrustPhone T1 (Aurora 5.2.2.140, aarch64, Device, 2026-12-20):**
      добавлена ветка `aarch64` в `packaging/aurora/build.sh` (реальный
      `opencode-desktop` через `cross`, `release-quick`), `Cross.toml`,
      `Dockerfile.aarch64`, `opencode-cli` linux-arm64; CLI в spec для
      `x86_64`/`aarch64`; `cli.rs` на Aurora запускает bundled CLI из
      `/opt/app/.../libexec` напрямую (на устройстве `/home` noexec +
      IMA appraisal, staged-копия не исполняется). Сборка/RPM: бинарник
      210 151 568 байт (sha256 `65088bc6…`), CLI 263 179 256 байт (sha256
      `66fcf3d8…`), RPM 215 503 997 байт (sha256 `c7571155…`), test regular,
      `rpm-validator -p regular` OK; APM принял RPM (`installed/verified`).
      Device: диалог разрешений и выдача `Internet;UserDirs`; окно
      720×1600/UI 2×/без статусбара, `qt_surface_extension` (orientation 1,
      `STATUSBAR_VISIBLE=false`), тач/меню, второе окно; Maliit IME
      `rune-maliit-ime` (показ/скрытие по фокусу, ввод `abc123`, Backspace);
      XDG-пути/`UserDirs` в песочнице, локальный сервер `opencode-cli`
      healthy (`/api/info`, `/api/plugin` 200 13 869 байт, `/api/project`),
      проекты сохраняются после перезапуска; clipboard: внутренний
      copy/paste и запись в Notes через клавишу буфера Maliit; CPU-only:
      в картах только `libwayland-client.so.0.23.1`/`libxkbcommon.so.0.0.0`
      (нет libvulkan/EGL/GLES, хотя на 5.2.2 они присутствуют), `system.json`
      `gpuReady=false`, `windowScale=2.0`, desktop RssAnon 18–21 МБ/PSS
      ~145 МБ, CLI VmRSS 278–480 МБ, `memfd:rune-frame` 13 500 кБ (2/3 слота);
      `Export logs` создал ZIP 11 879 байт, но `OpenURI` каталога в
      `ru.omp.filemanager`/IntentResolver показывает ошибку
      `inode/directory` (каталог не открывается). Подробности, ограничения
      и очистка — `AURORA_HISTORY.md` (2026-12-20, продолжение 3),
      `docs/aurora-desktop.md` §5h.

- [x] **Эмулятор после `cli.rs` и внешний сервер (2026-12-20, продолжение 4;
      Emulator x86_64 + Device T1):** пересобран x86_64 RPM из текущего
      дерева (бинарник 232 008 544 байт sha256 `06adf97b…`, RPM 221 226 106
      байт sha256 `e1130b08…`, test regular, `rpm-validator` OK); на
      эмуляторе подтверждён прямой запуск bundled CLI из
      `/opt/app/.../libexec` без staged-копии и локальный `/api/info` 200.
      Внешний сервер (`opencode-cli serve --hostname 0.0.0.0`): T1 по RNDIS
      `192.168.2.6:4096`, эмулятор — сервер внутри гостя на
      `10.0.2.15:4098`. Проверены: pairing-ссылка (T1 и эмулятор, зелёный
      health; повторный код 401/сообщение об истечении), адрес+пароль на
      эмуляторе (неверный пароль/невалидный URL/успех через временный
      `uinput`-хелпер), редактирование/имя `HostTest`, health red↔green
      (T1), мультисервер и выбор проекта внешнего сервера (T1),
      отключение/включение локального сервера (эмулятор:
      `no-local-server`, остановка/запуск sidecar), удаление сервера с
      тостом (T1/эмулятор). Хранение — SQLite `rune-opencode/opencode.sqlite`
      (`opencode.global.dat`/`server`), не `servers.json`.
      **Блокеры/открыто:** `SecretInput`/secure-поля на Авроре не получают
      Maliit (`ime_sync_step_inner` отключает IME при `secure_focus`;
      `ime_allowed=false` в Maliit-мосте) — пароль с сенсорной клавиатуры
      ввести нельзя, нужна правка форка Rune + бамп пина/пересборка;
      SSH-плагин в песочнице: «OpenSSH не найден…», детали
      `ssh: Permission denied (os error 13)` при наличии `/usr/bin/ssh`;
      HTTPS/TLS, pairing QR-плагин, создание сессии на внешнем сервере и
      DNS не проверялись; UI-мелочи — обрезка строки метода в диалоге на
      360 pt, английские fallback-тексты, футер под Maliit в режиме пароля.
      Подробности и очистка — `AURORA_HISTORY.md` (продолжение 4),
      `docs/aurora-desktop.md` §5i. T1 по просьбе оператора оставлен с
      установленным aarch64 RPM и запущенным приложением.

- [x] **Техдолги ревью 2026-12-19 (2026-12-20, продолжение 5; Compiled +
      Tested host):** в форке Rune `cpu_first_tests.rs` уменьшен с 997 до
      939 строк — Aurora-тесты вынесены в новый
      `crates/rune/src/window/cpu_first_aurora_tests.rs` (64 строки,
      зарегистрирован в `window/mod.rs`); в `crates/rune-core/src/env.rs`
      `trim_matches` упрощён до `trim_matches(['"', '\''])`, а `cfg_attr`
      для `aurora_os_release` заменён на `not(target_os = "linux")` (ушёл
      предсуществующий провал `wasm_target_tests::core_production_cfgs_do_not_conflate_wasm32_with_browser`);
      в `opencode/.../dirs.rs` тот же `trim_matches`; в `cli.rs`
      `spawn_clean_stages` на Linux+Авроре при прямом bundled CLI фоново
      очищает legacy-стадии `<data>/cli` (сохраняя adopted-стадию), обычные
      платформы не затронуты. Проверки: `cargo test -p rune --lib
      window::cpu_first::` — 35 passed; `cargo test -p rune-core --lib` —
      406 passed, 1 ignored; `scripts/file-size.sh` и `folder-shape.sh` —
      errors 0; `cargo check -p opencode-desktop` — OK; `guardrails` —
      14/14. Изменения в рабочем дереве, без коммита; Windows-only
      `win32/handover_tests.rs` — нецелевая платформа, вне объёма порта
      (`AGENTS.md` §1); `cli.rs` занимает 800/800 строк (при следующей правке
      выносить модуль) — закрыто 2026-12-21: `sidecar/cli/mod.rs` +
      `sidecar/cli/stage.rs`.

## Стратегия деградации эффектов и минимальных правок opencode

Решение (2026-12-18): **деградацию GPU-эффектов делать в форке Rune**
(`rune-paint`/`rune-cpu-boot`/`rune-host`), а не в основном UI-коде opencode.
Подробный план и задачи форка — в [`../rune-aurora/AURORA_PLAN.md`](../rune-aurora/AURORA_PLAN.md).

Почему это безопасно для будущих merge:

- В Rune CPU-режиме (`CpuFirst::Only`) уже есть политика `NeedsGpu`:
  автоматически деградируют без GPU `LayerBlur`, `LayerMotionBlur`,
  `ScrollFadeBlur`, `LayerDropShadow`, `TurnedLayer`, вложенный
  `BackdropBlur`; верхнеуровневый `backdrop_blur` CPU-растеризатор
  поддерживает.
- В UI opencode визуальных эффектов мало: `El::blur` — один вызов в
  `crates/session-view/src/compaction.rs` (уже под software-проверкой);
  `backdrop_blur` — 6 мест (часть gated по GPU); `El::shader` — только
  `plugin_host`; effect-слоты кастомного `AppCompositor`
  (`apps/desktop/src/shell/chrome/compositor.rs`) используются только
  `egg`/`office`, обычный кадр идёт через `draw_ui()`.
- Расширение политики (`Effect`, `ElementShader`, `LayerMask`,
  `NativeSurface`, при необходимости fallback для `SlugText`/`OutlineGlyph`)
  делается в форке Rune, желательно локально для CPU-only/Авроры, без
  изменения поведения desktop GPU-пути.
- В main opencode — только продуктовые решения при необходимости (скрыть
  `Slug` в настройках, отключить browser/office/egg на CPU, тема/прозрачность)
  через тонкий Aurora-профиль/feature или отдельный Aurora-крейт; крупные
  правки UI-компонентов не нужны.
- `CpuFirst::Only` можно включить без правки `apps/desktop/src/lib.rs`:
  env `RUNE_CPU_FIRST=only` из launcher/обёртки или детект Авроры в форке
  Rune (по `/etc/os-release` с проверкой, что обычный Linux не сломан).
- Все отличия Rune — в отдельном форке с закреплённой ревизией; в opencode
  меняется только пин/патч аврорской сборки (или зависимость отдельного
  `aurora`-workspace). Это минимизирует конфликты при `merge` релизного
  тега opencode в `avrora` (правило — корневой `AGENTS.md` §6); реестр
  отличий — в `AURORA_FORK.md`.

Перед реализацией политики — собрать `opencode-desktop` и на эмуляторе с
`RUNE_GPU_LOG=1`/марками `cpu_first.needs_gpu` собрать фактический список
причин `NeedsGpu` в UI. **Выполнено 2026-12-19:** скан 367 сцен не выявил
`NeedsGpu`, F2/F3 реализованы в форке (см. «Сделано в M1»). На 2026-12-19
реальные триггеры в UI ещё не воспроизводились; на 2026-12-20 проверены
`ElementShader`, `SlugText`, `NativeSurface` (см. M1+ выше), `Effect`
воспроизведён в release-сборке с office-engine (см. M1+ выше).

## Следующие шаги (M1+, после решения оператора)

Выполнено 2026-12-19 и не требует действий в этом списке: **F1** — форк
[danilvoe/rune](https://github.com/danilvoe/rune.git), ветка `aurora`,
закреплённая ревизия `baca8d1e9e8b0517a011b0cd6df8d738d245b01e` в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
`packaging/aurora/build.sh`; **F2/F3/F4/F5** — в ветке `aurora` (F5 —
коммит `baca8d1e`, docs-коммит `868ca7c5`, запушены);
`Permissions=Internet;UserDirs` сверено с `aurora-docs` 5.2.0 (включая
`security_profiles`/`user_data`).

1. **Permissions (закрыто для эмулятора x86_64 и TrustPhone T1/5.2.2):**
   `Permissions=Internet;UserDirs` добавлен и сверен с `aurora-docs` 5.2.0/5.2.2
   (`desktop_requirements`, `user_data`, `security_profiles`); на T1 проверен
   интерактивный диалог разрешений, `granted=["Internet","UserDirs"]`;
   в песочнице доступны `~/Documents`, `~/Downloads`, `~/Public` и др.
   (`mountinfo` rw/noexec, проект в `~/Documents/Проект по умолчанию`
   создаётся и переживает перезапуск). Открыто: проверка на MVK-T2101
   (5.1.6/armv7hl); произвольные подкаталоги `~` (вне стандартных
   пользовательских каталогов) песочницей не открываются.
2. **Локальный сервер/`opencode-cli` (закрыто для эмулятора x86_64 и
   TrustPhone T1/5.2.2):** `opencode-cli` 2.6.3 (`fetch-cli.mjs`) входит в
   x86_64/aarch64 RPM (`/usr/libexec/ru.lifeteo.opencode/opencode-cli`,
   версия в `/usr/share/.../opencode-cli.version`) и запускается desktop в
   песочнице (`service.json` в `state/opencode`, порт 49374, `/api/info`/
   `/api/plugin` 200); на T1 `/home` noexec + IMA appraisal — `cli.rs` на
   Авроре запускает подписанный bundled CLI из `/opt/app/.../libexec`
   напрямую (staged-копия не создаётся), staged-копия ~259 МБ и `noexec`
   на T1 не блокируют сервер. Открыто: Bun CLI не собирается для armv7hl
   (ветка остаётся MVP); суммарный RSS desktop+CLI на T1 ~0,4–0,6 ГБ
   (на эмуляторе ~0,5 ГБ).
3. **F4 — остатки (эмулятор закрыт 2026-12-19/20; TrustPhone T1/5.2.2 —
   закрыто 2026-12-20):** проверка на устройстве: T1/5.2.2/aarch64 выполнен
   (§5h: 720×1600, UI 2×, статусбар скрыт, `qt_surface_extension`, тач,
   меню, второе окно, `theme_pixel_ratio=1.25`/`cutout_area` учтены как
   факт; 2026-12-21 safe area выреза камеры из dconf реализована в форке
   `40ebe2d543`/`3ffeb932d9` и проверена на эмуляторе x86_64 и T1; скрыты
   caption-кнопки Rune (по умолчанию в popped-out Settings/экране подключения
   своих кнопок закрытия нет, aux-окна плагинов не затронуты); остаётся
   MVK-T2101 (5.1.6/armv7hl, другой рендер/нет Vulkan,
   высота статусбара/safe-area, `theme_pixel_ratio`); copy/paste в UI
   opencode проверен 2026-12-20, включая внешнюю вставку из
   `wl_data_source`-probe на эмуляторе и запись в Notes на T1; второе/
   transient-окно на `wl_shell` проверено (эмулятор и T1 — второе
   полноэкранное окно в том же процессе); `BACKGROUND_VISIBLE`/
   `set_window_flags` форком не отправляются (семантика в `aurora-docs`
   5.2.0/5.2.2 не описана); overflow-текст третьей кнопки no-server
   исправлен `.flex_wrap()` в `home.rs`; на T1 один раз наблюдался чёрный
   экран после закрытия окна/тапа по карточке (§5h).
4. **F5 — Maliit IME (закрыто для эмулятора x86_64 2026-12-19 и TrustPhone
   T1/5.2.2 2026-12-20; скрытие жестом и возврат тапом — 2026-12-21,
   эмулятор x86_64 и T1):** мост на peer-D-Bus Maliit реализован в форке
   Rune (коммит `baca8d1e`, запушен; docs-коммит `868ca7c5`), пин обновлён
   на `baca8d1e…`, проверен на эмуляторе и на T1 (клавиатура, ввод
   `audb text`, Backspace, скрытие по фокусу, `rune-maliit-ime`). Скрытие
   жестом (`imInitiatedHide`) больше не отменяется рутинными `Sync`:
   `machine.rs` показывает панель только по `reset`/смене purpose, cursor
   update идёт без `Show`, `state.rs` всегда доставляет `Sync(None)` при
   потере фокуса; на Авроре тап/клик по редактируемому полю использует
   `field_tap` и при `PlatformIme::Disabled`+IME enabled форсирует
   `reset` → `Show` (коммит форка `2ce10f6b44`, пин `2ce10f6b44…`, Release 3;
   `rune-window` 149 passed, `host_app_input host_events::ime` 29 passed;
   эмулятор x86_64 и Device T1). Открыто: проверка на MVK-T2101/5.1.6/
   armv7hl и других песочницах; preedit/замена диапазонов Maliit (не
   наблюдались) и `activationLostEvent` на реальном устройстве. Prompt-текст
   композера opencode исправлен отдельно (см. пункт «Prompt-композер» выше,
   §5d `docs/aurora-desktop.md`).
5. **F6 — платформы и проверки (2026-12-20, §5j `docs/aurora-desktop.md`):**
   - **Целевая платформа — только ОС Аврора** (`AGENTS.md` §1):
     Windows/macOS/обычный Linux/`wasm32`/мобильные в объём порта не входят;
     их сборка/поломка не проблема, Windows-only тест
     `win32/handover_tests.rs` — не блокер (не компилировался/не запускался).
   - **armv7hl-реальный `opencode-desktop` — собрано 2026-12-20:**
     `build.sh armv7hl` теперь собирает `packages/desktop` через `cross`
     (`Cross.toml`, `Dockerfile.armv7hl`, образ `opencode-aurora-armv7hl`,
     linker `arm-linux-gnueabihf-gcc-12`, `arm-linux-gnueabihf-strip`), без
     встроенного `opencode-cli` (Bun CLI для armv7hl не собирается — только
     внешний сервер). В общем коде: `crates/terminal/build.rs` —
     `armv7-unknown-linux-gnueabihf` → `arm-linux-gnueabihf.2.31` для
     `libghostty-vt.a`; в форке Rune `6a3472cc` — `rune-media-surface`
     `fd_len`/`dev_ino` для 32-битного ARM. RPM собран/подписан/провалидирован,
     ELF32/ARM/hard-float/GLIBC ≤ 2.38/`main` проверены; пин поднят на
     `6a3472cc…`. **MVK-T2101** в сессии был недоступен по сети
     — установка/запуск на устройстве не проверялись.
   - **aarch64 (TrustPhone T1, Aurora 5.2.2) — закрыто 2026-12-20**
     (`build.sh aarch64`, `Cross.toml`, `Dockerfile.aarch64`, `opencode-cli`
     linux-arm64; Device-проверки в §5h). Sysroot Platform SDK для pure-Rust
     desktop не понадобился (glibc 2.35 из Ubuntu 22.04 ≤ 2.38, Rune dlopen
     Wayland/xkb).
   - На эмуляторе 2026-12-20 измерены CPU/память полного desktop и
     `wl_shm`-слоты; `ElementShader`, `SlugText`, `NativeSurface`, `Effect`
     проверены на эмуляторе (`Effect` — с office-engine `0.5.1-11`).
   - **Остаётся:** Device-проверка MVK-T2101/5.1.6/armv7hl (полный armv7hl
     RPM заблокирован `rune-staging/src/owned.rs:27` после F8; `ssh` для
     armv7hl собран/проверен); `OpenURI`/reveal каталога на T1 закрыт
     2026-12-21 (`openDirectory`, §5q), `OpenURI` по-прежнему не умеет
     «выделить файл»; SSH-плагин на Авроре получает встроенный `ssh`
     (2026-12-21, проверено до Askpass-диалогов; полный вход/туннель/
     ControlMaster/bootstrap не проверялись, `~/.ssh` в песочнице не
     whitelisted); создание сессии на внешнем сервере с провайдером;
     UI-мелочи (обрезка строки метода на 360 pt, английские fallback-тексты,
     футер под Maliit в режиме пароля).
6. **Подключение к внешнему/удалённому серверу — частично проверено
   (2026-12-20, §5i/§5j `docs/aurora-desktop.md`):** выполнены на эмуляторе
   x86_64 (AuroraOS-5.2.0.180) и TrustPhone T1 (5.2.2):
   - **Pairing-ссылка:** закрыто для T1 и эмулятора (ссылка
     `/auth/connect/<code>` → токен, зелёный health, одноразовость кода:
     401 и сообщение об истечении).
   - **Сеть в песочнице:** доступность не-loopback IP из firejail
     подтверждена (T1 → `192.168.2.6:4096` по RNDIS; эмулятор →
     `10.0.2.15:4098`).
   - **По адресу + паролю:** логика/health/сохранение проверены на
     эмуляторе (включая неверный пароль и невалидный URL); secure-IME закрыт
     правкой F9 (2026-12-20): коммит `b23ef826` в форке запушен, пин поднят,
     RPM пересобраны, на эмуляторе и T1 в поле «Пароль» Maliit остаётся
     видимой, `commitString` вводит символы (9 bullets), Backspace удаляет
     (8 bullets). Хранение — SQLite `opencode.sqlite`
     (`opencode.global.dat`/`server`), не `servers.json`.
   - **HTTPS/TLS и DNS (2026-12-20, §5j):** самоподписанный сертификат T1
     отвергает (`curl` exit 60, приложение — «Не удалось подключиться к
     серверу»); на эмуляторе CA добавлен в OS root store
     (`/etc/pki/ca-trust/source/anchors` + `update-ca-trust`), сервер
     `https://opencode-f6.local:4443` (TLS-прокси `socat` → `opencode-cli`,
     имя через `/etc/hosts`) — карточка зелёная/healthy. Публичный DNS и
     внешний интернет не проверялись.
   - **Мультисервер:** закрыто для T1/эмулятора: свой sidecar + внешний,
     переключение проекта между серверами (T1), health-индикаторы
     red↔green (T1), «Отключить/включить локальный сервер» (эмулятор),
     редактирование/переименование (`HostTest`) и удаление с тостом.
     Создание/открытие новой сессии на внешнем сервере (нужен провайдер)
     не проверялось.
   - **Pairing QR-плагин (`Settings › Pairing`, OpenTunnel) — проверен
     2026-12-20 на эмуляторе (§5j):** `Pair device` поднимает remote access,
     показывает QR-код (`Expires in 4:39`, кнопки `Edit`/`Refresh`/
     `Copy link`), переключатель `Remote access` становится включённым.
     Сканирование QR другим устройством/сквозной туннель не проверялись.
   - **SSH-плагин (`plugins/ssh`):** закрыто на эмуляторе x86_64 и T1
     2026-12-21 (Release 2, §5q): в пакет встроен OpenSSH 9.9p2 `ssh`
     (`/usr/libexec/ru.lifeteo.opencode/ssh`), `process.rs` на Linux+Авроре
     резолвит его в `<prefix>/libexec/ssh`; проверено до Askpass-диалогов
     host key и пароля (полный вход/туннель/`ControlMaster`/`-L`/bootstrap
     сервера не проверялись — нужны учётные данные стенда; `~/.ssh` в
     песочнице не whitelisted); WSL — только Windows (нецелевая платформа).
   - **Итог:** записан в `AURORA_HISTORY.md` и `docs/aurora-desktop.md`
     §5i/§5j (Emulator/Device).
7. **F8 — синхронизация форка Rune с upstream (закрыто 2026-12-21;
   Compiled + Tested host).** Ветка `aurora` форка
   [danilvoe/rune](https://github.com/danilvoe/rune.git) синхронизирована с
   `anomalyco/rune` `dev` `cec2f02444` (+1043 коммита от исходной базы
   `e0f37acc…`): merge-коммит `dd132fe741` (запушен в `origin/aurora`),
   7 конфликтов (`rune-host` `ime.rs`/`cpu_first.rs`, `rune-window`
   `unix/wayland/{event_loop,state}.rs`, `rune` `window/mod.rs` +
   `cpu_first_tests.rs` + `win32/handover_tests.rs`) разрешены в пользу
   апстрима с сохранением аврорского поведения под `running_on_aurora()`/`cfg`.
   Новая upstream-политика `CpuFirst::Only + Policy::Automatic` перекрывает
   прежнюю F2-правку (на Авроре дефолт `Auto -> Only` при `Policy::Automatic`;
   Aurora-хелперы `resolve_with_aurora`/`resolve_effective`/`aurora_os_release`
   сохранены); secure-IME использует `rt.focused_ime_is_secure()` +
   `secure_password`; Maliit перенесён на
   `sync_dirty_window_state_into`/`poll_once(state)`; Aurora-тесты
   смонтированы в `tests/facade_shim/window_cpu_first.rs`; `impl WaylandWindow`
   оставлен в `window/mod.rs` как в upstream (с Option-адаптациями).
   Аврорский diff поверх `upstream/dev` — 62 файла, +3777/−179. Проверки host
   перечислены в `AURORA_HISTORY.md` (раздел 2026-12-21); независимое ревью —
   без содержательных находок. Пин синхронно обновлён на `dd132fe741…` в
   `opencode/aurora/Cargo.toml`, `aurora/Cargo.lock`,
   `packaging/aurora/build.sh` и активных доках; модель — тонкий **живой**
   форк (при каждом бампе пина / минимум раз в месяц вливать `upstream/dev`).
   Детали — `../rune-aurora/AURORA_PLAN.md` §2 и корневой `AGENTS.md` §2.10.
8. **F9 — secure-IME на Авроре (закрыто 2026-12-20; Compiled + Tested host,
   Emulator x86_64, Device TrustPhone T1).** В
   `rune-aurora/crates/rune-host/src/input/host_events/ime.rs` и новом
   `ime/aurora_secure.rs` политика на Linux+`running_on_aurora()` разрешает
   IME для focused editable single-line secure поля с `ImePurpose::Password`
   и `cursor_area=None` (курсор подавляется в `step_input`); `ime/events.rs`
   (`ime_core_with_aurora`) перехватывает непустой `Ime::Commit` до
   `TextEdit::ime` и передаёт его в `RuntimeCore::commit_secure_text`
   (`Key::Text` + `InputCause::ImeCommit`, cfg расширен на
   `target_os = "linux"` в
   `crates/rune-runtime/src/runtime/input/keys/focused.rs`); в
   `rune-window` `MaliitTarget` не получает `ime_cursor_area` для Password, а
   `state_information` не публикует `cursorRectangle` (включая stale-курсор
   предыдущего поля). Окружающий текст/preedit не публикуются; обычный Linux/
   Windows/macOS/wasm/Android/iOS и multiline secure поля не менялись.
   Проверки host: `cargo test -p rune --lib input::host_events::ime` —
   28 passed, `secure_text` — 23 passed, `cargo test -p rune-window --lib
   --features wayland,wayland-dlopen` — 130 passed, `cargo check -p rune-window
   --lib --features wayland-core` OK, clippy без новых замечаний в изменённых
   файлах, `file-size`/`folder-shape` errors 0; независимое ревью (2 major +
   2 minor) закрыто, повторное ревью подтвердило исправления.
   Коммит `b23ef826c80ad33bf7a29b7e3de8ce95368c19f2` запушен в `origin/aurora`;
   пин синхронно поднят в `opencode/aurora/Cargo.toml`, `aurora/Cargo.lock`,
   `packaging/aurora/build.sh` (и актуальных README/Cross.toml).
   RPM: x86_64 221 236 484 байт (`cb480edc…`), aarch64 215 542 807 байт
   (`c5ab83ae…`), оба подписаны test regular, `rpm-validator -p regular` OK.
   Emulator x86_64 (AuroraOS-5.2.0.180) и TrustPhone T1 (Aurora 5.2.2.140):
   поле «Пароль» в «Добавить сервер › Использовать пароль» удерживает Maliit
   с фокусом, `audb text "secret123"` → 9 bullets, Backspace → 8 bullets
   (подробности — `AURORA_HISTORY.md`, `docs/aurora-desktop.md` §5i).
   Открыто: MVK-T2101/5.1.6/armv7hl не проверялся.
9. **Синхронизация opencode с апстримом — только по релизным тегам
   (правило 2026-12-21):** ванильный `anomalyco/opencode` вливается в
   `avrora` только по тегу `vX.Y.Z` (`git fetch upstream --tags`,
   `git merge vX.Y.Z`); `dev`/`main`/`beta` не используются. `Version` RPM
   и `AURORA_CLI_VERSION` сверяются с версией тега/`package.json`. База
   `avrora` синхронизирована с релизным тегом `v2.6.6` =
   `bd15a6c20e7fc1af357e209f5627f184e644c40c` (2026-12-20; предыдущая —
   dev-снимок `c2a9b72cb3`, `2.6.3` + 221 коммит в `dev` от общего предка
   `8ab0a0bf70` с тегом `v2.6.3`; сам тег в `dev` не входит).
   Подробности — корневой `AGENTS.md` §6, `AURORA_FORK.md`.
10. **F10 — платформенная осведомлённость локального сервера (реализовано
    2026-12-21; Compiled/Tested host, RPM x86_64/aarch64, Device TrustPhone
    T1):** локальный `opencode-cli serve --service` определяет по
    `/etc/os-release` (`ID=auroraos`), что он работает именно на ОС Аврора,
    а не на обычном Linux. Реализован полный объём: подробное описание ОС в
    `<env>` и диагностике (`PRETTY_NAME` + ID/версия/build/flavour + Linux
    архитектура `aarch64`/`x86_64` + kernel), имя Авроры/подробная строка в
    описании shell-тула, отчёте skill и `describeOS()` TUI, `Aurora` в
    GitLab `User-Agent`; `openUrl`/`openPath` через Aurora `OpenURI`
    (D-Bus RuntimeManager `InvokeIntent` собственным Unix-сокет-клиентом без
    `dbus-send`/FFI; файл — `file://`, каталог — `openDirectory`), с
    fallback на пакет `open`; self-update/`upgrade`/`uninstall` на Авроре
    заблокированы с сообщением про APM/RPM `ru.lifeteo.opencode`. Добавлены
    локальные модули `packages/util/src/aurora/*`, `packages/cli/src/aurora/*`
    и `packaging/aurora/build-cli.sh` (сборка CLI из форка
    `linux-x64-baseline`/`linux-arm64` с кэшем по версии+git rev+dirty,
    `AURORA_CLI_DIR`/`AURORA_CLI_FETCH=1`, headless `--skip-web-ui`);
    `Release` RPM поднят до `4`. Проверено на хосте (`bun run check`,
    util/core/cli/tui-тесты, review без blocker/major), RPM `2.6.6-4`
    x86_64/aarch64 собраны/подписаны/провалидированы, установлены на
    TrustPhone T1 (Aurora 5.2.2.140): `Platform: Aurora 5.2.2.140
    (Khabarovsk) [...; linux aarch64; kernel 4.14.186]`, `/api/info` 200,
    `upgrade`/`upgrade --method curl`/`uninstall` сообщают про APM/RPM.
    Эмулятор x86_64 был недоступен (`audb` broken pipe) — x86_64 RPM
    проверен сборкой/подписью/валидацией на хосте, не установкой.
    `OpenURI` на устройстве не воспроизведён end-to-end (нужен
    провайдер/TTY), проверен unit-тестом реальных байт D-Bus на хосте.
    Подробный план и итоги —
    [`docs/aurora-local-server-platform.md`](docs/aurora-local-server-platform.md).
    Отдельно вне обязательного объёма F10: shell-тул в песочнице
    (`--private-bin` скрывает `/bin/sh` и утилиты) и открытие каталога через
    `file://` (`inode/directory` на T1; для каталогов используется
    `openDirectory`).

## Блокеры/риски

- **MCP `aurora-docs` в сессии 2026-12-19** периодически истекал, затем
  восстановлен; сверены `Internet`/`UserDirs` (`desktop_requirements`,
  `user_data`, `security_profiles`), пути `/usr/libexec/<пакет>/*`
  (`rpm_requirements`, `rpm_validator`) — версия 5.2.0.
- **Локальный сервер/`opencode-cli` (проверен на эмуляторе x86_64 и T1,
  §5h/§5i):** Bun CLI 2.6.6 входит в x86_64/aarch64 RPM и работает в
  firejail (порт 49374, `/api/info`/`/api/plugin` 200, `service.json` в
  `~/.local/share/ru.lifeteo/opencode/state/opencode`, данные/проект
  сохраняются). На Авроре `sidecar/cli/` запускает подписанный bundled CLI из
  `/opt/app/.../libexec` напрямую (staged-копия не создаётся; старые
  staged-копии, созданные прежней версией, сами не подчищаются).
  Ограничения: для armv7hl Bun CLI не собирается; суммарный RSS desktop+CLI
  на T1 ~0,4–0,6 ГБ (бюджет памяти Rune ~200 МБ относится к desktop без
  Bun-сервера); не проверялось на MVK-T2101/5.1.6/armv7hl.
- **Внешний/удалённый сервер (проверен 2026-12-20, §5i/§5j):**
  pairing-ссылка, адрес+пароль (логика/health, secure-IME F9),
  мультисервер, health, отключение локального сервера,
  удаление/переименование проверены на эмуляторе и T1; в §5j на эмуляторе
  проверены TLS через OS root store + имя хоста (`/etc/hosts`, зелёный
  health) и pairing QR-плагин (`Pair device`, QR, `Remote access`), на T1 —
  отказ самоподписанного сертификата. С 2026-12-21: SSH-плагин встроенный
  `ssh` + `process.rs` (проверено до Askpass-диалогов host key/пароля, §5q;
  `~/.ssh` в песочнице не whitelisted); `OpenURI` каталога на T1 закрыт
  через `aurora-ru.omp.filemanager:openDirectory?...` (`Export logs`
  открывает `~/Downloads`, §5q). По-прежнему не проверялись создание сессии
  на внешнем сервере (нужен провайдер), публичный DNS/интернет, сквозной
  OpenTunnel/сканирование QR, полный SSH-вход/туннель, MVK/armv7hl
  (пункт 6 «Следующих шагов»).
- **Доступ к файлам:** `UserDirs` покрывает стандартные каталоги
  (`~/Documents`, `~/Downloads`, `~/Public`, `~/Music`, `~/Pictures`,
  `~/Videos`); произвольные подкаталоги `~` (например, `~/code`) песочницей
  не открываются. `UserDirs` проверены на эмуляторе x86_64 и T1
  (§5b/§5h); не проверялись MVK-T2101/5.1.6/armv7hl.
- Форк Rune опубликован и закреплён: `https://github.com/danilvoe/rune.git`,
  ветка `aurora`, ревизия `1902e4a27c03eada3798282dd78f4b902d76a6d8`
  (F1–F7, F9, правки 2026-12-20 и F8: OpenURI-интенты `8059394c`, CPU-only
  Slug-фоллбэк `c9cb91c9`, `wl_shell configure` `77f537d6`, secure-IME
  `b23ef826`, armv7hl `rune-media-surface` `6a3472cc`, влит `upstream/dev`
  `cec2f02444` — `dd132fe741`; safe area выреза камеры 2026-12-21 —
  `40ebe2d543`/`3ffeb932d9`; Maliit hide/tap — `2ce10f6b44`; `openDirectory`
  для каталогов — `f3b348d6b6`; keyboard inset Maliit — `974933c79f`/
  `615a9196e5`; `OwnedBuffer` без `Option` на 32-битном ARM — `1902e4a27c`).
  Пин обновлён в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
  `packaging/aurora/build.sh` на `1902e4a27c…`; RPM `2.6.6-8` x86_64,
  aarch64 и armv7hl собраны, подписаны `test regular`, прошли
  `rpm-validator -p regular`; x86_64/aarch64 проверены на эмуляторе и T1
  (§5t), armv7hl — сборка/подпись/валидатор без устройства
  (MVK-T2101 недоступен).
- **armv7hl снова собирается (2026-12-21):** блокер
  `crates/rune-staging/src/owned.rs:27`
  (`size_of::<OwnedBuffer>() == size_of::<rune_gpu::Buffer>()`) после F8
  устранён коммитом форка `1902e4a27c`: на native `OwnedBuffer` —
  `#[repr(transparent)]` над `rune_gpu::Buffer` (без `Option`), `Option` и
  `Drop` остаются только на `wasm32`; `./build.sh armv7hl` собрал
  `ru.lifeteo.opencode-2.6.6-8.armv7hl.rpm`, подпись/валидатор OK. Ранее
  (до F8, `6a3472cc`) armv7hl RPM также собирался; на MVK-T2101/5.1.6
  проверка не выполнялась (устройство недоступно).
- **База opencode синхронизирована с релизным тегом (закрыто 2026-12-21):**
  `avrora` переведена на `v2.6.6` = `bd15a6c20e7fc1af357e209f5627f184e644c40c`
  (2026-12-20); проверки host пройдены, собраны RPM `2.6.6-1` для x86_64 и
  aarch64, проверены на эмуляторе и TrustPhone T1 (установка, запуск,
  локальный сервер 2.6.6, Maliit hide/tap, меню; подробности — §5p
  `docs/aurora-desktop.md` и `AURORA_HISTORY.md`). Host-проверки
  (`cargo check`, `guardrails.sh` 14/14) — в записи о синхронизации v2.6.6;
  не перепроверялись внешний сервер/pairing, secure-IME, Export logs/OpenURI,
  MVK-T2101/armv7hl.
- **Дрейф базы форка от апстрима:** F8 закрыл разрыв — `aurora` содержит
  `upstream/dev` `cec2f02444` (merge `dd132fe741`); дальнейшую синхронизацию
  выполнять при каждом бампе пина Rune в `opencode` и минимум раз в месяц
  (ритуал — `../rune-aurora/AURORA_PLAN.md` §2, правило — корневой
  `AGENTS.md` §2.10).
- **Повторный запуск на TrustPhone T1 (2026-12-20, диагностика + фикс
  host):** после закрытия приложения окно не показывается из-за
  `wl_shell_surface.configure` после первого кадра и пропуска commit при
  пустом `Put` (`redraw` в QML Home используется как ack-configure).
  Исправлено в `rune-aurora/crates/rune-host/src/platform/cpu_frames/wayland.rs`
  (+ `cpu_frames.rs`, `window/linux/cpu_frame.rs`; только Aurora + `wl_shell`
  без `xdg_wm_base`). aarch64 RPM пересобран, установлен на T1 и проверен:
  после закрытия запуск из списка приложений открывает окно полноэкранно
  (Device, 2026-12-20). Форк закоммичен и запушен (`77f537d6`), пин
  обновлён в `opencode/aurora/Cargo.toml`/`Cargo.lock` и
  `packaging/aurora/build.sh`.
- F2/F3 проверены unit-тестами Rune (host) и существующими degraded-render
  тестами; реальный `ElementShader` проверен плагином на эмуляторе
  (2026-12-20), `SlugText` воспроизведён и исправлен фоллбэком (2026-12-20),
  `NativeSurface` воспроизведён в переходном `render_tier=None` (2026-12-20),
  `Effect` воспроизведён 2026-12-20 в release-сборке с office-engine
  (`Only`: `cpu_first.degraded_paint` без `needs_gpu`; `Auto/gpu`:
  `notes.cpu_first.needs_gpu=Effect`, элемент `.../office-page-0`; egg
  по-прежнему требует GPU-кадр). Windows-тест — нецелевая платформа, вне
  объёма порта (`AGENTS.md` §1).
- `Export logs`/reveal на эмуляторе: вызов `OpenURI` доходит до
  RuntimeManager (`InvokeIntent "OpenURI"`), но в образе 5.2.0.180 нет
  `ru.auroraos.intentresolver`/файлового менеджера → `Operation failed`;
  фактическое открытие каталога проверяется на устройстве. `OPENURI` не имеет
  семантики «выделить файл» — открывается URI каталога (`~/Downloads`).
- F4 (геометрия/масштаб) закрыт на эмуляторе x86_64 и TrustPhone T1/5.2.2
  (окно 720×1600, UI 2×, `qt_surface_extension`, `windowScale=2.0`
  `theme_pixel_ratio=1.25`/`cutout_area`); copy/paste в UI подтверждён
  2026-12-20, включая внешнюю вставку (`wl_data_source`-probe на эмуляторе;
  на T1 — запись в Notes через буфер Maliit); второе окно на `wl_shell`
  открывается полноэкранным в том же процессе (эмулятор и T1; один раз на
  T1 после закрытия/тапа по карточке — чёрный экран до перезапуска).
  Остаются MVK-T2101/5.1.6/armv7hl, скрытый статусбар требует safe-area
  отступа для показа и пересмотр 2× text scale при будущем
  `wl_output.scale>=2`.
- armv7hl-реальный `opencode-desktop` собран 2026-12-20 (§5j
  `docs/aurora-desktop.md`: `build.sh armv7hl`, `Dockerfile.armv7hl`,
  `Cross.toml`, `terminal/build.rs`, форк `6a3472cc`; RPM без `opencode-cli`,
  ELF32/ARM/hard-float/GLIBC 2.35/без `libatomic`/`main`, test regular,
  валидатор OK); **MVK-T2101 (5.1.6/armv7hl) не проверялся** — устройство
  192.168.2.45 было недоступно по сети. aarch64 (TrustPhone T1, 5.2.2.140)
  собран и проверен на уровне Device 2026-12-20 (`build.sh aarch64`,
  `Cross.toml`, `Dockerfile.aarch64`, `opencode-cli` linux-arm64; §5h
  `docs/aurora-desktop.md`); на T1 `/home` noexec + IMA appraisal — `cli.rs`
  запускает bundled CLI из `/opt/app/.../libexec` напрямую. Эмулятор после
  правки `cli.rs` перепроверен (§5i/§5j); в сессии 2026-12-19 TrustPhone T1
  по USB получил DHCP, но не отвечал на ARP/ICMP, SSH был недоступен.
- F5 Maliit IME: форк закоммичен `baca8d1e` и запушен (docs-коммит
  `868ca7c5`), пин обновлён на `baca8d1e…` в `opencode/aurora/Cargo.toml`/
  `Cargo.lock` и `packaging/aurora/build.sh`. На TrustPhone T1 протокол
  Maliit и песочница проверены 2026-12-20 (показ/скрытие по фокусу, ввод,
  Backspace, поток `rune-maliit-ime`); на MVK-T2101/5.1.6 не проверялись;
  prompt-поле композера теперь видимо (фикс UI
  `.grow(0.0)`, §5d `docs/aurora-desktop.md`, Emulator x86_64);
  `Export logs` reveal переведён на Aurora `OpenURI` и проверен до
  RuntimeManager на эмуляторе; на T1 intentresolver/файловый менеджер есть,
  но открытие каталога даёт ошибку `inode/directory` (§5h); перенос
  кнопок no-server проверен host-снимком 360×800 и в live-диалоге на
  эмуляторе 2026-12-20.
- Замечания ревью 2026-12-19 (зафиксированы): исправлены prewarm GPU на
  Авроре, `warn_missing_cpu_boot`, `dispatch_env_tests`, относительный
  `AURORA_DESKTOP_TARGET_DIR`; `Permissions=Internet;UserDirs`, локальный
  сервер/`opencode-cli` 2.6.3 и XDG-пути песочницы закрыты на эмуляторе
  2026-12-19 (§5b `docs/aurora-desktop.md`); реальные триггеры
  `ElementShader`/`SlugText` проверены, `NativeSurface` воспроизведён
  (2026-12-20, §5f), `Effect` воспроизведён в release-сборке с office-engine
  (2026-12-20, §5g); закрыты 2026-12-20 (host): `cpu_first_tests.rs`
  (939 строк, Aurora-тесты — в `cpu_first_aurora_tests.rs`) и `trim_matches`;
  Windows-only тест `win32/handover_tests.rs` — нецелевая платформа, вне
  объёма порта (`AGENTS.md` §1), Windows-стенд не требуется.
- На эмуляторе 5.2.0.180 нет `journalctl --namespace=apps` (с 5.2.1) —
  логи смотреть обычным журналом/`audb logs`.
- MVP-проверки 2026-12-18 (эмулятор и Device MVK-T2101) остаются в силе;
  ограничения устройства (нет `audb-agent`/root SSH, скриншоты/иконка Home не
  автоматизированы) — в `AURORA_HISTORY.md` и `docs/aurora-mvp.md`.
- **Актуальный статус после 2026-12-22:** Device-проверка MVK-T2101
  (5.1.6/armv7hl) выполнена для Release 8 (§5u `docs/aurora-desktop.md`,
  запись `AURORA_HISTORY.md` 2026-12-22); для следующей сборки Release 9
  payload RPM переведён на zstd-19 (`build.sh`, §5v). Закрыты пункты, явно
  проверенные в §5u; остаются перечисленные там ограничения (полный SSH-вход/туннель,
  провайдер/интернет/QR-туннель/создание сессии, TLS OS root store,
  pairing QR на armv7hl без `opencode` CLI, `preedit`/замена диапазонов и
  `imInitiatedHide`/`activationLostEvent`, иконка Home, внешняя вставка,
  GPU-триггеры/`Effect`/office-engine, пустой root-owned
  `/usr/libexec/ru.lifeteo.opencode`).
