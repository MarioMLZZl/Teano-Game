# Teano Game

Gioco 3D in terza persona per esplorare Teano (CE, Italia), sviluppato con **Godot 4.3**.
Le strade e gli edifici sono generati dai dati **OpenStreetMap**.

## Avvio

1. Apri il progetto con Godot 4.3+ (`project.godot`).
2. Premi **F5** per avviare il gioco.

## Comandi

| Tasto | Azione |
|-------|--------|
| W A S D | Muoviti |
| Mouse | Guarda intorno |
| Shift | Corri |
| Space | Salta |
| Esc | Libera il mouse (clic per catturarlo di nuovo) |

## Comandi touch (telefono)

L'interfaccia touch compare automaticamente al primo tocco dello schermo:

|Zona | Azione |
|-----|--------|
| Metà sinistra | Joystick virtuale per muoversi |
| Metà destra (swipe) | Gira lo sguardo / guarda intorno |
| Pulsante SALTA | Salta |
| Pulsante CORRI | Corri (tenere premuto) |

Su telefono è consigliata l'**orientazione orizzontale** e l'esportazione Android con Godot.

## Struttura

- `scenes/Main.tscn` — scena principale
- `scenes/Player.tscn` — personaggio in terza persona (CharacterBody3D + camera orbitale)
- `scripts/player.gd` — controller di movimento
- `scripts/main.gd` — ambiente, luce, suolo, UI e spawn del giocatore
- `scripts/city_builder.gd` — genera mesh di strade ed edifici e collision dal JSON
- `data/teano_data.json` — geometria della città in coordinate locali (1 unità = 1 metro)

## Dati

Geometria derivata da **© OpenStreetMap contributors**, dati sotto **ODbL 1.0** — https://www.openstreetmap.org/copyright
Estratti via Overpass API (strade `highway=*`, edifici `building=*`) nell'area di Teano
(centro: 41.26205, 14.05577). Altezze edifici da tag `height` / `building:levels`, con default 7.5 m.
