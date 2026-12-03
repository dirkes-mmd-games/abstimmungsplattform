# Setup – geschützte Abstimmungsplattform

## Supabase-Projekt
- Dev-Projekt: `abstimmungsplattform-dev`
- Region: `eu-central-1`
- Projekt-Ref: `hlmusfjxzwvqryrnnpxw`
- Frontend: GitHub Pages dieses Repositories
- Der Browser verwendet ausschließlich den Publishable Key. Secret-/service_role-Keys dürfen niemals ins Frontend.

## Authentifizierung
- Anmeldung: E-Mail-Adresse + Passwort über Supabase Auth.
- Öffentliche Selbstregistrierung ist nicht vorgesehen.
- Benutzer werden administrativ eingeladen.
- Passwörter werden ausschließlich von Supabase Auth verwaltet.
- Passwort-Reset ist im Frontend vorgesehen.

### Einmalige Dashboard-Konfiguration
1. Supabase Dashboard > Authentication > Users öffnen.
2. Dirk mit `dirk.adolph@googlemail.com` einladen.
3. Authentication > URL Configuration:
   - Site URL: `https://dirkes-mmd-games.github.io`
   - Redirect URL ergänzen: `https://dirkes-mmd-games.github.io/abstimmungsplattform/`
4. In den Auth-Provider-Einstellungen die öffentliche Registrierung deaktiviert lassen.

Dashboard-Link: https://supabase.com/dashboard/project/hlmusfjxzwvqryrnnpxw/auth/users

## Dirk nach Annahme der Einladung freischalten
Erst nachdem Dirk die Einladung angenommen und ein Auth-Konto angelegt hat, wird die E-Mail-Adresse mit der Auth-UUID verknüpft. Die folgende SQL-Abfrage wird im Supabase SQL Editor ausgeführt:

```sql
update public.project_members pm
set auth_user_id = u.id,
    access_enabled = true
from auth.users u
join public.projects p on p.id = pm.project_id
where p.slug = 'space-control'
  and lower(u.email) = lower('dirk.adolph@googlemail.com')
  and lower(pm.email) = lower('dirk.adolph@googlemail.com');
```

Markus und Marc bleiben zunächst deaktiviert. Marc hat noch keine E-Mail-Adresse.

## Navigationsablauf
1. Login
2. Anzeige ausschließlich der freigeschalteten Projekte
3. Auswahl eines Projekts
4. Anzeige offener, noch nicht vom angemeldeten Benutzer bearbeiteter Abstimmungen
5. Fragebogen ausfüllen und zentral speichern

## Datenmodell
- `projects`: generische Spieleprojekte
- `project_members`: E-Mail-/Auth-Zuordnung und Projektberechtigung
- `polls`: projektbezogene Fragebögen und Status
- `poll_responses`: Antworten pro Benutzer und Abstimmung

Alle Tabellen im exponierten Schema `public` haben Row Level Security. Antworten können nur für die eigene angemeldete Benutzer-ID gelesen und geschrieben werden. Projekt- und Abstimmungszugriff setzt eine aktive, entscheidungsberechtigte Projektmitgliedschaft voraus.

## Aktueller initialer Stand
- Space Control ist als Projekt eingetragen.
- SC-TEST-001 ist als offene technische Testabstimmung eingetragen.
- Dirk und Markus sind als entscheidungsberechtigt eingetragen.
- Marc ist als entscheidungsberechtigt eingetragen; seine E-Mail-Adresse ist noch offen.
- Nur Dirk soll initial Plattformzugriff erhalten. Bis zur Annahme der Einladung und Verknüpfung seiner Auth-UUID ist sein Zugriff bewusst deaktiviert.


## Stand der Space-Control-Abstimmungen vom 03.12.2026

- Die drei Fragebögen UMF-SC-003, UMF-SC-004 und UMF-SC-005 (Version 0.3) sind in der Dev-Datenbank angelegt.
- Alle drei sind für die Auffindbarkeit im Frontend geöffnet, aber mit `binding=false` als nicht bindende Vorschau markiert.
- Das Frontend zeigt diesen Vorschau-Status an und sperrt die Stimmabgabe, bis die verbindliche Freigabe erfolgt.
- Dirks bestehendes Auth-Konto ist inzwischen mit der Space-Control-Mitgliedschaft verknüpft und der Projektzugang ist aktiviert.
- Markus ist als Projektmitglied hinterlegt, sein Plattformzugang ist jedoch noch nicht aktiviert.
- Marc ist als Projektmitglied hinterlegt; seine E-Mail-Adresse und die Auth-Verknüpfung fehlen noch.

Vor dem geplanten Abstimmungstermin am 05.12.2026 müssen Markus und Marc eingeladen bzw. authentifiziert und ihre Projektmitgliedschaften mit den Auth-Konten verknüpft werden. Danach werden die drei Abstimmungen nach abschließendem Fragebogenabgleich ausdrücklich auf verbindlich (`binding=true`) gesetzt.


## Frontend-Korrektur UMF-SC-003 bis UMF-SC-005 (03.12.2026)

Die erste Version der neuen `option_votes`-Darstellung hat die Fragen geladen, aber die Antwortauswahl im Browser nicht zuverlässig sichtbar gemacht. Das Frontend rendert die vier Optionen nun ausdrücklich und unabhängig als einzelne Karten mit je zwei Radio-Buttons (Ja/Nein). Die Optionslabels werden direkt aus dem gespeicherten Fragebogen gelesen. Bei fehlenden Optionen wird ein sichtbarer Fehlerhinweis dargestellt.

Im geöffneten Abstimmungsbogen zeigt ein eigener Kopfbereich jetzt:
- den vollständigen Abstimmungstitel,
- die Abstimmungs-ID (z. B. UMF-SC-003),
- den Status „Vorschau – nicht bindend“ oder „Verbindliche Abstimmung“.

Alle vier Aussagen je Frage sind verpflichtend zu beantworten. Die Datenstruktur der gespeicherten Antworten bleibt unverändert: `answers[Qx].votes[option_id] = "yes" | "no"`.

Nach einem Frontend-Commit ist der erfolgreiche GitHub-Pages-Workflow abzuwarten. Danach sind im Browser alle drei Fragebögen, die Ja/Nein-Auswahl und die Kennzeichnung von Titel und ID zu prüfen.


## Bedienkorrektur: Checkbox-Mehrfachauswahl (03.12.2026)

Die Antwortbedienung für `option_votes` wurde auf eine Checkbox je Aussage umgestellt:
- Checkbox ausgewählt = Ja (`yes`).
- Checkbox nicht ausgewählt = Nein (`no`).
- Aussagen sind unabhängig voneinander; Mehrfachauswahl sowie keine Auswahl (alle Nein) sind zulässig.
- Es gibt keine Pflicht, jede Aussage aktiv anzuklicken oder abzuwählen.
- Das Datenbankschema und die Struktur `answers[Qx].votes[option_id]` bleiben unverändert.

Browser-Test nach Deployment: UMF-SC-003 bis UMF-SC-005 öffnen, einzelne und mehrere Aussagen ankreuzen, alle Checkboxen leer lassen und prüfen, dass die Darstellung den Zustand eindeutig zeigt. Der Test bleibt Vorschau; `binding=false` wird nicht geändert.
