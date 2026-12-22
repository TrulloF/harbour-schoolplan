Name:       harbour-schoolplan
Summary:    School timetable for students (WebUntis)
Version:    0.5.5
Release:    1
Group:      Qt/Qt
License:    GPLv3+
URL:        https://github.com/TrulloF/harbour-schoolplan

Requires:   sailfishsilica-qt5 >= 0.10.9

BuildRequires:  desktop-file-utils
BuildRequires:  pkgconfig(sailfishsecrets)

%description
School Plan shows the WebUntis timetable, homework, exams, absences and
messages for students. Sign in with the normal WebUntis user name and
password; no QR code is needed. Colours and the timetable layout are
configurable.

%prep
# Nothing to unpack - we build directly from the source tree

%build
%qmake5 harbour-schoolplan.pro
%make_build
lrelease harbour-schoolplan.pro

%define src_root %{_sourcedir}/..

%install
rm -rf %{buildroot}

# Binary (in build dir)
mkdir -p %{buildroot}%{_bindir}
install -m 755 harbour-schoolplan %{buildroot}%{_bindir}/

# QML tree (in source dir)
mkdir -p %{buildroot}%{_datadir}/%{name}
cp -a %{src_root}/qml %{buildroot}%{_datadir}/%{name}/
find %{buildroot}%{_datadir}/%{name}/qml -type d -exec chmod 755 {} +
find %{buildroot}%{_datadir}/%{name}/qml -type f -exec chmod 644 {} +

# Translations
mkdir -p %{buildroot}%{_datadir}/%{name}/translations
install -m 644 -p %{src_root}/translations/%{name}*.qm %{buildroot}%{_datadir}/%{name}/translations/

# Desktop file (in source dir)
mkdir -p %{buildroot}%{_datadir}/applications
install -m 644 -p %{src_root}/%{name}.desktop %{buildroot}%{_datadir}/applications/

desktop-file-install --delete-original       \
  --dir %{buildroot}%{_datadir}/applications  \
   %{buildroot}%{_datadir}/applications/*.desktop

# Icons (in source dir)
for size in 86x86 108x108 128x128 172x172; do
    mkdir -p %{buildroot}%{_datadir}/icons/hicolor/${size}/apps
    install -m 644 -p %{src_root}/icons/${size}/%{name}.png \
        %{buildroot}%{_datadir}/icons/hicolor/${size}/apps/
done

%post
# One-time move of the app's folders from org.schoolplan/harbour-schoolplan to io.github.trullof/harbour-schoolplan
# (our common layout, github/CLAUDE.md "Folders"): the sandbox only shows the
# app its own folders, so the app cannot reach the old ones itself.
for home in /home/*; do
    for base in .local/share .config .cache; do
        old="$home/$base/org.schoolplan/harbour-schoolplan"
        new="$home/$base/io.github.trullof/harbour-schoolplan"
        if [ -d "$old" ] && [ ! -e "$new" ]; then
            if [ ! -d "${new%/*}" ]; then
                mkdir -p "${new%/*}"
                chown "$(stat -c %u:%g "$home/$base")" "${new%/*}" || :
                chmod 700 "${new%/*}" || :
            fi
            mv "$old" "$new" || :
            rmdir "${old%/*}" 2>/dev/null || :
        fi
    done
done

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
