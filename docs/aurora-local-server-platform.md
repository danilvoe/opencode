# Платформа локального `opencode`-сервера на ОС Аврора: план доработки

Дата плана: 2026-12-21. Рабочая ветка — `avrora` в `opencode/`.
Статус: **план, реализация ещё не начата**; код не изменён, проверки и сборка
не запускались.

Связь с общим планом: этот документ детализирует направление **F10** в
[`AURORA_PLAN.md`](../AURORA_PLAN.md), раздел «Следующие шаги (M1+, после
решения оператора)», и продолжает работу по локальному серверу из
[`aurora-desktop.md`](aurora-desktop.md), §5b, §5h, §5i и §5p.

## 1. Требование

Локальный сервер `opencode` (`opencode-cli serve --service`), запущенный на
устройстве с ОС Аврора, должен **знать, что он работает именно на ОС Аврора,
а не на обычном Linux**.

Решение оператора по объёму (2026-12-21):

1. нужен **полный объём**: идентификация ОС в промпте/описаниях инструментов
   и диагностике, а также изменение Linux-специфичного поведения сервера на
   Авроре;
2. описание ОС должно быть **подробным** (версия и данные `/etc/os-release`);
3. после реализации нужно **собрать RPM и убедиться на стенде** в работе
   изменений.

## 2. Исходное состояние

### 2.1. Что локальный сервер сообщает сейчас

В TS-исходниках сервер опирается на `process.platform === "linux"`, поэтому:

- `packages/core/src/instructions/builtins.ts` помещает в `<env>`
  `Platform: linux`;
- `packages/core/src/tool/plugin/shell.ts` сообщает модели
  `Commands run on Linux using ...`;
- `packages/core/src/plugin/skill.ts` пишет в диагностике отчёта
  `OS: Linux ...`;
- `packages/tui/src/util/system.ts` в `describeOS()` также сообщает `Linux`.

Rust-слой десктопа Аврору уже определяет: `running_on_aurora()` в
`packages/desktop/apps/desktop/src/workspace/system/dirs.rs` читает
`/etc/os-release` и проверяет `ID=auroraos`. В TS-части сервера такой проверки
пока нет.

### 2.2. Главное сборочное ограничение

`packaging/aurora/build.sh` скачивает **официальный** бинарник `opencode-cli`
через `packages/desktop/scripts/fetch-cli.mjs`. Следовательно, правки в
`packages/core`, `packages/util`, `packages/cli` и `packages/tui` сами по себе
в RPM не попадут.

Для реальной проверки на устройстве нужно собирать `opencode-cli` **из
локального форка** для `x86_64` и `aarch64` и встраивать именно его в RPM.

### 2.3. Проверенные факты о стенде TrustPhone T1

TrustPhone T1, Aurora 5.2.2.140, aarch64. `/etc/os-release` устройства:

```text
NAME="Aurora"
ID=auroraos
VERSION="5.2.2.140 (Khabarovsk)"
VERSION_ID=5.2.2.140
PRETTY_NAME="Aurora 5.2.2.140 (Khabarovsk)"
AURORA_BUILD=140
AURORA_FLAVOUR=release
```

В песочнице процесса `opencode-cli`:

- `/etc/os-release` читается;
- `DBUS_SESSION_BUS_ADDRESS` указывает на сокет Sailjail/firejail
  (`unix:path=/run/firejail/mnt/dbus/user`);
- виден `libdbus-1.so.3`;
- `dbus-send`, `gdbus` и `busctl` **скрыты** профилем
  `--private-bin=ru.lifeteo.opencode`.

Поэтому `OpenURI` нельзя вызывать простым запуском `dbus-send`/`gdbus` внутри
песочницы.

### 2.4. Границы решения

- `process.platform` **не подменяется**: Linux-выбор бинарников (ripgrep,
  watcher, npm, pty и т. п.) на Авроре остаётся Linux-совместимым.
- Определение ОС выполняется **на сервере** по его `/etc/os-release`, а не по
  переменной окружения от клиента: при подключении к внешнему Linux-серверу
  модель должна видеть Linux этого сервера.
- Для обычного Linux, Windows, macOS и `workerd` поведение не меняется.
- Не планируются изменения Schema/Protocol/SDK, регенерация клиентов, новые
  зависимости или правки Rust-кода десктопа.

## 3. Этап 0. Сборка `opencode-cli` из форка

1. Установить Bun **1.4.4** (версия из `packageManager` корневого
   `package.json`) во временный каталог вне репозитория. На момент плана `bun`
   на хосте отсутствует.
2. Выполнить `bun install --frozen-lockfile` в `opencode/`.
3. Проверить сборку из исходников форка с
   `OPENCODE_VERSION=2.6.6`, `OPENCODE_CHANNEL=latest`, `--skip-web-ui`:
   - `x86_64`: цель `linux-x64-baseline`, как официальный
     `cli-linux-x64-baseline`;
   - `aarch64`: цель `linux-arm64`.
   Если кросс-компиляция Bun для `linux-arm64` с x86_64-хоста не сработает,
   использовать запасной вариант: arm64-образ/qemu и сборку внутри него.
4. Добавить `packaging/aurora/build-cli.sh` (или эквивалентный режим в
   `build.sh`) для воспроизводимой сборки CLI из форка.
5. Кэш CLI привязать к версии **и состоянию исходников** (версия + git rev и
   признак незакоммиченных изменений), чтобы новая правка не переиспользовала
   бинарник прежнего состояния той же версии 2.6.6.
6. В `packaging/aurora/build.sh` по умолчанию использовать локально собранный
   CLI; `fetch-cli.mjs` оставить только явным режимом/fallback.
   `AURORA_CLI_DIR` сохранить для передачи готового каталога с
   `opencode-cli`/`opencode-cli.version`.
7. Поднять `Release` в `packaging/aurora/rpm/ru.lifeteo.opencode.spec`
   (на момент плана — с `1` до `2`; перед сборкой учесть параллельные
   изменения рабочего дерева).

Ограничение: `--skip-web-ui` даёт headless CLI без встроенного веб-интерфейса
для внешнего браузера. Локальному серверу Rune-десктопа это не требуется;
ограничение зафиксировать в `packaging/aurora/README.md`.

## 4. Этап 1. Определение и подробное описание ОС

### 4.1. Общий модуль

Добавить отдельные аврорские файлы в `packages/util/src/aurora/`:

- `os-release.ts` — чистый парсер `/etc/os-release`:
  ключ=значение, пробелы, комментарии, кавычки и экранирование;
- `platform.ts` — ленивый кэшированный `runningOnAurora()`:
  только при `process.platform === "linux"` читает `/etc/os-release` и
  проверяет `ID=auroraos`; для `workerd` — всегда `false`, без `node:fs`;
- `describe.ts` — единая функция подробного описания ОС с чистым тестовым
  входом (содержимое `/etc/os-release`, arch, kernel release).

Функция описания принимает данные `/etc/os-release` как параметр для тестов и
не зависит от реального `/etc/os-release` хоста.

### 4.2. Формат описания

Для Авроры использовать `PRETTY_NAME` как основу и добавить идентификатор,
версию, build/flavour (если присутствуют), Linux-архитектуру и kernel release.

Пример на T1:

```text
Aurora 5.2.2.140 (Khabarovsk) [ID=auroraos; VERSION_ID=5.2.2.140; AURORA_BUILD=140; AURORA_FLAVOUR=release; linux aarch64; kernel <os.release()>]
```

Для эмулятора строка строится по его `/etc/os-release` и будет содержать его
версию и `x86_64`.

Для не-Авроры сохранить прежний формат и поведение вызовов.

### 4.3. Тесты

Добавить тесты в `packages/util`:

- Аврора 5.2.2.140 и образец `/etc/os-release` эмулятора;
- обычный Linux (`ID=ubuntu`/`debian`) — Аврора не определяется;
- одинарные/двойные кавычки, пробелы, комментарии, экранирование;
- подробный формат описания с фиксированными arch/kernel.

## 5. Этап 2. Идентификация Авроры в сервере

Точки подключения общего описания ОС:

| Файл | Изменение |
|---|---|
| `packages/core/src/instructions/builtins.ts` | В `<env>` `Platform:` для Авроры заменяется подробным описанием ОС вместо `linux`. |
| `packages/core/src/tool/plugin/shell.ts` | Описание shell-тула: `Commands run on Aurora ... using <shell>`. |
| `packages/core/src/plugin/skill.ts` | Диагностика `OS:` в отчёте — подробная строка Авроры. |
| `packages/tui/src/util/system.ts` | `describeOS()` на Авроре использует то же подробное описание. |
| `packages/core/src/plugin/provider/gitlab.ts` | При включении в итоговый объём — имя Авроры в `User-Agent`; функциональность не меняется. |

Ожидаемое поведение на T1: новая сессия получает в `<env>` строку вида
`Platform: Aurora 5.2.2.140 (Khabarovsk) [...]`, а не `Platform: linux`.
На обычном Linux существующие ожидания тестов `Platform: ${process.platform}`
остаются в силе.

## 6. Этап 3. Открытие URL и путей через Aurora `OpenURI`

### 6.1. Интеграция

В `packages/util/src/open.ts`:

- на Авроре `openUrl()` после существующей проверки `http:`/`https:` вызывает
  `OpenURI` через RuntimeManager;
- `openPath()` на Авроре преобразует путь в `file://` URI с percent-encoding и
  использует тот же интент;
- при ошибке D-Bus выполняется best-effort fallback на прежний пакет `open`
  (с ошибкой, если оба пути не сработали); не на Авроре — прежний путь без
  изменений;
- сигнатуры `openUrl`/`openPath` не меняются, поэтому существующие вызовы CLI
  и TUI автоматически используют аврорский путь.

### 6.2. D-Bus-вызов

Параметры вызова:

- destination: `ru.omp.RuntimeManager`;
- object path: `/ru/omp/RuntimeManager/Intents1`;
- interface: `ru.omp.RuntimeManager.Intents1`;
- method: `InvokeIntent`;
- body `sa{sv}a{sv}`: `"OpenURI"`, пустые hints,
  `{"uri": <url или file:// URI>}`.

Транспорт: отдельный минимальный TS-модуль `packages/util/src/aurora/dbus.ts`
без новых зависимостей: Unix-сокет из `DBUS_SESSION_BUS_ADDRESS`, SASL
`EXTERNAL`, маршалинг сообщения `InvokeIntent`. Это выбрано потому, что
`dbus-send`/`gdbus` в песочнице скрыты, а FFI к `libdbus-1` добавляет
зависимость от ABI/FFI.

Тест: фейковый Unix-сокет/D-Bus-сервер, проверяющий handshake и байты
сообщения `sa{sv}a{sv}`.

Источник по интенту: MCP `aurora-docs`, `standard_intents` (`OpenURI` и
`requestData["uri"]`), а также уже реализованный
`rune-aurora/crates/rune-shell/src/aurora_intent.rs`.

## 7. Этап 4. Обновление и удаление на Авроре

### 7.1. `packages/cli/src/services/updater.ts`

На Авроре:

- `inspect()` (фоновые автопроверки/автоустановка в TUI) ничего не проверяет и
  не скачивает; лог `update check skipped`, `reason: "aurora-package"`;
- `check()` возвращает `unavailable` с сообщением про управление пакетом через
  APM/RPM `ru.lifeteo.opencode`;
- `apply()`, `upgrade()` и связанные пути не запускают `curl`/`npm`/`bun`, не
  скачивают релиз и не изменяют файлы в `/opt/app/...`;
- для явно переданного `--method` результат также — ошибка про APM/RPM.

Логику блокировки вынести в отдельный модуль-обёртку
`packages/cli/src/aurora/updater.ts`, чтобы в большом upstream-файле оставить
минимальную точку подключения и снизить стоимость merge.

Ожидаемое сообщение (английский, как остальные сообщения CLI):

```text
OpenCode is installed from the Aurora OS package ru.lifeteo.opencode.
Update it through APM or install a newer RPM; self-update is disabled.
```

### 7.2. `packages/cli/src/commands/handlers/upgrade.ts`

На Авроре — раннее понятное сообщение про APM/RPM, включая случай явного
`--method curl`.

### 7.3. `packages/cli/src/commands/handlers/uninstall.ts`

На Авроре не пытаться самостоятельно удалять установленный пакет/бинарник.
Сообщить, что удаление выполняется через APM/пакет `ru.lifeteo.opencode`.
До явного разрешения оператора не выполнять очистку кэша или удаление файлов
в рамках этой ветки.

### 7.4. Тесты

- чистые проверки выбора аврорской блокировки и сообщения;
- тесты updater без реальной загрузки и без изменения файлов;
- фактическая проверка `opencode-cli upgrade` и `upgrade --method curl` на
  устройстве после сборки.

## 8. Этап 5. Хостовые проверки и документация

### 8.1. Проверки

После реализации:

- `packages/util`: unit-тесты парсера, описания и фейкового D-Bus;
- `packages/core`: затронутые тесты инструкций/shell/skill через
  `bun run script/test.ts ...`;
- `packages/cli`: тесты updater/команд и `bun run typecheck`;
- `packages/tui`: при изменении `describeOS()` — соответствующие тесты и
  typecheck;
- корневой `bun run check` из `opencode/` как итоговая проверка.

Уровень этого этапа — **Compiled/Tested host**. Проверка поведения на Авроре
выполняется отдельно, после сборки RPM.

### 8.2. Документация

Обновить после реализации:

- `AURORA_FORK.md` — реестр всех новых/изменённых TS-файлов и модулей;
- `docs/aurora-desktop.md` — новый раздел по платформенному слою сервера;
- `AURORA_PLAN.md` — статус F10;
- `AURORA_HISTORY.md` — датированная запись с командами и результатами;
- `packaging/aurora/README.md` — сборка локального CLI, `AURORA_CLI_DIR` и
  ограничение headless `--skip-web-ui`.

## 9. Этап 6. Сборка и проверка на стенде

1. Собрать `opencode-cli` из форка для `linux-x64-baseline` и `linux-arm64`.
   Проверить ELF/GLIBC, архитектуру и `opencode-cli --version` =
   `opencode v2.6.6`.
2. Собрать, подписать (test regular) и провалидировать RPM новой Release для
   `x86_64` и `aarch64`.
3. Установить RPM на эмулятор (если доступен) и TrustPhone T1 через
   `audb package install`, запустить приложение с иконки.
4. На T1 проверить:
   - локальный сервер запущен из
     `/opt/app/ru.lifeteo.opencode/<новая-версия-release>/libexec/opencode-cli`;
   - новая сессия/сохранённые инструкции содержат подробный
     `Platform: Aurora 5.2.2.140 ...`, а не `Platform: linux`;
   - `opencode-cli upgrade` и `opencode-cli upgrade --method curl` сообщают
     про APM/RPM и ничего не скачивают/не изменяют;
   - `opencode-cli --version` = `opencode v2.6.6`;
   - приложение продолжает открываться, локальный `/api/info` отвечает.
5. `OpenURI`: на хосте проверить реальные байты D-Bus unit-тестом; на
   устройстве проверить доступный CLI-сценарий открытия URL. Если штатный
   CLI-сценарий нельзя воспроизвести без провайдера/TTY, в отчёте честно
   указать ограничение и не выдавать его за пройденную end-to-end проверку.
6. Зафиксировать в `AURORA_HISTORY.md`: версию ОС, Release RPM, sha256
   установленного десктопа/CLI, команды, сценарии и фактические результаты.
7. Удалить временные target-каталоги, кэши CLI, скриншоты и логи; не коммитить
   артефакты. Коммит кода — только по отдельной просьбе оператора.

## 10. Ожидаемая сложность форка

Цель реализации — сохранить дешёвую синхронизацию с апстримом:

- новая логика живёт в отдельных `aurora`-модулях;
- в upstream-файлах остаются только небольшие вызовы хелперов;
- не добавляются зависимости, Schema/Protocol/SDK и Rust-код не меняются;
- `AURORA_FORK.md` пополняется примерно на 8–10 записей реестра.

Предварительная оценка: 400–600 строк нового TS-кода вместе с тестами и
6–8 upstream-файлов с маленькими guarded-вставками. Самый горячий файл для
будущих merge — `packages/cli/src/services/updater.ts`; для него предусмотрена
отдельная обёртка. Основной регулярный труд — сборка собственного CLI для
`x86_64`/`aarch64`, а не разрешение конфликтов.

## 11. Отдельно обнаруженные ограничения (вне обязательного объёма F10)

### Shell в песочнице

На T1 `--private-bin=ru.lifeteo.opencode` скрывает `/bin/sh`, `/bin/bash` и
стандартные утилиты, хотя `SHELL=/bin/bash`. Поэтому shell-тул локального
сервера не сможет исполнять команды в текущей песочнице. Это не решается
определением ОС: требуется отдельное решение по упаковке/профилю
(бандл shell/утилит в `/usr/libexec/ru.lifeteo.opencode/` или иной профиль
Sailjail). Отдельной задачей, без добавления в обязательный объём F10.

### `OpenURI` каталога

На T1 ранее зафиксирована ошибка `inode/directory` при открытии каталога
через `OpenURI` (см. `docs/aurora-desktop.md`, §5h/§5j). Она остаётся
отдельным ограничением; F10 не обещает семантику «выделить файл в файловом
менеджере».

### armv7hl

Встроенный `opencode-cli` для armv7hl в RPM отсутствует (Bun CLI для этой
архитектуры не собирается), поэтому F10 относится к локальному серверу в
`x86_64`/`aarch64` RPM. Для armv7hl используется внешний сервер, чья ОС
определяется уже на этом сервере.

## 12. Связанные документы

- Общий план: [`AURORA_PLAN.md`](../AURORA_PLAN.md) (F10, «Следующие шаги»).
- История/факты проверок: [`AURORA_HISTORY.md`](../AURORA_HISTORY.md).
- Реестр отличий: [`AURORA_FORK.md`](../AURORA_FORK.md).
- Реальный десктоп и локальный сервер: [`aurora-desktop.md`](aurora-desktop.md).
- Упаковка: [`packaging/aurora/README.md`](../packaging/aurora/README.md).
- Правила порта: [`../AGENTS.md`](../../AGENTS.md).
