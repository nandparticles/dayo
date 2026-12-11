Name: dayo
Version: %{dayo_version}
Release: 1
Summary: Manga and anime reader
License: MPL-2.0
BuildArch: x86_64
Source0: dayo-bundle.tar.gz
Source1: org.dayo.dayo_app.desktop
Source2: org.dayo.dayo_app.png
Source3: dayo-launcher
Requires: gtk3

%description
Dayo is a local-first manga and anime reader.

%prep
%setup -q -c -T

%build
:

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/opt/dayo
tar -xzf %{SOURCE0} -C %{buildroot}/opt/dayo
install -D -m 0755 %{SOURCE1} %{buildroot}%{_datadir}/applications/org.dayo.dayo_app.desktop
install -D -m 0644 %{SOURCE2} %{buildroot}%{_datadir}/icons/hicolor/1024x1024/apps/org.dayo.dayo_app.png
install -D -m 0755 %{SOURCE3} %{buildroot}%{_bindir}/dayo

%files
/opt/dayo
%{_bindir}/dayo
%{_datadir}/applications/org.dayo.dayo_app.desktop
%{_datadir}/icons/hicolor/1024x1024/apps/org.dayo.dayo_app.png
