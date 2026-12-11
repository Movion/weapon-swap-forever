# Weapon Swap Forever – UI- und Sync-Überarbeitung

Stand: 2026-12-11 · Status: freigegeben

## Absicht und Warum

Schurken wechseln zwischen Schwert und Dolch, Krieger zwischen Offensiv- und Defensivwaffe (+ Schild). Von Hand geschriebene Makros enthalten den Waffennamen in jedem Makro: ein neuer Dolch heißt 2 Makros ändern, eine neue Haupthand 3. Das wird vergessen oder vertippt. Das Addon soll das abnehmen: **Waffe einmal festlegen, alle Makros, die sie benutzen, folgen.**

Das Addon kann das heute technisch schon, aber Spieler verstehen nicht, **was wann und warum** passiert: es gibt drei sich überlappende Begriffe (Standardausrüstung, Einzelzuweisung, Sync), einen Sync-Knopf, der wie ein Pflichtschritt wirkt, aber fast nie nötig ist, Ergebnisse nur als Zahlen („1 erstellt | 3 aktuell | …“), und ein textlastiges Fenster ohne Symbole.

Ziel ist eine Oberfläche nach Blizzard-Standard, auf der der Spieler jederzeit sieht: welche Waffe welche Makros steuert, was ein Makro beim Drücken tut, ob es aktuell ist, und was sich zuletzt warum geändert hat.

## Ziele

1. **Waffen im Mittelpunkt.** Das Fenster zeigt zuerst die gespeicherten Waffen (Symbol, Name in Qualitätsfarbe, Rolle) und je Waffe, welche Makros sie benutzen („benutzt von [Symbole] 3 Makros“).
2. **Makros erklären sich selbst.** Jede Makrozeile zeigt als Symbolkette, was beim Drücken passiert, z. B. *Dolch → Meucheln → Hauklinge*. Details (Wortlaut, Status, letzte Änderung + Grund) im Tooltip beim Überfahren.
3. **Automatisch mit Vorschau** (vom Nutzer gewählte Variante C). Kein Sync-Knopf. Makros werden beim Bestätigen/Speichern sofort geschrieben; das Popup zeigt vorher genau, was sich ändert.
4. **Sichtbares Ergebnis.** Eine Fußzeile im Fenster und eine Chatzeile nennen die letzte Änderung mit Grund: „Neuer Dolch gespeichert → Hinterhalt und Meucheln aktualisiert“.
5. **Rückwechsel beim Schurken** wie in den Makros des Nutzers: Hinterhalt und Meucheln legen den Dolch an, greifen an und legen danach wieder die Haupthand an.
6. **Code klar gegliedert** – aufgeteilt in Dateien analog zur Oberfläche.

## Nicht-Ziele

- Weitere Klassen (nur Schurke und Krieger).
- Externe Bibliotheken (Ace3 usw.) – das Addon bleibt bibliotheksfrei.
- Ein eigener „Verlauf“-Reiter; nur letzte Änderung je Makro + Fußzeile.
- Blizzard-Einstellungsfenster (Optionen → AddOns) als Hauptoberfläche.
- Aufräumen der Release-ZIPs im Repo-Root (separate Aufgabe).

## Anti-Ziele (wäre ein Fehlschlag, selbst wenn es technisch läuft)

- Der Spieler muss nach dem Speichern einer Waffe noch irgendetwas tun, damit die Makros stimmen.
- Ein Makro ändert sich, ohne dass irgendwo sichtbar wird, dass und warum.
- Ein Makro, das der Spieler bewusst gelöscht hat, taucht ungefragt wieder auf.
- Ein Makro des Spielers (ohne Marker) wird überschrieben.
- Das Fenster wird wieder eine Textwand.

## Rahmenbedingungen

- Client: World of Warcraft: Forever 1.60.1, Interface 16001. APIs, die heute im Code genutzt werden, sind dort verfügbar (`C_Spell`, `C_Item`, `C_SpellBook`, `ButtonFrameTemplate`, `UIPanelButtonTemplate`, `InputBoxTemplate`, `UIPanelScrollFrameTemplate`, AddonCompartment, `StaticPopup`). Andere Templates/APIs müssen im Client geprüft werden, bevor man sich darauf verlässt.
- Makros: max. 255 Zeichen, Charaktermakros, Marker `# WeaponSwapForever` als zweite Zeile, Erkennung über Name + Marker (bestehende Logik in `findCharacterMacro` bleibt). Makros nur außerhalb des Kampfes schreibbar.
- Waffen werden als `item:<ID>` ins Makro geschrieben (keine Namen → keine Tippfehler, sprachunabhängig). Zaubernamen löst der Client auf.
- `AGENTS.md`: UI-Texte in `Localization.lua`, neue Schlüssel zuerst in die englische `VALUES`-Tabelle, dann Deutsch. Slash-Befehle und Makronamen bleiben sprachunabhängig und stabil. Release-Titel/-Notes/Changelog auf Englisch.
- SavedVariables pro Charakter (`WeaponSwapForeverDB`); bestehende Daten (`weapons`, `links`, `assigned`, `custom`) müssen beim Update weiter gelten.

## Ansätze

| | Ansatz | Abwägung |
|---|---|---|
| **A** | **Umbau mit Aufteilung in Dateien, neues Fenster aus Blizzard-Bausteinen, Sync-Modell ersetzt** | Größter Aufwand; Code danach so gegliedert wie die Oberfläche; der verwirrende Zustand „zu synchronisieren“ verschwindet tatsächlich. **Gewählt.** |
| B | Nur Oberfläche neu, Logik bleibt | Schneller, aber das alte Zustandsmodell bleibt und würde nur versteckt. |
| C | Blizzard-Einstellungsfenster | Maximal „Standard“, aber für Symbollisten mit Ketten/Tooltips ungeeignet; kein Schnellaufruf. |

Der Nutzer hat **A** gewählt.

## Vom Nutzer entschieden

1. Sync-Modell **C**: automatisch, Popup zeigt vorher genau, was sich ändert.
2. Oberfläche „Waffen zuerst“ (Mockup `weapons-first-v3.html`): Waffenkarten oben mit „benutzt von“, darunter Makrozeilen als Symbolkette mit Statuspunkt und „Auf Leiste“, Fußzeile mit letzter Änderung. Echte Item-/Zaubersymbole aus dem Spiel.
3. Popup bei neuer Waffe: alte → neue Waffe nebeneinander (Symbol + Name), Liste „Wird geändert“ mit den betroffenen Makros und was sich ändert, plus Hinweis, welche unverändert bleiben.
4. Schurke: Hinterhalt und Meucheln wechseln nach dem Angriff zurück auf die Haupthand.
5. Umsetzung nach Ansatz A.
6. **Fähigkeiten merken sich eine Rolle, keinen Gegenstand** (Variante A, vom Nutzer zur Umsetzung freigegeben). Jede Fähigkeit nutzt eine Rolle (Schurke: Haupthand/Dolch; Krieger: Offensiv/Defensiv) und zieht bei jeder neuen Waffe dieser Rolle mit. Eigene Fähigkeiten starten mit Haupthand (Krieger: Offensiv). Klick auf das Waffensymbol in der Makrozeile wechselt die Rolle (ersetzt Links-/Rechtsklick-Zuweisung). Keine festen Einzelgegenstände mehr. Migration: bestehende `assigned`-Einträge werden zur Rolle, deren gespeicherte Waffe dieselbe Item-ID hat; sonst zur Standardrolle der Fähigkeit (bei eigenen Fähigkeiten: Dolch, falls der Gegenstand ein Dolch ist, sonst Haupthand). Warrior Defense behält Schild aus der Defensiv-Rolle.

## Entwurf

### Makroinhalte

Schurke (Platzhalter `MAIN` = gespeicherte Haupthand, `DAGGER` = gespeicherter Dolch, jeweils bzw. Einzelzuweisung):

```
WSF Sinister                 WSF Ambush / WSF Backstab
#showtooltip <Finsterer Stoß> #showtooltip <Hinterhalt>
# WeaponSwapForever          # WeaponSwapForever
/equipslot 16 item:MAIN      /equipslot 16 item:DAGGER
/cast <Riposte>              /cast <Hinterhalt>
/cast <Finsterer Stoß>       /equipslot 16 item:MAIN
```

- Rückwechsel-Zeile nur, wenn eine Haupthand gespeichert ist. Ohne Haupthand funktionieren Hinterhalt/Meucheln wie heute ohne Rückwechsel; die Symbolkette zeigt dann keinen Rückwechsel und der Tooltip sagt „Wechselt zurück, sobald du eine Haupthand speicherst“. *(Eigene Entscheidung.)*
- `WSF Main Hand` bleibt bestehen (bestehende Nutzer haben es auf der Leiste).
- Krieger unverändert in der Logik: `WSF Offense` = Kampfhaltung + Offensivwaffe; `WSF Defense` = Verteidigungshaltung + Defensivwaffe + Schild.
- Eigene Fähigkeiten (beide Klassen): Waffe anlegen → Fähigkeit. Beim Schurken mit Rückwechsel auf die Haupthand, falls die zugewiesene Waffe nicht die Haupthand ist. Beim Krieger kein Rückwechsel.

### Wann Makros geschrieben werden

| Auslöser | Was passiert |
|---|---|
| Popup „Übernehmen“ / „Als Haupthand“ / Krieger „Offensiv“/„Defensiv“ | Waffe speichern, alle Makros, die sie benutzen, sofort erstellen bzw. aktualisieren. |
| Fenster: „Angelegte übernehmen“ auf einer Waffenkarte | dito. |
| Fenster: Klick aufs Waffensymbol einer Makrozeile | Rolle der Fähigkeit wechseln (z. B. Haupthand ↔ Dolch); Makro sofort schreiben. |
| Login nach Addon-Update oder Wechsel der Client-Sprache | **Reparatur** (einmalig je Addon-Version + Sprache, gemerkt in der DB): vorhandene verwaltete Makros auf die aktuelle Form bringen (inkl. alte Rogue-Namen) und als Änderung mit Grund melden. |
| Änderung im Kampf ausgelöst | Wird gemerkt, Zeile gelb („wird nach dem Kampf aktualisiert“), nach Kampfende geschrieben. |

- Die Knöpfe auf den Waffenkarten und die Slash-Befehle sind eine ausdrückliche Wahl und schreiben sofort ohne Popup. Beim Überfahren von „Angelegte übernehmen“ zeigt der Tooltip vorher dieselbe Liste „Wird geändert“ wie das Popup. Das Ergebnis steht danach in Fußzeile und Chat. *(Eigene Entscheidung.)*
- **Fehlende Makros:** Speichern/Zuweisen einer Waffe ist eine ausdrückliche Aktion und erstellt auch fehlende Makros, die diese Waffe benutzen (Popup/Tooltip-Vorschau sagt „wird erstellt“). Die automatische Reparatur erstellt **nie** fehlende Makros (Anti-Ziel: bewusst gelöschte Makros nicht ungefragt zurückholen). Ein fehlendes Makro ist eine graue Zeile „nicht angelegt“ mit Knopf „Erstellen“ statt „Auf Leiste“ – kein roter Fehler. *(Eigene Entscheidung.)*
- **Von Hand geänderte verwaltete Makros** (Marker vorhanden, Inhalt weicht vom Soll ab, außerhalb einer Reparatur): werden nicht still überschrieben. Zeile gelb „von Hand geändert“, Tooltip zeigt, was das Addon schreiben würde, Knopf „Zurücksetzen“. Speichern einer Waffe, die das Makro benutzt, überschreibt es; die Vorschau sagt das. *(Eigene Entscheidung.)*

### Status je Makro

| Punkt | Bedeutung | Tooltip nennt |
|---|---|---|
| grün | aktuell | letzte Änderung + Grund |
| gelb | wird nach dem Kampf aktualisiert / von Hand geändert | was ansteht bzw. was das Addon schreiben würde |
| rot | braucht Aufmerksamkeit | Grund + was zu tun ist: kein freier Makroplatz (x/18), Namenskonflikt mit eigenem Makro, zu lang |
| grau | Einrichtung fehlt / nicht angelegt | welche Waffe zu speichern ist bzw. „Erstellen“ |

### Änderungsprotokoll

- Je Makro wird die letzte Änderung gespeichert: Zeitpunkt + Grundschlüssel (z. B. `NEW_DAGGER`, `NEW_MAIN`, `ASSIGNED`, `RESET`, `REPAIRED`, `CREATED`). In `WeaponSwapForeverDB.changes[macroName]`.
- Jede Aktion erzeugt **eine** zusammenfassende Meldung (Fußzeile + Chat): „Neuer Dolch gespeichert → Hinterhalt und Meucheln aktualisiert“; Fehler im selben Satz: „… Hinterhalt konnte nicht erstellt werden: kein freier Makroplatz“.
- Die alte Zählzeile („%d created | %d current | …“) entfällt.

### Hauptfenster (`/wsf`, Minimap-Kompartment, Popup-Knopf)

Blizzard-Rahmen (`ButtonFrameTemplate`, wie heute), verschiebbar, mit ESC schließbar.

1. **Deine Waffen** – je Rolle eine Karte: großes Item-Symbol mit Qualitätsrahmen, Rolle (klein, Großbuchstaben), Name in Qualitätsfarbe, „benutzt von“ + kleine Zaubersymbole der Makros + „n Makros“, Knopf „Angelegte übernehmen“ (Krieger-Defensive: „Waffe + Schild übernehmen“). Leere Rolle: graues Symbol, „noch nicht gespeichert“. Tooltip auf dem Symbol: echter Item-Tooltip.
2. **Deine Makros** – je Makro eine Zeile: Name, Symbolkette (Waffe → Zauber [→ Rückwechsel-Waffe]; Krieger: Haltung → Waffe [+ Schild]), Statuspunkt, Knopf „Auf Leiste“/„Erstellen“. Einzelzuweisung erkennbar (z. B. kleiner Marker am Waffensymbol). Eigene Fähigkeiten zusätzlich mit „✕ Entfernen“ (fragt per `StaticPopup` nach; löscht Eintrag und Makro). Darunter „＋ Fähigkeit hinzufügen“ (öffnet das Eingabefeld für Name/Zauber-ID).
3. **Fußzeile** – letzte Meldung.

Keine Erklärtexte im Fenster außer Tooltips; im Kampf sind Knöpfe deaktiviert und der Tooltip sagt warum.

### Popup bei neuer Waffe

Eigenes Dialogfenster im Blizzard-Stil (StaticPopup kann keine Symbole/Listen sauber darstellen). Auslöselogik wie heute (`showEquipmentPrompt`: nur unbekannte Waffen, nach dem Kampf, Debounce, schließt sich bei erneutem Wechsel).

- Titel: „Neuen Dolch für deine Makros übernehmen?“ (bzw. Haupthand / Waffe / Schild)
- Vergleich: bisherige Waffe (oder „keine“) → neue Waffe, jeweils Symbol + Name.
- „Wird geändert“: je betroffenem Makro eine Zeile mit Status-Vorschau (wird aktualisiert / wird erstellt / kein Platz …); darunter „unverändert: …“.
- Knöpfe Schurke: neue Dolch-taugliche Waffe → „Als Dolch übernehmen“, „Als Haupthand“, „Nicht jetzt“; andere Waffe → „Übernehmen“ (Haupthand), „Nicht jetzt“. Krieger: „Offensiv“, „Defensiv (+ Schild)“, „Nicht jetzt“; Schild allein → „Übernehmen“, „Nicht jetzt“. Jeweils auch „Fenster öffnen“ als kleiner Link.
- Die Rollen-Knöpfe speichern sofort. Die Liste „Wird geändert“ zeigt die Vorschau für die erste (empfohlene) Rolle; beim Überfahren eines anderen Rollen-Knopfs zeigt sie dessen Vorschau. *(Eigene Entscheidung.)*

### Dateiaufteilung

```
WeaponSwapForever/
  Localization.lua   – Texte (EN zuerst, DE)
  Core.lua           – Profile, Datenbank, Migration, Ereignisse, Slash-Befehle
  Macros.lua         – Makro bauen/finden/schreiben, Status, Reparatur, Änderungsprotokoll
  Prompt.lua         – Popup bei neuer Waffe
  UI.lua             – Hauptfenster
```

Gemeinsamer Namespace über `local _, addon = ...`. Reihenfolge in der `.toc` entsprechend.

### Slash-Befehle

Bleiben: `/wsf`, `/wsf menu`, `/wsf status`, `/wsf main|dagger|offense|defense|shield`. `/wsf sync` bleibt als Alias für eine manuelle Reparatur + Erstellen fehlender Makros (für Nutzer, die es aus der README kennen), wird aber im Fenster nicht mehr angeboten.

### Migration

- Bestehende `weapons`, `links`, `assigned`, `custom` bleiben gültig.
- Beim ersten Login nach dem Update werden vorhandene verwaltete Makros per Reparatur auf die neue Form gebracht (inkl. Rückwechsel) und das wird gemeldet („Hinterhalt und Meucheln wechseln jetzt nach dem Angriff zurück zur Haupthand“).
- Alte deutsche Rogue-Makronamen werden wie bisher umbenannt.

### Sonstiges

- `.gitignore` anlegen (`.superpowers/`).
- README (EN) an neues Verhalten anpassen; Version 2.0.0; Release-Notes auf Englisch.

## Eigene Entscheidungen (zur Prüfung durch den Nutzer)

1. Fehlende Makros werden nicht automatisch neu erstellt, nur bei Speichern/Zuweisen oder per „Erstellen“-Knopf. Reparatur nur einmal je Addon-Version/Sprache; von Hand geänderte Makros werden markiert statt überschrieben.
1a. Schurke ohne gespeicherte Haupthand: Dolch-Makros ohne Rückwechsel, bis eine Haupthand gespeichert ist.
1b. Waffenkarten-Knöpfe und Slash-Befehle schreiben sofort (Vorschau im Tooltip); Popup-Rollenknöpfe speichern sofort, Vorschau wechselt beim Überfahren.
2. (entfällt – ersetzt durch Rollen, siehe „Vom Nutzer entschieden“ Nr. 6.)
3. Eigene Fähigkeiten bekommen „Entfernen“ (heute fehlt das).
4. Krieger nutzt dasselbe Layout.
5. `WSF Main Hand` bleibt.
6. `/wsf sync` bleibt als versteckter Alias.
7. Version 2.0.0.

## Dem Umsetzer überlassen

- Genaue Pixelmaße, Abstände, Fenstergröße (an Mockup orientieren, Texte mit Zeilenumbruch statt Abschneiden).
- Welche Blizzard-Templates konkret für Item-Symbole/Qualitätsrahmen genutzt werden (im Client prüfen).
- Interne Struktur von `Macros.lua` und des Änderungsprotokolls.
- Ob reine Logik (Makro bauen, Status) mit einem kleinen Lua-Testskript und Stubs getestet wird – erwünscht, wenn ein Lua-Interpreter verfügbar ist.
