# Pac-Man HHS – Backend

Pac-Man im Schul-Look: Der Schüler sammelt **Noten**. **1.0** bringt Punkte, **5.0** kostet HP. Die **Lehrer** jagen ihn.
Godot 4.7, GDScript, keine Addons. Läuft offline.

## Spielregeln

| Element | Zeichen | Wirkung |
|---|---|---|
| Note 1.0 | `.` | +10 Punkte, Combo bis x5, wenn schnell hintereinander gesammelt (< 0,6 s) |
| Note 5.0 | `x` | −25 HP (ab Ehrenrunde mehr, max. −50). HP 0 → −1 Leben, HP wieder voll |
| Red Bull (Power-up) | (zufällig) | +50; Geister haben 7 s Angst (wird kürzer): sie werden **rot**, **laufen nach Hause** (Ziel = Geisterhaus) und können unterwegs gefangen werden: 200/400/800/1600. **6 pro Level an zufälligen Stellen** (jede Ehrenrunde einer weniger, min. 3), nie direkt am Start und nie nebeneinander. `S` in der Karte wird zu einer normalen 1.0 |
| Pausenbrot | `B` | +25 HP |
| Lehrer berührt | – | −1 Leben |
| Versetzung | – | alle 1000 Punkte +1 Leben (max. 5) |
| Level geschafft | – | alle 1.0 eingesammelt (5.0 müssen nicht weg) |
| Zeugnis | – | Game Over zeigt Score, Notenschnitt und Bewertung („Sehr gut“ … „Mangelhaft – Ehrenrunde!“) + Top 5 |

**Geister:** **Merz** jagt direkt, **KI** zielt 4 Felder vor den Schüler („ahnt deinen Weg“), **DB** läuft zufällige Runden („kommt, wann er will“), **Job** jagt nur aus der Ferne. Bilder und KI-Verhalten stehen in `GameManager.TEACHERS`.
Stundenplan: „Pause“ (Scatter, jeder in seine Ecke) und „Unterricht“ (Chase) wechseln sich ab.

## Cyclic field nesting

1. **Zyklisches Feld (Torus):** Wer links rausläuft, kommt rechts wieder rein, oben ↔ unten genauso. Lehrer-KI und Abstände rechnen auch durch den Rand (`GridMath.torus_*`).
2. **Zyklische Level:** Klasse 5 → 6 → 7 → wieder Klasse 5 als „Ehrenrunde 1“, 2, … Jede Runde: Lehrer schneller, Spickzettel kürzer, 5.0 härter, immer mit Obergrenzen (`LevelCatalog.difficulty`).

## Messe-Betrieb

- Spiel startet erst mit einer Pfeiltaste, spielt also nie von allein.
- **Idle-Reset:** 60 s ohne Eingabe → frisches Spiel für den nächsten Gast.
- Game Over → nach 20 s automatisch neues Spiel (Enter = sofort).
- **P** = Pause, **Esc** = Frage „Spiel wirklich beenden?“ (`QuitDialog`): **Ja, beenden** schließt das Programm (`GameManager.esc_quits`), **Nein** / nochmal Esc spielt weiter. Solange die Frage offen ist, steht das Spiel still; nach 60 s ohne Eingabe startet ein neues Spiel. Der Button „Zur Spielauswahl“ in Pause/Zeugnis geht zurück zum Titelbildschirm; im Web-Build übernimmt das die Launcher-Seite. `GameManager.exit_quits_app = true` beendet stattdessen das Programm (nur sinnvoll, wenn ein externer Launcher es neu startet).
- Highscores (Top 5) liegen lokal in `user://highscores.cfg` und bleiben zwischen Gästen erhalten. Zurücksetzen mit `Highscores.new().clear()`.

## Auflösung

Das Spiel rechnet in **640×360** und wird auf **1920×1080** hochskaliert (×3, `stretch/mode = canvas_items`, `scale_mode = integer`, Texturfilter *Nearest*). Text bleibt scharf, Pixel-Art bleibt pixelig. Auf kleineren Bildschirmen wird ganzzahlig verkleinert (z. B. ×2 = 1280×720) mit schwarzem Rand.
Layout: links Infos (Score, Schnitt, HP, Leben, Combo), Mitte das Labyrinth (Zoom 1), rechts Klasse, „Noch N × 1.0“ und Steuerung.
**Vollbild ist eingestellt** (`window/size/mode = 3`). **F11** schaltet zwischen Vollbild und Fenster um. Alte Builds: mit `./pacman.x86_64 --fullscreen` starten.
Streng pixelgenaue Darstellung (auch Text pixelig): `window/stretch/mode = "viewport"`.

## Grafiken austauschen

Ohne eigene Grafik zeichnet der Code Platzhalter. Sobald eine Grafik da ist, verschwindet der Platzhalter automatisch. Größe: **16×16 px** pro Feld (`Level.tile_size`).
**SVG-Import:** `svg/scale = 0.375` (128 px → 48 px Textur) und am Sprite `scale = 1/3` → genau 1 Feld, auf 1080p pixelgenau scharf. Eingebaut sind: `player/player.svg`, `ghosts/{merz,ki,db,job}.svg`, `items/powerup.svg` (Power-up, Red Bull). `items/star.svg` (Goldstern) liegt als Alternative bereit: in `collectible.tscn` und `main_menu.gd` den Pfad tauschen.

| Was | Wo | Wie |
|---|---|---|
| **Spieler** | `scenes/player/player.tscn` → `Sprite` | Aktuell `assets/sprites/player/player.svg`. Austauschen: neue Textur auf `Sprite` ziehen, oder `AnimatedSprite2D` mit `move`/`death`. `rotate_sprite = false` (Gesicht wird nur gespiegelt); für Pac-Man-artige Figuren `true` |
| **Geister** | `scripts/game/game_manager.gd` → `TEACHERS` | Pro Geist `"texture": preload("res://assets/sprites/ghosts/….svg")`. Das Bild wird automatisch auf ein Feld skaliert. Angst = blau eingefärbt, gefangen = durchsichtig |
| **Items** | `scenes/level/collectible.tscn` → `Sprite` | Im SpriteFrames-Panel eine Animation `good`, `bad`, `cheat_sheet` oder `sandwich` anlegen und das Bild hineinziehen. Ohne Animation bleibt der Platzhalter (z. B. „1.0“-Text) |
| **Wände / Boden** | `scenes/main/main.tscn` → Node `Level` | Im Inspector `wall_texture` (eine 16×16-Kachel) und optional `floor_texture` setzen |
| **Hintergrund** | `scenes/main/main.tscn` → `Background/Image` | Aktuell `assets/backgrounds/school_hall.png` (Foto der Schule, verpixelt). `texture` tauschen; `modulate` regelt die Helligkeit. Damit das Labyrinth lesbar bleibt, zeichnet `Level` dunklen Boden unter die Gänge (`floor_color`, Alpha 0 = durchsichtig) |

Schritte in Godot (Beispiel Spieler):
1. PNG nach `assets/sprites/` ziehen.
2. `player.tscn` öffnen → Rechtsklick auf `Player` → *Add Child Node* → `AnimatedSprite2D` → umbenennen in `Sprite`.
3. Inspector → *Sprite Frames* → *New SpriteFrames* → unten im SpriteFrames-Panel Animation `move` anlegen, Frames hineinziehen; dasselbe für `death`.
4. Speichern, F5. Fertig: Platzhalter weg, Sprite dreht sich mit.

Warum das funktioniert: `_draw()` stammt aus `CanvasItem` und wird in `Player`, `Ghost`, `Collectible` und `Level` überschrieben. Am Anfang prüft jede Version `sprite()` bzw. die Textur und zeichnet nur ohne Grafik den Platzhalter.

## Bildschirme (Frontend)

| Szene | Skript | Wann |
|---|---|---|
| `scenes/ui/main_menu.tscn` | `main_menu.gd` | Vor der ersten Taste: Titel, die 4 Geister mit Bild und Verhalten, Legende, Highscore |
| `scenes/ui/hud.tscn` | `hud.gd` | Während des Spiels: links Score/Schnitt/HP/Leben/Combo, rechts Klasse/„Noch N × 1.0“/Steuerung |
| `scenes/ui/pause_menu.tscn` | `pause_menu.gd` | P: Weiter / Neu starten / Zur Spielauswahl (↑↓ + Enter) |
| `scenes/ui/game_over.tscn` | `game_over_screen.gd` | Zeugnis auf „Papier“: Punkte, Schnitt, gesammelte 1.0, erreichte Klasse, „Gefangen von“, Stempel mit Bewertung; daneben Bestenliste und Buttons; nach 20 s neues Spiel |

Farben, Schriftgrößen und Buttons für alle Menüs: `scripts/ui/ui_style.gd`. Dort zentral ändern.

## Architektur

```
scenes/main/main.tscn            GameManager (Root) + Camera2D + Level + HUD
scripts/core/grid_math.gd        Torus-Mathe (statisch, rein)
scripts/core/grid_mover.gd       Bewegung auf Feldern, Abbiegen nur in der Feldmitte (Spieler + Lehrer)
scripts/level/level_data.gd      ASCII-Karte → Daten + Validierung (Erreichbarkeit, Spawns …)
scripts/level/level_catalog.gd   Karten, Zyklus, Schwierigkeit
scripts/level/level.gd           Node: zeichnet Wände, verwaltet Items
scripts/level/collectible.gd     Node: eine Note / Spickzettel / Pausenbrot (Platzhalter-Grafik)
scripts/player/player.gd         Node: Eingabe, Bewegung, Todesanimation
scripts/enemies/ghost_brain.gd   Lehrer-KI (rein, mit Seed deterministisch)
scripts/enemies/ghost.gd         Node: Lehrer
scripts/game/game_session.gd     Score, HP, Leben, Combo, Notenschnitt (rein)
scripts/game/highscores.gd       Top 5 in user://
scripts/game/game_manager.gd     Zustände, Ablauf, Kollisionen
scripts/ui/hud.gd                Minimal-HUD, im Code gebaut
```

**Rein vs. Node:** Die ganze Logik steckt in `RefCounted`-Klassen ohne Szene und ist deshalb ohne Fenster testbar. Nodes zeichnen nur und reichen weiter.
**Keine Physik:** Einsammeln und Berührung laufen über Felder und Abstände, nicht über Area2D. Das ist deterministisch und vermeidet den Bug „Einsammeln beim Teleport“.
**Feste Reihenfolge pro Frame** (`GameManager.advance`): Stundenplan → Spieler bewegt sich (Items) → Lehrer bewegen sich → Berührung.

### Zustände (GameManager.State)

`READY → PLAYING → (DYING → READY | GAME_OVER) / LEVEL_CLEAR → READY (nächstes Level)`, `PLAYING ↔ PAUSED`.

## Schnittstellen für das Team

| Wer | Was |
|---|---|
| Artist 1 | Spieler, Lehrer, Items: siehe „Grafiken austauschen“ |
| Artist 2 | Wände, Boden, Hintergrund: siehe „Grafiken austauschen“. Neue Karten als ASCII in `LevelCatalog.MAPS` (Legende oben, `#` Wand, `P` Spieler, `G` Lehrer). `just test` prüft, ob sie gültig sind |
| Artist 3 / Dev 3 (UI) | `Hud` darf ersetzt werden; der GameManager ruft nur `set_score`, `set_health`, `set_lives`, `set_combo`, `set_average`, `set_level_title`, `set_remaining`, `show_message`, `hide_message` |
| Sounds | Signale anhängen: `GameSession.score_changed/life_lost/extra_life_awarded/game_over`, `GameManager.state_changed/level_started`, `Player.died` |
| Launcher (Browser) | Web-Build schickt `window.parent.postMessage({source:'pacmanhhs', type:'exit'\|'score', value})` |

## Tests

```bash
just test            # alle Tests (130), headless, ca. 2 s
just test grid       # nur Dateien mit "grid" im Namen
just watch           # bei jeder Änderung neu
```

Eigener Mini-Runner (`tests/run_tests.gd`, kein Addon nötig). Jede `tests/test_*.gd` erbt von `TestCase`, und jede `test_*`-Methode ist ein Test. Exit-Code 1 bei Fehlern, also auch für CI/Git-Hooks geeignet.
Die Integrationstests laden die echte `main.tscn` mit kleinen Testkarten und steuern die Zeit selbst (`manual_step`, `advance(dt)`).
