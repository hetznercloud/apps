# Hetzner Cloud OpenPeeps

[![Deploy to Hetzner Cloud](https://raw.githubusercontent.com/hetznercloud/apps/main/apps/shared/images/deploy_to_hetzner.png)](https://console.hetzner.cloud/deploy/openpeeps)

[OpenPeeps](https://openpeeps.org) is a self-hosted, federated social networking
platform built on ActivityPub. This app preinstalls the full OpenPeeps stack
(server, worker, PostgreSQL, Redis) behind Caddy on an Ubuntu server, so you run
your own community on a single Hetzner Cloud machine.

You can install OpenPeeps via the [Hetzner Cloud Console](https://console.hetzner.cloud)
or the [Hetzner Cloud API](https://docs.hetzner.cloud/#servers-create-a-server).

## Getting Started

Create your server as usual using the [Hetzner Cloud Console](https://console.hetzner.cloud).
As an alternative to the operating system, choose the **OpenPeeps** app.

OpenPeeps is installed but **not activated** yet. To finish setup, log in to the
server:

- Use an *SSH key* if you were provided one when you created the server.
- Use the *root password* from the email Hetzner sent you, if you did not add a key.

On first login the setup script runs. It asks for a **domain**:

- **With a domain** — Caddy requests a Let's Encrypt certificate and OpenPeeps is
  served over HTTPS. This is required for federation. Point the domain's DNS at
  the server first and keep ports 80/443 open.
- **Without a domain (empty input)** — OpenPeeps runs standalone over plain HTTP
  on the server IP. The app works, but it will **not** federate.

The script then generates the secrets, writes the runtime config, and starts the
stack. The first start pulls images and migrates the database, which can take a
few minutes. Register an account in the web UI to create your first user.

### Where things live

| What | Where |
|---|---|
| Generated secrets (JWT, DB password) | `/root/.hcloud_password` (root only) |
| Runtime config | `/opt/openpeeps/.env` |
| Reverse-proxy config | `/opt/openpeeps/Caddyfile` |
| Stack definition | `/opt/openpeeps/docker-compose.yml` |
| Setup script (re-run to reconfigure) | `/opt/hcloud/openpeeps_setup.sh` |
| App logs | `cd /opt/openpeeps && docker compose logs -f app` |

## Hetzner Cloud API

```bash
curl -X POST \
  -H "Authorization: Bearer $API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name":"my-openpeeps-server", "server_type":"cpx21", "image":"openpeeps"}' \
  'https://api.hetzner.cloud/v1/servers'
```

Or via [hcloud-cli](https://github.com/hetznercloud/cli):

```bash
hcloud server create --name my-openpeeps-server --type cpx21 --image openpeeps
```

## Image Content

### Operating System

- Ubuntu 24.04

### Installed Packages

The image contains Docker and runs all applications as Docker containers.

| Name | License |
|---|---|
| Docker | GPLv3 (Apache-2.0) |
| OpenPeeps | MIT |
| PostgreSQL | PostgreSQL |
| Redis | BSD-3-Clause |
| Caddy | Apache-2.0 |

## Federation

OpenPeeps writes ActivityPub actor/object URIs from `ACTIVITY_PUB_DEFAULT_DOMAIN`,
which the setup script sets from the domain you enter. This value is fixed at
first boot. If you start standalone (no domain) and later want federation, point
a public domain at the server and re-run `/opt/hcloud/openpeeps_setup.sh` with
that domain **before creating any accounts**, then confirm the boot log shows
`ActivityPub federation mounted at https://<domain>`.

Peer allowlisting (`federation.allowedHosts`) is configured in the admin UI after
the first user exists.

## Image Source

The stack pulls **`code.openpeeps.org/openpeeps/openpeeps`** — the canonical
OpenPeeps container registry, built by the Forgejo CI in
`.forgejo/workflows/build.yaml`. It is anonymously pullable via the registry
token flow (verified).

The registry carries the release tag scheme: `latest`, `staging`, `stable`, plus
per-commit `<sha>` tags and dated release tags (`<date>-<sha>`). **But it rotates
and deletes tags** — dated and SHA tags are GC'd on new releases — so a tag pin
would eventually 404.

The app therefore pins the image by **digest**:

```
code.openpeeps.org/openpeeps/openpeeps@sha256:528483930671cbdaab065afb4b68121deed0754aeda82daf3dba15950f6d0e8e
```

That digest is OpenPeeps release **`2026-12-10-2c2506c8`** (current `stable`).
A digest is immutable and survives tag rotation. Bump `OPENPEEPS_DIGEST` in
`/opt/openpeeps/.env` on every release so updates map to a concrete version.

The pinned image is a **multi-arch** manifest (linux/amd64 + linux/arm64), so
both amd64 (`cpx`) and arm64 (`cax`) server types work.

## Building the Snapshot

From the repository root, via the shared build script (requires `HCLOUD_TOKEN`):

```bash
./build.sh openpeeps amd64   # or: ./build.sh openpeeps arm64
```

This runs `packer init` / `packer validate` / `packer build` against
`apps/hetzner/openpeeps/` and produces a Hetzner Cloud snapshot. `defaults.pkr.hcl`
is a symlink to `apps/shared/defaults.pkr.hcl`; the `apt-upgrade` / `cleanup`
provisioners use `apps/shared/scripts/*`.

## Links

- [OpenPeeps](https://openpeeps.org)
- [OpenPeeps source](https://code.openpeeps.org/openpeeps/openpeeps)
- [Hetzner Cloud Documentation](https://docs.hetzner.com/cloud/)
- [Hetzner Cloud API](https://docs.hetzner.cloud/)
