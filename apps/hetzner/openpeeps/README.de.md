# Hetzner Cloud OpenPeeps

[![Deploy to Hetzner Cloud](https://raw.githubusercontent.com/hetznercloud/apps/main/apps/shared/images/deploy_to_hetzner.png)](https://console.hetzner.cloud/deploy/openpeeps)

[OpenPeeps](https://openpeeps.org) ist eine selbst gehostete, föderierte
Social-Networking-Plattform auf Basis von ActivityPub. Diese App installiert den
kompletten OpenPeeps-Stack (Server, Worker, PostgreSQL, Redis) hinter Caddy auf
einem Ubuntu-Server, sodass du deine eigene Community auf einer einzigen Hetzner
Cloud-Maschine betreibst.

Du kannst OpenPeeps über die [Hetzner Cloud Console](https://console.hetzner.cloud)
oder die [Hetzner Cloud API](https://docs.hetzner.cloud/#servers-create-a-server)
installieren.

## Ersteinrichtung

Erstelle deinen Server wie gewohnt über die [Hetzner Cloud
Console](https://console.hetzner.cloud). Wähle als Betriebssystem alternativ die
App **OpenPeeps**.

OpenPeeps ist installiert, aber noch **nicht aktiviert**. Schließe die
Einrichtung per Anmeldung auf dem Server, ab:

- Mit einem *SSH-Key*, wenn du beim Erstellen des Servers einen erhalten hast.
- Mit dem *root-Passwort* aus der E-Mail, die Hetzner dir geschickt hat, wenn du
  keinen Key hinzugefügt hast.

Bei der ersten Anmeldung startet das Einrichtungsskript. Es fragt nach einer
**Domain**:

- **Mit Domain** — Caddy fordert ein Let's-Encrypt-Zertifikat an, OpenPeeps
  läuft über HTTPS. Voraussetzung für Föderation. Stelle vorher sicher, dass die
  Domain auf den Server zeigt und die Ports 80/443 offen sind.
- **Ohne Domain (leere Eingabe)** — OpenPeeps läuft standalone über plain HTTP
  auf der Server-IP. Die App funktioniert, aber sie **föderiert nicht**.

Danach generiert das Skript die Secrets, schreibt die Laufzeit-Konfiguration und
startet den Stack. Der erste Start zieht die Images und migriert die Datenbank;
das kann einige Minuten dauern. Registriere einen Account in der Web-UI, um den
ersten Benutzer anzulegen.

## Wo was liegt

| Was | Wo |
|---|---|
| Generierte Secrets (JWT, DB-Passwort) | `/root/.hcloud_password` (nur root) |
| Laufzeit-Konfiguration | `/opt/openpeeps/.env` |
| Reverse-Proxy-Konfiguration | `/opt/openpeeps/Caddyfile` |
| Stack-Definition | `/opt/openpeeps/docker-compose.yml` |
| Einrichtungsskript (erneut ausführen zur Umkonfiguration) | `/opt/hcloud/openpeeps_setup.sh` |
| App-Logs | `cd /opt/openpeeps && docker compose logs -f app` |

## Hetzner Cloud API

```bash
curl -X POST \
  -H "Authorization: Bearer $API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name":"my-openpeeps-server", "server_type":"cpx21", "image":"openpeeps"}' \
  'https://api.hetzner.cloud/v1/servers'
```

Oder via [hcloud-cli](https://github.com/hetznercloud/cli):

```bash
hcloud server create --name my-openpeeps-server --type cpx21 --image openpeeps
```

## Image-Inhalt

### Betriebssystem

- Ubuntu 24.04

### Installierte Pakete

Das Image enthält Docker und alle Anwendungen laufen als Docker-Container.

| Name | Lizenz |
|---|---|
| Docker | GPLv3 (Apache-2.0) |
| OpenPeeps | MIT |
| PostgreSQL | PostgreSQL |
| Redis | BSD-3-Clause |
| Caddy | Apache-2.0 |

## Föderation

OpenPeeps leitet die ActivityPub-Aktor-/Objekt-URIs aus `ACTIVITY_PUB_DEFAULT_DOMAIN`
ab, das das Einrichtungsskript aus der von dir eingegebenen Domain setzt. Dieser
Wert wird beim ersten Start festgelegt. Wenn du standalone (ohne Domain)
gestartet hast und später föderieren willst, zeige eine öffentliche Domain auf
den Server und führe `/opt/hcloud/openpeeps_setup.sh` **vor dem Anlegen von
Accounts** mit dieser Domain erneut aus. Prüfe dann im Boot-Log auf
`ActivityPub federation mounted at https://<domain>`.

Das Peer-Allowlisting (`federation.allowedHosts`) wird in der Admin-UI nach dem
ersten Benutzer konfiguriert.

## Image-Quelle

Der Stack zieht **`code.openpeeps.org/openpeeps/openpeeps`** — die kanonische
OpenPeeps-Container-Registry, gebaut vom Forgejo-CI in
`.forgejo/workflows/build.yaml`. Sie ist über den Registry-Token-Flow anonym
pullbar (verifiziert).

Die Registry führt das Release-Tag-Schema: `latest`, `staging`, `stable` sowie
`<sha>`-Tags pro Commit und datierte Release-Tags (`<datum>-<sha>`). **Sie
rotiert und löscht aber Tags** — datierte und SHA-Tags werden bei neuen Releases
GC't — ein Tag-Pin würde also irgendwann 40en.

Die App pinnt das Image deshalb per **Digest**:

```
code.openpeeps.org/openpeeps/openpeeps@sha256:528483930671cbdaab065afb4b68121deed0754aeda82daf3dba15950f6d0e8e
```

Dieser Digest entspricht OpenPeeps-Release **`2026-12-10-2c2506c8`** (aktuelles
`stable`). Ein Digest ist immutabel und übersteht die Tag-Rotation.
`OPENPEEPS_DIGEST` in `/opt/openpeeps/.env` bei jedem Release hochsetzen, damit
Updates einer konkreten Version zugeordnet werden.

Das gepinnte Image ist ein **Multi-Arch**-Manifest (linux/amd64 + linux/arm64),
sodass sowohl amd64 (`cpx`) als auch arm64 (`cax`) Server-Typen funktionieren.

## Snapshot bauen

Vom Repo-Root über das gemeinsame Build-Skript (benötigt `HCLOUD_TOKEN`):

```bash
./build.sh openpeeps amd64   # oder: ./build.sh openpeeps arm64
```

Das Skript führt `packer init` / `packer validate` / `packer build` gegen
`apps/hetzner/openpeeps/` aus und erzeugt einen Hetzner-Cloud-Snapshot.
`defaults.pkr.hcl` ist ein Symlink auf `apps/shared/defaults.pkr.hcl`; die
Provisioner für `apt-upgrade` / `cleanup` nutzen `apps/shared/scripts/*`.

## Links

- [OpenPeeps](https://openpeeps.org)
- [OpenPeeps Quellcode](https://code.openpeeps.org/openpeeps/openpeeps)
- [Hetzner Cloud Dokumentation](https://docs.hetzner.com/cloud/)
- [Hetzner Cloud API](https://docs.hetzner.cloud/)
