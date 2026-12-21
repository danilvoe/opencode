# Пакет Rune-приложения OpenCode для ОС Аврора (эмулятор x86_64,
# устройства aarch64 под Aurora 5.2 и armv7hl под Aurora 5.1/5.2).
#
# Бинарник собирается заранее (x86_64/aarch64/armv7hl — opencode-desktop из
# packages/desktop с форком Rune) и копируется build.sh в
# bin/<arch>/ru.lifeteo.opencode. Для x86_64 и aarch64 в пакет также входит
# встроенный opencode-cli (bin/<arch>/opencode-cli): валидатор разрешает
# дополнительные исполняемые файлы только в /usr/libexec/<пакет>/. Для
# armv7hl Bun CLI не собирается, поэтому opencode-cli в пакет не входит
# (приложение на armv7hl работает с внешним сервером). Каталог /usr/bin пакет
# не содержит: валидатор запрещает прямое владение им, в %files указан только
# сам файл.
#
# Для всех архитектур в %{_libexecdir}/%{name}/ssh входит встроенный клиент
# OpenSSH (bin/<arch>/ssh): firejail с --private-bin=<пакет> скрывает
# системный /usr/bin/ssh, поэтому SSH-плагин запускает этот bundled-бинарь.
#
# /manifest.json в пакет не кладётся: для 5.2.0.180 он не обязателен, а
# валидатор 5.1 отвергает корневой манифест. Один RPM ставится на обе версии.
#
# Нумерация RPM: Version — продуктовая версия апстрима из opencode/package.json;
# Release — вручную задаваемый номер сборки порта в рамках этой версии
# (целое 1, 2, 3…; +1 на новую сборку, сброс в 1 при смене Version).

%global debug_package %{nil}

Name:           ru.lifeteo.opencode
Version:        2.6.6
Release:        2
Summary:        OpenCode (Rune) для ОС Аврора
License:        MIT
URL:            https://github.com/danilvoe/opencode
Group:          Applications/Development
AutoReqProv:    no

%description
OpenCode на фреймворке Rune для ОС Аврора на CPU-рендере (wl_shell +
CpuFirst::Only): приложение opencode-desktop для x86_64-эмулятора
AuroraOS-5.2.0.180, aarch64-устройств Aurora 5.2 (со встроенным
opencode-cli) и armv7hl-устройств Aurora 5.1/5.2 (без встроенного
opencode-cli — работа с внешним сервером).

%description -l ru
OpenCode на фреймворке Rune для ОС Аврора на CPU-рендере (wl_shell +
CpuFirst::Only): приложение opencode-desktop для x86_64-эмулятора
AuroraOS-5.2.0.180, aarch64-устройств Aurora 5.2 (со встроенным
opencode-cli) и armv7hl-устройств Aurora 5.1/5.2 (без встроенного
opencode-cli — работа с внешним сервером).

%prep
%build

%install
rm -rf %{buildroot}
install -d %{buildroot}%{_bindir}
install -m 0755 %{aurora_root}/bin/%{_target_cpu}/%{name} %{buildroot}%{_bindir}/%{name}
install -d %{buildroot}%{_libexecdir}/%{name}
install -m 0755 %{aurora_root}/bin/%{_target_cpu}/ssh %{buildroot}%{_libexecdir}/%{name}/ssh
%ifarch x86_64 aarch64
install -m 0755 %{aurora_root}/bin/%{_target_cpu}/opencode-cli %{buildroot}%{_libexecdir}/%{name}/opencode-cli
install -d %{buildroot}%{_datadir}/%{name}
install -m 0644 %{aurora_root}/bin/%{_target_cpu}/opencode-cli.version %{buildroot}%{_datadir}/%{name}/opencode-cli.version
%endif

install -d %{buildroot}%{_datadir}/applications
install -m 0644 %{aurora_root}/rpm/%{name}.desktop %{buildroot}%{_datadir}/applications/%{name}.desktop

for size in 86x86 108x108 128x128 172x172; do
    install -d %{buildroot}%{_datadir}/icons/hicolor/$size/apps
    install -m 0644 %{aurora_root}/rpm/icons/$size/%{name}.png %{buildroot}%{_datadir}/icons/hicolor/$size/apps/%{name}.png
done

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_libexecdir}/%{name}/ssh
%ifarch x86_64 aarch64
%{_libexecdir}/%{name}/opencode-cli
%endif
%defattr(644,root,root,-)
%ifarch x86_64 aarch64
%{_datadir}/%{name}/opencode-cli.version
%endif
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
%{_datadir}/icons/hicolor/108x108/apps/%{name}.png
%{_datadir}/icons/hicolor/128x128/apps/%{name}.png
%{_datadir}/icons/hicolor/172x172/apps/%{name}.png
