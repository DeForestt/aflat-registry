# AFlat Registry

A proof-of-concept package registry for AFlat. The registry records a Git repository for each package and lets its owner publish immutable version records that associate a package version with a commit and an AFlat version requirement.

The server is written in AFlat and stores its data with `aflat_db`. It currently provides open API-key provisioning, package registration and lookup, version listing, and authenticated version publishing. Dependency resolution and fetching package contents are not implemented yet.

## Run locally

You need the AFlat toolchain, Git, and the dependencies used by the toolchain. The Git dependencies in `aflat.cfg` are managed by AFlat and are not committed in this repository.

Create a local `.env` file for the scratch database:

```sh
printf 'AFLAT_DB_PATH=/tmp/aflat_registry_db.db\n' > .env
aflat run
```

The server listens on port `8080`. `.env` is ignored by Git. A process environment variable takes precedence over `.env`; without either, the database defaults to `/var/lib/aflat-registry/registry.db`.

Open [localhost:8080/docs](http://localhost:8080/docs) for the API reference served by the registry.

## Try the API

Provision a key for a user ID that has not already been used:

```sh
curl -sS http://localhost:8080/api/keys \
  -H 'Content-Type: application/json' \
  -d '{"userId":"example-user"}'
```

Save the returned `key` as `API_KEY`, then register a package:

```sh
export API_KEY='paste-the-returned-key-here'

curl -i http://localhost:8080/api/packages \
  -H 'Content-Type: application/json' \
  -H "x-api-key: $API_KEY" \
  -d '{"name":"example-package","repositoryUrl":"https://github.com/example/example-package.git","description":"An example package"}'
```

Publish a version with the same key:

```sh
curl -i http://localhost:8080/api/packages/example-package/versions \
  -H 'Content-Type: application/json' \
  -H "x-api-key: $API_KEY" \
  -d '{"version":"1.0.0","aflatVersion":"^1.0.0","commit":"your-git-commit"}'
```

Look up the package without a key:

```sh
curl -i http://localhost:8080/api/packages/example-package
```

List its published versions and commits:

```sh
curl -i http://localhost:8080/api/packages/example-package/versions
```

Keys are shown only when provisioned; the database stores their SHA-256 hashes. Provisioning is open in this proof of concept: a caller supplies a user ID without identity verification. Keep the returned key private.

## Test and format

Tests use and delete `/tmp/aflat_registry_db.db`. Stop any server using that file before running them, and explicitly select the scratch path so an existing environment override cannot point tests at another database:

```sh
AFLAT_DB_PATH=/tmp/aflat_registry_db.db aflat test
```

To enable the repository's pre-commit formatting check, install `afmt` and run:

```sh
git config --local core.hooksPath .githooks
```

## Documentation

- [API reference](docs/api.md): requests, responses, authentication, and validation.
- [Architecture and data model](docs/architecture.md): modules, tables, indexes, and write behavior.
- [Configuration and deployment](docs/operations.md): database paths, local testing, and Fly.io storage.

