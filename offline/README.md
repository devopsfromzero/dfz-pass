**English** | [Türkçe](README.tr.md)

# DFZ Pass: offline install

For servers with no internet connection. Everything is in this directory: the container images, the compose file and
the installer. Nothing is downloaded during the install.

DFZ Pass is free to try; regular or production use needs written permission. See `TERMS.md` in this directory.

You need Docker Engine and Docker Compose v2.20 or newer on the server, about 1 GB of free disk, and the ports 3000 and 443.

## Install

**Pick one:**

**A. Directly on this server** (simplest)

```bash
./install.sh --no-registry
```

**B. Through your own registry**, if your organisation wants every image to come from there

```bash
cp config.env.example config.env
vi config.env                  # REGISTRY and, if needed, an account that may push
./install.sh
```

It pushes both images to your registry and runs them from there. Remove the password from `config.env` afterwards.

**Then open `http://<server>:3000` right away** and choose **New installation**. Whoever opens the page first becomes the
administrator.

**If others can already reach this server,** create a `.env` file with `APP_PORT=127.0.0.1:3000` and
`HTTPS_PORT=127.0.0.1:443` before you install. Then only the server itself can open the page, for example through
`ssh -L 3000:127.0.0.1:3000 you@server`. After creating the account, delete the two lines and run `docker compose up -d`. A
`ufw` rule is not enough: Docker's ports bypass it.

Next, set a backup password under **System settings → Backups**. Upgrades need it.

### Other ports

If 3000 or 443 is taken, create a file named `.env` before you install (`.env.example` shows the lines):

```bash
APP_PORT=3100
HTTPS_PORT=8443
```

## Upgrade

Carry the new bundle over and extract it **over the same directory**. Your `.env` and `config.env` are not in the bundle, so
they stay.

```bash
cd ..                                      # the directory above this one
sha256sum -c dfz-pass-offline-amd64.tar.gz.sha256
tar xzf dfz-pass-offline-amd64.tar.gz
cd dfz-pass-offline-amd64
./install.sh --status                      # installed version and this bundle's version
./install.sh                               # upgrade
```

No options are needed: the installer remembers whether you chose A or B. It makes a backup first and stops if that fails.
Your data stays in Docker's volumes.

## Going back to the previous version

A newer database does not open in an older version, so going back means restoring the backup made before the upgrade.
Anything entered since then is lost.

Find the backup's name under **System settings → Backups**: it is the one from the time of the upgrade. Extract the previous
bundle over this directory, then restore:

```bash
docker compose stop app checker
cd .. && tar xzf <the previous bundle>.tar.gz && cd dfz-pass-offline-amd64
./install.sh --load-only
docker compose run --rm --no-deps app node cli/restore.mjs /backups/<file>.dfzbak
docker compose up -d
```

If you installed through your registry, first change the version at the end of the `APP_IMAGE` and `PROXY_IMAGE` lines in `.env` to
the previous one.

## Options

| Option | What it does |
|---|---|
| `--status` | Shows the installed version and this bundle's; changes nothing |
| `--no-registry` | Runs from the images in this bundle |
| `--load-only` | Loads the images into Docker and stops |
| `--no-backup` | Upgrades without a backup |
| `--config FILE` | Reads the registry settings from another file |

`REGISTRY`, `REGISTRY_USERNAME` and `REGISTRY_PASSWORD` can also be given as environment variables, so the password never has
to be in a file.

## If something goes wrong

Running `./install.sh` again is safe; it continues where it can.

| What you see | What to do |
|---|---|
| `no_recovery_key` during an upgrade | Set a backup password under **System settings → Backups**, then run it again |
| `port is already allocated` | See [Other ports](#other-ports) |
| `The HTTPS proxy does not answer` | The application runs, `https://` does not. `docker compose logs proxy` says why |
| `docker login failed` with a certificate or HTTPS error | Docker does not trust your registry. Put its CA in `/etc/docker/certs.d/<registry>/ca.crt`, or for a plain-HTTP registry add it to `insecure-registries` in `/etc/docker/daemon.json` and restart Docker |
| `The registry refused ...` | Usually the namespace does not exist yet, the account may not write to it, or the address lacks a port |
| `This bundle is for amd64, this host is arm64` | Download the other bundle |

HTTPS, LDAP, backups and everything else work as in the online installation:
<https://github.com/devopsfromzero/dfz-pass#readme>
