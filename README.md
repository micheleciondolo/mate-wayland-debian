# Mikilinux MATE

**Debian forky with the MATE desktop on Wayland.**

MATE 1.29 running as a real Wayland session on the
[labwc](https://labwc.github.io/) compositor, with an Arc-Dark look, its own
application menu and settings. It comes in two forms:

- an **ISO** to try and install: **[mikilinux.it/mate](https://mikilinux.it/mate/)**
- an **APT repository** to add to a Debian forky with MATE:

  ```sh
  curl -fsSL https://micheleciondolo.github.io/mate-wayland-debian/setup.sh | sudo sh
  ```

  then log out and choose **MATE Wayland** on the login screen.

Both update with the usual `sudo apt update && sudo apt upgrade`. It is one
person's distribution, made for his own laptop: experimental, no promises.

## Where things come from

| | Source |
|---|---|
| Base system, kernel, drivers, labwc, applications | Debian forky |
| MATE (panel, Caja, control center…) | the MATE project's releases, rebuilt here with Wayland support |
| Session, small patches to MATE, Mikilinux menu and settings | this repository |
| LibreWolf | its own repository |

## What is in this repository

| Folder | |
|---|---|
| `session/`, `labwc/`, `panel/`, `icons/`, `wallpapers/` | the Wayland session (package `mate-wayland-desktop`) |
| `mikilinux/`, `artwork/mikilinux/` | menu, settings, panel window, look (package `mikilinux-settings`) |
| `packaging/` | how the packages are built; MATE's versions are in `packages.conf` |
| `iso-mikilinux/` | the ISO |

GitHub Actions builds, tests and publishes the packages on every change, and
looks once a week for new MATE releases. The ISO is built by hand. Details:
[DEBIAN.md](DEBIAN.md), [MIKILINUX-ISO.md](MIKILINUX-ISO.md).

## In italiano

Mikilinux MATE è una Debian forky con MATE su Wayland: si installa dalla ISO
di [mikilinux.it/mate](https://mikilinux.it/mate/) oppure aggiungendo questo
repository APT a una Debian già installata. Il codice di MATE arriva
direttamente dal progetto MATE, tutto il resto da Debian. È sperimentale.

## Credits and licence

The Wayland session and most of the MATE patches were created by
**Scott Sturrock and contributors** for
**[MATE Wayland Desktop](https://github.com/mate-wayland/mate-wayland-desktop)**,
the Ubuntu-based distribution this project started from. Mikilinux has
followed its own path since December 2026: please report problems with
Mikilinux [here](https://github.com/micheleciondolo/mate-wayland-debian/issues),
not there.

Built on [MATE](https://mate-desktop.org/), [labwc](https://labwc.github.io/)
and [Debian](https://www.debian.org/). Not an official Debian product.

GPL-3.0, see [LICENSE](LICENSE).
