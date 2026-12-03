# Abstimmungsplattform

Webbasierte Anwendung zur Durchführung projektbezogener Abstimmungen im generischen Spieleentwicklungs-Workflow.

## Live-Anwendung

https://dirkes-mmd-games.github.io/abstimmungsplattform/

## Repository und Verantwortlichkeit

Dieses Repository enthält das wiederverwendbare Frontend der Abstimmungsplattform. Die Anwendung ist ein schlankes Erfassungs- und Auswertungswerkzeug. Die GitHub-Repositories der einzelnen Spiele bleiben die führende fachliche Dokumentation.

- Generische Prozessdefinition und Vorlagen: [spieleentwicklung-workflow](https://github.com/dirkes-mmd-games/spieleentwicklung-workflow)
- Generische Regeln: [Web-Abstimmungsprozess](https://github.com/dirkes-mmd-games/spieleentwicklung-workflow/blob/main/01_Prozesshandbuch/Web-Abstimmungsprozess.md)
- Projektbezogene Ergebnisse und Freigaben: jeweiliges Spiele-Repository

## Funktionsumfang

- Anmeldung mit E-Mail-Adresse und Passwort über Supabase Auth
- Einladungs- und Passwort-Recovery-Flow
- Projektliste abhängig von der aktivierten Projektmitgliedschaft
- Anzeige offener, für das Konto zugänglicher Abstimmungen
- Darstellung von Fragebögen aus der in Supabase hinterlegten JSON-Konfiguration
- Speicherung der Antworten unter der angemeldeten Identität
- Vermeidung mehrfacher Stimmen durch eindeutige Zuordnung von Abstimmung und Nutzer

## Zugang und Sicherheit

- Keine öffentliche Selbstregistrierung; Konten und Projektzugänge werden administrativ freigeschaltet.
- Projektmitgliedschaften und Stimmrechte werden serverseitig über Supabase/RLS geprüft.
- Der im Frontend verwendete Supabase-Publishable-Key ist öffentlich und stellt keine Berechtigungsgrenze dar. Die Sicherheit wird durch Authentifizierung und Row Level Security gewährleistet.
- Niemals Service-Role-Keys oder andere geheime Schlüssel in dieses Repository oder in clientseitige Dateien eintragen.
- Änderungen an RLS, Authentifizierung oder Datenmodell müssen gegen aktive und deaktivierte Mitgliedschaften sowie projektfremde Zugriffe geprüft werden.

## Technische Konfiguration

- Hosting: GitHub Pages
- Frontend: statische HTML-/JavaScript-Anwendung
- Supabase Client: `@supabase/supabase-js@2.57.0`
- Backend: Supabase Auth und PostgreSQL mit aktivierter RLS
- Supabase-Projekt: `abstimmungsplattform-dev` (Projekt-ID `hlmusfjxzwvqryrnnpxw`)

Die Datenbankkonfiguration und RLS-Policies sind im Supabase-Projekt maßgeblich. Schemaänderungen müssen versioniert und mit einer Migration nachvollziehbar gemacht werden.

## Betrieb und Änderungen

1. Änderungen am Frontend werden über GitHub versioniert.
2. GitHub Actions muss erfolgreich abschließen, bevor ein Deployment als erfolgreich gilt.
3. Authentifizierungs- und Berechtigungsänderungen sind zusätzlich im Browser mit mindestens einem berechtigten und einem nicht berechtigten Konto zu testen.
4. Fragebogen- und Projektdaten sind keine statischen Frontend-Dateien, sondern werden projektbezogen aus Supabase geladen.
5. Ein erfolgreicher technischer Test ist keine fachliche Abstimmungsfreigabe.

## Nicht-Ziele

- Kein öffentliches Selbstregistrierungsportal
- Kein Ersatz für die GitHub-Projektdokumentation
- Keine automatische Änderung von Lastenheften oder Spielregeln
- Keine Vermischung technischer Tests mit bindenden fachlichen Abstimmungen
- Keine automatische Übernahme von Abstimmungsergebnissen in andere Spieleprojekte


## Antwortformat: unabhängige Ja/Nein-Aussagen

Das Frontend unterstützt neben den bisherigen Antworttypen den Fragetyp `option_votes`: Eine Frage enthält mehrere Aussagen; jede Aussage erhält eine eigene verpflichtende Ja-/Nein-Auswahl. Die Antwort wird in `poll_responses.answers` unter der Fragen-ID als `votes`-Objekt mit den Options-IDs und den Werten `yes` bzw. `no` gespeichert. Fragebögen mit `binding=false` werden als nicht bindende Vorschau gekennzeichnet; die Stimmabgabe ist in diesem Zustand im Frontend gesperrt.


## Frontend-Korrektur vom 03.12.2026 – Fragebogenoptionen und aktive Abstimmung

- Der Fragetyp `option_votes` rendert jetzt jede Option als eigene Karte mit zwei expliziten Radio-Auswahlen **Ja** und **Nein**.
- Die Antwortoptionen werden direkt aus `questionnaire.questions[].options[]` gelesen. Ist eine Optionsliste leer oder fehlerhaft, wird eine sichtbare Fehlermeldung statt einer leeren Frage ausgegeben.
- Jede Ja-/Nein-Gruppe ist verpflichtend; vor dem Speichern prüft das Frontend zusätzlich, dass alle vier Aussagen je Frage beantwortet wurden.
- Im geöffneten Fragebogen werden Titel, Abstimmungs-ID und Verbindlichkeitsstatus dauerhaft im Kopfbereich angezeigt.
- Die Anzeige der Abstimmungs-ID nutzt `polls.questionnaire_key`; der Status unterscheidet Vorschau und verbindliche Abstimmung.

**Prüfumfang:** JavaScript-Syntax des Modulskripts geprüft; Frontend-Deployment nach Commit über GitHub Actions kontrollieren. Die abschließende Sichtprüfung der gerenderten Seite erfolgt im Browser.


## Antwortbedienung: Checkboxen und Mehrfachauswahl (03.12.2026)

Der Fragetyp `option_votes` verwendet jetzt **eine Checkbox je Aussage** statt einer Ja-/Nein-Radio-Gruppe. Die Bedeutung ist eindeutig: **Checkbox ausgewählt = Ja; Checkbox leer = Nein.** Jede Aussage ist unabhängig von den anderen auswählbar; beliebig viele oder auch keine Aussagen können mit Ja bewertet werden. Eine explizite Nein-Auswahl und eine Pflichtauswahl entfallen. Beim Speichern wird das bestehende Datenformat unverändert befüllt: `answers[Qx].votes[option_id] = "yes" | "no"`, wobei nicht angekreuzte Checkboxen als `"no"` gespeichert werden.
