#!/bin/sh
# Run as root inside a clean container right after the .deb or .rpm is
# installed (packaging/linux/test-packages.sh does that). Fails unless every
# command starts and every file `man yourzip`, the menus and the shells
# look for is where they look.
set -eu

fail() {
    echo "check-installed: $*" >&2
    exit 1
}

yourzip --version
yz --version
# Proves the desktop app's shared libraries are all there, which the
# package's dependencies have to guarantee. Needs no display.
yourzip-gui --help >/dev/null || fail "yourzip-gui does not start"

for f in \
    /usr/share/man/man1/yourzip.1.gz \
    /usr/share/bash-completion/completions/yourzip \
    /usr/share/fish/vendor_completions.d/yourzip.fish \
    /usr/share/applications/io.github.latiefahmad.yourzip.desktop \
    /usr/share/metainfo/io.github.latiefahmad.yourzip.metainfo.xml \
    /usr/share/icons/hicolor/48x48/apps/io.github.latiefahmad.yourzip.png \
    /usr/share/icons/hicolor/scalable/apps/io.github.latiefahmad.yourzip.svg; do
    [ -s "$f" ] || fail "$f is missing or empty"
done
[ -s /usr/share/zsh/vendor-completions/_yourzip ] || [ -s /usr/share/zsh/site-functions/_yourzip ] ||
    fail "no zsh completion"
# UnRAR's license has to travel with the code compiled from it.
[ -s /usr/share/doc/yourzip/LICENSE-UNRAR ] || [ -s /usr/share/licenses/yourzip/LICENSE-UNRAR ] ||
    fail "LICENSE-UNRAR is missing"

gzip -t /usr/share/man/man1/yourzip.1.gz
gzip -dc /usr/share/man/man1/yourzip.1.gz | grep -q '^\.TH' || fail "yourzip.1.gz is not a man page"
[ "$(readlink /usr/share/man/man1/yz.1.gz)" = yourzip.1.gz ] || fail "yz.1.gz does not point at yourzip.1.gz"
[ "$(readlink /usr/bin/yz)" = yourzip ] || fail "/usr/bin/yz does not point at yourzip"

echo "check-installed: everything is in place"
