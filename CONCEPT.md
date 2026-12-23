# Glass Kanban für macOS-Erinnerungen — Konzept & Begründung

> **Hinweis:** Was die App heute tatsächlich tut, steht in [SPEC.md](SPEC.md), verschobene
> und abgelehnte Ideen in [BACKLOG.md](BACKLOG.md). Dieses Dokument liefert die Herleitung
> und Begründung der Entscheidungen — bei Widersprüchen gilt SPEC.md.
>
> Teile dieses Dokuments beschreiben den Planungsstand vor der Umsetzung (erkennbar an
> Formulierungen wie „im MVP" oder „bewusst außerhalb des MVP"). Sie bleiben als Begründung
> stehen, auch wo die App inzwischen weiter ist — die Argumente gelten weiterhin, nur der
> Umfang hat sich verschoben. Maßgeblich für den Ist-Stand ist immer SPEC.md.

App-Name: **Glass Kanban** — der Name benennt direkt die beiden Kerneigenschaften der App:
das Liquid-Glass-Design und das Kanban-Prinzip. Inhaltlich bleibt das Buch *Personal Kanban:
Mapping Work | Navigating Life* von Jim Benson & Tonianne DeMaria Barry die philosophische
Grundlage: Arbeit sichtbar machen, ohne den bestehenden Workflow (hier: die normale Nutzung
von Erinnerungen) zu stören.

**Zweites Grundprinzip: komplett lokal, keine Zugangsdaten in der App.** Die App hat keine
eigene Cloud-Komponente, keinen Server, kein Konto, keine Analyse, keine Netzwerkaufrufe. Sie
funktioniert vollständig offline als reiner lokaler EventKit-Client — Datenhoheit bleibt zu
100 % bei dir. Konkret bedeutet das: Es gibt in der App **kein Eingabefeld für Apple-ID,
Passwort oder sonstige Zugangsdaten** — das ist bei EventKit technisch gar nicht vorgesehen.
Der einzige Berechtigungsschritt ist der macOS-Standarddialog "Zugriff auf Erinnerungen
erlauben?" beim ersten Start. Ob im Hintergrund iCloud, Exchange oder nur lokale Listen
verwendet werden, regelt ausschließlich macOS selbst (Systemeinstellungen) — die App bekommt
nach der Erlaubnis Lese- und Schreibzugriff auf die vorhandenen Erinnerungen, niemals Zugangsdaten. Optionale
Funktionen, die von sich aus iCloud voraussetzen würden (z. B. mit anderen Personen geteilte
Listen), werden nur dann aktiv, wenn *du* dich aktiv dafür entscheidest — sie sind nie
Voraussetzung für die Kernfunktion der App.

## Grundidee

Eine native macOS-App, die eine Kanban-Ansicht über macOS-Erinnerungen (Reminders) legt.
Die Aufgaben leben ausschließlich in Erinnerungen; die App speichert selbst nur, was keine
Eigenschaft der Aufgabe ist — die Spalte (seit 13.08.2026, siehe Datenmodell) und ihre
Einstellungen. Änderungen sind in beide Richtungen sofort sichtbar: in Glass Kanban und in
der nativen Reminders-App.

## Architektur

- **Native SwiftUI-App**, kein Cross-Platform-Framework — zwingend, weil der Zugriff auf
  Erinnerungen nur über EventKit (`EKEventStore`/`EKReminder`) möglich ist, und das ist
  ausschließlich aus Swift/Objective-C erreichbar.
- **Zielplattform: macOS 26 (Tahoe)+** — nutzt das systemweite Liquid-Glass-Material direkt,
  keine Rückwärtskompatibilität zu älteren macOS-Versionen nötig.
- **Fenstertyp:** normales Fenster, kein Always-on-Top. Der Nutzer lässt es selbst dauerhaft
  geöffnet (z. B. auf einem zweiten Bildschirm).
- **Sync:** bidirektional über `EKEventStoreChangedNotification` — kein Polling. Änderungen,
  die direkt in der nativen Reminders-App gemacht werden (z. B. Erinnerung abhaken), tauchen
  live im Kanban-Board auf.
- **Programmstart:** optionaler Start beim Anmelden (in den Einstellungen, aus als Vorgabe), merkt sich
  Fensterposition und -größe zwischen den Starts — passend zum Anspruch, dauerhaft geöffnet zu
  bleiben.
- **Keine eigene Cloud-Komponente:** kein Server, kein Backend, kein Konto, keine Analyse,
  keine Netzwerkaufrufe der App selbst — reiner lokaler EventKit-Client. Funktioniert auch mit
  rein lokalen ("Auf meinem Mac"-)Listen ohne iCloud. Ein Verantwortliche-Person-Filter
  (nicht gebaut, BACKLOG.md) bräuchte zwingend eine über iCloud geteilte Liste, weil das
  Teilen von Listen bei Apple grundsätzlich an iCloud gekoppelt ist (keine Design-Entscheidung
  dieser App, sondern eine Systemgrenze von Reminders).

## Datenmodell

### Spalten gehören dem Board — der Weg von der Notiz in den eigenen Speicher

**Warum nicht „Liste = Spalte":** `EKReminder.calendar` ist ein
**einzelnes Objekt, keine Menge** — eine Erinnerung kann immer nur in genau **einer** Liste
gleichzeitig sein. "Liste = Spalte" würde also bedeuten, dass eine Erinnerung beim Verschieben
durchs Board ihre ursprüngliche, inhaltliche Liste (z. B. "Projekt X") verlässt — ein echter
Eingriff in die normale Reminders-Nutzung. Das ist mit dem Ziel "möglichst wenig Einfluss auf
die normale Nutzung" nicht vereinbar und wird deshalb verworfen.

**Die erste Form (bis 13.08.2026): ein Hashtag im Notizen-Text** — das einzige Feld in
EventKit, das nicht überall sichtbar ist wie der Titel (kein Einfluss auf Siri, Widgets,
Benachrichtigungen, Spotlight) und die Listenzugehörigkeit nicht anfasst. Zunächst deutsch
(`#alsnächstes`/`#inbearbeitung`), ab 07.08.2026 englisch (`#next`/`#inprogress`), weil ein
Hashtag ein Datenformat ist, kein Oberflächentext, und in geteilten Listen sprachunabhängig
sein muss. Backlog hatte nie einen eigenen Tag: Er bedeutete „kein Status-Tag vorhanden",
damit zwei Darstellungen desselben Zustands nicht auseinanderlaufen. Die Tag-Formen, die
die einmalige Migration heute noch liest, stehen in SPEC.md.

**Der Formwechsel (13.08.2026): Der Status verlässt die Notizen.** Das gebaute Verhalten
steht in SPEC.md („Spalten = eigener Speicher der App"). Der Geisterkarten-Komplex (SPEC.md, „Regel daraus"; PR #46) hat
die Grenze dieses Datenmodells vermessen: Ein Status, der in einem Feld wohnt, das auch
anderen Programmen gehört, kann von jedem davon bewegt werden. Die App kann das erkennen
und beantworten — verhindern kann sie es nur, wenn der Status in einem Speicher liegt,
den nur sie erreicht. Hier stehen zwei Prinzipien gegeneinander, und die Spannung gehört
benannt:

- **Für den Wechsel** sprechen Minimalismus und psychologische Wirksamkeit: `#next` in
  den Notizen ist internes Datenformat, das in Nutzerinhalt leckt — sichtbar in
  Reminders, am iPhone, für die zweite Person der geteilten Liste. Und eine Karte, die
  sich strukturell nicht von fremder Hand bewegen kann, ist die stärkste Form von
  „Bewegung gehört Ereignissen": Vertrauen entsteht, wenn Bewegung nur von der eigenen
  Hand kommt.
- **Dagegen** spricht der eine reale Nutzen des Notizen-Formats: der mobile Pull
  (unterwegs den Tag von Hand tippen) und die geschenkte Gerätesynchronisation für eine
  spätere iOS-App.

Die Abwägung fiel für den Wechsel, unter einer Vorbedingung, die der Nutzer am
13.08.2026 bestätigt hat: Der mobile Pull wird real nicht genutzt. Die verworfenen
Zwischenformen — insbesondere der Hybrid-Import, der das Loch als „Import-Kanal"
zurückgebracht hätte — stehen in BACKLOG.md.

**Ein zweiter Preis kam beim Bauen dazu:** Der Speicher gehört *einem Mac*. Zwei Rechner
mit dieser App auf denselben Listen führen getrennte Spalten. Das ist keine Nachlässigkeit,
sondern dieselbe Eigenschaft von vorne gelesen: Ein Speicher, den ein zweites Gerät
erreichen kann, ist ein Speicher, den auch ein zweites *Programm* erreichen kann.

**Korrektur dieser Begründung (14.08.2026).** Der letzte Satz oben verallgemeinert zu
weit und wird hiermit zurückgenommen — nicht die Entscheidung, nur ihre Begründung. Er
gilt für die Reminders-Notizen, die jedes Programm mit EventKit-Zugriff beschreiben darf.
Er gilt *nicht* für einen Speicher, der an die Bundle-ID dieser App gebunden ist: Den
erreicht kein fremdes Programm. Was Synchronisation zulässt, ist eine zweite **Instanz
dieser App** — der eigene zweite Mac —, und das ist eine ungleich engere Klasse als „jeder
EventKit-Client". Stünde der Satz unwidersprochen, schlösse er eines Tages die iOS-App mit
einem Argument aus, das nicht trägt.

Die Spannung, die dabei wirklich besteht, ist eine andere und gehört benannt: Eine Karte
kann sich dann bewegen, ohne dass an *diesem* Bildschirm jemand sie gezogen hat. Das Bild
gleicht dem, was der Formwechsel abstellen sollte, die Ursache ist aber legitim — es ist
die eigene Hand, nur woanders. „Bewegung gehört Ereignissen" bleibt damit erfüllt; das
Ereignis war nur ungesehen. Abgewogen und für tragbar befunden am 14.08.2026, weil man
zwei Boards selten gleichzeitig ansieht. Der Umsetzungsstand steht in BACKLOG.md
(„Gerätesynchronisation über iCloud").

Ausdrücklich festgehalten: Der Wechsel löst den Spaltensprung, **nicht den
Notizverlust** — der Notiztext bleibt gemeinsames Territorium, und gegen einen fremden
Schreiber, der ihn überschreibt, hilft nur das Abstellen der Quelle. Immerhin wird er
seither *ganz* verteidigt: Die Halbregel, die einen Notiz-Restore nie in eine
Arbeitsspalte heben durfte, ist mit ihrem Grund entfallen.

### Ein Pfad ist keine Schreiberlaubnis (08.09.2026)

Der eigene Spaltenspeicher aus dem vorigen Abschnitt hat drei Wochen lang **nichts
gespeichert**. Jeder Zug zwischen Backlog, „Als Nächstes" und „In Bearbeitung" war nach
einem Neustart weg; überlebt hat nur „Erledigt", weil das über `isCompleted` in EventKit
läuft und nie durch diese Datei ging.

**Wie es dazu kam.** Der Umzug in einen Group-Container am 14.08.2026 schrieb den Zielort
als `containerURL(forSecurityApplicationGroupIdentifier:) ?? applicationSupport`. Die
Annahme dahinter stand als Kommentar an der Funktion: Ohne das Entitlement
`com.apple.security.application-groups` — das dieser Build bewusst nicht trägt, weil Xcode
dafür ein Provisioning-Profil und damit das Developer Program verlangt — käme `nil` zurück
und der Rückfall griffe. **Die Annahme war falsch.** Die Methode nennt den Pfad
`~/Library/Group Containers/<id>/` unabhängig davon, was in der Signatur steht; erst der
Schreibvorgang wird von der Sandbox abgewiesen. Der `??`-Rückfall konnte deshalb nie
feuern, das Verzeichnis wurde nie angelegt, und `save(to:)` scheiterte bei jedem Zug.

**Warum es niemand gemerkt hat**, ist der eigentlich teure Teil. Es gab genau eine Spur:
eine `os.Logger`-Zeile. Deren Ausgaben sind bei dieser App weder über `log show` noch über
`log stream` auffindbar — das war seit dem 14.08.2026 bekannt und in CLAUDE.md notiert,
aber der Code verließ sich weiter darauf. Ein Fehler, der nur an einen Kanal meldet, den
niemand lesen kann, ist ein stiller Fehler. Dazu kam, dass die App *aussah*, als
funktioniere sie: Der Zug landet sofort, die Karte liegt in der neuen Spalte, das Board
las beim nächsten Start klaglos die alte Datei am alten Ort. Sichtbar war der Defekt nur
für jemanden, der zwischen zwei Starts hinsah.

**Was daraus gebaut wurde** (Verhalten in SPEC.md, „Wo die Datei liegt"):

1. **Gefragt wird nach Schreibbarkeit, nicht nach Existenz.** Der Group-Container wird
   genommen, wenn ein Probeschreiben gelingt — genau die Schritte, die `save(to:)` geht.
   Billiger geht es nicht ehrlich: `isWritableFile(atPath:)` beantwortet POSIX-Rechte, und
   die sagen für einen Group-Container ja, den die Sandbox trotzdem abweist. Die
   Entscheidung selbst ist eine reine Funktion (`ColumnState.chooseStorageDirectory`) und
   getestet; nur die Probe fasst das Dateisystem an.
2. **Der Lesepfad führt keinen Ort, an den nicht geschrieben werden kann.** Von einem
   solchen Ort zu lesen sähe aus, als hätte es geklappt, und verlöre den nächsten Zug
   unbemerkt — dieselbe Fehlerform noch einmal. Der Group-Container braucht dafür keinen
   eigenen Eintrag: Ist er schreibbar, steht er ohnehin an erster Stelle; ist er es nicht,
   hat er nie eine Datei getragen.
3. **Der gewählte Ort wird bei jedem Start vermerkt, nicht erst im Fehlerfall.** Die Frage,
   die drei Wochen offen blieb, war nicht „ist ein Schreibvorgang gescheitert", sondern
   „wohin schreibt dieser Build überhaupt". Ein Vermerk, der erst beim Fehler entsteht,
   beantwortet sie nicht. Er geht nach `UserDefaults` und ist mit `plutil -p` direkt aus
   der Container-plist lesbar — der einzige Diagnosekanal, der bei dieser App
   nachweislich funktioniert. Der Fehlervermerk daneben wird **nur von einem gelungenen
   Schreibvorgang** gelöscht, nie von einem Start: Sonst sähe ein Board, das bei jedem Zug
   scheitert, für jeden sauber aus, der ohne Kartenzug beendet.

**Nachtrag 09.09.2026, gemessen: Die Probe antwortet je nach Prozess verschieden.** In
der sandboxed App wird sie sofort abgewiesen — deshalb steht dort Application Support. Im
Testbundle, das **nicht** sandboxed ist, ist derselbe Schreibversuch *erlaubt*: Er legt
einen echten Group-Container unter `~/Library/Group Containers` an, und der Lauf, in dem
containermanagerd ihn erzeugte, dauerte **180 Sekunden**, während die übrige Testreihe
drei braucht. Das ist keine Schwäche der Regel, sondern eine des ersten Tests dazu, der
sie gegen die echte Maschine laufen ließ. Er arbeitet seither gegen einen `FileManager`,
der beide Antworten stellt; die Reihe braucht wieder unter einer Sekunde. Die Lehre ist
allgemeiner als der Fall: **Eine Probe, die etwas anlegt, ist in einem Test kein
Messinstrument, sondern ein Eingriff** — und der Testprozess hat andere Rechte als die
App, über die er urteilt.

**Was ausdrücklich nicht gebaut wurde:** kein Dialog. Die Begründung von 14.08.2026 gilt
unverändert — wer eine Karte gezogen hat, bekommt keine Meldung über den Speicher der App
vor die Nase. Neu ist nicht die Lautstärke gegenüber dem Nutzer, sondern dass überhaupt
ein Nachweis existiert, den ein Mensch ohne Debugger finden kann.

**Die allgemeine Lehre**, über diesen Bug hinaus: Ein Feature ist nicht fertig, wenn es
baut und die Tests grün sind — CLAUDE.md sagt das seit dem 14.08.2026, und derselbe Umzug
hat es zweimal bewiesen. Hier fehlte genau die Prüfung, die dort verlangt wird: nach dem
Lauf nachsehen, ob etwas dasteht. Die Zeile „Lese-/Kopiermechanik gebaut" in BACKLOG.md
(Phase A) war drei Wochen lang wahr und trotzdem wertlos.

### Manche Listen geben nichts ab — und niemand sagt vorher, welche (09.09.2026)

Der Karten-Editor lässt die Liste einer Karte ändern. Auf zwei von sechs Listen des
Testkontos schlug das fehl, mit einer rohen Systemmeldung: „com.apple.reminderkit-Fehler −3002".

**Es ist keine Fehlfunktion dieser App.** Derselbe Zug, aus einem eigenen
Kommandozeilenwerkzeug mit eigenem `EKEventStore`, wird genauso abgewiesen. Der
Klartext hinter der Zahl lautet „Moving between lists is unsupported in this account". Die Sperre hängt
an der **Liste**, nicht am Paar und nicht am Konto: Eine gesperrte Liste verweigert in
beide Richtungen gegen jede andere, die übrigen vier verschieben untereinander klaglos.

**Vorher fragen kann man nicht.** `EKCalendar` deklariert 36 Objective-C-Eigenschaften —
zwischen einer sperrenden und einer freien Liste unterscheidet sich **keine einzige**;
`allowsContentModifications`, `immutable`, `subscribed` und `type` lesen sich identisch.
Auch die private Brücke dahinter (`backingObject`, ein `EKFrozenReminderCalendar`) trägt
fünfzehn weitere Eigenschaften und darunter nichts zu Freigabe oder Eigentümerschaft.
Dieser Zustand liegt in ReminderKit, das nur private API erreicht — und private API ist
eine abgelehnte App-Store-Einreichung (RELEASE.md). Das Werkzeug `remctl`, das private
API ausdrücklich nutzt, kommt zu demselben Schluss und hält es in seiner Dokumentation
so fest: erst der normale Weg, und wenn eine „pure move is rejected by a list/container boundary", dann ein Ersatz.

**Der Ersatz wurde geprüft und verworfen.** Kopieren-und-Löschen kommt durch — in allen
drei gesperrten Kombinationen gemessen, und Titel, Notizen, URL, Priorität, Fälligkeit
samt Zeitzone, Erinnerungen und Wiederholungsregel kommen mit. Es ist aber **kein
Verschieben, sondern ein Nachbau**, und der kostet drei Dinge, die diese App braucht:

1. **Das Erfassungsdatum.** Gemessen: Die Kopie trägt „jetzt".
   `RecurringSeriesMatch` erkennt daran — und nur daran, auf die Mikrosekunde und
   ausdrücklich ohne Toleranz — welcher erledigte Durchgang zu welcher Serie gehört.
   Das Statistikfenster misst daran die Durchlaufzeit, das Backlog sortiert danach.
2. **Was EventKit nicht kennt:** Unterpunkte, Anhänge, Ort-Auslöser, Zuweisungen in
   geteilten Listen. Nicht lesbar, also nicht übertragbar.
3. **Die Identität.** Ein Ersatz mit neuer ID ist für ein CLI vertretbar — `remctl`
   gibt dazu eine `oldId` zurück. Für ein Board, dessen Spalten, Korrektur-Buch und
   Undo an dieser ID hängen, ist es eine stille Kette von Folgefehlern.

Ein Kompromiss, den der Nutzer erst hinterher bemerkt, ist keiner. Die Regel lautet
deshalb: **Der Versuch bleibt der Versuch, und das Ergebnis wird benannt** — nicht als
Versagen dieser App, sondern als das, was es ist. Was gebaut wurde, steht in SPEC.md
(„Die Liste einer Karte").

**Ein Nebenbefund, der die Meldung erst ehrlich macht:** Ein abgewiesenes `save` rollt
den *ganzen* Reminder zurück, nicht nur die Liste. Wer im selben Zug den Titel ändert
und die Liste, verlor beides. Deshalb wird alles außer der Liste noch einmal
geschrieben — dieselbe Zusage, die `isReadOnly` eine Zeile weiter oben im Editor macht:
Getipptes geht nie für eine Tatsache verloren, die der Nutzer nicht kennen konnte.

### Das Board ist einer von mehreren Schreibern (10.08.2026)

Aus dem Datenmodell folgt eine Eigenschaft, die lange unausgesprochen blieb: **Backlog ist
als *Abwesenheit* eines Tags definiert.** Eine Karte ins Backlog zu ziehen heißt also nicht
schreiben, sondern löschen — und Löschen ist die schwächste Operation, die es in einem
verteilten System gibt. Ein fremder Client mit altem Stand weiß nichts davon; er behauptet
seinen Stand, und der gewinnt. Im Modell gab es nichts, was eine getroffene Entscheidung
gegen einen überholten Zustand verteidigt.

Gemessen an einem echten Fall (10.08.2026): Ein Kalender-Client mit eigener Datenbank schob
alle 19 bis 55 Minuten eine veraltete Kopie von Datensätzen zurück — sechs Datensätze in
dreißig Stunden, nur einer davon wiederkehrend; die übrigen fielen nur deshalb nicht auf,
weil ein zurückgeschriebener Tag auf einer *erledigten* Erinnerung nichts Sichtbares
ändert. Ein ins Backlog gezogenes Ticket stand danach wieder in „Als Nächstes", und die
Tag-Hygiene schrieb dieselben vier erledigten Erinnerungen dreimal in drei Stunden um, ohne
dass ein einziger Schreibvorgang hielt.

**Erste Vermutung war eine selbstgebaute Brücke zwischen Reminders und einer
Hausautomatisierung — geprüft und verworfen:** Die Systemberechtigungen (TCC) zeigten, dass
diese Automatisierung nie Zugriff auf Erinnerungen hatte, konnte den Rückschreiber also gar
nicht ausgelöst haben. Tatsächlicher Verursacher war ein am selben Mac laufender
Kalender-Client mit eigenem Sync. Festgehalten, damit eine spätere Fehlersuche nicht wieder
bei der falschen Anwendung anfängt.

**Geprüft und verworfen:** ein eigener `#backlog`-Tag. Er macht die Abwesenheit zwar zur
Aussage, aber ein Rückschieber überschreibt eine Aussage genauso wie eine Leere — ohne
Gedächtnis sieht die App danach nur den fremden Wert, mit Gedächtnis braucht sie den Tag
nicht. Er hätte nur sichtbaren Text in fremde Notizen geschrieben: Kosten ohne Nutzen.
Backlog bleibt „kein Tag".

**Die Antwort ist stattdessen eine Invariante** über jeden Schreibvorgang, den der Nutzer
nicht angefordert hat: Das Board stellt eine Entscheidung wieder her, wann immer jemand
sie rückgängig macht (Regel und Messung in SPEC.md). Sie ersetzt keinen der bestehenden
Mechanismen, sondern zieht eine Grenze um sie alle.

**Bewusst ohne Kenntnis des Gegenübers.** Die Invariante fragt nie, welches Programm
geschrieben hat — EventKit gibt das nicht her, und eine Liste bekannter Störer wäre die
falsche Bauform: Sie wäre am Tag ihrer Entstehung unvollständig und müsste für jedes neue
Programm nachgepflegt werden. Erkannt wird stattdessen ein Muster, das jeder Rückschieber
erzeugt, egal wer er ist: Ein Wert, den das Board verdrängt hat, steht buchstabengenau
wieder da. Der Preis dieser Allgemeinheit ist, dass auch die eigene Korrektur des Boards
in dieses Muster fällt — was den Takt für den Status-Tag mit jeder Antwort neu beginnen
lässt (in SPEC.md gemessen und beschrieben). Für die Sache, die verteidigt wird, ist das
die richtige Richtung; die Karte steht schneller richtig.

**Ausgeweitet am 10.08.2026 auf vier Felder** (Notizen, Titel, URL, Fälligkeit), nachdem
gemessen war, dass der fremde Schreiber ganze Datensätze zurücksetzt und dabei auch
einmalige, längst erledigte Aufgaben trifft — sichtbar wurde es nur an wiederkehrenden,
weil ein Tag auf einer erledigten Erinnerung nichts bewirkt.

Zwei Spannungen, die dabei bewusst entschieden wurden statt still zu bleiben:

- **„Die App speichert selbst nichts" (Datenmodell) gegen „sie muss neben anderer Software
  funktionieren".** Das Gedächtnis hält jetzt Inhalte von vier Feldern. Es bleibt Evidenz
  und keine Schattenkopie, weil ausschließlich board-eigene Verdrängungen hineinkommen, es
  nach 24 Stunden verfällt, auf 200 Karten gedeckelt ist und nie gerendert wird — die
  Grenze ist damit aber ausgereizt. Wer das nächste Feld aufnehmen will, muss diese
  Abwägung neu führen.
- **Nur eigene Schreibvorgänge, keine bloß beobachteten.** Naheliegend wäre, jede
  beobachtete Änderung zu verteidigen; erwogen, entworfen und verworfen. Auf einem Board,
  auf dem ein fremdes Programm häufiger schreibt als der Mensch, würde die App überwiegend
  dessen alte Werte adoptieren und sie anschließend mit eigener Autorität gegen den
  echten Nutzerwert durchsetzen. Bis 13.08.2026 gab es eine Ausnahme — das Verschwinden
  eines Arbeits-Tags, weil daraus nur die Abwesenheit eines Tags folgen konnte. Sie ist
  mit dem Tag entfallen: Die Spalte ist fremdem Zugriff entzogen, der Notiztext wird
  seither in beide Richtungen verteidigt.

Der Restschaden, der bleibt und nicht wegzukonstruieren ist: Ein bewusster Widerruf auf
einem anderen Gerät erzeugt definitionsgemäß den Vorzustand und ist von einem Rückschieber
bitgleich. Er wird überschrieben. Eine *andere* Änderung zieht den Eintrag dagegen sofort
zurück.

**Koexistenz ist dabei die Grundannahme, nicht der Sonderfall.** Erinnerungen, Fantastical,
eine Automatisierungs-Brücke, Kurzbefehle: Alle dürfen dieselben Datensätze lesen und
schreiben. Eine App, die nur als alleiniger Schreiber funktioniert, wäre für ein System, in
dem Erinnerungen absichtlich allen Programmen offenstehen, kein Produkt. Das Board
verteidigt deshalb genau eine Sache — die Spaltenzuordnung, und die auch nur in Richtung
Backlog. Alles andere, was ein fremdes Programm schreibt, gilt.

**Warum der Nutzer davon nichts erfährt** (Entscheidung vom 10.08.2026): Erwogen war, nach
dem Nachgeben einmalig zu melden, dass eine Liste von außen zurückgeschrieben wird — im
Sinne von „make policies explicit". Verworfen: Das Board ist eine ruhige Dauerfläche, keine
Diagnoseoberfläche. Ein Hinweis über die Mechanik der Spaltenzuordnung wäre genau das
Dauerrauschen, das der Minimalismus ausschließt, und er beschriebe ein Problem, das der
Nutzer im Board ohnehin nicht lösen kann. Die Spaltenlogik bleibt unsichtbar; wo sie an
fremden Schreibern scheitert, zeigt das Board schlicht, was in den Daten steht.

### Ein Durchgang und seine Serie: Identität statt Ähnlichkeit (10.08.2026)

Ein zweiter blinder Fleck desselben Datenmodells: Ein erledigter Durchgang einer
wiederkehrenden Erinnerung trägt in EventKit keine ID, die auf seine Serie zurückweist —
die App muss selbst herleiten, welche laufende Serie zu einem gerade abgehakten Durchgang
gehört. Bis 10.08.2026 riet sie über **Titel und Liste**, und das war in beide Richtungen
falsch: Eine gewöhnliche Aufgabe, die zufällig genauso heißt wie eine Serie, ließ sich nie
aus „Erledigt" zurückholen — die Ablehnung „die Serie ist bereits weitergelaufen" war über
diese Karte schlicht falsch. Und ein Umbenennen der Serie nach dem Erledigen hob den Schutz
komplett auf.

**Geprüft und bestätigt** (iCloud-Scratch-Liste, kalter EventKit-Cache je Messpunkt, damit
kein Ergebnis an einem warmen In-Memory-Stand hängt): Der abgelöste Durchgang trägt das
`creationDate` seiner Serie bitgenau weiter — gemessen über den App-Weg, nach einem
iCloud-Roundtrip und **beim Abhaken auf dem iPhone**, dem einzigen Weg, der den Datensatz
tatsächlich erzeugt, für den diese Regel überhaupt existiert. Eine gewöhnliche, auch
gleichnamige Aufgabe trägt ihr eigenes Anlegedatum. Fünf in einem Commit angelegte
Erinnerungen kamen mit fünf verschiedenen, nur um Mikrosekunden getrennten Anlegedaten
heraus — genug, um das Datum als **Identität** zu behandeln, nicht als bloßes Indiz.

**Geprüft und verworfen:**

- **`calendarItemExternalIdentifier` als Identität** — die abgelöste Kopie bekommt eine
  eigene, und auf rein lokalen Listen ist das Feld ohnehin leer.
- **Ein Toleranzfenster auf das Anlegedatum** — die Mikrosekunden-Messung oben zeigt, dass
  ein Fenster zwei unabhängig angelegte Aufgaben zu Durchgängen derselben Serie erklären
  würde. Verglichen wird deshalb auf Gleichheit, nie auf Nähe.
- **Den Titel als zusätzliche Bedingung behalten** — hätte den Umbenennen-Fall offen
  gelassen und wäre damit strikt schlechter gewesen als das Anlegedatum allein.

Ein vorab festgelegtes Abbruchkriterium stand für den iPhone-Messpunkt bereit: Hätte der
Sync dort ein frisches Anlegedatum vergeben, wäre die Identität gescheitert und ein
Rückfallplan (Titel **und** Liste **und** Anlegedatum-Reihenfolge) hätte greifen müssen. Er
wurde nicht gebraucht — der Sync stempelt beim Abhaken nichts um.

Passt keine oder mehr als eine lebende Serie auf das Anlegedatum, gilt „kein Beweis". Für
das Zurückholen aus „Erledigt" heißt das: Der Zug ist erlaubt — ein sichtbarer, von Hand
aufräumbarer Fehler. Für die stille Tag-Freigabe heißt es das Gegenteil: Der Tag bleibt
stehen (SPEC.md, Bedingung 3 — dort strenger geprüft, weil diese eine Regel eine Karte
bewegt, ohne dass jemand hinsieht). **Akzeptierte Restlücke:** Zwei Serien einer Liste mit
bitgenau demselben Anlegedatum wären nicht unterscheidbar. Gemessen tritt das nicht ein,
und der Ausgang wäre ohnehin die sichere Richtung — kein Beweis, keine Bewegung.

### Ein verbrauchter Tag ist ein Zustand, keine Kante (13.08.2026)

Die Tag-Freigabe war als Kante gebaut: geprüft nur in dem Refresh, der die frische
Completion zum ersten Mal sieht. Eine Kante setzt voraus, dass die App den Übergang
*miterlebt* — und genau das ist auf Daten, die drei andere Systeme gleichzeitig
beschreiben, keine haltbare Annahme. Gemessen am realen Board („Einkaufen",
12.–13.08.2026): Durchgang in der App erledigt, neun Minuten später schob ein
Kalender-Client den alten Stand mit `#next` auf die weitergerollte Serie zurück; die App
sah den sauberen Zwischenzustand nie, die Kante war verbraucht, und der Undo-Zaun
blockierte obendrein jede automatische Korrektur auf der Serien-ID. Die nie gezogene
nächste Runde stand dauerhaft in „Als Nächstes" — eine Karte, die sich aus Nutzersicht
von selbst bewegt hatte. Das verletzt beide oberen Prinzipien zugleich: Bewegung gehört
Ereignissen, und der freie Platz ruft — nicht ein Tag, den niemand vergeben hat.

Die Konsequenz ist ein Formwechsel, kein Patch: **Was aus den Daten jederzeit ableitbar
ist, wird als stehende Bedingung geprüft, nicht als beobachtetes Ereignis.** „Jüngste
Completion nach letztem Pull an diesem Board" ist aus jedem Fetch neu beweisbar — dafür
muss nichts miterlebt worden sein. Der Preis: Das Board muss seine eigenen Pulls dauerhaft
kennen (das Pull-Gedächtnis in SPEC.md) und eine Aktivierungsgrenze ziehen, weil Pulls
von vor dem Formwechsel nie aufgezeichnet wurden. Beides steht mit Stempel-Regeln und
Restlücken in SPEC.md; die Multi-Board-Grenze (Pulls leben auf ihrem Board) ist dort als
akzeptiert dokumentiert.

Aus demselben Vorfall stammt die zweite Änderung: Der Korrektur-Ledger merkt sich je Feld
eine **Kette** der zuletzt verdrängten Werte statt nur des letzten. Der fremde Schreiber
stellt nicht „den vorigen" Stand wieder her, sondern *irgendeinen* alten aus seinem
Cache — mit nur einem gemerkten Wert las der sich als dritter Zustand und entwaffnete
genau die Verteidigung, die er auslösen sollte. Die Kette erweitert nur die Erkennung;
geschrieben wird unverändert allein der jüngste eigene Wert, in den bekannten sicheren
Richtungen. Der Grundsatz „nie beobachtete Übergänge adoptieren" bleibt damit stehen.

### Ein wiederbelebter Durchgang ist keine zweite Aufgabe (11.08.2026)

Das Board hat eine Meinung, die es bisher nur gegen sich selbst durchsetzte: Eine erledigte
Ausführung einer Serie zurück aufs Board zu holen, ist nicht möglich — die Serie ist
weitergelaufen, und was zurückkäme, wäre nicht der alte Durchgang, sondern eine zweite
Karte neben einer Serie, die den nächsten längst trägt. Deshalb lehnt die App den Zug aus
„Erledigt" heraus ab und sagt das auch.

Dieselbe Handlung ist außerhalb ein einziger Klick. Wer in der Erinnerungen-App oder am
iPhone eine versehentlich abgehakte Wiederholung wieder aufhakt, meint „Erledigung
rückgängig" — und bekommt einen Zustand, den er nie wollte und meist nicht bemerkt.
Gemessen (11.08.2026, Scratch-Liste): Das Wiederaufhaken ist die *einzige* Operation, die
einen offenen abgelösten Datensatz erzeugt. Umbenennen, Fälligkeit verschieben und das
Erledigen selbst erzeugen keinen.

**Die Entscheidung: Das Board zeichnet ihn nicht.** Ein Urteil, das die App gegen sich
selbst fällt, muss auch dann gelten, wenn jemand anderes gehandelt hat — sonst verbietet
sie sich, was sie im nächsten Moment darstellt.

**Das weicht bewusst vom Grundsatz ab, dass das Board zeigt, was in den Daten steht.** Die
Abweichung ist eng und begründet: Es wird nichts *versteckt*, was eine Entscheidung wäre —
die Aufgabe ist auf dem Board vorhanden, nämlich als die Serie, die sie hervorgebracht hat.
Verborgen wird ein Duplikat, das aus einer Handlung entstand, die ihr Ziel nicht erreichen
konnte. Der Datensatz selbst bleibt unberührt in Reminders sichtbar und bearbeitbar; wird
die Serie gelöscht, ist er wieder eine gewöhnliche Aufgabe und erscheint sofort.

**Geprüft und verworfen:**

- **Den Zustand im Karten-Editor benennen** („Abgeschlossener Durchgang — die Serie läuft
  weiter"). Erst favorisiert, dann auf Nutzerentscheidung verworfen: Der Nutzer soll von
  der Mechanik hinter den Spalten nichts mitbekommen — dieselbe Linie wie beim Verzicht auf
  einen Hinweis über fremde Schreiber. Ein Satz, der ein Datenmodell erklärt, ist auf
  dieser Fläche Rauschen, auch wenn er nur beim Öffnen erscheint.
- **Ein Zeichen auf der Karte.** Dauerhaftes Abzeichen auf der Inhaltsebene, gegen
  „kein Dauer-Badge" und gegen die abgeschaffte Karten-Tooltip-Regel.
- **Den Durchgang automatisch wieder abhaken.** Das repariert die Daten statt nur die
  Ansicht — und fasst damit den Erledigt-Status an, das eine Feld, das der
  `CorrectionLedger` bewusst *nicht* schützt, weil ein Fehlalarm dort einen echten
  Abschluss kostet. Eine Ansicht, die zu viel verbirgt, kostet einen Blick in Reminders;
  ein Schreibvorgang, der zu viel abhakt, kostet Arbeit.
- **Zusätzlich auf den Titel prüfen.** Wäre eine zweite Wahrheit neben dem Anlegedatum und
  brächte genau die Fehler zurück, die der Umstieg auf die Identität beseitigt hat.

## Finden: ein Bedienelement statt drei

> Gebaut (Lupe in der Toolbar, ⌘F); der verbindliche Stand steht in SPEC.md, „Finden".
> Geplant war als vierter Filter die verantwortliche Person; gebaut wurde stattdessen ein
> Listen-Filter, weil `attendees` nur in geteilten iCloud-Listen Daten liefert (BACKLOG.md,
> „Filter").

**Ausgangsproblem:** Suche, Dringkeit und Fälligkeit sind für den Nutzer *eine* Aufgabe
(„finde ein Ticket"), stehen im Chrome aber als getrennte Elemente. Heute sind das zwei
Filtermenüs; mit einer Suche wären es drei. Genau die falsche Richtung für ein Board, das
den ganzen Tag ruhig dastehen soll.

**Leitsatz, der die Lösung bestimmt:** Minimalismus heißt nicht, Bedienelemente zu
*verstecken*, sondern *weniger* davon zu haben. Verstecken kostet Auffindbarkeit und spart
nichts — die Funktion existiert ja weiter, sie ist nur schwerer zu finden. Zusammenlegen
spart wirklich.

**Empfehlung: ein einziges „Finden"-Element, das alle drei Funktionen enthält.**

| Zustand | Was im Chrome zu sehen ist |
|---|---|
| **Ruhe** (der Normalfall) | Ein Lupensymbol. Sonst nichts. Das ist *weniger* Chrome als heute, nicht mehr. |
| **Aktiv** (Klick oder ⌘F) | Das Feld wächst auf; Dringlichkeit und Fälligkeit liegen als Tokens/Scopes **im selben Feld** (`searchable(text:tokens:)` bzw. `.searchScopes`). Alles zum Finden an einem Ort. |
| **Gefiltert** | Das eingeklappte Symbol trägt den Zustand: eingefärbt, mit Anzahl aktiver Einschränkungen. |

Der dritte Zustand ist die **Sicherheitsbedingung, nicht Deko**: Ein Board darf niemals
gefiltert sein, ohne dass man das sieht. Sonst fehlen Karten und man sucht den Fehler in
den Daten statt im Filter. Verstecken ohne diese Rückmeldung wäre der eigentliche
Designfehler.

Damit sinkt das Dauer-Chrome auf **zwei Elemente**: Lupe (finden) und
Erinnerungen-Knopf (anlegen) — zwei klar getrennte Funktionen, keine Sammlung von Reglern.

**Verhalten der Suche selbst:**

- Sie ist ein Filter wie die anderen: wirkt gleichzeitig auf **alle vier Spalten** und
  verkleinert nur, was sichtbar ist. Keine Trefferliste, kein Sprung, keine eigene Ansicht —
  das Board bleibt das Board und schrumpft zusammen.
- **Durchsucht** werden Titel und Notizen, ohne Groß-/Kleinschreibung und ohne Diakritika
  (`localizedStandardContains`) — dieselbe Nachsicht wie die Reminders-App. Der
  Status-Hashtag wurde bis 13.08.2026 vor dem Vergleich entfernt, sonst hätte
  „bearbeitung" schlagartig eine ganze Spalte getroffen. Seit die App keine Tags mehr
  schreibt, ist jedes Wort in der Notiz gewöhnlicher, findbarer Text.
- **Kein Suchverlauf, keine Vorschläge, kein Index** — wäre sonst der einzige Ort, an dem
  die App etwas über den Nutzer speichert, und widerspräche „lokal, speichert selbst
  nichts". Die Suche existiert nur, solange etwas im Feld steht.
- **Leeres Feld = kein Filter**, wie „Alle" bei den beiden anderen.

**Bewusst verworfen:**

- *Chrome bei Hover einblenden* — löst zwar „ich will die Knöpfe nicht sehen", aber
  Elemente, die beim Mausweg erscheinen und verschwinden, sind auf einem Board mit
  Drag & Drop unruhig, aus zwei Metern Entfernung unsichtbar und schlecht auffindbar. Ein
  ruhendes Symbol ist stiller als bewegliche Teile.
- *Nur Tastenkürzel, gar kein sichtbares Element* — maximal minimal, aber für Filter, die
  man selten braucht und deshalb vergisst, nicht auffindbar genug.
- *Eigene Filterleiste unter der Toolbar* — dauerhafte Fläche für eine gelegentliche
  Funktion; genau das Gegenteil des Ziels.

**Spaltenzähler unter einem Filter (02.10.2026, Nutzer):** Bis dahin zeigten alle vier
Zähler die *sichtbare* Menge — mit WIP-Limit also z. B. `1 / 3`, obwohl real vier Karten
in Bearbeitung waren —, und der eingefärbte Zustand am Finden-Symbol war die einzige
Antwort darauf. Entschieden: Eine Spalte **mit Limit** zählt immer die ganze Spalte. Das
Limit im Zähler ist eine Regel („make policies explicit"), und eine Regel, deren Zahl ein
Filter verändert, sagt etwas Falsches; der WIP-Dialog zählte ohnehin schon so. Backlog und
Erledigt tragen keine Regel und nennen weiter das Sichtbare. Verworfen: alle vier immer
voll zählen (Backlog „40" über zwei Treffern) und so lassen.

## Motivation (leichtgewichtige Gamification)

**Psychologie, etablierte Produktivitätstechniken und Minimalismus werden bewusst und
positiv genutzt** — sowohl um die tatsächliche Produktivität beim Arbeiten mit dem Board zu
steigern, als auch um die Nutzung der App selbst angenehm und selbstverständlich zu machen.
Leitplanke dabei ist immer „belohnen, nie bestrafen": Mechanismen laden ein, sie schränken
nicht ein und beschämen nicht. Minimalismus ist in diesem Sinn nicht nur Ästhetik, sondern
selbst ein Produktivitäts-Hebel — weniger visuelles Rauschen senkt die Schwelle, die App
überhaupt regelmäßig zu öffnen, passend zum Anspruch, dauerhaft geöffnet zu bleiben.

Damit die App nicht nur ein reines Produktivitäts-Werkzeug ist, zwei bewusst kleine,
technisch günstige Zusätze — ausdrücklich **keine** Punkte/Levels/Bestenlisten und kein
Abzeichen-Regal, das würde für ein Einzelnutzer-Ambient-Board zu viel Komplexität ohne echten
Mehrwert bedeuten (zur einen bewussten Ausnahme siehe „Statistik-Fenster" weiter unten):

- **Streak-Zähler:** z. B. „🔥 5 Tage in Folge" in der Symbolleiste. Wird rein lesend aus dem
  bereits vorhandenen `completionDate` aller erledigten Erinnerungen berechnet (an wie vielen
  aufeinanderfolgenden Tagen wurde mindestens eine Karte erledigt) — keine neuen Felder, keine
  neuen Schreibzugriffe.
- ~~**Täglich wechselnder, motivierender Satz**~~ — ursprünglich hier als zweiter
  Motivationsbaustein geplant (~20 lokale Sätze, Auswahl nach Kalendertag). **Verworfen**,
  siehe BACKLOG.md „Explizit abgelehnt" und SPEC.md, Abschnitt Motivation: Ein fest
  stehender Satz auf einem Board, das den ganzen Tag offen liegt, liest sich nach zwei
  Tagen wie Bannerwerbung und kostet trotzdem dauerhaft Fläche.

- **Statistik-Fenster:** hinter der Flamme in der Toolbar, zwei Reiter („Jetzt" /
  „Rückblick"), rein lesend aus denselben `completionDate`-Werten plus dem Listennamen der
  erledigten Erinnerung. Enthält neben Streak und Tagesfortschritt die Personal-Kanban-Sicht
  auf das eigene System: aktuelle Auslastung („In Bearbeitung" gegen das eigene WIP-Limit)
  und eine „Bis fertig"-Schätzung nach Little's Law (Auslastung ÷ Tempo). Bewusst als
  *Schätzung* beschriftet — der Wert steigt, sobald mehr gleichzeitig begonnen wird, und
  genau das ist die Aussage eines WIP-Limits. Im Rückblick stehen seit Juli 2026 zusätzlich
  die beiden Flusskennzahlen, aus denen diese Schätzung besteht — **Durchsatz** („Pro
  Woche") und **Durchlaufzeit** (Median erfasst→erledigt, nur einmalige Aufgaben, nur die
  letzten 30 Tage: über die ganze Historie gemessen dominieren Backlog-Altlasten den Wert,
  und eine dauerhaft riesige Zahl wäre eine stehende Anklage; gefenstert beschreibt die
  Zahl das aktuelle Verhalten und verbessert sich mit ihm). Mit allen drei
  Little's-Law-Größen im Fenster ist die Schätzung nachrechenbar statt Orakel.
  **Die eine bewusste Ausnahme von der Abzeichen-Regel:** ein Meilenstein-Hinweis bei runden
  Zahlen (50/100/250/…) — aber nur, wenn die Schwelle in den letzten sieben Tagen
  überschritten wurde. Er wird jedes Mal neu aus der Historie abgeleitet, nichts wird
  gespeichert, und er verschwindet von selbst wieder. Ein Abzeichen, das monatelang steht,
  ist kein Moment mehr, sondern Mobiliar.

**Weitere, an anderer Stelle bereits ausgearbeitete Anwendungen desselben Grundsatzes:**

- **Sensorik & Belohnungsmomente:** Trackpad-Haptik bei jedem echten Spaltenwechsel
  (beim Erledigen eine Stufe kräftiger), Settle-Moment beim Erledigen (Karte legt sich ab,
  ein kurzer Atemzug, dann zieht sich der Durchstrich sichtbar über den Titel — der Stift,
  der abhakt; ersetzte im Juli 2026 einen grünen Schimmer samt Squish, die als Farbfläche
  über dem Papier bzw. Lärm vor der Geste der Kartenregel widersprachen) und ein kurzes,
  farbloses Wackeln mit Größen-Pop plus
  Haptik-Doppeltick beim Pull nach „In Bearbeitung" (die Karte „zappelt vor Tatendrang") —
  Anfangen ist spürbar, die Abschlussgeste bleibt dem Fertigwerden vorbehalten. Dazu ein
  leiser, eigener Erledigt-Klang (aufsteigende Quinte — Aufsteigen sagt „geschafft";
  bewusst kein Systemklang, die dienen in macOS als Warntöne; abschaltbar in den
  Einstellungen), ein kleines Nicken der
  Toolbar-Flamme bei jeder erledigten Aufgabe, die sich mit dem Tagesfortschritt füllende
  Streak-Flamme (Goal-Gradient-Effekt), Tages-/Wochenfortschritt im Statistik-Fenster
  (Endowed Progress/Progress Principle). Leitplanke: Belohnungen bleiben klein und sicher —
  keine Fanfare, keine Eskalation; eine große Belohnung ließe die hundertste Erledigung
  kleiner wirken als die erste.
- **Grenze, die sich daraus ergibt:** Bewegung gehört Dingen, die *gerade passiert sind* —
  nie einer stehenden Einladung. Eine Dauer-Animation wird binnen Tagen weggefiltert und
  entwertet dabei die Momente, die sich Aufmerksamkeit verdient haben. Deshalb wurde das
  pulsierende Pull-Signal nach dem Praxistest wieder entfernt: Kanbans Pull-Signal ist der
  freie Platz auf dem Board selbst, kein Effekt darüber.
- **WIP-Limits:** bewusste, aber vorsichtig eingehegte Anwendung von
  Selbstverpflichtungs-Psychologie — **Reibung statt Verbot**. Das Board blockt eine
  Überschreitung nie (das wäre Bestrafung und würde dem „belohnen, nie bestrafen"-Grundsatz
  widersprechen), sondern lässt die Karte landen und stellt *danach* genau eine Frage
  („Weniger gleichzeitig, mehr fertig", Knöpfe „Erst abschließen" / „Passt schon"), deren bequemste Antworten
  — Return und Escape — das Limit respektieren. Die Farbe des Limits ist Teal, nicht das
  ursprünglich gedachte Amber: Amber liegt zu nah an der Dringlichkeitsfarbe, und ein
  volles Limit ist kein Alarm. Überschreiten bleibt ein bewusster Klick,
  kein Kampf. Das Limit läuft sichtbar im Spaltenzähler mit („make policies explicit"),
  und nur „In Bearbeitung" fragt nach: Kanban begrenzt begonnene Arbeit, nicht Planung.

## Design-Anspruch

Da die App dauerhaft geöffnet auf einem Bildschirm sichtbar ist, hat die Optik hohe Priorität —
sie soll wie eine hochwertige, native Apple-App wirken, nicht wie ein funktionales Werkzeug.

**Stimmungs-/Vibe-Referenz:** die "Minimal Desk Setup"-Szene (z. B. r/desksetup, minimalistische
Produktivitäts-Content-Creator) — reduzierte Flächen, ruhige/neutrale Farbgebung, wenige aber
bewusst platzierte Elemente, kein visuelles Rauschen. Die App soll sich anfühlen, als würde sie
selbstverständlich in ein so kuratiertes, aufgeräumtes Setup gehören: ein ruhiges, fast
gegenständliches Objekt auf dem Screen statt "Software", die auffällt. Produktivität wird dabei
nicht laut/motivierend inszeniert, sondern über Reduktion und Klarheit vermittelt. Das ist eine
Richtungsvorgabe/Orientierung für Optik und Ton, keine harte Spezifikation.

**Kanban als Gestaltungsmaßstab, nicht nur als Datenmodell:** Personal Kanban prägt nicht
nur, *was* die App speichert (Spalten, Status), sondern soll bei jeder Design-Entscheidung
mitgedacht werden — als eine der Fragen, an denen sich Gestaltung orientiert, neben Liquid
Glass und Minimalismus. Wo eine Kanban-Praxis (WIP-Limits, Pull-Prinzip, explizite
Prozessregeln, Sichtbarkeit von Arbeit) eine Gestaltungsfrage berührt, hat sie Gewicht bei der
Entscheidung — nicht nur dort, wo sie ohnehin schon Feature ist. Die Hover-Tipps weiter unten
sind ein konkretes Beispiel dieser Haltung, kein Sonderfall.

Konkrete Prinzipien, abgeleitet aus dieser Stimmung:

- Liquid Glass bleibt der Bedienoberfläche vorbehalten — Fensterrücken, Toolbar, Popover.
  Die Inhaltsebene ist bewusst kein Glas: Spalten sind eingelassene Mulden, Karten sind
  deckendes Papier. Tiefe entsteht durch Fläche, Kontur und Schatten, nicht durch
  gestapelte Unschärfe. Der Grund ist gemessen, nicht ästhetisch: durchscheinende Karten
  koppeln ihre Helligkeit an das Wallpaper und kehren dadurch die Tiefenordnung um
  (Karten wirken dunkler als die Mulde, in der sie liegen). Das ist zugleich Apples
  eigenes Liquid-Glass-Modell — Glas ist Chrome, nie Inhalt. (Eine eng gefasste Ausnahme
  seit 01.10.2026: der durchscheinende Größen-Reiter an der Kartenkante, siehe
  „T-Shirt-Größen".)
- **Immer-aktiv: das Board sieht fokussiert aus, auch ohne Fokus.** macOS lässt
  inaktive Fenster bewusst zurücktreten — vibrierendes Glas graut aus, Materialien
  flachen ab, `.secondary`-Text hellt auf. Dieses Verhalten ist für Fenster gedacht,
  in denen man *arbeitet* und die zurückweichen sollen, während man woanders hinsieht.
  Dieses Board ist das Gegenteil: Es steht dauerhaft offen auf einem Zweitschirm, ist
  also fast immer inaktiv, und soll trotzdem durchgehend gleich aussehen — dem
  Fensterzustand zu folgen würde das Glas, für das die App benannt ist, nur in den
  seltenen Fokus-Momenten zeigen. Deshalb wird die gesamte App an ihr aktives
  Erscheinungsbild gepinnt: Fensterrücken, Tooltip und Empty-Notice sind allesamt
  `HUDGlassMaterial` mit `state = .active` (siehe `ContentView.WindowGlass`,
  `HUDGlassMaterial`). Der „+"-Knopf zum Anlegen einer Karte lief zunächst über SwiftUIs
  natives `.glassEffect` (mehr Vibrancy, das „+" ins Glas komponiert) — aber genau dieses
  native Glas folgt dem Fensterzustand und lässt sich **nicht** pinnen (auch ein
  gesetztes `controlActiveState = .key` wirkt darauf nicht): beim Fokusverlust hellten
  Scheibe und Glyph auf und der Knopf war als einziges Element in den Hintergrund
  getreten, während ringsum nichts sich rührte. Deshalb nutzt auch er jetzt dasselbe
  gepinnte `HUDGlassMaterial` wie der Rest der App. **Regel dahinter: Kein Element tritt
  zurück, nur weil das Fenster den Fokus verliert.** Neue Glasflächen sind entsprechend
  über `HUDGlassMaterial` (`state = .active`) zu bauen, nicht über native
  `.glassEffect`-Controls, solange Apple dafür keinen Aktivzustand-Pin anbietet.
  **Grenze der Regel (12.09.2026):** Sie gilt Dauerflächen — Flächen, die stehen, während
  man woanders arbeitet. Das Menüleisten-Panel ist keine: Es existiert nur, solange man
  es bedient, und ist dann Key-Fenster. Deshalb trägt es das native Liquid Glass
  (`NSGlassEffectView`), samt Hover und Ablegeziel als Glasschichten — gemessen mit
  einer anderen App im Vordergrund: Refraktion und Lichtsaum bleiben. Das klassische
  Vibrancy-Material dort war eine graue Scheibe; die Regel hätte das Panel um genau das
  gebracht, wofür die App benannt ist.
  **Die Einstellungen haben ihre eigene Farbe (14.09.2026).** Das Einstellungsfenster
  ist eine Dauerfläche im Sinn der Regel, und es wechselte seine Farbe beim Tab-Wechsel:
  SwiftUI tönt ein Einstellungsfenster auf macOS 26 nach dem, was hinter ihm liegt, und
  das Fenster ändert mit dem Tab seine Höhe — also sah es hinter jedem Tab etwas anderes.
  Gemessen: Toolbar 39/38/32 auf „Allgemein", 47/36/34 auf „Listen", ein dritter Wert
  ohne Fenster dahinter. Der Verursacher war nicht das erwartete Vibrancy-Material — die
  `NSVisualEffectView`s des Fensters sind alle „within window", und sie auszublenden
  änderte keinen Pixel —, sondern `CAChameleonLayer`s, die SwiftUI unter seine
  Hosting-View legt und die ihre Farbe von hinter dem Fenster abgreifen. Sie werden
  ausgeblendet (nach Klassennamen, pro Layout-Durchlauf, weil jeder Tab eigene
  mitbringt); übrig bleibt das systemeigene `windowBackgroundColor`. Verworfen:
  `containerBackground(_:for: .window)` (erreicht die Layer nicht, gemessen ohne
  Wirkung), die Effektansichten umzufärben (kein Verursacher) und eine feste
  Fensterhöhe für beide Tabs (hätte die Tönung nur eingefroren, nicht die Ursache
  beseitigt, und „Listen" stünde halb leer — gegen „Fenster wachsen mit ihrem Inhalt").
  Nebenbefund derselben Messung: `windowBackgroundColor` ist auf macOS 26 im hellen
  Erscheinungsbild reines Weiß, im dunklen 30/30/30 — das Weiß ist Systemfarbe, kein
  Fehler.
- Sauberes Typografie- und Abstandssystem nach Apple HIG (SF Pro, klare Hierarchie)
- Dezente Bewegung: sanfte Animationen beim Spaltenwechsel (Drag & Drop), beim
  Live-Update aus Reminders (z. B. Karte erscheint/verschwindet mit Fade/Slide)
- Automatische Unterstützung von Light/Dark Mode und System-Akzentfarbe
- Dringlichkeit/Fälligkeit dezent über Farbe/SF Symbols statt aufdringlicher Badges
- **Beispiel Pull-Signal am freien Platz:** Ist „In Bearbeitung" leer und liegt anderswo
  offene Arbeit, zeigt die Spalte einen kartengroßen, gestrichelten Platzhalter mit einer
  Zeile („Frei für die nächste Aufgabe"). Das Signal sitzt bewusst an der **leeren Stelle**,
  nicht an einer Karte: So wird kein Ticket zum Favoriten erklärt, und es entspricht dem
  Pull-Prinzip, bei dem am physischen Board immer der freie Platz ruft. Statisch, ohne Farbe,
  ohne Bewegung — es verschwindet in dem Moment, in dem gezogen wurde. Ersetzt das frühere
  pulsierende Leuchten an der obersten „Als Nächstes"-Karte, das eine Karte bevorzugte,
  dauerhaft animiert war und mit der Interaktionsfarbe kollidierte.
  **Regel dahinter: höchstens eine Einladung auf dem Board, und nur dort, wo Nichtstun
  etwas kostet.** Ein leeres „Als Nächstes" bekommt deshalb bewusst *keinen* Platzhalter —
  nicht vorgeplant zu haben ist unproblematisch, solange etwas in Arbeit ist. Zwei
  Platzhalter nebeneinander würden das Board wie ein auszufüllendes Formular wirken lassen
  (besonders beim ersten Start, wenn alles im Backlog liegt) und die Aufforderung mehrdeutig
  machen. Backlog und Erledigt schweigen leer ohnehin — „In Bearbeitung" ist die begründete
  Ausnahme, nicht „Als Nächstes" die vergessene.
  **Abgelöst am 27.07.2026, Spannung benannt am 02.10.2026 (Nutzer):** Seither trägt *jede*
  leere Spalte ihren Umriss mit einem Satz (SPEC.md, „Leere Spalte") — eine Spalte, die
  leer gar nichts sagt, las sich als Darstellungsfehler. Auf einem frischen Board, auf dem
  alles im Backlog liegt, stehen damit drei Sätze nebeneinander; genau das Bild, vor dem
  der Absatz oben warnt. Abgewogen bei der Design-Abnahme gegen „nur die erste leere
  Spalte in Flussrichtung spricht" und gegen „Umrisse überall, Satz nur in einer".
  Entschieden für den Bestand: Im Alltag ist selten mehr als eine Spalte leer, und die
  vier Sätze sind als Folge gebaut, die den Fluss erklärt. Die Regel heißt seither genauer:
  **Eine Einladung steht nur im leeren Platz einer Spalte — nie auf einer Karte, nie im
  Chrome — und nur, wo Nichtstun etwas kostet.**
- **Beispiel Hover-Tipps:** An Stellen, wo die App bereits eine stille Kanban-Regel *hat*,
  aber nirgends *erklärt* (z. B. ein WIP-Limit, das Pull-Prinzip im Backlog, der Unterschied
  zwischen Zusage-Warteschlange und Ablage), trägt das jeweilige UI-Element einen kurzen
  Hover-Tooltip — ein Fragment, kein ganzer Satz, keine separate Anleitung. Wissen entsteht
  im Moment der Berührung, nicht über Onboarding.
  **Wichtige Abgrenzung (Entscheidung Juli 2026):** Das gilt nur für das *Chrome*
  (Spaltenkopf, Bedienelemente), das Regeln erklärt — **nie für die Karten selbst**.
  Tooltips, die auf jedem berührten Ticket Zusatzinfos aufspringen lassen, wurden
  ausprobiert und als Dauerrauschen wieder entfernt, siehe BACKLOG.md („Explizit
  abgelehnt"). Dieselbe Entscheidung gilt für Tastaturfokus auf Karten.

**Warum das zur bestehenden Philosophie passt, nicht nur zusätzlich dazu:** Ein
Tooltip — auf dem Board das eigene Glas-Tooltip (`BoardTooltip`), an der Symbolleiste das
native `.help(...)` — bleibt unsichtbar bis zum Hover (Minimalismus: kein Dauertext, kein neues Element, keine
Onboarding-Fläche), ist rein statischer, in der App gebündelter Text
(lokal/offline: keine Server-Anfrage, keine Analyse,
welche Tipps gelesen werden), und fügt sich als natives Systemverhalten unauffällig
in bestehende Mac-Konventionen ein (Verhalten wie ein System-Tooltip; warum das Board
trotzdem ein eigenes zeichnet, steht in `BoardTooltip.swift`). Konkret
angewendet z. B. am Spaltenkopf, dessen Tooltip das WIP-Limit erklärt.

### Abgleich mit Apples Web-Design (23.12.2026)

Auf Wunsch des Nutzers gegen das „Apple"-DESIGN.md von getdesign.md geprüft. Das Dokument
beschreibt **apple.com** — eine Marketing-Website aus bildschirmfüllenden Produktkacheln —,
nicht die Gestaltung von Mac-Apps. Es ist deshalb Prüfstein, nicht Vorlage: Übernommen
wird, was auf einem Board trägt, das den ganzen Tag offen steht; die Datei selbst liegt
nicht im Projekt, die Tokens bleiben in `DesignSystem.swift`.

**Geändert:**

- **Titel in Backlog und Erledigt: regular statt medium.** Apples Leiter kennt kein
  Gewicht 500 (300/400/600/700); auch die Textstile von macOS setzen Inhalt regular und
  Betonung halbfett. Am Bildschirm war der eine Schritt medium → semibold nicht zu lesen:
  13 Backlog-Zeilen standen so schwer wie die zwei Karten in Arbeit, die Ablage übertönte
  die Arbeit. Jetzt führen die Arbeitsspalten (Prinzip 3: WIP ist, worum es geht), die
  Ablage liest sich als Liste (Prinzip 1). Größe und Farbe bleiben, der Titel wechselt
  beim Verschieben weiter nur sein Gewicht. Medium bleibt, wo es einzeln begründet ist:
  Buchstabe des Größen-Reiters (gemessen 01.10.2026), Falz-Zeile, Tooltip-Kopf.
- **Schatten der geöffneten Karte als Token** (`Board.openCardShadow`). Der Wert stand
  inline — und ist zufällig genau Apples einziger Schatten (22 % Schwarz, Radius 30): der
  für das eine Ding, das vor der Fläche gehalten wird. Keine sichtbare Änderung.

- **Balken der letzten 30 Tage flach statt mit Verlauf** (24.12.2026, zweiter Durchgang
  über Statistik, Finden und geöffnete Karte). Apple führt keinen einzigen dekorativen
  Verlauf. An der Flamme ist der Verlauf ein Zustand (Tagesziel erreicht) und bleibt; an
  dreißig Balken war er nur Schattierung und ließ ihre Oberkante gegen die Mulde
  verblassen. Flach lesen sich die Höhen klarer, und so zeichnet das System seine
  eigenen Diagramme.

**Deckt sich bereits, nichts zu tun:** eine Interaktionsfarbe (hier die Akzentfarbe des
Systems statt eines festen Blaus); Tiefe über Flächenwechsel und Haarlinie (Kartenkontur
10 % gegen Apples 8 %); Papierweiß und das Off-White erledigter Karten (0,97 ≈ `#f5f5f7`);
Textfarbe aus dem System statt reinem Schwarz; Kapsel für Wert-Chips; Kartenradius 11;
8er-Raster mit 20 pt zwischen den Spalten; keine dekorativen Verläufe; die engere
Laufweite großer Schrift bringt die Systemschrift je Größe selbst mit.

**Verworfen:**

| Apples Regel | Warum hier nicht |
|---|---|
| Festes Blau `#0066cc` für alles Klickbare | Die App folgt der Akzentfarbe des Systems (oben); ein festes Blau überginge die Einstellung des Nutzers. Teal (WIP), Orange und Rot (Fälligkeit) sind Bedeutung, kein zweiter Akzent |
| Kein Schatten auf Karten | Das Tiefenmodell ist gemessen: Papier liegt *auf* der Mulde. Apple gibt seinen einen Schatten dem Gegenstand, der auf einer Fläche ruht — hier ist das die Karte |
| Fließtext 17 px, 80 px Luft je Abschnitt | Maße einer Seite, die man durchscrollt. Das Board wird überflogen, die Schriftgrade folgen macOS (11/12/13/15) |
| Radius 18 für Karten-Container | Die Mulde (14) hält die Stufung Fenster → Mulde → Karte (11); 18 gilt bei Apple frei stehenden Kacheln auf einer Seite |
| Druckzustand `scale(0.95)` auf jedem Knopf | Web-Idiom. Mac-Knöpfe antworten über das System; Bewegung gehört hier Ereignissen auf dem Board |
| Dunkle Flächen um `#272729` | Im dunklen Board gilt „erhöht = heller": Papier 0,25 über der Mulde. Apples Werte sind Seitenhintergründe, keine Karten |
| Suchfeld als Pille | Am Bild geprüft (24.12.2026): Das Feld teilt seine Rundung mit den drei Menüknöpfen darunter; eine Pille stünde im Popover allein. Der Grund im Code („Kapsel liest sich als Wert") steht weiter |
| Zeilenabstand 1,47 für Fließtext | In der geöffneten Karte als Variante gebaut und angesehen: Notizen sind hier Listen, kaum Prosa, der Gewinn ist klein, und die geöffnete Karte soll dieselbe Karte bleiben wie in der Spalte, nur näher |
| Gewicht 600 statt 700 für Überschriften | 700 steht nur an drei Stellen: den Prioritätsmarken und zwei Hinweis-Köpfen im Systemstil `.headline`. Der Systemstil ist hier das Nativere; bei den Marken wäre der Schritt bei 15 pt kaum zu sehen (nicht gebaut) |
| Abstände nur auf 8/12/16/24 | Die 14 pt in Statistik und Finden sind das Innenmaß der Popover und in sich einheitlich; auf 16 zu gehen änderte die Größe beider Popover ohne sichtbaren Gewinn (nicht gebaut) |

### Das App-Icon: das Zeichen der Menüleiste, groß (28.09.2026)

Das Icon zeigt dasselbe Zeichen wie die Menüleiste: einen Rahmen mit vier Spuren. Der
Rahmen ist deckend, die Spuren sind durchscheinendes Glas. Anlass war das Vorgänger-Icon
vom Juli 2026 — vier überlappende, gemalte Glasscheiben in Hellgrau auf Weiß. Es war im
Dock zu blass, bei 32 px ein grauer Fleck, und es hatte mit dem Zeichen der Menüleiste
nichts gemein.

**Warum dieses Zeichen.** Ein Icon wird erkannt, nicht entschlüsselt. Die App hat mit dem
Menüleisten-Symbol bereits ein Zeichen; ein zweites daneben wäre Rauschen. Dock und
Menüleiste zeigen jetzt dasselbe.

**Das Icon gegen die drei Prinzipien.**

| Prinzip | Was das Icon dafür tut |
|---|---|
| Minimalismus | Ein Zeichen, zwei Ebenen, keine Farbe, keine Schrift. Glas ist Chrome: Die Platte ist das Fenster, ihr Glasrand kommt vom System. Der Rahmen bleibt deckend |
| Psychologische Wirksamkeit | Das Icon trägt keinen Zustand — keine Zahl, kein Badge, keine Karte, die an Offenes erinnert. Es sieht an einem vollen Tag aus wie an einem leeren |
| Kanban | Vier gleiche Spuren, keine ist hervorgehoben. Das Board ist leer: Der freie Platz ruft, keine Karte wird zum Favoriten |

**Die Spuren sind Mulden — im Hellen.** Auf dem Board ist das Fenster helles Glas, und
die Spalten dunkeln es ab (`Board.columnFill` ist ein schwarzer Wash). Das helle Icon
zeigt dasselbe Verhältnis: helle Platte, ein schwarzer Wash in den Spuren.

**Im Dunklen weicht das Icon vom Board ab, mit Absicht.** Das Board dunkelt seine Spalten
auch im dunklen Erscheinungsbild ab. Das Icon hellt sie dort auf. Hier stehen zwei
Prinzipien gegeneinander: die Entsprechung zum Board gegen das Glas, das der Name
verspricht. Gemessen mit abdunkelnden Spuren (Schwarz 30 % und 45 %): Das Icon bleibt
lesbar, aber die Spuren werden zu flachen dunklen Feldern, und vom Glas ist nichts mehr zu
sehen. Aufgehellt zeigen sie den Verlauf der Scheibe. Entschieden für das Glas
(28.09.2026); die abdunkelnde Fassung ist die Alternative, falls die Entsprechung einmal
schwerer wiegt.

**Glas auf dem Rahmen nur, wo es wie Apples Glas aussieht (28.09.2026).** Apple legt
Glas, Lichtkanten und Schatten über die Vordergrund-Ebenen eines Icons; ein flacher
Vordergrund ist erlaubt, aber nicht die Regel. Im dunklen Erscheinungsbild, in Tinted und
in Clear ist der Rahmen hell, und dort gibt ihm das Glas die feine Lichtkante, die Apples
eigene Icons tragen. Im hellen bleibt er flach (siehe „Verworfen"). Icon Composer schaltet
das je Erscheinung (`glass-specializations`); die helle Fassung ist gemessen pixelgleich
zur flachen.

**Glas braucht etwas dahinter.** Der erste Entwurf war ganz flach auf reinweißer Platte.
Er war klar, aber hart abgegrenzt, und vom Glas im Namen blieb nichts (Nutzer,
28.09.2026). Auf Reinweiß gibt es nichts, durch das Glas scheinen könnte; deshalb trägt
die Platte jetzt einen leichten Verlauf. Das Glas sitzt in einer eigenen Ebene unter dem
Rahmen, so bleibt das Zeichen scharf.

**Gemessen, nicht geschätzt.** `ictool` (in Icon Composer enthalten) rendert ein
`.icon`-Dokument so, wie macOS es tut, in allen sechs Erscheinungen. Im Juli fehlte diese
Messung; deshalb wurde das System-Rendering damals verworfen und das Icon als fertiges
Bild gemalt. Ein gemaltes Bild kann das System aber nicht einfärben, darum fehlte die
Tinted-Variante. Zwei Befunde aus der Messung:

- Mit dem dunklen Rahmen der hellen Erscheinung war das Icon in Tinted und Clear fast
  unsichtbar. Beide Ebenen tragen deshalb für `tinted` eigene Werte — dieselben wie im
  dunklen Erscheinungsbild. Reines Weiß und eine kräftigere Scheibe standen dort zuerst
  und strahlten neben der dunklen Fassung (Nutzer, 28.09.2026): Rahmen 255 statt 244,
  Spuren 93 statt 76. Mit den Werten von Dunkel messen beide Fassungen fast gleich.
- Im dunklen Erscheinungsbild verschwand der weiße Rahmen auf einer deckend weißen
  Scheibe. Die Scheibe trägt ihre Deckkraft deshalb je Erscheinung in der Farbe.

**Hell und Dunkel sind die Fassungen, Tinted und Clear folgen ihnen.** Welche Erscheinung
im Dock steht, wählt der Nutzer systemweit; ausschalten lassen sich Tinted und Clear nicht.
Gestaltet und am Board gemessen werden deshalb Hell und Dunkel. Tinted und Clear übernehmen
die Werte von Dunkel und müssen nur lesbar und ruhig sein — ihre Platte färbt das System,
sie tragen den Charakter des Boards nicht (28.09.2026).

**Geometrie: ein Zeichen für Glyph und Icon.** 19 × 13 pt, Rahmen 2, Trenner 1, vier Spuren
zu je 3, Außenecke 3, Innenecke 1. Das Glyph der Menüleiste zeichnet es so, das Icon
mal 41 — 779 × 533 auf der 1024er-Fläche. Nur ganze Punkte: Jede Kante liegt bei 1× und
bei 2× auf einem Pixel, ohne Sonderfassung je Bildschirm.

**Der Rahmen trägt das Gewicht, die Trenner bleiben dünn.** Eine einheitliche Linie
funktionierte in der Menüleiste nicht, gemessen auf den Monitoren des Nutzers (2560 × 1440
bei 27", also 1×; alles am 28.09.2026):

- 1 pt überall (17 × 12): eine Haarlinie, dünner als die Symbole daneben (Nutzer).
- 1,5 pt überall: bei 1× jede Linie doppelt, ein scharfes Pixel neben einem grauen.
- 2 pt überall, bei 1× als gerundete Fassung eines 1,5-pt-Masters: zu fett, die Spuren
  waren mit bloßem Auge nicht mehr zu sehen, man erkannte keine Spalten (Nutzer).
- Rahmen 2, Trenner 1, Spuren 3: Das Zeichen hat Gewicht, und die Spuren bleiben offen.
  So hält es auch die Wirklichkeit — der Rahmen einer Tafel ist fester als die Linien,
  die sie teilen. Im Icon werden die Spuren dadurch breiter, das Board liest sich klarer.

**Die Größe auf der Platte folgt Apple.** In Icon Composer ist die 1024er-Fläche die
Platte selbst, nicht die Fläche samt Rand. Gemessen an 24 Icons des Systems füllt deren
Motiv meist 70–80 % der Plattenbreite (Erinnerungen 73 %, Notizen 75 %, Mail 74 %). Das
Zeichen stand zuerst bei 64 % Breite und 46 % Höhe; oben und unten blieben breite leere
Streifen (Nutzer). Jetzt: 76 % Breite, 52 % Höhe.

**Bei 16 pt trägt der Rahmen, nicht die Trenner.** So klein steht das Icon im Fuß des
Menüleisten-Panels („Board öffnen") und in Finders Listenansicht. Gemessen am 28.09.2026
auf einem 1×-Bildschirm: Der Rahmen ist klar, die Trenner (41 von 1024) werden zu grauen
Strichen unter einem Pixel. Das Zeichen bleibt als Board lesbar. Eine eigene Fassung für
kleine Größen, wie sie das Glyph der Menüleiste ist, bietet das `.icon`-Format nach
allem, was in Icon Composer zu finden war, nicht an.

Die Ecken des Icons sind stetig (Squircle) wie `Board.columnShape`; das Glyph zeichnet
Kreisbögen, und bei 1× und 2× ergeben beide gemessen dieselben Pixel. Die beiden
SVG-Dateien sind die Quelle; ein Generator liegt nicht im Projekt. Ändert sich das
Glyph, ändert sich das Icon mit.

Verworfen:

- **Eine gefüllte Spur („In Bearbeitung").** Inhaltlich die klügere Idee — sie steht für
  das WIP-Limit —, aber sie braucht eine Erklärung (Nutzer, 28.09.2026). Dazu wäre das
  Icon vom Menüleisten-Glyph abgewichen, und eine hervorgehobene Spur reibt sich am
  Pull-Prinzip.
- **Vier massive Spuren ohne Rahmen.** Kräftigste Silhouette, liest sich aber als Balken
  oder Heizkörper statt als Board.
- **Eine einzelne Karte in einer Spur.** Las sich als Balkendiagramm.
- **Höheres Format (7:6 oder 4:3).** Füllt die Platte besser, liest sich bei 7:6 aber als
  Gitter und bei 4:3 als ein anderes Zeichen als das Glyph.
- **Unterschiedlich lange Spalten** (vom Nutzer am 28.09.2026 ins Spiel gebracht), frei
  hängend oder als Karten in einem Rahmen. Frei hängend liest es sich als Balkendiagramm,
  im Rahmen als kleines, gefülltes Board — beides zeigt einen Zustand, und das Symbol ist
  stumm (unten, „Das Menüleisten-Panel: die Geschichte der Form"). Dazu liegt es nah am
  Zeichen von Trello.
- **Rahmen dünn, Spuren gefüllt.** Liest sich als Batterie oder Gitter.
- **Glas auf dem dunklen Rahmen der hellen Erscheinung**, auch in Dunkelgrau. Er bekam
  einen hellen Saum und einen dunklen Hof um die Spuren und las sich als Gummipuffer oder
  Metallgitter; in Grau verlor er den Kontrast. Apple selbst setzt kaum dunkles Glas auf
  helle Platten. Auch ein Schatten unter dem Rahmen entfällt: Er änderte im Dunklen nur
  319 von 262.144 Pixeln und hätte die helle Fassung verändert.
- **Rahmen aus Rauchglas, Spuren als zweite Glaslage, Weißglas auf grauer Platte.** Alle
  drei verloren im hellen Erscheinungsbild den Kontrast — der Fehler des Vorgängers.
- **Helles Glas in den Spuren.** Leuchtender, braucht aber eine grauere Platte und kehrt
  das Verhältnis des Boards um (dort dunkeln die Spalten ab).
- **Das Vorgänger-Icon** samt seiner Varianten (drei Scheiben, betonte Mitte, graue
  Platte, Akzentfarben): nachzulesen in der Git-Historie von `design/app-icon-concept.md`.

### T-Shirt-Größen: der Reiter an der Kartenkante (29.09.–01.10.2026)

**Warum es sie gibt.** Tickets sind in der Praxis nicht gleich groß geschnitten. Eine grobe
Größe je Karte zeigt auf einen Blick, wie viel Arbeit im Backlog und in den Arbeitsspalten
liegt. Die Funktion ist optional: Wer keine Größe setzt, sieht auf dem Board nichts davon.

**Die Spannung zu Kanban, benannt.** Kanban schätzt eher nicht, es schneidet zu
(„right-sizing"): Karten werden geteilt, bis sie ungefähr gleich groß sind, und dann trägt
die bloße Zählung die Prognose — so rechnet das Statistik-Fenster. Größen sind trotzdem
gängig, weil der Zuschnitt im Alltag selten gelingt. Zwei Regeln halten sie kanban-nah:
Das **WIP-Limit zählt weiter Karten**, nicht Größenpunkte (eine zweite Währung würde die
sichtbare Regel verwässern), und es gibt **kein XL** — was größer als L ist, wird vor dem
Ziehen geteilt.

**Drei Größen: S, M, L.** Grob schlägt fein; XS–XL stammt aus der Team-Schätzung. Unter S
lohnt kein Etikett. Drei Stufen passen zur Priorität (`!`/`!!`/`!!!`) und bleiben
einbuchstabig, was dem Reiter eine feste Breite gibt. Keine Zeitanker: Die Größe ist
relativ. Editor und Kontextmenü nennen nur die Buchstaben — „Mittel (M)" direkt unter
„Dringlichkeit: Mittel" las sich wie derselbe Wert zweimal.

**Die Form: ein Karteireiter.** Die Karte ist eine linierte Karteikarte, ihr natürliches
Etikett ist der Reiter. Er sitzt **mittig auf der rechten Kartenkante**, halb auf der Karte,
halb im Spaltenrand, immer gleich groß (20 × 20 pt, so hoch wie die Datums-Kapsel) und
immer an derselben Stelle: mittig auf dem ersten 38-pt-Band. Klappt die Karte beim Ziehen
in eine Arbeitsspalte nach unten auf, bleibt der Reiter, wo er war. Er steht in allen
offenen Spalten — die Größe bleibt wahr, wenn die Karte weiterzieht, und macht in
„In Bearbeitung" die Verweildauer lesbar („L, seit 5 Tagen" ist normal). Nicht in
Erledigt (dort steht nur der Titel) und nicht im Menüleisten-Panel (Planung findet auf dem
Board statt).

**Abstände: eine Regel.** Der Reiter lässt beidseits die 8 pt, die alle Elemente einer
Kartenzeile trennen: zum Inhalt der Karte und zur Spaltenwand. Dafür braucht es 18 pt
Spaltenrand und 18 pt rechten Innenrand statt 12. Gemessen wurden drei Fassungen: 16 × 22
mit 4 pt Luft wirkte gedrungen; 16 × 20 mit 8 pt immer noch, weil der Buchstabe im Reiter
seitlich 3,5 pt, oben aber 6 pt hatte; erst das Quadrat gibt ihm ringsum gleich viel Raum.

**Wer die Funktion nicht nutzt, zahlt nichts.** Die breiteren Ränder gelten nur, solange
irgendeine Karte eine Größe trägt; sonst bleibt es bei 12 pt. Der Wechsel gilt für das ganze
Board, nicht je Spalte oder Karte — so unterscheiden sich Spalten nie voneinander, und ein
Datum steht in jeder Zeile an derselben Stelle. Er passiert einmal, mit der ersten Größe,
und ist animiert. Erledigte Karten mit Größe zählen mit, damit das Board nicht unter der
Erledigung umspringt, die es gerade belohnt. Verworfen: die breiten Ränder immer (jeder
Titel verlor 6 pt für einen Reiter, den es nie gab) und ein Wechsel je Spalte oder Karte
(Datums-Kapseln stünden auf zwei Fluchten). Die Spalten sind seither für alle 12 pt breiter
(292–412 statt 280–400), damit eine Karte mit Reiter so breit ist wie eine Karte vorher.

**Material: mattierter, durchscheinender Kunststoff — gezeichnet, kein Systemglas.** Beide
Systemgläser wurden gemessen (30.09.2026): `.glassEffect` wird flach grau, sobald das
Fenster inaktiv ist — auf dem zweiten Bildschirm fast immer, ein Bruch der
Immer-aktiv-Regel —, und `NSVisualEffectView` steht auf weißem Papier als grauer Fleck.
Unter dem Reiter liegen zwei flache Farben und eine Kante; ein Weichzeichner hätte dort
nichts zu tun, außer die Kante zu verwischen, die durchscheinen soll. Im Dunkelmodus hellt
der Reiter auf, was unter ihm liegt. Im Hellmodus geht das nicht — das Papier ist schon
weiß —, dort ist er ein dichter, leicht grauer Frost: eine Stufe dunkler als das Papier,
eine heller als die Mulde. Der Rand fängt Licht von oben (ein gleichmäßig grauer Rahmen
machte ihn zur Checkbox), ein kleiner Schatten hebt ihn ab. Keine Farbe: Orange heißt
heute, Rot überfällig, Türkis WIP, dazu die Listenfarben.

Das ist die einzige durchscheinende Fläche, die eine Karte berührt, und damit eine
**bewusste, eng gefasste Ausnahme von „Glas ist Chrome, nie Inhalt"**: Der Reiter ist
Zubehör an der Kante, keine Fläche, auf der Inhalt steht, und unter ihm liegen deckendes
Papier und die Mulde — nicht das Hintergrundbild, dessen Helligkeit durchscheinende Karten
scheitern ließ.

**Der Buchstabe ist primär, gegen die Zwei-Stufen-Regel.** Die Größe *beschreibt* das
Ticket nur und gehörte danach in die sekundäre Stufe. Gebaut und verworfen: Ein einzelner
grauer Buchstabe auf hellem Reiter ist aus Board-Entfernung nicht lesbar. Dafür Medium
statt Semibold — in Semibold wuchs einer Spalte voller Größen eine Leiter schwarzer
Zeichen am rechten Rand, schwerer als die Titel.

**Das Wiederholungs-Symbol verlässt die Backlog-Zeile.** Die Zeile ist die Planungsliste
und trägt nur noch Prioritätsmarken, Titel und Datum; Wiederholung ist ein Detail der
aufgeklappten Karte. VoiceOver sagt sie weiter in jeder Spalte an.

**Greifen und Ziehen.** Der Reiter gehört zur Karte: Ein Klick auf seine herausragende
Hälfte öffnet sie, und die angehobene Karte trägt ihn ganz. Letzteres brauchte einen Umweg
(gemessen 01.10.2026): Das System fotografiert beim Ziehen den Rahmen der Ansicht, was
immer die Inhaltsform sagt — mit der bloßen Karte als Rahmen war der Reiter halb
abgeschnitten. Der Rahmen wird für das Ziehen um den Überstand verbreitert und danach
wieder verengt.

**Speicher: eine eigene Datei neben `columns.json`.** Nicht in Reminders (kein fremder
Schreiber sieht oder überschreibt die Größe) und nicht in `columns.json`: Der Name
verspräche dort Spalten, und die Zusammenführung der Spalte hat Sonderregeln (Ablage-
Vermerke, Gleichstand geht nach Backlog), die für eine Größe nicht gelten. Ein Fehler beim
Bau der Größen kann so auch den einzigen Spaltenspeicher nicht beschädigen. Sonst gleiche
Logik: derselbe Ort (`BoardStorage`, aus `ColumnState` herausgezogen statt kopiert),
Schlüssel ist die Karten-ID, jeder Eintrag datiert. Eine entfernte Größe bleibt 30 Tage als
datierter Vermerk stehen — Abwesenheit ist keine Aussage, und ohne ihn brächte ein zweiter
Mac die gerade entfernte Größe zurück. Ein neues Ticket, das nur eine Größe trägt, gilt
weiter als leer: Die Größe beschreibt Inhalt, sie ersetzt ihn nicht.

**Kein Schalter in den Einstellungen.** Die Funktion ist da und unsichtbar, bis man sie
benutzt — eine Zeile im Editor, ein Eintrag im Kontextmenü, wie bei der Dringlichkeit.

**Verworfene Formen** (in dieser Reihenfolge gebaut oder skizziert):

| Verworfen | Grund |
|---|---|
| SF Symbol `m.square` in der Zeile | wirkt nicht wie ein Etikett |
| Kapsel wie das Datum | konkurriert mit dem Datum |
| bloßer Buchstabe | „Arbeit M" liest sich als ein Wort |
| Kragenetikett an der Oberkante | belegt den Kopf der Karte, der dem Prozess gehört |
| Etikett unten rechts | die Karte klappt nach unten auf, das Etikett darf nicht wandern |
| Umriss ohne Füllung | wirkt unfertig |
| Listenfarbe | sagt nichts über die Größe |
| Farbskala grün bis rot | Rot heißt überfällig; eine große Aufgabe als Alarm bestraft |
| Länge wächst mit der Größe | der Reiter soll immer gleich sein |
| schmales Etikett im Innenrand (10 × 18) | zu gedrungen, zu schwach sichtbar |
| Papierreiter, um die Kante gefaltet | Nutzer wählte die durchscheinende Fassung |
| Systemglas (`.glassEffect`, `NSVisualEffectView`) | siehe Material |
| weißer Reiter im Hellmodus | vom Papier nur am Schatten zu unterscheiden |
| klares Glas im Dunkelmodus (Weiß 15 %) | die Kartenkante lief als harte Linie durch den Buchstaben |

### Die Einstellungen: drei Reiter (28.09.2026)

Bis zum 28.09.2026 hatte das Fenster zwei Reiter, „Listen" vor „Allgemein". Der Nutzer
fand die Folge nur teilweise logisch: Erst schließt man aus, dann wird konfiguriert —
aber in jeder Mac-App steht „Allgemein" vorn. Dazu lagen in „Allgemein" zwei Arten von
Einstellung gemischt: solche für die App (Erscheinungsbild, Anmelden, Ton, Menüleiste)
und die Regeln des Boards (Backlog-Falz, WIP-Limits).

Jetzt **Allgemein · Listen · Board**:

- **Minimalismus:** Drei Reiter sind nicht kleinteilig — Kalender hat vier, Mail acht —,
  und jeder hat eine Frage: Wie verhält sich die App? Was kommt aufs Board? Wie fließt
  Arbeit darauf? Wer eine Einstellung sucht, muss nur wissen, zu welcher Frage sie gehört.
- **Kanban:** Die WIP-Limits sind die Regel, die das Board ausdrücklich machen muss („make
  policies explicit"). Unter „Board" steht sie dort, wo man sie sucht, statt zwischen Ton
  und Anmeldeobjekten. Die Reihenfolge Listen → Board ist die des Flusses: erst was
  hineinkommt, dann wie es läuft.
- **Symbole:** drei Symbole aus SF Symbols. Das Glyph der Menüleiste stand im Reiter
  zuerst, war aber für 1×-Pixel gezeichnet und stand schwerer als Zahnrad und Liste
  daneben (Nutzer). `rectangle.split.3x1` hat deren Strich und zeigt Spalten.
- **Name:** „Board", nicht „Kanban" — der Reiter heißt nach dem Gegenstand, den er
  einstellt, wie „Listen", und die App sagt überall „Board". Kanban ist die Methode.

Verworfen:

- **„Listen" mit den Board-Regeln in einem Reiter.** „Listen" wächst mit der Zahl der
  Listen des Nutzers und hätte die WIP-Limits nach unten geschoben.
- **Nur die Reihenfolge tauschen.** Hätte die Mischung in „Allgemein" gelassen.

**Kein Reiter trägt eine eigene Höhe.** Jede gemessene Höhenzahl lag früher oder später
daneben: 455 schnitt die WIP-Regel ab, 640 den ganzen Fuß, und am 28.09.2026 standen alle
drei Reiter ein bis zwei Punkte unter dem unteren Innenabstand des Formulars — genug für
einen Rollbalken auf jedem (Nutzer: „mega nervig und überflüssig"). Jeder längere
Fußtext und jede Übersetzung hätte die Zahl wieder verschoben. Die Regel ist deshalb eine
Konstruktion, keine Zahl: `ScreenBoundedPane` fragt das Formular im selben
Layout-Durchgang nach seiner Wunschhöhe und begrenzt sie nur durch den Bildschirm.
Gemessen danach: 454, 375 und 435 pt Fensterhöhe, kein Rollbalken (am 02.10.2026: 454,
449 und 559 — der Reiter „Listen" hängt an der Zahl der Listen, „Board" wuchs um die
Darstellungsgröße; die Zahlen sind Messwerte, keine Vorgaben). Nachträglich zu messen
(nach dem Erscheinen) bleibt ausgeschlossen — das war das Ruckeln vom Juli 2026.

### Die Darstellungsgröße: das Board wächst, das Werkzeug nicht (28.09.2026)

Das Board steht oft auf einem zweiten Bildschirm und wird aus bis zu zwei Metern gelesen.
Bis hierhin trug das ein einziger fester Wert, der Kartentitel mit 15 statt 14 pt. Das
war eine Entscheidung, die eigentlich dem Nutzer gehört. Das gebaute Verhalten steht in
SPEC.md („Darstellungsgröße"). Hier steht das Warum.

- **Drei Stufen statt eines Schiebereglers.** Eine Stufe kann man wählen und
  wiederfinden, und jede ist als ganzes Board auf dem Bildschirm geprüft worden. Ein
  Regler verspräche jede Zwischengröße, ohne dass jemand sie je angesehen hätte. 140 % als
  Obergrenze: Darüber passen vier Spalten auch auf einem 27-Zoll-Bildschirm kaum noch
  nebeneinander.
- **Der Maßstab ist ein Environment-Wert, keine skalierte Konstante.** Das Tablett in der
  Menüleiste liest dieselben Schrift-Tokens wie das Board, ist aber am System gemessen
  (340 pt, Zeilen wie ein Menü). Würden die Tokens selbst wachsen, wüchse das Tablett mit.
  Deshalb gibt es zu jedem Token eine Funktion mit Maßstab (`BoardText.title(scale)`), die
  Konstante ist ihr Wert bei 1. Das Board setzt den Faktor an seiner Wurzel, alles andere
  liest den Vorgabewert 1.
- **Was man aus der Nähe bedient, bleibt, wie es ist.** Das gilt für Symbolleiste,
  Tablett, Einstellungen, Popover und Tooltips. **Anders als zunächst vorgesehen** gilt es auch für
  die geöffnete Karte: Ihre Menüs und die Datumsauswahl sind native AppKit-Bedienelemente,
  die nicht mitwachsen. Bei 140 % stünde ein 24-pt-Titel über 13-pt-Menüs. Und wer eine
  Karte öffnet, sitzt davor.
- **Haarlinien, Listenstreifen und Schatten wachsen nicht.** Eine 1,4-pt-Linie wird
  unscharf, und ein breiterer Streifen sieht aus wie ein Rand. Innenabstände und das
  38er-Raster der Karten wachsen dagegen mit, damit eine Karte ihre Proportionen behält
  und nicht nur ihre Punkte.
- **Die Spalten geben nach, nicht der Bildschirm.** Vier Spalten wollen bei 140 % rund
  1700 pt, ein 13-Zoll-MacBook hat 1470. Ein Fenster, das breiter erzwungen wird als sein
  Bildschirm, hängt samt Symbolleiste über den Rand. Die Mindestbreite ist deshalb durch
  den Bildschirm begrenzt, auf dem das Fenster steht. Dann werden die Spalten schmaler und
  Titel kürzen früher, die Schrift bleibt so groß wie gewählt.

**Kurzbefehle ja, Menüeintrag und Knöpfe nein (29.09.2026).** Wer vor dem zweiten
Bildschirm steht und die passende Größe sucht, will nicht jedes Mal in die Einstellungen.
⌘+ / ⌘− / ⌘0 sind die Mac-Konvention dafür (Safari, Mail, Vorschau), das ist Wissen im
Moment der Berührung, ganz ohne Chrome. Apple führt solche Kürzel sonst im Menü
„Darstellung“. Der Nutzer fand das zu viel, und die Auffindbarkeit, die der Menüeintrag
sichern soll, leistet hier schon das Auswahlfeld: Seine Fußzeile nennt die Tasten. Das
unterscheidet den Fall von den Filtern, bei denen „nur Tastenkürzel“ verworfen wurde,
weil es dort keinen anderen sichtbaren Weg gab. Zoom-Knöpfe auf dem Board sind in
BACKLOG.md abgelehnt.

Verworfen:

- **Das Board als Ganzes per `scaleEffect` vergrößern.** Das hätte eine Zeile gekostet.
  Aber die Geometrie bliebe die alte: Drop-Ziele, Kontextmenüs, Tooltips und die
  Ausgangslage der geöffneten Karte rechneten in unskalierten Koordinaten, und die Größe
  des Fensters wüsste nichts vom größeren Inhalt.
- **Das Einstellungsfeld als beschriftete Zeile.** In beiden Sprachen rutschten die
  Segmente unter die Beschriftung. Der Name steht deshalb als Sektionskopf, wie bei den
  beiden anderen Sektionen im Reiter.

### Ton der Texte

Das Board spricht wie ein Werkzeug, nicht wie ein Begleiter: knapp und sachlich. Es coacht
nicht, tröstet nicht und feuert nicht an. Der Ton ist kein viertes Prinzip, sondern fällt
aus den drei bestehenden ab:

- **Minimalismus** → so kurz wie möglich. Ein Satz im Chrome wird hundertmal gelesen; über
  ihn entscheidet die zehnte Lesung, nicht die erste. Jedes Wort, das den Zustand nicht
  benennt, ist Rauschen.
- **Psychologische Wirksamkeit** → über *Zustände* redet die App klar, über die *Person*
  nur dort, wo es etwas beiträgt („Dein Schnitt an aktiven Tagen"). Nie Trost, nie Ansporn.
- **Kanban** → Regeln werden beim Namen genannt. Ein überschrittenes Limit zu benennen ist
  keine Rüge, sondern „make policies explicit".

**Acht Fragen an jeden neuen oder geänderten Satz:**

1. Benennt er den Zustand — oder kommentiert er ihn?
2. Ist er kürzer als das, was er ersetzt? Wenn nicht: Was trägt die Mehrlänge?
3. Hält er die zehnte Lesung aus?
4. Steht Deutsch im selben Register wie Englisch? Wobei „idiomatisch in beiden Sprachen"
   das Ziel ist, nicht Wort-für-Wort-Gleichheit.
5. **Besitz benennen, wo der Zustand aus einer eigenen Einstellung folgt.** Stammt eine
   Zahl oder ein Zustand aus etwas, das der Nutzer selbst eingestellt oder entschieden hat,
   sagt die App das mit „dein" statt unpersönlich. Das ist kein Kommentar, sondern
   Genauigkeit darüber, wessen Regel gerade greift — und es passt zu „Reibung statt
   Verbot": Die App setzt nichts durch, sie zeigt die eigene Grenze. „Über deinem Limit"
   trägt zwei Tatsachen (überschritten *und* selbst gesetzt), wo „Limit überschritten" nur
   eine trägt und dabei klingt, als sei es die Regel der App.
   **Grenze:** Der Besitz gilt dem *Zustand*, nie dem *Verhalten* — „Über deinem Limit" ja,
   „Du hast zu viel angefangen" nein. Und nur, wo wirklich eine eigene Einstellung
   dahintersteht; „Keine Treffer" und „Nicht gespeichert" hat niemand eingestellt. Ein
   „dein" reicht: „dein eigenes" oder „dein selbst gesetztes" verdoppelt, was das Possessiv
   schon sagt.
6. **Die Frage stellen die Knöpfe.** Ein Dialogtext, der wiederholt, was auf den Knöpfen
   steht, sagt es zweimal. Die Meldung erklärt, *warum* gefragt wird, nicht *was*.
7. **Punkt nur, wo ein vollständiger Satz steht — oder mehr als einer.** Zahlenzeilen,
   Beschriftungen, Merksätze und Halbsätze bleiben ohne, auch lange mit Doppelpunkt und
   Gedankenstrich („Dein Durchsatz: erledigte Aufgaben pro Woche, Durchschnitt der letzten
   30 Tage — das Tempo in Little's Law"). Probe: Lässt sich die Zeile als Satz mit Verb
   lesen? Dann Punkt, sonst nicht. Ein Punkt hinter einem Fragment ist ein Wort, das nichts
   sagt. Dieselbe Grenze fällt im Deutschen und im Englischen an denselben Stellen, weil
   dort dieselben Fragmente stehen; sie deckt sich zudem mit Apples Regel für Hilfetexte.
   **Werden Bausteine zur Laufzeit zusammengesetzt** (Statistik-Zeilen, VoiceOver-Labels),
   gehört das Trennzeichen in die Zusammensetzung, nicht in den Baustein — `joined` mit
   `". "` statt eines Punktes im Text. Sonst hängt die Lesbarkeit der einen Stelle am
   Satzzeichen der anderen, und der letzte Baustein trägt am Ende doch wieder einen Punkt.
8. **Wie bricht er um?** Geprüft wird der Satz in seiner echten Breite, auf dem Bildschirm,
   in beiden Sprachen — nicht im Katalog. Kein Umbruch trennt eine Zahl, ein Zeichen oder
   ein einzelnes Wort von dem, was es bedeutet. Am 28.09.2026 stand unter den WIP-Limits
   „… vor der nächsten Karte nach. 0" am Zeilenende und „heißt: kein Limit." darunter
   (Nutzer). Zwei eigenständige Aussagen stehen deshalb in zwei Zeilen, statt dass die
   zweite hinter der ersten anläuft. Ein Umbruch lässt sich nicht erzwingen, wohl aber,
   wo eine Zeile beginnt.

**Gültige Muster, alle aus der App:**

| Fall | So | Nicht so |
|---|---|---|
| Fehler | „Nicht gespeichert" | „Das hat leider nicht geklappt" |
| Leerer Zustand | „Keine Treffer" | „Kein Treffer, nichts verloren" (2026 entfernt) |
| Regel | „Über deinem Limit" | „Limit überschritten" / „Über deinem eigenen Limit" |
| Leeres Feld | „Keine Notizen" | „Notiz hinzufügen" |
| Reibung | „Weniger gleichzeitig, mehr fertig." | dieselbe Zeile plus „Erst etwas abschließen?" — das steht schon auf dem Knopf |
| Leistung | „Dein Schnitt an aktiven Tagen" | „Du warst an 4 Tagen untätig" |
| Zahlenzeile | „Dein Limit: 3" | „Dein Limit: 3." |
| Regel erklärt (10.08.2026) | „Ist eine Spalte voll, fragt das Board vor der nächsten Karte nach. 0 heißt: kein Limit." | „Finish before you stack" — eine Maxime, dazu nur beim Überfahren sichtbar |
| Verworfene Eingabe (10.08.2026) | „Wird nicht gespeichert — eine Adresse hat keine Leerzeichen" (bis 02.10.2026 „gesichert"; der Fehlertitel daneben heißt „Nicht gespeichert") | kommentarlos verschwinden lassen, oder „Ungültige URL" (benennt den Nutzer als im Unrecht, nicht die Folge) |

Für VoiceOver-Beschriftungen gilt dasselbe, nur schärfer: Sie werden bei jedem Anlaufen
erneut vorgelesen und vertragen kein Wort zu viel. Ein Motivationssatz als Beschriftung ist
derselbe Dauertext, den das Board an anderer Stelle bereits abgeschafft hat. Genau das
stand bis 02.10.2026 noch im Tooltip und in der VoiceOver-Ansage jedes Spaltenkopfs mit
Limit („Lieber abschließen als stapeln") — sieben Wochen, nachdem die Einstellungen
denselben Satz verloren hatten.

**Ein Wort für eine Sache (02.10.2026, Nutzer).** Was man anlegt, löscht und zurückholt,
heißt **Aufgabe / Task** — so heißt es in Erinnerungen und im Panel. **Karte / Card** ist
das Objekt auf dem Board: im Spaltenzähler („3 Karten"), in „Karte schließen", in „vor der
nächsten Karte". „Ticket" ist ein Wort des Codes und steht nirgends in der Oberfläche.
Vorher hieß dieselbe Handlung im Menü „Neues Ticket", im Panel „Neue Aufgabe" und am „+"
„Neue Karte anlegen". Verworfen: überall „Karte" (weicht von Erinnerungen ab, wo die
Aufgabe herkommt).

**Zu Frage 7, klargestellt (02.10.2026):** Merksätze und Statuszeilen stehen ohne Punkt,
auch wenn sie ein Verb haben — „Fertigwerden beginnt hier", „Weniger gleichzeitig, mehr
fertig", „Wird nicht gespeichert — …". Der Punkt gehört dem Fließtext: Erklärungen unter
einem Feld, Meldungstexte aus ganzen Sätzen.

**Meldungen tragen keinen Systemtext (02.10.2026).** `error.localizedDescription` ist
„The operation couldn’t be completed. (EKErrorDomain error N.)" — Domäne und Nummer, in
der Systemsprache. Der Titel sagt, was nicht geschah („Nicht umbenannt"), darunter steht
der eigene Satz: „Erinnerungen hat die Änderung nicht angenommen. Die Aufgabe bleibt, wie
sie war." Die eine Ursache, die die App selbst kennt, nennt sie: „Diese Liste ist nur
lesbar. …" — wer das nicht erfährt, versucht es noch einmal. Domäne und Nummer des Fehlers
gehen nicht verloren; sie stehen als `reminderWriteLastFailure` in den Einstellungen der
App (`plutil -p` auf die Container-plist), weil das Log dieser App nicht lesbar ist.

**Vorgeschichte, damit sie sich nicht wiederholt (09.08.2026):** Aus einer Marktrecherche
kam der Vorschlag, alle Texte einem Durchgang „anbieten statt mahnen" zu unterziehen,
hergeleitet aus Gentler Streak und CARROT Weather. Beides sind Apps mit einer *Stimme*;
dieses Board ist ein Werkzeug. Herausgekommen sind Ersetzungen, die länger,
umgangssprachlicher und indirekter waren als die Originale — „Statistiken. Eine Aufgabe
startet eine neue Folge" statt „Zurzeit keine Folge", „hat nicht geklappt" statt „nicht
möglich". Verworfen. Die Prüfung aller 164 Schlüssel ergab, dass das Register bereits
stimmt; geblieben sind allein die Regeln 5 und 6, die aus dieser Diskussion entstanden
sind. Lehre: Vorbilder für den Ton kommen aus Werkzeugen, nicht aus Apps mit Persönlichkeit
— und wer eine Textänderung vorschlägt, legt Vorher und Nachher nebeneinander und begründet
jede zusätzliche Silbe.

## Mac-/Apple-spezifische Vertiefung

Konsequent aus Sicht eines Mac-/Apple-Nutzers gedacht — was macht die App zu einer "echten"
nativen Mac-App statt eines austauschbaren Tools?

**Umgesetzt:**

- **Native Toolbar statt selbstgebauter Titelleiste:** SwiftUI `.toolbar`/`NSToolbar` statt
  eigenem UI-Element für Titel + Filter-Chips. Dadurch übernimmt die App automatisch das
  System-Verhalten für Liquid Glass (Scroll-Edge-Effekt, Verhalten beim Resizen etc.) und bleibt
  über macOS-Updates hinweg konsistent, ohne eigene Wartung.
- **Volles natives Menü + Tastaturkürzel:** Standard-App-Menü, Fenster-Menü, jeder Befehl
  des Boards auch im Menü (Liste in SPEC.md). Pfeiltasten auf Karten gab es kurz und wurden
  verworfen (BACKLOG.md, „Explizit abgelehnt").
- **Barrierefreiheit/Systemeinstellungen respektieren:** "Transparenz reduzieren" und "Bewegung
  reduzieren" (macOS-Bedienungshilfen) werden beachtet — gerade bei einem Glass-lastigen Design
  wichtig, damit die App für alle Nutzer und auf älterer Hardware performant nutzbar bleibt.
- **Listenfarbe aus Reminders übernehmen:** `EKCalendar.color` (die Farbe, die eine Liste schon
  in der nativen Reminders-App hat) als kleiner Akzent/Punkt auf der Karte — verbindet das Board
  visuell mit der bestehenden, vertrauten Reminders-Farbcodierung, ganz ohne neue Konzepte.

### Das Menüleisten-Panel: die Geschichte der Form (23.08.–13.09.2026)

Idee 23.08.2026, entschieden 05.09.2026, gebaut ab 08.09.2026; das gebaute Verhalten steht
in SPEC.md („Menüleiste: das Tablett" und „Anzeigen in"). Hier stehen die Richtungen, die
verworfen wurden, und warum. Der Reiz lag ausdrücklich
**nicht** im Zugriffsweg, sondern in der Bedienung: Was aus der Menüleiste kommt, soll
die Geste des Boards tragen — ziehen, ablegen, einrasten — statt eine Textliste mit
„Verschieben nach"-Untermenüs zu sein. Ein solches Untermenü wäre die Rückfallebene, und
sie hat genau den Reiz nicht, um den es geht.

**Warum der Punkt Gewicht hat:** Die Menüleiste ist der einzige Ort außerhalb des
Fensters, an dem die App ohne Apple Developer Program präsent sein kann — das Widget,
das diese Rolle bisher trägt („Spätere Apple-/Mac-Ausbaustufen", Gewicht gestiegen
09.08.2026), hängt an Phase 0 aus RELEASE.md. Zur Positionierung „ruhige Fläche im
Schreibtisch-Setup" passt sie ebenfalls: ein Board, das da ist, ohne Fläche zu belegen.

**Konzept (05.09.2026) — Mockups zur Entscheidung.**

Zwei Richtungen als Canvas, beide aus den echten Tokens gebaut (Mulde 14 pt, Papier
11 pt, Kompaktzeile 38 pt, Titel 15 pt medium, Kopf 13 pt semibold sekundär):
<https://claude.ai/code/artifact/a3b2efd4-9603-418f-9227-0b14031fc8e4>

**Was für beide gilt — die Regeln, die nicht zur Wahl stehen:**
- *Glas ist Chrome, nie Inhalt.* Das Menüleisten-Element ist eine Glasplatte
  (`HUDGlassMaterial`, `state = .active` — dieselbe Immer-aktiv-Regel wie das Fenster),
  darin liegen Mulden, darauf Papier. Kein Element des Boards wird neu erfunden; die
  Karte ist die **Kompaktzeile** des Boards (38 pt — die Backlog-Zeile in den
  Arbeitsspuren, die Erledigt-Zeile in Erledigt) — Titel, nicht Inhalt. Wer den Inhalt braucht, hat das Board. Das hält das Element
  klein und macht es zur Ansicht *derselben* Karte, nicht zu einer zweiten Karte.
- *Pull-Prinzip bleibt.* Ist „In Bearbeitung" leer und liegt stromaufwärts Arbeit,
  zeigt die Mulde denselben gestrichelten Umriss („Fertigwerden beginnt hier") wie das
  Board — dieselbe eine Einladung, nur an einem zweiten Ort; keine Karte wird
  hervorgehoben. Ist das Fenster geschlossen (reiner Menüleisten-Betrieb), ist das
  sogar die *einzige* Einladung — die Regel „höchstens eine" bleibt wörtlich erfüllt.
- *Eben Erfasstes bleibt in Sicht (05.10.2026).* **Spannung, benannt:** Das Panel zeigt
  die Ordnung des Boards, und eine frisch getippte Aufgabe gehört nach dieser Ordnung ans
  Ende — auf einem vollen Backlog hinter den Falz. Dann leert sich das Feld, eine Zahl
  steigt um eins, und das Getippte ist nirgends. Kanban („das Board zeigt, was in den
  Daten steht") gegen Psychologie (Aufmerksamkeit gehört dem Ereignis, das gerade
  passiert ist). Entschieden für das Ereignis, und nur für seine Dauer: Was in dieser
  Sitzung erfasst wurde, steht bis zum Schließen unter dem Feld; die Sortierung selbst
  wird nicht angefasst. Verworfen: neue Aufgaben grundsätzlich oben einsortieren (ändert
  die FIFO-Regel des Backlogs) und eine eigene Bestätigungszeile (Dauertext).
- *WIP als Reibung.* Ein Zug über das Limit stellt dieselbe Rückfrage wie auf dem Board
  („In Bearbeitung: N von M" mit den beiden Knöpfen). Offen ist nur die Form im kleinen
  Element — kein Sheet über einem Popover; eher eine Zeile in der Mulde, die den Zug
  hält, bis geantwortet ist. Nie stilles Zulassen, nie stilles Verbot.
- *Das Symbol in der Menüleiste ist stumm.* Ein monochromes Template-Glyph — das
  Board, vier Spuren in einem Rahmen (gebaut mit dreien aus SF Symbols, am
  13.09.2026 auf vier nachgezeichnet) — ohne Zahl, ohne Badge, ohne Farbe. Eine Zahl in der
  Menüleiste ist ein Dauer-Badge, und ein Dauer-Badge ist das, was Reminders'
  rote Zahl aus einer Aufgabenliste in eine Anklage macht. Verworfen wurde auch, das
  Glyph bei freiem „In Bearbeitung"-Platz hohl zu zeichnen: ein Zustand, der den
  ganzen Tag steht, bekommt keine Aufmerksamkeit (CLAUDE.md, Prinzip 2).
- *Nur Bewegen und Öffnen.* Bewegen auf denselben drei Wegen wie eine Board-Karte
  (Ziehen, „Verschieben nach", VoiceOver-Aktion); ein
  Klick auf eine Karte öffnet das Board mit dieser Karte, mehr nicht. Kein
  Bearbeiten, kein Anlegen, kein Suchen im Element. Alles, was Chrome bräuchte
  (Suche, „+", Filter), bleibt im Fenster; das Element ist eine Hand, kein zweites
  Werkzeug.
- *Klang und Haptik laufen mit* (`MoveFeedback`): derselbe Zug, dieselbe Antwort.
- *Kein neuer Schreibpfad.* Das Element ruft dieselbe `move()`-Funktion wie
  Drag & Drop und Kontextmenü im Board — eine Regel, ein Weg, keine dritte Wahrheit.

**Entschieden am 05.09.2026: Richtung A, „Das Tablett".** Begründung des Nutzers:
näher an Kanban. In dieser ersten Fassung: ein Tablett von 660 pt Breite unter dem Symbol. Darin **drei Spuren in einer Reihe, in Board-Reihenfolge**:
„Als Nächstes" · „In Bearbeitung" · „Erledigt" — gleich breit, gleich hoch, der Zug
läuft von links nach rechts wie auf dem Board. Backlog bleibt dem Board; die Fußzeile
nennt nur die Zahl und den Weg zurück („Backlog · 12", „Board öffnen"). Das Element
zeigt genau die Strecke, auf der Kanban stattfindet — Zusage → Arbeit → fertig —, und
sonst nichts. **Korrektur vom selben Tag:** Die erste Fassung (und das erste Mockup)
legte Erledigt als flache Ablage *unter* die beiden Arbeitsspuren. Der Nutzer hat das
verworfen: Damit lief der letzte Zug nach unten statt nach rechts — und die Richtung
ist nicht Dekoration, sie *ist* die Kanban-Logik. Eine schmalere Erledigt-Spalte
kam nicht infrage („Schmalere Ablage-Spalten", BACKLOG.md „Explizit abgelehnt"). Wer morgens aus
dem Backlog wählt, tut das im Fenster; das ist Planung, und Planung gehört nicht in
die Hand.

**Gemessen am 08.09.2026, und die Weiche fiel:** In einem `MenuBarExtra`-Popover
(`.menuBarExtraStyle(.window)`) *lebt* ein Zug — die Vorschau folgt dem Zeiger, das
Popover bleibt dabei offen —, aber der Drop kommt nie an: weder `isTargeted` noch die
Drop-Closure feuern. Derselbe synthetische Zug auf dem Board verschiebt eine Karte, die
Messung ist also gültig. Dasselbe Popover blieb außerdem offen stehen, nachdem es das
Board geöffnet hatte; eine API, es zu schließen, gibt es nicht. Gebaut ist deshalb der
Rückfall: ein eigenes, nicht aktivierendes `NSPanel` unter einem `NSStatusItem` (die
Technik der verworfenen Richtung B, in der Größe von A). Darin kommt der Drop an.

**Verworfen: Richtung B, „Das Regal"** (Artboard `RegalB`, Seite „Verworfen"). Ein
Brett über die volle Bildschirmbreite unter der Menüleiste, alle vier Spuren in
Board-Geometrie, technisch ein eigenes `NSPanel`. Es hatte den sichereren Drag und
die vollständige Geste — aber es ist ein zweites Board, nur flacher. Bleibt als
Technik-Referenz für den Rückfall oben stehen, nicht als Gestaltung.

**Was bewusst nicht drin ist:** Streak-Pille, Statistik, Suche, „+", Filter, ⌘Z, Löschen,
Editor (Chrome bleibt im Fenster). Ein Menü-Modus mit Untermenüs. Eine Zahl am Symbol.
Volle Karten mit Notizen (das wäre ein kleineres Board — das Widget-Missverständnis).
**Neu gefasst am 11.09.2026 (Nutzer), nach dem ersten Lauf der gebauten Fassung:**
Der Leitsatz vom 05.09. — „Tablett und Board so nah beieinander wie möglich" — hatte
drei Mulden nebeneinander ergeben, mit Papier, Schatten, Listenstreifen und den
Einladungssätzen des Boards. Am Bildschirm war das das ganze Board, verkleinert: zu
schwer für den Moment, in dem man ein Menüleisten-Symbol anklickt, nämlich um *mal eben
etwas zu erledigen*. „Fertigwerden beginnt hier" in einer 200-pt-Mulde war der
deutlichste Fall. Neuer Leitsatz: **ein Menüleisten-Panel, das an das Board erinnert,
aber abstrakter ist** — im Stil der Systempanels, minimalistischer als das Board, weil
es in der Menüleiste steht. Damit fiel auch die Anordnung: **drei Abschnitte
untereinander** in einem 340-pt-Panel statt drei Spuren nebeneinander. Das ist die
Umkehr der Korrektur vom 05.09. oben („der Zug läuft nach rechts, nicht nach unten"),
und sie ist bewusst: Jenes Argument galt für ein Tablett, das das Board nachbildet. In
einem Menü ist von oben nach unten die Leserichtung, Titel bleiben lesbar statt
abgeschnitten, und unten ist, wo Fertiges hinsinkt. **Nachtrag vom selben Tag:** Die
Backlog-Zahl stand zuerst in der Fußzeile — am Ende eines Flusses, der dort beginnt,
und als einzige Zahl, mit der man nichts tun konnte. Sie steht jetzt als Kopfzeile ganz
oben; ein Klick darauf öffnet das Board. Verworfen wurden dabei zwei Alternativen: das
Backlog aufklappbar zu machen (der Pull-Weg wäre im Panel vollständig, aber das Panel
fängt an zu planen) und es ganz wegzulassen (das Panel schwiege darüber, woher „Als
Nächstes" gespeist wird). Das gebaute Verhalten steht in SPEC.md („Menüleiste: das
Tablett").

**Ergänzungen, entschieden und umgesetzt am 12.09.2026 (Nutzer)** — das gebaute
Verhalten steht in SPEC.md („Menüleiste: das Tablett" und „Anzeigen in"), hier bleibt
nur die Entscheidung: Das Panel hat sich als Hand bewährt (Zug und
Überblick); fünf Ergänzungen kommen dazu, alle nach dem Maßstab „was man tut, weil man
gerade in einer anderen App steckt":
1. **Symbole vor den Köpfen**, die die Stufe zeigen, nicht dekorieren — `tray`,
   `circle`, `circle.lefthalf.filled`, `checkmark.circle` (seit 14.09.2026 `.fill`, SPEC.md): der Eingang, dann drei
   Kreise, die sich füllen. Systemvokabular, monochrom, sekundär. Das Board behält seine
   Köpfe ohne Symbole: Dort erklärt die Spalte sich über die Karten darin; das Panel
   ist abstrakt und braucht deshalb das Zeichen. Damit ist die Zeile „keine Icons an
   Köpfen" vom 11.09. für das Panel zurückgenommen — für das Board gilt sie weiter.
   **Am 23.09.2026 wieder entfernt:** Neben Apples eigenen Panels (WLAN, Bluetooth)
   wirkten die Köpfe fremd; dort sind Abschnittsköpfe bloßer grauer Text, Symbole
   tragen nur die Zeilen (Messung in der Tabelle unten).
2. **Verweildauer in „In Bearbeitung"** ab derselben Schwelle wie auf dem Board
   (`agingThresholdDays`): das eine Signal, das beim Fertigwerden hilft.
3. **„In Erinnerungen öffnen"** im Kontextmenü, auch für Erledigt-Zeilen (die sonst
   keins haben).
4. **Schnellerfassung ins Backlog** — eine Zeile unter dem Backlog-Kopf, Return legt an.
   **Spannung, benannt:** Am 05.09. stand „kein Anlegen im Element". Das galt dem
   Tablett als Board-Kopie, in dem Anlegen ein zweiter „+"-Knopf gewesen wäre. Für ein
   Menüleisten-Panel ist Erfassen die natürlichste Handlung — der Gedanke kommt, während
   man woanders arbeitet, und das Backlog ist genau der Ort dafür („Get it out of your
   head"). Entschieden für die Erfassung; der Editor bleibt dem Board.
5. **Globaler Kurzbefehl** zum Öffnen, in den Einstellungen setzbar, Vorgabe leer.
**Nachtrag, 12.09.2026 (Nutzer, nach kritischer Durchsicht):** Der Backlog-Kopf ohne
Zeilen las sich als leerer Abschnitt mit „+"; eine Zeile „Auf dem Board" darunter war
ein Flicken, der auf das Fehlende zeigte — dreifach dieselbe Tür (Chevron, Klick,
Zeile), und die Pull-Kette blieb unvollständig. Abgewogen: Abschnitt mit Deckel 3;
reiner Kopf; Kopf als Ablegeziel; Falz am Kopf. Zunächst gebaut: Falz am Kopf,
Vorgabe zu, gemerkt. **Noch am selben Tag ersetzt (Nutzer: Konsistenz zwischen Menü und
App wiegt schwerer als eine eigene Falz):** Alle vier Abschnitte stehen offen und falten
wie die Spalten des Boards — dieselbe Schnittregel (`BacklogFold`), dieselben Wörter,
dieselbe zentrierte Zeile unter dem Stapel, Zustand pro Sitzung. Das Board hat die Zeile
schon; ein zweites Ausklapp-Muster im Panel wäre ein zweites Vokabular. Aufgeklappt
zeigt ein Abschnitt alles, und das Panel wächst nach unten mit; nur ein zu kurzer
Bildschirm begrenzt es, dann scrollt das Panel als Ganzes (kein Abschnitt in sich). Die gemerkte Einstellung
`trayBacklogExpanded` lebte einen Tag und ist wieder entfernt. Zurücklegen ins Backlog
ist erlaubt.
**Nachtrag am selben Abend, nach der Review (Nutzer):** Rechtsklick auf das Symbol öffnet
ein Menü (Board, Einstellungen, Beenden) — nötig, weil das Panel ohne Erinnerungs-Zugriff
nichts zeichnet und im Menüleisten-Modus sonst kein Ausweg bliebe. Der Zug aus Erledigt
heraus ist erlaubt, weil das Panel die eine Absage, die dabei kommen kann, jetzt selbst
sagt. Und die **Trennstriche sind zurück**: Am Nachmittag war gegen Linien und für Luft
entschieden worden; im direkten Bildvergleich trug Luft allein nicht — zwei kurze
Abschnitte übereinander lasen sich als ein Block, und die Systempanels ziehen die Linie.
Die Gruppenluft wurde halbiert, das Panel bleibt gleich hoch.
**Nach der zweiten Review (13.09.2026, Nutzer):** Das Panel hängt linksbündig wie ein
Systemmenü statt zentriert. Als Nächstes und In Bearbeitung falten nicht mehr — der
Nutzer hatte die Falz nur für Backlog und Erledigt verlangt, und der eigene 6er-Deckel
ließ eine gezogene Karte verschwinden. Von 47 nachgeprüften Funden hielten 9, 9 waren
schon behoben, 29 hielten nicht.
**Die Messungen** (Textfeld im nicht aktivierenden Panel, Carbon-Kurzbefehl in der
Sandbox, Hover- und Ablegeglas, Geometrie und Schrift gegen die Systemmenüs) stehen
in CONCEPT.md („Das Menüleisten-Panel: Messungen und Herleitungen").
**Anlage an die Systemmenüs (13.09.2026, Nutzer):** Das Panel hängt, misst und
schreibt wie ein Systemmenü — linke Kante, Innenabstände, Zeilenschrift; die Köpfe in
der Größe, die Apples Panels ihren Köpfen geben (13 pt, nicht die 11 pt eines
Menü-Untertitels). Die Fälligkeit wurde von der Kapsel zum Text, mit reservierter
Spalte pro Abschnitt, damit die Titel auf einer Flucht enden. Escape und Fokusverlust
schließen, „Bearbeiten" steht im Kontextmenü, „Einstellungen …" im Rechtsklick-Menü
tut, was es sagt. Verworfen im selben Zug: Titel an Wortgrenzen kürzen (BACKLOG.md, „Explizit
abgelehnt"). Die Transparenz wurde gegen Apples Panel gemessen und blieb.
**Fußzeile „Board öffnen" (13.09.2026, Nutzer):** Die Entscheidung vom 12.09., keinen
eigenen Board-Knopf zu bauen, weil jede Zeile das Board öffnet, ist zurückgenommen: Im
Menüleisten-Modus gibt es kein Fenster und kein Dock-Symbol, und wer das Board ohne
Karte will, stand vor einem Panel ohne Weg hinein. Als erste Fußzeile über
„Erinnerungen öffnen", mit dem App-Symbol — die eigene App vor der fremden.
**Fußzeile „Erinnerungen öffnen" (13.09.2026, Nutzer unsicher, entschieden dafür):**
Spannung mit Prinzip 1 — eine Zeile Dauer-Chrome mehr. Abgewogen gegen den Rechtsklick
auf das Symbol (der Notausgang, nicht der Ort, an dem man gerade schaut) und gegen
Weglassen (pro Zeile gibt es den Absprung, für die Liste als Ganzes gab es keinen ohne
Umweg über das Board). Entscheidend: Jedes Systempanel endet mit genau dieser Zeile,
und das Board trägt denselben Knopf permanent in der Toolbar — Systemvokabular, kein
Rauschen. Am Fuß, nicht im Kopf: Wege stehen in Apples Panels unten.
Weiterhin nicht: Statistik, Streak, Suche, Filter, Tastaturnavigation über Zeilen, ein
Zustand am Symbol, eine Rückgängig-Zeile.


### Das Menüleisten-Panel: Messungen und Herleitungen (08.–13.09.2026)

Die Bauform des Panels (SPEC.md, „Menüleiste: das Tablett") ist nicht gewählt, sondern
gemessen. Die Pläne, in denen die Messungen standen, sind mit dem Merge gelöscht
(CLAUDE.md, „plans/“); die Befunde, an denen Code hängt, bleiben hier. Die Geschichte der
*Form* — Mulden, Falz, Trennstriche, was der Nutzer wann verwarf — steht im Abschnitt davor.

| Datum | Messung | Ergebnis | Folge |
|---|---|---|---|
| 08.09.2026 | Drag in einem `MenuBarExtra`-Popover (`.window`) | **Negativ.** Der Zug lebt — Preview folgt, Popover bleibt offen —, aber `dropDestination` empfängt nichts, weder `isTargeted` noch der Drop. Gegenprobe mit demselben synthetischen HID-Zug auf dem Board: Karte wechselt die Spalte, die Methode trägt. | Kein `MenuBarExtra`: `NSStatusItem` + eigenes, nicht aktivierendes `NSPanel` (`MenuBarTrayController`). Dort feuern `isTargeted` und Drop, das Panel bleibt offen. |
| 08.09.2026 | Popover schließt bei „Board öffnen"? | **Negativ.** `openWindow` + `NSApp.activate` bringt das Board, das Popover bleibt daneben stehen. | Mit dem eigenen Panel selbst gesteuert: `close()` vor dem Öffnen. |
| 08.09.2026 | Activation Policy zur Laufzeit | **Sauber.** `.accessory` nimmt das Dock-Symbol sofort, `.regular` bringt es zurück. | „Anzeigen in" wirkt sofort, ohne Neustart. |
| 08.09.2026 | `defaultLaunchBehavior(.suppressed)` | Verhindert nur das *Öffnen* der Szene; ein beim Beenden offenes Board stellt macOS trotzdem wieder her. | Im Delegate: Board-Fenster bei Start und `didFinishRestoringWindows` schließen. |
| 08.09.2026 | Nebenbefund | Eine SwiftUI-`Window`-Szene *ist* die App: das Schließen des Boards beendete den Prozess samt Symbol. | `applicationShouldTerminateAfterLastWindowClosed` folgt `AppPresence.quitsWithLastWindow`. |
| 12.09.2026 | Textfeld im nicht aktivierenden Panel | **Positiv.** Finder vorn, Panel offen: Fokus ohne Klick, jeder Tastendruck kam an, Return löste `onSubmit`, Finder blieb aktiv. | Schnellerfassung ohne Aktivierungs-Weiche. |
| 12.09.2026 | `RegisterEventHotKey` (Carbon) in der Sandbox | **Positiv, mit Grenze.** `noErr` und Auslösen aus dem Hintergrund in `.regular` *und* `.accessory`; doppelte Registrierung liefert `-9878`. **Aber:** ⌘Leertaste und ⌘Tab registrieren fehlerfrei und feuern nie — ein systemreserviertes Kürzel meldet sich nicht. | Konfliktmeldung nur für den gemeldeten Fall; die Fußzeile der Einstellungen sagt, dass ein anderweitig belegtes Kürzel bei der anderen App bleibt. |
| 12.09.2026 | Hover- und Ablegeglas (`glassEffect` auf Zeile und Abschnitt) | **Positiv.** Weiche, hellere Glasschicht statt hartem Rechteck; das akzentgetönte Band über dem Zielabschnitt ebenso. Der Zug landete. | Kein Rückfall auf Farbflächen. |
| 13.09.2026 | Geometrie gegen das eigene `NSMenu` und Time Machines | Menü hängt 4 pt links vom Symbol (die Messung vom Vortag las 3 und ließ das Panel 1 pt neben seinen Nachbarn stehen), 1 pt unter der Leiste; Highlight 5 pt vom Rand, Text und Haarlinien 16 pt. Zentriert unter dem Symbol, wie zuvor, sah es anders aus als jedes Menü daneben. | `Board.trayMenuEdgeInset`, `trayPadding`, `trayRowInset`. |
| 13.09.2026 | Schrift gegen Systemmenü und Apples Panels | Zeilen 13 pt regular = `NSFont.menuFont`, Textbreite auf 1 px gleich. Köpfe: ein `NSMenu`-Abschnittskopf ist 11 pt halbfett — aber das ist die *Untergruppe* in einem Menü; Apples Panels (Bluetooth, Bildschirmsynchronisierung) setzen ihre Köpfe **13 pt fett über 13-pt-Zeilen**. Mit 11 pt lasen sich unsere Köpfe als Fußnoten ihrer Zeilen (Nutzer). | Köpfe in `BoardText.header` (13 pt semibold) — dasselbe Token wie der Spaltenkopf des Boards. |
| 23.09.2026 | Köpfe gegen WLAN und Bluetooth, auf diesem Mac fotografiert | Anlass: „die Überschriften sind immer grau, bei anderen Apps nicht“ (Nutzer). Ein erster Versuch ohne Messung setzte die Köpfe 13 pt fett in der Primärfarbe — „sieht weiterhin sehr seltsam und nicht nativ aus“ (Nutzer). Gemessen: Apple setzt **einen** Titel dunkel und fett („WLAN“, „Bluetooth“, mit Schalter). Die Abschnittsköpfe darunter („Persönlicher Hotspot“, „Bekanntes Netzwerk“, „Andere Netzwerke“) sind 13 pt halbfett grau, **ohne Symbol**, bündig mit den Zeilen; Symbole tragen nur die Zeilen, in 26-pt-Kreisen. Die graue Farbe war also richtig, das Symbol vor dem Kopf war das Fremde. | Köpfe als bloßer Text, 13 pt halbfett sekundär; die Stufen-Symbole vom 12.09. entfallen. Nicht übernommen, auf Wunsch des Nutzers: Zeilen bündig unter dem Kopf (schon am 12.09. verworfen, mit 7-pt-Punkten statt Kreis-Symbolen lasen sich sieben gleiche Zeilen) und ein Titel „Glass Kanban“ über allem (eine Zeile ohne Aufgabe). |
| 13.09.2026 | Die Fälligkeit als Kapsel im Menü | Die rote Kapsel des Boards war dreimal gestapelt das Lauteste im Panel und las sich als stehende Anklage (Prinzip 2: Aufmerksamkeit gehört Ereignissen, nicht Dauerzuständen). Menüs setzen Zusatzinfos als Text rechts (Time Machine: „Heute, 08:36"), Erinnerungen schreibt Überfälliges als roten Text. Erste Fassung nahm `overdueFill` als Textfarbe — ~2:1 auf dunklem Glas (Review); „Heute" verlor die Tönung und glich der Verweildauer. | Text statt Kapsel: Überfällig in Systemrot (`Board.overdueText`), Heute in der Textfarbe, Verweildauer sekundär. Titel neben einem Datum endeten ein Wort früher als Titel ohne — deshalb die Spalte pro Abschnitt, nach dem Vorbild der Kürzel-Spalte im `NSMenu`, für Datum *und* Verweildauer. |
| 13.09.2026 | „Einstellungen …" im Rechtsklick-Menü | `NSApp.sendAction(Selector(("showSettingsWindow:")))` wird angenommen und ignoriert — der Eintrag tat zweimal nichts. | `openSettings` aus der SwiftUI-Umgebung des Tabletts, per Notification angestoßen. |
| 13.09.2026 | Escape und Fokusverlust | Das Panel ist Key-Fenster, der Tastendruck kam an, nichts antwortete (Kontrolle: alter Build offen, neuer zu). Nach ⌘-Tab wäre es nicht mehr Key und Escape ginge an die andere App — ein Menü schließt dann. | Lokaler Monitor für Escape (nicht im Textfeld: dort verwirft das erste Escape den Entwurf), `didResignKey` schließt. Kontextmenü und Zug nehmen den Key-Status nicht — gemessen, beide bleiben offen. |
| 13.09.2026 | Das Symbol in der Menüleiste: `rectangle.split.3x1` bei 4× gemessen | 19 × 14 pt Fläche, Rahmen 15 × 12 pt, 1 pt Strich, 1,5 pt Ecken, Trenner in gleichen Dritteln. Drei Spuren für ein Board mit vier Spalten lasen sich als andere App (Nutzer); ein 4x1 gibt es in SF Symbols nicht. Erster Nachbau mit Linien auf ganzen Punkten: auf dem 1×-Display zwei Pixel breite graue Schmierer. | Eigenes Template-Glyph in derselben Geometrie, ein Punkt breiter, jede Linie auf einem halben Punkt (`MenuBarTrayController.boardGlyph`). Am 28.09.2026 abgelöst: 19 × 13 pt, Rahmen 2 pt, Trenner 1 pt (oben, „Das App-Icon"). |
| 13.09.2026 | Die Falz im Panel: Fensterhöhe und Textlage pro Frame aufgezeichnet | **Erste Form:** Zeilen auf der Board-Kurve, Fenster sofort auf die neue Höhe — Zeilen blendeten unter einem längst gesprungenen Kopf ein („heftig, viel zu lang", Nutzer). **Zweite Form:** Zeilen sofort, nur die Kante animiert (0,18 s) — „viel zu schnell", und das ganze Fenster wackelte: zwei Schreiber am Fenster (`preferredContentSize` sprang 538 → 669, die Animation kroch nach; Zuklappen 0,43 s verzögert). **Dritte Form, in Schritten gemessen:** `onGeometryChange` meldet nicht pro Frame, sondern einmal am Ende; AppKits `animator()` zeichnete den Inhalt für die Dauer 8 pt links; die ScrollView legte den Inhalt sofort in Endhöhe aus, zeigte den 16-pt-Rollbalken und rückte alles 8 pt nach links; `NSGlassEffectView` legt seine `contentView` nie aus (Inhalt hing unten, oder war unsichtbar); die Standard-Sizing-Optionen des Hosting-Views banden die Fensterhöhe per Constraint (25 Frames gesetzt, keiner angenommen); `sizeThatFits` legt die Hierarchie aus und lässt sie so (Container 10 Mrd. pt hoch); NSHostingView zentriert eine kleinere Wurzel (Kopf 7 pt tiefer mitten in der Falz). | Ein Schreiber, eine Uhr, eine Verankerung: Die Zeilen laufen auf `Board.foldAnimation`; die Kante fährt per Display-Link in ganzzahligen Frames dieselbe Bézier-Kurve (0,42/0/0,58/1), das Ziel kennt sie aus der Zeilenhöhe × gefaltete Zeilen; der Hosting-View liegt als Geschwister über dem Glas und wird vom Container bemessen; ScrollView nur bei zu kurzem Bildschirm; die SwiftUI-Wurzel bekommt die Panelhöhe ausdrücklich mit und heftet den Inhalt oben an; die Ausgangshöhe misst ein Vorschlag von Höhe 0 (ein füllender Wurzel-View antwortet auf „unendlich" mit „unendlich"). Gemessen: Kopf und Zeilen in jedem Frame an derselben Stelle, nur die Unterkante reist. |
| 13.09.2026 | Projekt-Review, im Lauf nachgeprüft: gibt EventKit dieselbe `EKReminder`-Instanz zweimal aus? | **Nein.** `calendarItem(withIdentifier:)` zweimal hintereinander: zwei Instanzen; eine ungesicherte Titeländerung an der ersten ist weder über die zweite noch über `fetchReminders` sichtbar (Probe ohne Speichern). Drei Review-Befunde, die auf geteilten Instanzen aufbauten (Undo-Grundlage in `updateTicket`, ungesicherte Felder nach gescheitertem Speichern, Erledigt-Datum nach gescheitertem Zug), sind damit widerlegt. | Kein Code geändert. Die Kommentare in `move` und `applyCorrections`, die zwischengespeicherte Instanzen annehmen, beschreiben ein Verhalten, das so nicht gemessen wurde — die Rücksetzungen dort schaden nicht. |
| 13.09.2026 | Aufklappen im Panel auf einem kurzen Bildschirm (Grenze auf 600 pt simuliert) | Zwei Zweige — `ScrollView` bei zu kurzem Bildschirm, bloßer Inhalt sonst — waren zwei Identitäten: Das Aufklappen kippte die Begrenzung, der Abschnitt wurde neu aufgebaut und war wieder zu, die Höhe fiel zurück, die Begrenzung kippte zurück; das Panel blieb bei 538 pt, Erledigt und Fußzeile abgeschnitten, Scrollen half nicht. | Eine Struktur immer: `ScrollView` mit `.scrollIndicators(.never)` und `.basedOnSize`. Nachgeprüft mit derselben simulierten Grenze: Das Aufklappen bleibt offen, das Panel steht bei 600 pt, Scrollen zeigt Erledigt und die Fußzeile; auf dem normalen Bildschirm Kopf und Zeilen in jedem Frame an derselben Stelle, kein Rollbalken. Nebenbefund beim Umbau: Ein Scroll-Container beantwortet die Erstmessung (Vorschlag Höhe 0) mit 0 — das Panel öffnete 10 pt hoch; die Meldung des Inhalts aus derselben Messung zählt jetzt, und nach dem Anzeigen wird einmal abgeglichen. |
| 13.09.2026 | Transparenz gegen Apples Bluetooth-Panel, derselbe Hintergrund | Helligkeit 247,2 gegen 247,1; Durchschein des Hintergrunds (Streifen-Kontrast) 1,15 gegen 2,22, nackt 4,94. Gleiches Material, gleiches Bild. | Nichts geändert — eine Tönung bewegte das Panel von Apples Panels *weg*. |

**Zur Messmethode der Tastaturbefunde:** Die Tastendrücke kamen von der CGEvent-Ebene,
nicht von einer echten Tastatur — CLAUDE.md warnt davor, daraus Befunde abzuleiten. Hier
tragen sie, weil jede Messung eine **Kontrollbedingung** hatte, die dasselbe Ereignis anders
leitete: Beim Textfeld blieb Finder nachweislich aktiv, das Ereignis nahm also dieselbe
Weiche des Fenster-Servers wie ein echter Druck; beim Kurzbefehl lief derselbe synthetische
Druck einmal ins Leere (⌘Leertaste, Spotlight gewinnt) und einmal in unseren Handler.

**Die Richtung des Flusses, leise (14.09.2026).** Auf dem Board läuft Kanban nach rechts,
im Panel nach unten; der Nutzer wollte das verdeutlicht haben, „aber ganz subtil".
Verworfen als Dauerzeichen (Prinzip 1: Rauschen, und es erklärt etwas, das nach dem
ersten Zug bekannt ist): Pfeile oder Chevrons zwischen den Abschnitten, eine Schiene am
linken Rand, ein Farbverlauf von oben nach unten, gestaffelte Einrückung. Gebaut sind
zwei Dinge, die nichts hinzufügen: Die Symbolreihe schließt jetzt — der Erledigt-Kreis
war als einziger wieder leer (`checkmark.circle`), mit `checkmark.circle.fill` liest
sich die Spalte als leer → halb → voll; und die Bewegung gehört dem Ereignis (Prinzip 2):
eine verschobene Zeile kommt in ihrem neuen Abschnitt von der Seite, von der sie kam
(4 pt Versatz zum Einblenden, auf `Board.cardMoveAnimation`), die Falz bleibt der reine
Fade des Boards. Nur die *ankommende* Zeile trägt den Versatz: Das Verschwinden im
alten Abschnitt und das Erscheinen im neuen liegen in einem Render, die alte Zeile
nimmt also die Transition mit, die sie schon hatte — den Fade. Gemessen per Bildfolge
über das Kontextmenü: Zug nach unten, ankommende Zeile 4 px über ihrem Endplatz; Zug
nach oben, 2 px darunter (der Rest der Strecke lag zwischen zwei Frames); die alte Zeile
blendet an Ort und Stelle aus.

## Was hier bewusst *nicht* steht

Listen ohne Herleitung — Ausbaustufen, Abgelehntes, Plattformgrenzen — gehören nach
BACKLOG.md; das gebaute Verhalten nach SPEC.md. Dieses Dokument ist die Begründung hinter
den Entscheidungen, nicht ihre Liste.
