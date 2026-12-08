# Architecture and data model

The registry is a proof of concept. Its goal is to record a package's Git repository and associate published package versions with commits and AFlat version requirements. The current HTTP API creates those records, looks up packages, and lists published versions; it does not yet resolve versions or serve package contents.

## Request flow

`src/main.af` starts the async server. `src/Server/mod.af` registers routes, logging, and API-key middleware. The middleware in `src/Auth/mod.af` checks the `AUTH` route tag, hashes the supplied key, and places the authenticated key and user IDs or an error verdict in request metadata. Protected handlers check that verdict before doing their work.

`src/Server/Keys.af`, `Package.af`, and `Version.af` parse JSON, validate requests, and construct responses. The package and version handlers call repositories under `src/Data/Repositories/`. Schema definitions and index names live under `src/Data/Schema/`; `src/Data/mod.af` opens and caches the database connection. Domain types live under `src/Models/`.

The server serializes package registration and version publication with an async lock around the duplicate check and insert. Repository callers must provide equivalent serialization when calling write helpers directly. This is an in-process guard, not a distributed lock or a transaction across machines.

## Tables

Tables and their indexes are created lazily when first accessed. IDs are generated UUIDs. Timestamps written by the API are signed 64-bit Unix time in milliseconds. The tables use text for IDs and version strings, and `Long` for timestamps.

### `api_keys`

| Column | Purpose |
| --- | --- |
| `id` | Key ID. |
| `user_id` | User-supplied ID; one key per user is currently supported. |
| `secret_hash` | SHA-256 hash of the provisioned secret. |
| `published_at` | Provisioning timestamp. |
| `revoked_at` | Revocation timestamp; `0` means active. |

The ID and user ID indexes are unique. Authentication currently scans keys by hash; there is no hash index. The server checks `revoked_at`, but the API has no revocation operation.

### `packages`

| Column | Purpose |
| --- | --- |
| `id` | Package ID. |
| `name` | Package name. |
| `repository_url` | Git repository location supplied by the publisher. |
| `owner_user_id` | User ID associated with the creating key. |
| `owner_key_id` | ID of the creating key; required for publication. |
| `description` | Optional description, stored as an empty string when omitted by the API. |
| `created_at` | Creation timestamp. |

The ID and name indexes are unique. Package lookup currently scans rows by name. Ownership is tied to the creating key, so replacing or rotating that key is not supported by the current API.

### `package_versions`

| Column | Purpose |
| --- | --- |
| `id` | Version record ID. |
| `package_id` | ID of the package. |
| `version` | Exact published package version, stored as text. |
| `commit` | Commit reference supplied by the publisher. |
| `published_at` | Publication timestamp. |
| `published_by_key_id` | ID of the publishing key. |
| `package_version_key` | Composite `package_id:version` key. |
| `aflat_version` | AFlat version requirement, stored as text. |

The ID and composite package/version indexes are unique; the package ID index is non-unique. The publication handler checks the composite index before inserting a row. Version listing currently scans and filters rows by package ID. This table stores references as IDs; the current write path does not reconstruct a `PackageVersion` model from a row.

## Version representation

The `Version` model holds a symbol and unsigned 64-bit major, minor, and patch components. The publication API accepts exact numeric package versions. It also accepts an optional `^` or `~` prefix for the AFlat version requirement. Those strings are stored as provided after validation; the registry does not yet interpret compatibility ranges or select a matching version.

## Current boundaries

- No API for retrieving an individual version, resolving dependency constraints, fetching Git data, changing or deleting records, or rotating keys.
- No identity verification during key provisioning, and no server-side verification of repository URLs or commits.
- No schema migration system. Existing database files are not automatically updated when columns change.
- Uniqueness relies on indexes and the callers' serialization. The current design is intended for one registry process, not independent writers or replicated databases.
