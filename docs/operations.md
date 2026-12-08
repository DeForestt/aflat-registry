# Configuration and operations

## Database path

The server resolves `AFLAT_DB_PATH` in this order:

1. The process environment.
2. The project's `.env` file.
3. `/var/lib/aflat-registry/registry.db`.

For local development, create an ignored `.env` file:

```sh
printf 'AFLAT_DB_PATH=/tmp/aflat_registry_db.db\n' > .env
```

The server opens the database on first use and creates it if opening fails. It attempts to create the immediate parent directory if needed; deeper parent directories must already exist. Tables are created on first use. Changing the path after the database is opened does not switch the cached connection.

There is no migration system. If a schema changes, an existing database must be migrated separately or replaced. Only remove a database when its contents are disposable.

## Tests

The tests use `/tmp/aflat_registry_db.db` as a scratch database and delete it during cleanup. Stop any server that uses that file before running tests. Force the database path for the test process, even if your shell or `.env` points elsewhere:

```sh
AFLAT_DB_PATH=/tmp/aflat_registry_db.db aflat test
```

The tests use the actual database and exercise repositories, authentication, and HTTP handlers. The test runner reports its own pass/fail summary; inspect that summary as well as the process exit status.

## Fly.io

`fly.toml` configures app `aflat-registry` in region `ewr`, port `8080`, and a shared 1 CPU, 1 GB machine. It sets `AFLAT_DB_PATH` to `/var/lib/aflat-registry/registry.db` and mounts a `registry_data` volume at `/var/lib/aflat-registry`. The initial volume size is 1 GB. Auto-stop and auto-start are enabled, with zero machines required to remain running. The volume remains allocated while the machine is stopped.

The Dockerfile builds using the published AFlat sandbox toolchain and server base images. The build needs network access to fetch the Git dependencies declared in `aflat.cfg`; the local dependency checkouts and `.env` are excluded from the Docker build context.

After creating or selecting the Fly app and authenticating with `flyctl`, deploy with:

```sh
fly deploy --ha=false
```

The mount's `initial_size` configures a volume when Fly creates one. For an existing app, check the available volumes with `fly volumes list` and create a `registry_data` volume in the machine's region if needed, following Fly's volume workflow. Deploying or creating a volume changes remote resources and can incur charges.

Use one machine for this proof of concept. Fly volumes attach to individual machines and do not replicate data, and the application does not coordinate writes across machines. Back up the data as appropriate for its importance; a stopped machine is not a database backup.
