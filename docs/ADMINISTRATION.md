**English** | [Türkçe](ADMINISTRATION.tr.md)

# Administration

For the person who runs DFZ Pass. Start with the [README](../README.md); this page has the rest.

- [Settings](#settings)
- [Locked out](#locked-out)
- [Where things are stored](#where-things-are-stored)
- [The master key](#the-master-key)
- [Behind your own proxy](#behind-your-own-proxy)
- [Connection check](#connection-check)
- [API](#api)
- [How the containers are locked down](#how-the-containers-are-locked-down)
- [Good to know](#good-to-know)

## Settings

Almost everything is set in the application: **System settings → Installation settings**. A change applies at once and is
written to the audit log. The most asked for:

| Setting | Default |
|---|---|
| Sign-out when idle | 60 minutes |
| Longest session | 12 hours |
| Vault stays unlocked | 15 minutes |
| Previous passwords kept | 5 per credential, for 180 days |
| Keep deleted items in the trash for | 30 days |
| Scheduled backup | off |
| REST API | off |
| Connection check and Network discovery | off |

A `.env` file is only for the host ports and for images from your own registry; see [.env.example](../.env.example).

## Locked out

These commands work on the server even when the page does not:

```bash
docker compose exec app node cli/settings.mjs list                    # every setting and its value
docker compose exec app node cli/settings.mjs reset https-only        # accept plain HTTP again
docker compose exec app node cli/settings.mjs reset cookie-secure     # sign-in over HTTP works again
docker compose exec app node cli/settings.mjs certificate-temporary   # drop a certificate that does not work
```

## Where things are stored

Docker volumes, named `dfz-pass_<name>`:

| Volume | Holds |
|---|---|
| `data` | The database: everything you enter |
| `keys` | The master key that opens the stored passwords |
| `backups` | Backup files (encrypted) |
| `tls` | The HTTPS certificate and its key |

They must be on a **local disk** of the server. The database does not work reliably on NFS or SMB.

To put the backups on another disk, change the `backups` line of the `app` service in `docker-compose.yml`. The folder must
belong to uid 1000:

```bash
sudo install -d -o 1000 -g 1000 -m 700 /mnt/other-disk/dfz-pass-backups
```

```yaml
      - /mnt/other-disk/dfz-pass-backups:/backups
```

## The master key

Stored passwords are encrypted with keys that are themselves protected by one master key. It is created at the first start
in the `keys` volume and is never shown in the application.

A normal backup (`.dfzbak`) contains it, protected by the backup password, so **backups are all you need**. If you want a
separate copy anyway, treat it like the passwords themselves:

```bash
docker compose cp app:/keys/secret-keys ./secret-keys
```

If the master key is lost and there is no backup, the stored passwords cannot be recovered by anyone. The application then
refuses to start rather than create a new key.

Passwords are encrypted; names, addresses, usernames, notes and the audit log are not. Protect the server's disk
accordingly.

## Behind your own proxy

You can put your own nginx, F5 or other proxy in front of port 3000. Give DFZ Pass a host name of its own; publishing it
under a path of another site (`/pass/`) is not supported. Do not point your proxy at the bundled proxy on 443.

This is enough to use it:

```nginx
location / {
    proxy_pass http://<server>:3000;
    proxy_set_header Host $http_host;
    client_max_body_size 12m;
}
```

- **nginx on the same server** already uses port 443. Give the bundled proxy another port that only the server itself can
  reach: `HTTPS_PORT=127.0.0.1:8443` in `.env`, then `docker compose up -d`.
- **nginx in a container:** `127.0.0.1` is that container, not the server. Write the server's address in `proxy_pass`.
- **`client_max_body_size`:** without it nginx refuses files over 1 MB, and an import file can have 10 MB. To set up from a
  larger backup file, open `http://<server>:3000` directly.
- **Other sites in the same nginx:** nginx gives the bare IP address and unknown names to the first site it reads. Name the
  new file so that it comes after the existing ones, for example `dfz-pass.conf` after `default.conf`.
- **An address, not a container name, in `proxy_pass`:** with a name nginx does not start while DFZ Pass is down, and its other
  sites go down with it.
- The certificate belongs in your proxy; you do not upload one to DFZ Pass.

To record the real client addresses and to allow **HTTPS only**, switch on **Installation settings → Own proxy in front**.
You get a key, once. Your proxy must send it and must replace anything the browser sent in these headers:

```nginx
location / {
    proxy_pass http://<server>:3000;
    proxy_set_header Host $http_host;
    client_max_body_size 12m;
    proxy_set_header X-DFZ-Pass-Proxy "<the key>";
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Forwarded-Host $http_host;
}
```

The key works like a password: let only your proxy reach port 3000. If it gets out, make a new one on the same page. If your
proxy is down and you cannot get in: `docker compose exec app node cli/settings.mjs reset own-proxy`.

## Connection check

DFZ Pass can check whether the recorded servers and URLs answer. It runs in a container of its own, and connects only to the
address ranges you allow. For a server it opens a connection to the recorded port; for a URL it sends one `HEAD` request.

1. In **Installation settings**, switch the **Connection check** on and enter the **Allowed networks**, for example
   `192.0.2.0/24`. An empty list means nothing is checked.
2. Start the container:

   ```bash
   docker compose --profile checks up -d
   ```

3. Switch it on in each project that should be checked: project page → **Connection check**.

**Network discovery** (finding servers in an address range) uses the same container and has its own switch. Tell your
security team before you use either; it can look like a port scan.

## API

There is a REST API under `/api/v1`, off by default. Switch it on in **Installation settings → API**; each user then
makes tokens on their account page. Tokens start with `dfzp_`, expire, and never allow more than their owner may do.

```bash
curl -H "Authorization: Bearer dfzp_..." https://pass.example.test/api/v1/openapi.json
```

That address returns the full description of the API. Tokens are accepted over HTTPS only. Reading passwords through the API
is a separate switch.

## How the containers are locked down

- Every container runs as uid 1000, never as root, without Linux capabilities and with `no-new-privileges`.
- The containers' file systems are read-only, and the images hold no shell and no tools. `docker compose exec app sh` therefore
  does not work; the commands on this page do. To see the files in a volume:
  `docker compose exec app node cli/files.mjs list /backups`.
- The master key is mounted into the application only, not into the proxy or the checker.
- Nothing connects to the internet: no telemetry, no update check, no online fonts. The application connects to the LDAP
  servers you enter, the checker to the ranges you allow.
- The proxy keeps no access log, because addresses can contain search text.

Anyone with root on the server, or with access to its Docker, can read the master key. No setting changes that.

## Good to know

- One application container per installation; there is no cluster mode.
- Opening a large KeePass file can hold up other requests for a few seconds.
- The database is checked for damage daily. If something is found, the **System** page says so; restore a backup.
- Logs go to Docker, which by default keeps them forever. Set `max-size` in `/etc/docker/daemon.json` to limit them.
