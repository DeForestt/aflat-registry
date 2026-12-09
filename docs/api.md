# HTTP API

The local server listens on `http://localhost:8080`. Request bodies are JSON; field names use camelCase. Successful API responses and application errors use JSON. Key provisioning and package lookup are public; package registration and version publishing require an `x-api-key` header.

The registry also serves a public browser-readable reference at `GET /docs`.

The following examples use `http://localhost:8080` as the base URL. Response IDs and keys are examples; save your own provisioned key and use the name of a package it created.

## Provision an API key

`POST /api/keys`

```sh
curl -i http://localhost:8080/api/keys \
  -H 'Content-Type: application/json' \
  -d '{"userId":"example-user"}'
```

`userId` is a required, nonempty string. Provisioning is open: the caller chooses the ID and the server does not verify ownership of it. One key per user ID is supported. A successful request returns `200 OK`:

```json
{"key":"example-secret"}
```

The secret is returned at provisioning; the database stores its SHA-256 hash. Save it before using protected routes. Malformed JSON, an invalid field, or a missing `userId` returns `400`. A duplicate user ID currently returns `500` with `Failed to provision key`.

## Register a package

`POST /api/packages` — requires `x-api-key`

```sh
curl -i http://localhost:8080/api/packages \
  -H 'Content-Type: application/json' \
  -H "x-api-key: $API_KEY" \
  -d '{"name":"example-package","repositoryUrl":"https://github.com/example/example-package.git","description":"An example package"}'
```

`name` and `repositoryUrl` are required nonempty strings. The name cannot contain `/`. `description` is optional and defaults to an empty string. The API records the repository URL but does not verify it or access the repository.

The creating key and its user become the package owner. The key ID is stored internally; the response includes the user ID:

```json
{"id":"package-uuid","name":"example-package","repositoryUrl":"https://github.com/example/example-package.git","ownerUserId":"example-user","description":"An example package"}
```

A successful creation returns `201 Created`. An existing name returns `409 Conflict`.

## List packages

`GET /api/packages` — public

```sh
curl -i http://localhost:8080/api/packages
```

Returns `200 OK` and a JSON array of packages, each with the same fields as the package lookup response. An empty registry returns `[]`. The order is unspecified.

## Look up a package

`GET /api/packages/:name` — public

```sh
curl -i http://localhost:8080/api/packages/example-package
```

The response uses the same JSON fields as package creation and returns `200 OK`. A missing package returns `404 Not Found`.

## Publish a package version

`POST /api/packages/:name/versions` — requires the package's creating key

```sh
curl -i http://localhost:8080/api/packages/example-package/versions \
  -H 'Content-Type: application/json' \
  -H "x-api-key: $API_KEY" \
  -d '{"version":"1.0.0","aflatVersion":"^1.0.0","commit":"your-git-commit"}'
```

All three fields are required nonempty strings:

- `version` is an exact `major.minor.patch`, with three unsigned 64-bit components and no leading zeroes except for `0` itself. Prerelease and build metadata are not accepted.
- `aflatVersion` uses the same numeric format and may have a leading `^` or `~`. The requirement is stored; compatibility evaluation is not implemented.
- `commit` is recorded as supplied. The server does not validate its format, check that it exists, or fetch the repository.

A successful publication returns `201 Created`:

```json
{"id":"version-uuid","package":"example-package","version":"1.0.0","aflatVersion":"^1.0.0","commit":"your-git-commit"}
```

A missing package returns `404`, a key other than the creating key returns `403`, invalid fields return `400`, and an existing package/version pair returns `409`.

## List package versions

`GET /api/packages/:name/versions` — public

```sh
curl -i http://localhost:8080/api/packages/example-package/versions
```

Returns `200 OK` and an array of published versions, their commits, and AFlat requirements. A package without versions returns `[]`; an unknown package returns `404`.

```json
[{"version":"1.0.0","aflatVersion":"^1.0.0","commit":"your-git-commit"}]
```

The order is unspecified. Retrieving an individual version, resolving requirements, and updating or deleting versions are not currently supported.

## Authentication and errors

Send the secret in `x-api-key`. Authentication hashes it and looks up the matching key. A missing or invalid key returns `401`; a revoked key returns `403`. Revocation is checked by middleware, but there is no public revocation endpoint yet.

Application errors have this shape:

```json
{"error":"Package name already exists"}
```

Parsing and field-validation errors return `400` with the underlying error text, which can include source-location information. Database or other internal failures return `500`. These status codes describe the implemented handlers; unspecified paths and methods follow the server's routing behavior.
