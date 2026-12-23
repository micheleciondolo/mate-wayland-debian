#!/bin/sh
# Turns the packages in packaging/build/ into a signed APT repository that
# can be served as static files (GitHub Pages or any web space).
#
# Usage: packaging/make-apt-repo.sh <build dir> <output dir> <suite> <base URL>
#   e.g. packaging/make-apt-repo.sh packaging/build public forky \
#            https://example.github.io/mate-wayland-debian
#
# Signs with the first secret key in the caller's GnuPG keyring (or the one
# named by $GPG_KEY); a passphrase, if the key has one, is read from
# $GPG_PASSPHRASE. Needs apt-ftparchive (apt-utils) and gpg.
#
# Output:
#   <out>/pool/main/*.deb
#   <out>/dists/<suite>/{Release,InRelease,Release.gpg}
#   <out>/dists/<suite>/main/binary-amd64/Packages{,.gz,.xz}
#   <out>/mate-wayland-debian.asc   public key
#   <out>/setup.sh                  one-step setup for Debian users
#   <out>/index.html                short instructions
set -eu

build=$1
out=$2
suite=$3
url=${4%/}
origin=mate-wayland-debian

for tool in apt-ftparchive gpg gzip xz; do
    command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }
done

key=${GPG_KEY:-$(gpg --batch --list-secret-keys --with-colons | awk -F: '/^fpr/ { print $10; exit }')}
[ -n "$key" ] || { echo "No secret GnuPG key to sign with." >&2; exit 1; }

rm -rf "$out"
mkdir -p "$out/pool/main" "$out/dists/$suite/main/binary-amd64"

# Every package the build produced except debug symbols.
found=0
for deb in "$build"/*.deb; do
    [ -f "$deb" ] || continue
    case "$deb" in *-dbgsym_*) continue ;; esac
    cp "$deb" "$out/pool/main/"
    found=$((found + 1))
done
[ "$found" -gt 0 ] || { echo "No .deb files in $build" >&2; exit 1; }
echo "$found packages"

# The source the rebuilt MATE packages are made from (one archive per
# component: upstream code, Debian packaging and our changes). The session
# and mikilinux-settings are this Git repository itself.
mkdir -p "$out/sources"
for src in "$build"/*.source.tar.xz; do
    [ -f "$src" ] && cp "$src" "$out/sources/"
done
# GitHub Pages lists no folders, so the folder gets its own page.
{
    echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Sources</title></head><body>'
    echo '<h1>Source code of the rebuilt MATE packages</h1>'
    echo '<p>The session and Mikilinux packages are built from <a href="https://github.com/micheleciondolo/mate-wayland-debian">the Git repository</a>.</p><ul>'
    for f in "$out"/sources/*.source.tar.xz; do
        [ -f "$f" ] || continue
        n=$(basename "$f")
        echo "<li><a href=\"$n\">$n</a></li>"
    done
    echo '</ul></body></html>'
} > "$out/sources/index.html"

cd "$out"

# Every runtime package of the repository (not -dev/-doc). setup.sh installs
# them all by name: installing only mate-wayland-desktop leaves Debian's own
# mate-control-center, mate-settings-daemon etc. in place when they are
# already installed, and those are the X11 versions (Display opens the X11
# tool, Mouse and Keyboard crash).
runtime=$(for deb in pool/main/*.deb; do dpkg-deb -f "$deb" Package; done |
    grep -v -E -- '-(dev|doc)$' | sort -u | tr '\n' ' ')
printf '%s\n' $runtime > packages.txt

apt-ftparchive --arch amd64 packages pool/main > "dists/$suite/main/binary-amd64/Packages"
gzip -9kn "dists/$suite/main/binary-amd64/Packages"
xz -9k "dists/$suite/main/binary-amd64/Packages"

apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="$origin" \
    -o APT::FTPArchive::Release::Label="MATE Wayland Desktop for Debian" \
    -o APT::FTPArchive::Release::Suite="$suite" \
    -o APT::FTPArchive::Release::Codename="$suite" \
    -o APT::FTPArchive::Release::Architectures="amd64" \
    -o APT::FTPArchive::Release::Components="main" \
    -o APT::FTPArchive::Release::Description="MATE 1.29 built for Wayland (labwc) and the MATE Wayland Desktop session" \
    release "dists/$suite" > Release.tmp
mv Release.tmp "dists/$suite/Release"

# The key's passphrase, if it has one, comes from $GPG_PASSPHRASE (there is
# no terminal to type it into on a build server).
sign() {
    printf '%s' "${GPG_PASSPHRASE:-}" |
        gpg --batch --yes --pinentry-mode loopback --passphrase-fd 0 --local-user "$key" "$@"
}
sign --clearsign -o "dists/$suite/InRelease" "dists/$suite/Release"
sign -abs -o "dists/$suite/Release.gpg" "dists/$suite/Release"
gpg --batch --armor --export "$key" > mate-wayland-debian.asc

cat > setup.sh <<SETUP
#!/bin/sh
# MATE Wayland Desktop for Debian: adds this APT repository and installs the
# session. Run as root:  curl -fsSL $url/setup.sh | sudo sh
set -eu
[ "\$(id -u)" -eq 0 ] || { echo "Run as root (sudo)." >&2; exit 1; }
. /etc/os-release
if [ "\${VERSION_CODENAME:-}" != "$suite" ]; then
    echo "Warning: this repository is built for Debian $suite, this system is '\${VERSION_CODENAME:-?}'." >&2
fi
command -v curl >/dev/null || apt-get install -y curl </dev/null
mkdir -p /etc/apt/keyrings
curl -fsSL "$url/mate-wayland-debian.asc" -o /etc/apt/keyrings/mate-wayland-debian.asc
cat > /etc/apt/sources.list.d/mate-wayland-debian.sources <<EOF
Types: deb
URIs: $url
Suites: $suite
Components: main
Signed-By: /etc/apt/keyrings/mate-wayland-debian.asc
EOF
# The rebuilt MATE packages must win over Debian's, also when Debian has the
# same or a newer upstream version (Debian's are built without Wayland
# support for the panel applets). Applies only to packages of this repository.
cat > /etc/apt/preferences.d/mate-wayland-debian <<EOF
Package: *
Pin: release o=$origin
Pin-Priority: 1001
EOF
apt-get update </dev/null
# Every MATE package this repository rebuilds, so all of them replace
# Debian's, and the session's recommended packages (also where apt is set
# not to install them), and the pieces the upstream ISO adds around the
# session: the wlroots and GTK portals, the network and sound tools.
apt-get install -y --install-recommends $runtime \\
    xdg-desktop-portal-wlr xdg-desktop-portal-gtk network-manager-applet \\
    pavucontrol gammastep </dev/null
echo
echo "Done. Log out and choose the 'MATE Wayland' session on the login screen."
SETUP
chmod 755 setup.sh

cat > index.html <<HTML
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>MATE Wayland Desktop for Debian</title>
<style>body{font:16px/1.5 system-ui,sans-serif;max-width:46rem;margin:3rem auto;padding:0 1rem;color:#222}
pre{background:#f2f2f2;padding:.8rem;overflow-x:auto;border-radius:6px}code{font-size:.95em}</style>
</head><body>
<h1>MATE Wayland Desktop for Debian $suite</h1>
<p>MATE 1.29 built for Wayland, and the session that runs it on the labwc compositor.
Based on Scott Sturrock's <a href="https://github.com/scottsturrock/mate-wayland-desktop">MATE Wayland Desktop</a>.</p>
<h2>Install</h2>
<p>On Debian $suite with MATE installed:</p>
<pre><code>curl -fsSL $url/setup.sh | sudo sh</code></pre>
<p>Then log out and pick <b>MATE Wayland</b> on the login screen. The normal MATE (X11) session stays available.</p>
<h2>Remove</h2>
<p>This puts Debian's own MATE packages back:</p>
<pre><code>sudo apt remove mate-wayland-desktop
sudo rm /etc/apt/sources.list.d/mate-wayland-debian.sources /etc/apt/preferences.d/mate-wayland-debian
printf 'Package: *\nPin: release o=Debian\nPin-Priority: 1001\n' | sudo tee /etc/apt/preferences.d/back-to-debian
sudo apt update &amp;&amp; sudo apt full-upgrade
sudo rm /etc/apt/preferences.d/back-to-debian</code></pre>
</body></html>
HTML

echo "Repository written to $(pwd)"
