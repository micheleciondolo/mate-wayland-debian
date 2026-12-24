# Sourced by build-package.sh inside the mate-desktop source directory.
#
# 1.29.3 and later install MATE's own Wayland protocols, which Debian's older
# packaging does not list; other MATE components are built with them.
if [ -d protocols ] || grep -q mate-wayland-protocols -r --include=meson.build . ; then
    printf '%s\n' 'usr/share/mate-wayland-protocols' 'usr/share/pkgconfig' >> debian/libmate-desktop-dev.install
fi
