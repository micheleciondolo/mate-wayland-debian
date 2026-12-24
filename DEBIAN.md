# Building the packages

## How it works

- `packaging/packages.conf` lists the MATE components and their versions.
  For each, `build-package.sh` takes Debian's packaging, swaps in MATE's own
  release, applies `packaging/<name>/adjust.sh` and `patches/`, and builds.
- `build-session-deb.sh` and `build-mikilinux-deb.sh` package this
  repository's own files.
- `make-apt-repo.sh` makes the signed APT repository, `setup.sh` and the
  source archives; `test-install.sh` installs it all on a clean Debian
  forky with MATE.
- A package's version ends in `+git<N>`, the number of commits that touched
  its files, so only what changed is downloaded by `apt upgrade`.

The [Debian APT repository](.github/workflows/debian-apt-repo.yml) action
does all this on every change and publishes to GitHub Pages. If anything
fails, nothing is published.

## A new MATE release

[MATE updates](.github/workflows/mate-updates.yml) looks every Monday, and can
be started by hand. It tries each new version by itself: build, install on a
clean Debian, run the session and use it (`test-session.sh`). Those that work
are written in `packages.conf` and published; one that does not is left out,
and an issue tells why. Usually a patch no longer applies: adapt it, or
delete it if MATE has fixed the problem. If Debian changes a library so that everything must be
rebuilt, raise the number in `packaging/revision`.

## By hand

On any Linux with `debootstrap`, `unshare` and Debian's archive keyring:

```sh
sudo ./packaging/build-all.sh
./packaging/make-apt-repo.sh packaging/build public forky https://YOU.github.io/REPO
sudo ./packaging/test-install.sh public
```

## Setting up the action in a copy of this repository

1. Make a signing key: `gpg --quick-gen-key "Name <you@example.com>" rsa4096 sign never`
2. Put `gpg --armor --export-secret-keys "Name"` in the secret
   `GPG_PRIVATE_KEY`, and its passphrase, if any, in `GPG_PASSPHRASE`.
3. Settings > Pages > Source: **GitHub Actions**.
