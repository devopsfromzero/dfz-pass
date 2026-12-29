# Security policy

## Report a vulnerability

**Please do not open a public issue.** Report it privately here:

**https://github.com/devopsfromzero/dfz-pass/security/advisories/new**

Tell us what the problem is, how to reproduce it and which version you run (`docker compose images`). Never send real
passwords, key files or backups.

We aim to answer within 3 business days and to give a first assessment within 7 days.

## Supported versions

Only the newest release gets security fixes. [Upgrade](README.md#upgrade) to receive them.

## What is covered

- The images `ghcr.io/devopsfromzero/dfz-pass` and `ghcr.io/devopsfromzero/dfz-pass-proxy`
- The compose file and scripts of this repository

Not covered: your own changes to these files, and flaws in Caddy itself, the program inside the proxy image, which has its
[own security policy](https://github.com/caddyserver/caddy/security/policy).

By design, someone with root on the server or access to its Docker can read the master key, and until the setup is finished
the first visitor can create the administrator. Neither is a vulnerability.
