<p align="center">
  <img src="https://img.shields.io/badge/base-Debian%20forky%20(testing)-A81D33?style=flat-square" alt="Debian forky">
  <img src="https://img.shields.io/badge/display-Wayland-77216F?style=flat-square" alt="Wayland">
  <img src="https://img.shields.io/badge/compositor-labwc-5E2750?style=flat-square" alt="labwc">
  <img src="https://img.shields.io/badge/desktop-MATE%201.29-3B0F35?style=flat-square" alt="MATE 1.29">
  <img src="https://img.shields.io/badge/status-experimental-orange?style=flat-square" alt="Experimental">
</p>

# MATE Wayland Desktop, on Debian

**An attempt to bring [MATE Wayland Desktop](https://github.com/scottsturrock/mate-wayland-desktop)
to Debian.**

I loved MATE for years, then I got a 15" 1080p laptop and X11's lack of
fractional scaling made me give it up. When I found Scott Sturrock's MATE
Wayland Desktop, which runs MATE as a real Wayland session on the labwc
compositor, it was exactly what I had been hoping for — except that it is a
distribution built on Ubuntu, and I want Debian.

So this fork does not make a new distribution. It rebuilds the same MATE 1.29
packages and the same session for **Debian forky (testing)** and publishes
them as an **APT repository**: you install the normal Debian MATE desktop,
add the repository, and choose "MATE Wayland" on the login screen.

All the desktop work — the session, the patches to MATE, the Wayland
replacements for the X11-only parts — is upstream's. This fork only adds the
Debian build and the repository.

## Status

Experimental: work in progress, use it on a test machine or a VM first.

| | |
|---|---|
| ✅ Builds on Debian forky | the nine MATE components and the session package, in GitHub Actions |
| ✅ Installs on a clean Debian forky | checked automatically on every build: Debian's MATE is replaced by the Wayland builds and every dependency resolves |
| ⏳ Tested on a real desktop | not yet: the next step |
| ⏳ Sharp fractional scaling (1.25) on 1080p laptops | an idea to try, see below |

## Try it

On **Debian forky (testing)** with MATE installed (in a VM, for now):

```sh
curl -fsSL https://micheleciondolo.github.io/mate-wayland-debian/setup.sh | sudo sh
```

Log out and pick **MATE Wayland** on the login screen. The normal MATE (X11)
session stays available, so you can always go back.

`setup.sh` adds the repository's signing key, the source and an APT pin so
the rebuilt MATE packages are preferred over Debian's (only packages from
this repository are pinned). Updates then come with the usual
`sudo apt update && sudo apt upgrade`. How to remove it is on the
[repository page](https://micheleciondolo.github.io/mate-wayland-debian/).

## How it works

- The upstream build system already rebuilds MATE from newer upstream
  releases on top of the distribution's own packaging; this fork teaches it
  to use Debian (`DISTRO=debian SUITE=forky`) instead of Ubuntu.
- Debian forky already has a newer labwc than the one upstream patches, so
  Debian's own is used.
- A [GitHub Action](workflows/debian-apt-repo.yml) builds everything, signs
  the repository, installs it on a clean Debian forky as a test, and
  publishes it on GitHub Pages. It runs on every change and every Monday
  against the current forky.
- Every Sunday [another Action](workflows/sync-upstream.yml) merges upstream's
  latest work and rebuilds.

The details, and how to build it yourself, are in [DEBIAN.md](../DEBIAN.md).
Upstream's own documentation is in the main [README](../README.md) and
[CUSTOMISATIONS.md](../CUSTOMISATIONS.md).

## Why forky and not trixie?

Debian 13 (trixie) has the same MATE as forky but a much older labwc, which
would have to be rebuilt along with wlroots. Forky is the future Debian 14:
when it becomes stable, this repository moves to stable with it.

## Mikilinux defaults

On top of the upstream desktop, this repository's `mikilinux-settings`
package sets my own taste, kept apart from upstream's files:

- **Arc-Dark** theme and **Papirus-Dark** icons
- the **fuzzel** app launcher on **Super** (or Super+Space), in matching colours
- Arc-Dark window title bars and menus

It is the first piece of **Mikilinux MATE**, a Debian-based distribution
built on this work.

### Mikilinux MATE ISO (experimental)

A live/install ISO (Debian forky, MATE on Wayland, LibreWolf, Calamares
installer) is built by the **Mikilinux ISO** workflow. Download it from the
latest successful run, under *Artifacts* (you need to be signed in to
GitHub; each build is kept for 90 days):

**[Mikilinux ISO builds →](https://github.com/micheleciondolo/mate-wayland-debian/actions/workflows/mikilinux-iso.yml)**

It is untested on real hardware yet. Live user: `mikilinux`, password:
`live`. What goes into it: [MIKILINUX-ISO.md](../MIKILINUX-ISO.md).

## Ideas

- **Sharp 1.25 scaling.** MATE is GTK 3, which cannot draw at fractional
  scales, so at 1.25 the compositor resizes it as a picture and text is a
  little soft. On medium-density screens the session could keep the output
  at scale 1 and enlarge text, panels and icons instead: everything stays
  pixel-sharp. If it works, it goes upstream.

## In italiano, in breve

Sto provando a portare MATE Wayland Desktop di Scott Sturrock su Debian
forky. Non è una nuova distro: è un repository APT che si aggiunge alla
Debian MATE normale e porta MATE 1.29 su Wayland (labwc), con la sessione
del progetto originale. È sperimentale: compila e si installa, ma va ancora
provato bene su un desktop vero.

C'è anche una ISO sperimentale, **Mikilinux MATE**: si scarica dall'ultima
build riuscita del workflow
[Mikilinux ISO](https://github.com/micheleciondolo/mate-wayland-debian/actions/workflows/mikilinux-iso.yml),
alla voce *Artifacts* (serve essere loggati su GitHub).

## Credits and licence

[MATE Wayland Desktop](https://github.com/scottsturrock/mate-wayland-desktop)
by Scott Sturrock and contributors, built on [MATE](https://mate-desktop.org/),
[labwc](https://labwc.github.io/) and [Debian](https://www.debian.org/).
Problems with the Debian build: [issues here](https://github.com/micheleciondolo/mate-wayland-debian/issues).
Problems with the desktop itself are best reported
[upstream](https://github.com/scottsturrock/mate-wayland-desktop/issues).

GPL-3.0, see [LICENSE](../LICENSE).
