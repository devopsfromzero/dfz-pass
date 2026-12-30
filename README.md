**English** | [Türkçe](README.tr.md)

# DFZ Pass

Your servers, URLs and their passwords in one place, on your own server.

DFZ Pass is a web application for teams that run infrastructure. It keeps an inventory of servers and URLs, stores
their credentials encrypted, and shows each person only the projects they were given.

- **Inventory:** servers and URLs in projects and folders, searchable by name, address or IP range
- **Credentials:** passwords encrypted with AES-256-GCM; every view and copy is in the audit log
- **Permissions:** viewer, editor or manager per project, with seeing passwords as a separate permission
- **Sign-in:** local accounts, and LDAP / Active Directory
- **Import:** CSV, Excel, KeePass and MobaXterm files, always with a preview first
- **Backups:** encrypted, by hand or on a schedule
- **No internet needed:** it also installs on a network with no way out ([offline install](#install-without-internet))

The interface is in English and Turkish.

**Free to try.** Regular or production use needs our written permission for now; its terms are not decided yet. See the
[terms](TERMS.md).

## Install in 5 minutes

You need a server with [Docker Engine](https://docs.docker.com/engine/install/) and Docker Compose v2.20 or newer, and
the ports 3000 and 443 free. There is no separate database to set up.

> **Can your server be reached from the internet?** Then do [this](#first-start-on-a-server-others-can-reach) first. A new
> installation has no account yet, and whoever opens it first becomes the administrator. A `ufw` firewall does not help:
> Docker's ports bypass it.

**1. Download and start**

```bash
git clone https://github.com/devopsfromzero/dfz-pass.git
cd dfz-pass
docker compose up -d
```

**2. Check that it runs**

```bash
docker compose ps
```

Within a minute `app` should say `healthy` and `proxy` should say `Up`. If `proxy` says `Restarting`, see
[Troubleshooting](#troubleshooting).

**3. Create the administrator account, right away**

Open `http://<server>:3000`, choose **New installation** and pick a username and a password. There is no default
password. The page opens in English; the button at the top switches to Turkish.

**4. Set a backup password**

Go to **System settings → Backups → Set the backup password**, then **Switch scheduled backups on**. Keep that password
somewhere outside DFZ Pass. [Why this matters](#backup)

**5. Add your first records**

On a new installation the dashboard shows the steps under **Set up your inventory**: create a project, add or import
servers, add members. The [user guide](docs/USER-GUIDE.md) continues from there.

### First start on a server others can reach

Set it up while only the server itself can open the page, then open it to others. After `cd dfz-pass`, and before
`docker compose up -d`, create a file named `.env` with these two lines:

```bash
APP_PORT=127.0.0.1:3000
HTTPS_PORT=127.0.0.1:443
```

Start it, then connect from your own computer through SSH and open `http://localhost:3000` there:

```bash
ssh -L 3000:127.0.0.1:3000 you@server
```

Create the administrator account. Then delete the two lines from `.env` and run `docker compose up -d` again: now others can
reach it.

Docker opens its ports in front of `ufw`, so a `ufw` rule does not close them. On a server on the internet, limit who can
reach ports 3000 and 443 in your provider's firewall, or keep the `127.0.0.1` lines and put
[your own proxy](docs/ADMINISTRATION.md#behind-your-own-proxy) in front.

## Install without internet

Download one file on a computer that has internet, carry it over, and install. It holds the images, the compose file and
an installer; nothing is downloaded on the server.

```bash
# on a computer with internet
curl -LO https://github.com/devopsfromzero/dfz-pass/releases/latest/download/dfz-pass-offline-amd64.tar.gz
curl -LO https://github.com/devopsfromzero/dfz-pass/releases/latest/download/dfz-pass-offline-amd64.tar.gz.sha256

# on the server
sha256sum -c dfz-pass-offline-amd64.tar.gz.sha256
tar xzf dfz-pass-offline-amd64.tar.gz
cd dfz-pass-offline-amd64
./install.sh --no-registry
```

For ARM servers replace `amd64` with `arm64`. To run the images from your own registry, and for upgrades, see
[offline/README.md](offline/README.md).

## HTTPS

`https://<server>` works from the first start with a temporary certificate, so the browser shows a warning. To use your
own:

1. Open **System settings → Installation settings**, section **HTTPS certificate**.
2. Choose the **certificate** (PEM: the server certificate first, then any intermediate) and its **private key** (without
   a password), then **Upload the certificate**. It is in use within seconds; nothing restarts. If the browser still
   gets the old one after a minute, run `docker compose restart proxy`.
3. Open the page at its `https://` address. If you get no warning there, switch on **HTTPS only** and
   **Secure session cookie** in the section **HTTPS and the proxy**.

The name you type in the browser must be among the certificate's names (SAN). Until HTTPS is in use, passwords travel
over your network unencrypted.

Already have nginx, F5 or another proxy? See [Behind your own proxy](docs/ADMINISTRATION.md#behind-your-own-proxy).

## LDAP / Active Directory

Open **System settings → LDAP connection**. An Active Directory example:

| Field | Value |
|---|---|
| Address | `ldaps://dc01.example.test:636` |
| Service account DN | `CN=svc-dfz-pass,OU=Service,DC=example,DC=test` (a read-only account) |
| Base DN | `OU=People,DC=example,DC=test` |
| User filter | `(&(objectCategory=person)(objectClass=user)(sAMAccountName={{username}})(!(userAccountControl:1.2.840.113556.1.4.803:=2)))` |
| Username / Full name / Email attribute | `sAMAccountName` / `displayName` / `mail` |

Use **Test connection**, then **Test and save**. If your directory's certificate comes from your organisation's own CA,
add that CA first under **System settings → Trusted CAs**.

People can then sign in with their directory password, but see nothing until you add them to a project. Local accounts
keep working beside it, so you are not locked out when the directory is down.

## Backup

A backup is one encrypted file (`.dfzbak`) with everything in it, including the key that opens the stored passwords. You
need two things to restore: **the file and its backup password**. If the password is lost, nobody can open the file.

1. **System settings → Backups → Set the backup password.** Store it outside DFZ Pass: a sealed envelope, another
   password safe.
2. **Switch scheduled backups on**, or use **Back up now**.
3. **Copy the backups to another machine.** They start out on the same disk as the data:

```bash
docker compose cp app:/backups/. ./backups
```

The HTTPS certificate is not in a backup; keep your own copy of it.

### Restore on a new server

Install as above. On the first page choose **Set up from a backup** instead of **New installation**, then give the file and
its password. The application restarts and you sign in with your old accounts.

### Restore over an existing installation

This replaces everything in it. For a backup that is listed under **System settings → Backups**:

```bash
docker compose stop app checker
docker compose run --rm --no-deps app node cli/restore.mjs /backups/<file>.dfzbak
docker compose up -d
```

For a file from somewhere else, put it in `./backups` and use these two lines instead of the second one. The application does
not run as root, so it has to be allowed to read the file; its content stays encrypted.

```bash
chmod -R a+rX backups
docker compose run --rm --no-deps -v "$PWD/backups:/restore:ro" app node cli/restore.mjs /restore/<file>.dfzbak
```

It asks for the backup password and for a confirmation, and checks the file before it changes anything. Everyone has to
sign in again. Settings for HTTPS and proxies go back to their defaults, so
[switch them on again](#https) if you used them.

## Upgrade

1. Make a backup: **System settings → Backups → Back up now**.
2. Read what changed: [CHANGELOG.md](CHANGELOG.md).
3. Then:

```bash
git pull
docker compose pull
docker compose up -d
```

The version is pinned in `docker-compose.yml`, so `git pull` is what moves you to a new one. Your data stays where it is
and is converted at the first start. If you use the [connection check](docs/ADMINISTRATION.md#connection-check), add
`--profile checks` after `docker compose` in the last two commands.

**Going back:** a newer database does not open in an older version. Check out the earlier commit, then
[restore](#restore-over-an-existing-installation) the backup you made in step 1.

## Uninstall

```bash
docker compose down        # removes the containers, keeps your data
```

To delete the data too, **including every password and the backups on this server**:

```bash
docker compose down -v     # there is no way back from this
```

## Troubleshooting

Start with `docker compose ps` and `docker compose logs app --tail 50`.

| What you see | What to do |
|---|---|
| `port is already allocated` or `address already in use` | Another program uses 3000 or 443. Put `APP_PORT=3100` or `HTTPS_PORT=8443` in `.env`, then `docker compose up -d` |
| `http://` works, `https://` does not answer, or `proxy` says `Restarting` | `docker compose logs proxy` says why |
| The browser warns about the certificate | Normal until you [upload your own](#https) |
| The old certificate is still served a minute after the upload | `docker compose restart proxy` |
| Nobody can sign in, or the page is refused, after changing an HTTPS or proxy setting | On the server: `docker compose exec app node cli/settings.mjs reset https-only cookie-secure own-proxy`, then open `http://<server>:3000` |
| "The setup is in progress in another browser" and it is not yours | `docker compose restart app`, then find out who can reach the server before you go on |
| LDAP: untrusted CA or incomplete chain | Add your root and intermediate CA under **Trusted CAs** |
| The log says `missing_with_data` and the application stops | The key file is gone from the `keys` volume. [Restore a backup](#backup); do not delete the volumes |
| Git Bash on Windows changes paths such as `/backups` | Run `export MSYS_NO_PATHCONV=1` first, or use PowerShell |

## More

- [User guide](docs/USER-GUIDE.md): projects, permissions, search, import, passwords
- [Administration](docs/ADMINISTRATION.md): settings, own proxy, keys, connection check, API, limits
- [Offline install](offline/README.md)
- [Report a problem](https://github.com/devopsfromzero/dfz-pass/issues) · [Report a security issue privately](SECURITY.md)

## License

The files in this repository are [MIT licensed](LICENSE).

The DFZ Pass application comes as container images under [its own terms](TERMS.md): free to try, for people and
organisations; regular or production use needs our written permission. It is self-hosted, not open source.
