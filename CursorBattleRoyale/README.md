# Trash Battle Royale

Trash Battle Royale ist ein plattformübergreifendes Swift-MVP für macOS, iOS und iPadOS. Die Spielfigur ist eine Mülltonne. Spieler wachsen, sammeln Punkte, fressen kleinere Gegner und kämpfen in Raumkarten gegeneinander.

## Projektarchitektur

```text
TrashBattleRoyale/
  SharedGameKit/        Gemeinsame Modelle, Physik, Regeln, Netzwerkpakete
  macOSApp/             SwiftUI- und SpriteKit-Mac-Client
  iOSApp/               SwiftUI-/SpriteKit-Touch-Client als iOS-kompatibles Modul
  GameServer/           Lokaler serverautoritiver WebSocket-Server
  Tests/                Unit- und Integrationstests für Kernlogik
  README.md
```

`SharedGameKit` enthält die gemeinsame Codebasis für Spieler, Welten, Dash, Kollisionen, Eliminierung, Interpolation, Bots, lokale Profile und alle versionierten Netzwerkpakete. Der Server nutzt dieselbe Bibliothek und bestimmt Positionen, Kollisionsimpulse, Dashes und Rundenstatus autoritativ.

## Voraussetzungen

- macOS 14 oder neuer
- Xcode/Swift Toolchain mit Swift 6
- iOS 17/iPadOS 17 für den iOS-Client

## Server starten

```bash
cd TrashBattleRoyale
swift run GameServer 8080
```

Der Server lauscht danach auf allen Netzwerkinterfaces und stellt alle Standardwelten online bereit:

```text
ws://0.0.0.0:8080
```

Auf demselben Mac kann der Simulator weiter `ws://127.0.0.1:8080` verwenden. Auf einem echten iPhone/iPad muss als Serveradresse die LAN-IP oder eine öffentliche `wss://`-Adresse übergeben werden.

## Browser-Version

Der Browser-Client liegt unter `sites/trash-battle-royale/dist/` im Repository.
Starte den Swift-Spielserver und öffne dort `index.html`. Für den lokalen
Test ist `ws://127.0.0.1:8080` voreingestellt. Wähle nach dem Verbinden
eine Welt. Maus oder Touch setzen das Bewegungsziel, Klick, Leertaste
oder der Blitz-Button lösen einen Dash aus.

Für Internet-Partien braucht der Swift-Spielserver einen dauerhaft
erreichbaren macOS-Host mit TLS-WebSocket-Proxy. Trage dessen `wss://`-Adresse
unter „Spielserver“ ein oder gib sie URL-kodiert als Parameter `server` an.
Das Hosting der Webseite startet den Swift-Spielserver nicht.

### Mac als Internet-Spielserver

Im Hauptordner des Repositorys startet `node scripts/mac-server.mjs start`
den Spielserver, die Browser-Seite und einen Cloudflare Quick Tunnel.
Der ausgegebene Link ist die aktuelle Spieladresse. Klicke dort auf
„Verbinden“ und wähle eine Welt. `node scripts/mac-server.mjs stop`
beendet die Sitzung einschließlich des Tunnels.

Die Einrichtung erwartet ein gebautes `GameServer`-Programm und das offizielle
macOS-arm64-Programm `cloudflared` unter `.runtime/bin/`.
Baue den Server mit `swift build --product GameServer` im Ordner
`CursorBattleRoyale`. Lokale Programme, Protokolle und die aktuelle
Tunneladresse liegen im ausgeschlossenen Ordner `.runtime/`.

Der Mac bleibt während der laufenden Sitzung automatisch wach.
Ausschalten, Abmelden, Zuklappen oder eine unterbrochene Internetverbindung
können die Erreichbarkeit beenden. Nach einem Tunnel-Neustart kann sich
der Link ändern. Es gibt keinen automatischen Start nach einem Neustart.
Cloudflare Quick Tunnels sind für Testpartien gedacht und haben keine
Verfügbarkeitsgarantie.

## macOS-App starten

```bash
cd TrashBattleRoyale
swift run macOSApp
```

Die macOS-App kann sich über die Einstellungen mit dem Server verbinden. Die Serveradresse ist im Einstellungsbildschirm änderbar.

## iOS-App starten

Das `iOSApp`-Target enthält den SwiftUI-/SpriteKit-Root-View `CursorBattleRoyaleIOSRoot`. Es ist für ein iOS-17-App-Target vorbereitet und spielt nur online über den WebSocket-Server. Für ein echtes iPhone/iPad-Deployment kann dieses Package in Xcode eingebunden und `CursorBattleRoyaleIOSRoot(serverURLString:)` als App-Root verwendet werden.

## Steuerung

Mac:

- Maus bewegt den virtuellen Cursor mit begrenzter Maximalgeschwindigkeit.
- Linksklick oder Leertaste löst Dash aus.
- Escape pausiert und stellt den Systemcursor wieder her.
- Taste `E` sendet ein kurzes GG-Emote.

iPhone/iPad:

- Fingerberührung setzt ein Bewegungsziel.
- Ziehen aktualisiert das Ziel.
- Loslassen bremst ab.
- Doppeltipp mit kurzem Abstand oder der Dash-Button löst Dash aus.
- Der virtuelle Cursor wird leicht versetzt dargestellt, damit der Finger ihn nicht verdeckt.

## Aktuelle Funktionen

- Gemeinsames Swift Package für Spielregeln, Modelle und Netzwerkprotokoll
- Serverautoritiver lokaler WebSocket-Server
- Öffentliche und private Weltstruktur mit Code-Unterstützung
- Vier MVP-Weltdefinitionen: Classic Circle, Moving Islands, Gravity Chaos, Peaceful Hub
- Battle Royale vollständig spielbar
- Weitere Modi architektonisch vorbereitet: Knockout, Team Battle, Coin Rush
- Bots auf Serverseite und im Offline-Modus
- Dash-Abklingzeit, Kollision, Knockback, Eliminierungstimer
- Snapshot-Interpolation und begrenzte Extrapolation
- Ping/Pong-Pakete und Verbindungsstatus
- SpriteKit-Arena mit Cursor-Skins aus einfachen Formen
- Lokales Profilmodell mit Statistikfeldern

## Tests ausführen

```bash
cd TrashBattleRoyale
swift run TestRunner
```

Die Tests laufen als eigenständiger Swift-TestRunner, weil manche Command-Line-Tools-Installationen weder `XCTest` noch das neue `Testing`-Modul bereitstellen. Sie prüfen Bewegung, Maximalgeschwindigkeit, Dash-Cooldown, Kollisionsimpulse, Eliminierung, Gewinnerbestimmung, Weltbeitritt, Weltverlassen, private Welten, Netzwerk-Codierung und -Decodierung, Interpolation und einen simulierten Integrationsablauf.

## Bekannte Einschränkungen

- Der iOS-Code ist als Package-Modul vorbereitet; ein vollwertiges `.xcodeproj`/App-Icon/Signing-Setup ist nicht enthalten.
- Audio ist als austauschbare Schicht vorgesehen, aber im MVP werden noch keine externen oder synthetischen Sounds abgespielt.
- Reconnect-UI und Wiederbeitritt sind protokollseitig vorbereitet, aber noch nicht vollständig persistiert.
- Moving Islands, Gravity Chaos und Peaceful Hub besitzen echte Weltdefinitionen und Basiseffekte; der vollständig polierte Modusumfang folgt nach Battle Royale.

## Geplante Erweiterungen

Benutzerkonten, Freundeslisten, globale Ranglisten, Matchmaking, Clans, Turniere, saisonale Welten, Karteneditor, Replay-System, Sprachchat, plattformübergreifende Einladungslinks, öffentliche dedizierte Server und ein kosmetischer Shop ohne spielerische Vorteile.
