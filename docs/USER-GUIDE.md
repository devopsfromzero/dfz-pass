**English** | [Türkçe](USER-GUIDE.tr.md)

# User guide

For everyone who uses DFZ Pass day to day. Installing and running it is in the [README](../README.md) and
[Administration](ADMINISTRATION.md).

## The idea

Everything belongs to a **project**. A project holds **servers**, **URLs** and **credentials** (a username with a password
or a key note), sorted into **folders** if you like. You see the projects you were added to, and nothing of the others.

## What you may do

A project manager gives each member a role:

| Role | Can |
|---|---|
| Viewer | See the project's records |
| Editor | Also add, change, import and delete records |
| Manager | Also manage members and the project's settings |

**Seeing passwords is a separate permission.** An editor without it can manage records but not open their passwords. A
permission can also be limited to servers only or URLs only, or be added for a single folder.

Permissions can be given to a **group** as well as to a person. If you have several, they add up.

## Passwords and the vault

You can see and copy passwords for 15 minutes after you sign in. After that the vault locks: you stay signed in, but a
password asks for your own password again. The lock button in the header locks it at once, for example when you leave
your desk. An administrator can change the 15 minutes.

Showing, copying and exporting a password is written to the audit log with your name.

Do not write a password in a description or note. Those are not encrypted, and everyone who sees the record can read them.

## Finding things

Press `Ctrl+K` anywhere, or use the search box above a list. Case does not matter.

| Type | To find |
|---|---|
| `web-01` | Anything with that in its name, host, IP or URL |
| `192.0.2.10` | Exactly that address |
| `192.0.2.0/24` or `192.0.2.*` | Every address in the network |
| `192.0.2.10-50` | The addresses from .10 to .50 |
| `os:ubuntu tag:prod` | Records that match both; also `name:` `host:` `ip:` `url:` `env:` |

The search is part of the page's address, so you can send the link to a colleague. They see only what they are allowed to.

## Adding many records at once

Open **Import** and choose a file: CSV, Excel, KeePass (`.kdbx`) or MobaXterm. You then see what would be added, changed or
skipped. **Nothing is saved until you confirm.**

A CSV file needs a header row. The smallest useful one:

```csv
Name;Host;Protocol;Port;Project;Folder;Tags
web-01;web-01.example.test;ssh;22;Demo;prod/web;linux,web
db-01;192.0.2.20;ssh;22;Demo;prod/db;linux
```

And for URLs:

```csv
Name;URL;Project
Customer portal;https://portal.example.test/;Demo
```

`;`, `,` and tab all work as separators. The Import page's **File format** section lists every column, including
`Username`, `Password` and `Expires`. A file holds at most 5000 records and 10 MB. Delete a file with passwords in it once
the import is done.

For a few records, **Add several** lets you type or paste rows instead.

## Deleting

A deleted server, URL or credential waits in its project's trash for 30 days; a manager can bring it back. Deleting a whole
project is only for administrators and is final.

## Your account

The menu under your name has your profile, your sessions and, if the administrator switched the API on, your API tokens.
If you sign in with your directory (AD) account, change your password there, not here.
