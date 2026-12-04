# Registry data model

This is a starting point for the registry proof of concept. The database has
three tables: packages, package versions, and API keys.

## Packages

One row represents a package, regardless of how many versions it has.

| Field | Purpose |
| --- | --- |
| `id` | Stable package identifier. |
| `name` | Package name; unique across the registry. |
| `repository_url` | Git repository containing the package source. |
| `owner_user_id` | Identifier used to associate the package with its owner. |
| `description` | Optional package description. |
| `created_at` | Time the package was registered. |

## Package versions

One row represents a published version of a package.

| Field | Purpose |
| --- | --- |
| `id` | Stable version record identifier. |
| `package_id` | Identifier of the package this version belongs to. |
| `version` | Published version, such as `1.2.0`. |
| `commit` | Full Git commit hash for this version. |
| `published_at` | Time the version was published. |
| `published_by_key_id` | Identifier of the API key used to publish it. |

The combination of `package_id` and `version` must be unique. Once published,
a version should continue to resolve to the same source; publish a new version
for changes.

Decide how repository URL changes should affect old versions. Options include
keeping the package's repository URL stable, recording the URL on each version,
or storing immutable package artifacts in the registry.

## API keys

One row represents a provisioned API key.

| Field | Purpose |
| --- | --- |
| `id` | Stable key identifier; distinct from the secret. |
| `user_id` | Identifier used to find keys associated with a user. |
| `secret_hash` | Hash of the key secret; never store the raw secret. |
| `metadata` | User-provided information associated with the key. |
| `created_at` | Time the key was provisioned. |
| `revoked_at` | Optional revocation time; may be deferred for an insert-only PoC. |

Generate a high-entropy secret and return it only when the key is provisioned.
Open provisioning with a user-supplied ID makes that ID searchable, but does
not prove identity or package ownership. Choose an identity or ownership
mechanism before relying on the ID for authorization.

## Relationships and access

- A package has many versions; each version belongs to one package.
- A user ID can be associated with many API keys and packages.
- A version records the key used to publish it.
- Typical lookups include package by name, version by package and version,
  and keys by user ID.

## Current `aflat_db` considerations

- Unique indexes cover individual columns; a package/version lookup needs an
  unambiguous derived key until composite indexes are supported.
- Check a unique index before inserting and serialize writes: the current table
  insert writes the row before updating indexes, so a rejected duplicate can
  leave a row behind. An unexpected insertion failure can leave inconsistent
  data and needs recovery.
- Table updates and removals currently do not maintain indexes. The PoC can
  avoid these operations; revocation and other changes need an explicit design
  before they are implemented.
- Treat relationships and uniqueness as application responsibilities unless
  the database provides and enforces the required constraints.
