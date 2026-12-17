# MATE Wayland Desktop for Debian

This fork builds [MATE Wayland Desktop](https://github.com/scottsturrock/mate-wayland-desktop)
for **Debian forky (testing)** and publishes it as a signed APT repository
on GitHub Pages. You install the stock Debian MATE desktop, add the
repository, and get the same MATE-on-labwc session as the upstream Ubuntu
ISO, without leaving Debian.

## Install (on Debian forky with MATE)

```sh
curl -fsSL https://micheleciondolo.github.io/mate-wayland-debian/setup.sh | sudo sh
```

Log out and choose **MATE Wayland** on the login screen. The normal MATE
(X11) session stays there as a fallback.

`setup.sh` adds the repository key and source, and an APT pin so the
rebuilt MATE packages (MATE 1.29 with the panel applets built in-process
for Wayland) are preferred over Debian's. Only packages from this
repository are pinned.

## What is different from upstream

| Change | Where |
|---|---|
| The build systems can be Debian as well as Ubuntu: `DISTRO=debian SUITE=forky` picks Debian's mirror, archive key, components and security suite; Debian suites are bootstrapped with debootstrap's `sid` script so older hosts work | `lib/ubuntu-root.sh`, `packaging/build-all.sh` |
| Debian builds the MATE versions of upstream's `packaging/packages.conf` (so a new MATE release there reaches Debian too), without labwc: forky's own labwc is newer than the one the Ubuntu build patches | `packaging/build-all.sh` |
| Rebuilt packages always get the `-99mwd` revision on Debian, so they sort above Debian's own revision of the same upstream version | `packaging/build-package.sh`, `packaging/build-all.sh` |
| The mate-panel and mate-media builds stop with a clear message if the Wayland configure options could not be added | `packaging/*/adjust.sh` |
| Weekly merge of the upstream project, followed by a build when it brought changes; stops without pushing on a conflict | `.github/workflows/sync-upstream.yml` |
| Signed APT repository, `setup.sh` and a small web page | `packaging/make-apt-repo.sh` |
| Install test on a clean Debian forky with Debian's MATE | `packaging/test-install.sh` |
| GitHub Action: build, test, publish to Pages; weekly rebuild against forky. Each run's number goes into the package versions (`-99mwd1+gh<run>`), so installed systems receive every rebuild with `apt upgrade` | `.github/workflows/debian-apt-repo.yml`, `packaging/build-all.sh` |

The Ubuntu build and the ISO are unchanged (`DISTRO` defaults to `ubuntu`).

## Updates

Installed systems update with the usual `sudo apt update && sudo apt upgrade`.
The repository is rebuilt every Monday against the current forky, whenever
this repository's `main` changes, and every Sunday when the upstream project
has new work (merged automatically; on a conflict the run stops and nothing
is pushed).

## Build it yourself

On any Linux machine with `debootstrap`, `unshare` and the Debian archive
keyring (on Arch/CachyOS: `pacman -S debootstrap debian-archive-keyring`):

```sh
sudo env DISTRO=debian SUITE=forky ./packaging/build-all.sh
```

The packages land in `packaging/build/`. To make the repository and test it:

```sh
./packaging/make-apt-repo.sh packaging/build public forky https://YOU.github.io/mate-wayland-debian
sudo env DISTRO=debian SUITE=forky ./packaging/test-install.sh public
```

## Setting up the GitHub Action

1. Make a signing key (no passphrase, used only to sign this repository):
   `gpg --quick-gen-key "MATE Wayland Debian <you@example.com>" rsa4096 sign never`
2. Put the output of `gpg --armor --export-secret-keys "MATE Wayland Debian"`
   in the repository secret `GPG_PRIVATE_KEY`. If the key has a passphrase,
   put it in the secret `GPG_PASSPHRASE`.
3. Settings > Pages > Source: **GitHub Actions**.
4. Actions > *Debian APT repository* > Run workflow.

## Credits and licence

All of the desktop work is the MATE Wayland Desktop project's, by Scott
Sturrock and contributors; this fork only adds the Debian build and the
repository. GPL-3.0, see [LICENSE](LICENSE).
