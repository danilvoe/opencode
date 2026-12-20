# Пакет Rune-приложения OpenCode для ОС Аврора (эмулятор x86_64,
# устройства aarch64 под Aurora 5.2 и armv7hl под Aurora 5.1/5.2).
#
# Бинарник собирается заранее (x86_64/aarch64 — opencode-desktop из
# packages/desktop с форком Rune; armv7hl — MVP-крейт opencode/aurora) и
# копируется build.sh в bin/<arch>/ru.lifeteo.opencode. Для x86_64 и aarch64
# в пакет также входит встроенный opencode-cli (bin/<arch>/opencode-cli):
# валидатор разрешает дополнительные исполняемые файлы только в
# /usr/libexec/<пакет>/. Каталог /usr/bin пакет не содержит: валидатор
# запрещает прямое владение им, в %files указан только сам файл.
#
# /manifest.json в пакет не кладётся: для 5.2.0.180 он не обязателен, а
# валидатор 5.1 отвергает корневой манифест. Один RPM ставится на обе версии.

%global debug_package %{nil}

Name:           ru.lifeteo.opencode
Version:        0.1.0
Release:        1
Summary:        OpenCode (Rune) для ОС Аврора
License:        MIT
URL:            https://github.com/danilvoe/opencode
Group:          Applications/Development
AutoReqProv:    no

%description
OpenCode на фреймворке Rune для ОС Аврора на CPU-рендере (wl_shell +
CpuFirst::Only): на x86_64-эмуляторе AuroraOS-5.2.0.180 и
aarch64-устройствах Aurora 5.2 — приложение opencode-desktop со встроенным
opencode-cli, на armv7hl — MVP-сборка Rune.

%description -l ru
OpenCode на фреймворке Rune для ОС Аврора на CPU-рендере (wl_shell +
CpuFirst::Only): на x86_64-эмуляторе AuroraOS-5.2.0.180 и
aarch64-устройствах Aurora 5.2 — приложение opencode-desktop со встроенным
opencode-cli, на armv7hl — MVP-сборка Rune.

%prep
%build

%install
rm -rf %{buildroot}
install -d %{buildroot}%{_bindir}
install -m 0755 %{aurora_root}/bin/%{_target_cpu}/%{name} %{buildroot}%{_bindir}/%{name}
%ifarch x86_64 aarch64
install -d %{buildroot}%{_libexecdir}/%{name}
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
