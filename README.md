# Secupipe

Secupipe überwacht die Software-Lieferkette: SBOMs aus CI/CD-Pipelines (CycloneDX und SPDX) werden laufend mit
OSV, EPSS, dem KEV-Katalog der CISA und der EUVD der ENISA abgeglichen. Dazu kommen VEX-Bewertungen, Fristen der
Meldepflicht nach dem Cyber Resilience Act, Policies, Nachweise für CRA, NIS2, BSI IT-Grundschutz und ISO 27001
sowie Fix-Pull-Requests aus der eigenen Pipeline.

Open Source unter der GNU Affero General Public License v3.0. Gehostet in Deutschland unter
[secupipe.com](https://secupipe.com), oder selbst betrieben wie unten beschrieben.

## In einer Minute starten

Voraussetzung: Docker mit Docker Compose (Docker Desktop unter Windows und macOS, Docker Engine unter Linux).

```bash
git clone https://github.com/costa-chown/secupipe.git
cd secupipe
docker compose up -d
```

Dann http://localhost:8080 öffnen und das erste Konto anlegen. Es verwaltet die Installation; weitere Personen laden
Sie unter **Team** ein.

Ohne Git genügt die Datei `compose.yaml`: herunterladen, in einen leeren Ordner legen, dort `docker compose up -d`.

## Einstellungen

Optional in einer Datei `.env` neben `compose.yaml` (Vorlage: `.env.example`):

| Variable | Standard | Bedeutung |
|---|---|---|
| `SECUPIPE_URL` | `http://localhost:8080` | Adresse, unter der Sie Secupipe öffnen (für Einladungslinks) |
| `SECUPIPE_PORT` | `8080` | Port auf diesem Rechner |
| `SECUPIPE_BIND` | `127.0.0.1` | `0.0.0.0`, damit andere Rechner im Netz zugreifen können |
| `POSTGRES_PASSWORD` | `secupipe` | Passwort der Datenbank, nur innerhalb von Docker erreichbar |
| `SECUPIPE_RESCAN` | `1h` | Abstand, in dem alle SBOMs neu geprüft werden |

Legen Sie das erste Konto an, **bevor** Sie Secupipe im Netz freigeben: Solange es kein Konto gibt, kann jeder, der die
Adresse erreicht, die Installation einrichten.

Für den Zugriff aus dem Netz gehört ein Proxy mit HTTPS davor (z. B. Caddy, Traefik oder nginx), der auf
Port 8080 weiterleitet; `SECUPIPE_URL` ist dann die HTTPS-Adresse.

## Betrieb

```bash
docker compose pull && docker compose up -d     # aktualisieren; die Datenbank wird beim Start migriert
docker compose logs -f api                      # Protokoll
docker compose exec api secupipe-api reset-password anna@example.com   # neues Passwort für ein Konto
docker compose exec db pg_dump -U secupipe secupipe > sicherung.sql    # Sicherung
```

Die Daten liegen im Docker-Volume `secupipe_db`. `docker compose down` lässt es stehen, `docker compose down -v` löscht es.

## Pipelines anbinden

In der App unter **Pipelines** ein Token erzeugen und den fertigen Schritt für GitHub Actions, GitLab CI, Jenkins oder
Azure DevOps kopieren. Die Pipeline braucht Zugriff auf die Adresse aus `SECUPIPE_URL`.

## Was ausgehend erreichbar sein muss

`api.osv.dev`, `api.first.org`, `raw.githubusercontent.com` (KEV-Katalog), `euvdservices.enisa.europa.eu`,
`vuln.go.dev` und `endoflife.date`. Ohne diese Verbindungen startet Secupipe, findet aber keine Schwachstellen.

## Testen

```bash
docker compose -f compose.yaml -f test/compose.test.yaml run --rm smoke
docker compose -f compose.yaml -f test/compose.test.yaml down -v
```

Der Test richtet eine frische Installation ein, legt eine Firma und ein Pipeline-Token an, lädt eine SBOM mit
`lodash 4.17.20` hoch und erwartet Befunde. Er läuft aus einem Container und damit gleich unter Linux, macOS und Windows.

## Quellcode

| Repo | Inhalt |
|---|---|
| [secupipe-api](https://github.com/costa-chown/secupipe-api) | Go-Backend mit Postgres |
| [secupipe-web](https://github.com/costa-chown/secupipe-web) | Web-App (Angular) |
| [secupipe-autofix](https://github.com/costa-chown/secupipe-autofix) | Container für Fix-Pull-Requests und KI-Prüfungen in der eigenen Pipeline |
