# Contributing

This repository holds what you need to install DFZ Pass: the compose file, the offline bundle and the
documentation. The application's source code is not public.

**Welcome here:** bug reports about the application or the installation, ideas, and pull requests for the files in this
repository.

**Report a bug** with the [issue form](https://github.com/devopsfromzero/dfz-pass/issues/new/choose). Remove host names,
addresses and anything secret from logs first. Security problems go [here](SECURITY.md) instead.

**Before a pull request:**

```bash
docker compose config -q          # the compose file is valid
bash offline/install-test.sh      # the offline installer's decisions
```

- Do not change the services' environment, volumes or security options here alone; they belong to the image. Open an issue first.
- When a document changes, update both languages together (`README.md` and `README.tr.md`, and so on);
  `python3 scripts/check-docs.py` compares them.
- Do not change the pinned version; that happens automatically when a release comes out.

By taking part you agree to the [Code of Conduct](CODE_OF_CONDUCT.md).
