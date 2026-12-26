# EEG Grünes Licht Bad Vöslau – Website

Dieses Repository enthält die Website der
**Erneuerbare-Energie-Gemeinschaft Grünes-Licht-Bad-Vöslau** (https://eeg-gruenlicht.at).

Die Seite informiert über die Teilnahme an der Energiegemeinschaft, die Preise und die
Rahmenbedingungen und bietet Interessierten eine Kontaktmöglichkeit.

------------------------------------------------------------------------

## Inhalt

| Pfad | Inhalt |
|---|---|
| `/` | Startseite mit Servicebereich, häufigen Fragen, Social-Media-Kanälen, Anzahl der Einspeiser und Verbraucher sowie (falls eingerichtet) aktuellen Themen aus dem Forum |
| `/preise` | Preise der Energiegemeinschaft, übernommen aus der Preis-Schnittstelle der EEG-Abrechnung (`EEG_PREISE_URL`) |
| `/unterstuetzer` | Unterstützer und Transparenz: Zuwendungen an den Verein und Transparenzregeln |
| `/blog`, `/blog/<titel>` | Blog; die Beiträge liegen als Markdown unter `app/content/blog/` |
| `/impressum` | Impressum |
| `/datenschutz` | Datenschutzinformation zu Website, Kontaktformular, Mitglieder-App und Home-Assistant-Integration |
| `/app/datenloeschung` | Anleitung zur Löschung von Daten aus der App und der Home-Assistant-Integration |
| `/sitemap.xml` | Sitemap für Suchmaschinen |
| `POST /kontakt` | Kontaktformular (Versand per E-Mail) |

### Schnittstelle für andere Programme

| Pfad | Inhalt |
|---|---|
| `GET /api/v1/blog` | Liste der veröffentlichten Blogbeiträge als JSON (ohne Text), neueste zuerst |
| `GET /api/v1/blog/<titel>` | ein Beitrag samt Text in Markdown |

Der EEG-Assistent liest die Blogbeiträge über diese Schnittstelle. Entwürfe sind dort in
Produktion nie abrufbar.

### Blog

Jeder Beitrag ist eine Markdown-Datei in `app/content/blog/`; der Dateiname ist zugleich die
Adresse (`app/content/blog/beispiel.md` → `/blog/beispiel`). Im Kopf der Datei stehen unter
anderem `title`, `date`, `summary` und optional `draft: true` (Entwurf, nur lokal sichtbar).
Solange `BLOG_LISTED` nicht `1` ist, ist der Blog in Produktion nur per Direktlink erreichbar.

------------------------------------------------------------------------

## Technologie

-   Ruby on Rails
-   Tailwind CSS (`tailwindcss-rails`)
-   Docker-Image, betrieben auf Kubernetes

------------------------------------------------------------------------

## Lokale Entwicklung

``` bash
bundle install
bin/dev
```

Die Anwendung ist danach unter http://localhost:3000 erreichbar. `bin/dev` startet den
Server und den Tailwind-Watcher.

Tests:

``` bash
bin/rails test
```

------------------------------------------------------------------------

## Umgebungsvariablen

Alle Variablen sind optional; ohne sie gelten die angegebenen Standards. Werte von Zugangsdaten
gehören nicht ins Repository, sondern in Kubernetes-Secrets.

| Variable | Zweck | Standard |
|---|---|---|
| `SITE_URL` | Öffentliche Adresse für Canonical-Links, `og:url` und absolute Links in der Blog-Schnittstelle | `https://eeg-gruenlicht.at` |
| `EEG_PREISE_URL` | Preis-Schnittstelle der EEG-Abrechnung für `/preise` und für den Schnappschuss beim Bauen | öffentliche Preis-Schnittstelle der Abrechnung |
| `GRUENLICHT_STATISTIK_URL` | Statistik-Schnittstelle für die Anzahl der Einspeiser und Verbraucher auf der Startseite | in Produktion die interne Adresse im Cluster, sonst keine |
| `ANZAHL_EINSPEISER`, `ANZAHL_VERBRAUCHER` | Rückfallwerte, wenn die Statistik nicht erreichbar ist | `3` bzw. `5` |
| `FORUM_URL` | Öffentliche Adresse des Forums; ohne sie ist der Reiter „Forum“ ausgeblendet | keiner |
| `FORUM_API_URL` | Adresse, über die die Themen abgefragt werden, falls abweichend | Wert von `FORUM_URL` |
| `FORUM_KATEGORIE` | Kategorie, aus der die Themen kommen | `willkommen-onboarding` |
| `BLOG_LISTED` | `1`: Blog in Menü, Startseite und Sitemap; sonst nur per Direktlink | in Produktion `0`, sonst `1` |
| `BLOG_SHOW_DRAFTS` | `1`: Entwürfe auch in Produktion zeigen (Vorschau-Umgebung) | aus |
| `CONTACT_EMAIL` | Empfänger des Kontaktformulars | `office@eeg-gruenlicht.at` |
| `NO_REPLY_EMAIL` | Absender der Mails aus dem Kontaktformular | `office@eeg-gruenlicht.at` |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_DOMAIN`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_SECURITY` | Mailversand in Produktion; Adresse, Benutzer und Passwort aus einem Secret | siehe `config/environments/production.rb` |
| `MAILER_URL_OPTIONS_HOST`, `MAILER_URL_OPTIONS_PROTOCOL` | Host und Protokoll für Links in Mails | im Manifest gesetzt |
| `SECRET_KEY_BASE` | Schlüssel von Rails; in Produktion aus einem Secret | keiner |
| `RAILS_LOG_LEVEL` | Protokollstufe | `info` |
| `RAILS_MAX_THREADS`, `PORT` | Threads und Port des Servers | `3` bzw. `3000` |
| `RAILS_CONFIG_HOSTS` | im Manifest gesetzt, derzeit ohne Wirkung, weil `config.hosts` nicht aktiv ist | – |
| `EEG_WEBSITE_DATABASE_PASSWORD`, `REDIS_URL` | aus der Rails-Vorlage; im Betrieb derzeit nicht gesetzt | – |

------------------------------------------------------------------------

## Bauen und Ausrollen

Das Image wird mit `build.sh` gebaut. Gebaut wird immer genau der committete Stand (`HEAD`),
nicht das Arbeitsverzeichnis: Nicht committete Änderungen und nicht versionierte Dateien kommen
nie ins Image. Der Image-Tag ist das Datum im Format `JJMMTT`, bei mehreren Builds an einem Tag
mit angehängtem Buchstaben.

``` bash
./build.sh --dockerhub --tag=JJMMTT
```

Weitere Optionen: `--clean` (ohne Cache), `--arm` bzw. `--x86`, `--latest`.

Ohne eigenen Rechner baut GitHub das Image: unter *Actions → Build image → Run workflow* den Tag
eingeben. Der Ablauf (`.github/workflows/build-image.yml`) startet nur von Hand, baut den Stand von
`main` mit demselben `build.sh` und überschreibt keinen vorhandenen Tag. Er braucht die beiden
Repository-Secrets `DOCKERHUB_USERNAME` und `DOCKERHUB_TOKEN`.

Alle Kubernetes-Objekte der Website (Deployment, Service, Ingress, Zertifikat) liegen in
`kubernetes/eeg-website-deploy.yaml`. Zum Ausrollen wird nur das Image umgestellt, nicht das
Manifest angewendet, weil das die im Cluster gesetzten Umgebungswerte überschreiben würde:

``` bash
kubectl -n eeg-gruenlicht set image deployment/eeg-website eeg-website=oydeu/eeg-gruenlicht:JJMMTT
kubectl -n eeg-gruenlicht rollout status deployment/eeg-website
```

Danach wird der Tag in `kubernetes/eeg-website-deploy.yaml` nachgezogen und committet.

------------------------------------------------------------------------

## Kontakt

Erneuerbare-Energie-Gemeinschaft Grünes Licht Bad Vöslau
E-Mail: office@eeg-gruenlicht.at

------------------------------------------------------------------------

## Lizenz

Dieses Projekt steht unter der Apache License 2.0.
