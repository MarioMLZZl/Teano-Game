# Teano Game

Gioco 3D di **guida in terza persona** per esplorare Teano (CE, Italia), sviluppato con **Godot 4.3**.
Le strade e gli edifici sono generati dai dati **OpenStreetMap**.

## Avvio

1. Apri il progetto con Godot 4.3+ (`project.godot`).
2. Premi **F5** per avviare il gioco.

Sei alla guida di un'auto: accelera, sterza e frena per girare per le vie di Teano.

## Comandi

| Tasto | Azione |
|-------|--------|
| W / S (o frecce) | Accelera / frena e retromarcia |
| A / D (o frecce) | Sterza |
| Space | Freno a mano |
| Mouse | Gira lo sguardo |
| Esc | Libera il mouse (clic per catturarlo di nuovo) |

## Comandi touch (telefono)

L'interfaccia touch compare automaticamente al primo tocco dello schermo:

| Zona | Azione |
|------|--------|
| Metà sinistra | Joystick: accelerazione/frenata (su/giù) e sterzata (sinistra/destra) |
| Metà destra (swipe) | Gira lo sguardo / guarda intorno |
| Pulsante FRENO | Freno a mano (tenere premuto) |

Su telefono è consigliata l'**orientazione orizzontale** e l'esportazione Android con Godot
(preset `Android` già configurato in `export_presets.cfg`).

## Grafica

- Facciate degli edifici con **finestre** generate da shader (`shaders/building.gdshader`)
- Tetti con materiale distinto e colori variabili per edificio
- **Segnaletica stradale** tratteggiata (`shaders/road.gdshader`)
- **Marciapiedi** rialzati con bordure lungo le strade principali
- **Alberi** ai bordi delle strade (MultiMesh)
- Nebbia atmosferica e cielo dinamico

## Monumenti di Teano

La città include modelli 3D semplificati dei monumenti reali (posizioni da OpenStreetMap):
Cattedrale di San Clemente, Teatro Romano, Porta Roma, Basilica San Paride ad fontem,
Santuario di Santa Reparata e altri. Ogni monumento ha un'etichetta con il nome.
I modelli sono ispirati a foto di Wikimedia Commons.

## Versione web (HTML)

Esporta la preset **Web** con Godot: Progetto → Esporta → Web, oppure da terminale:

```
godot --headless --export-release "Web" build/index.html
```

Servi la cartella `build/` con un qualsiasi web server (es. `python3 -m http.server`)
oppure attiva **GitHub Pages** sul repository. La build usa la variante *nothreads*,
quindi non richiede intestazioni COOP/COEP speciali.

## Minimappa e spawn

- In **alto a sinistra** c'è la minimappa con strade, isolati e monumenti;
  il puntino rosso segue l'auto (generata da `tools/make_minimap.py`).
- L'auto spawnna al **centro storico di Teano**, in piazza del monumento
  Garibaldi-Vittorio Emanuele.

## Struttura

- `scenes/Main.tscn` — scena principale
- `scenes/Car.tscn` — auto con fisica di guida arcade e 4 ruote animate
- `scripts/car.gd` — fisica di guida arcade, telecamera inseguimento, modello auto
- `scripts/main.gd` — ambiente, luce, nebbia, suolo, UI e spawn dell'auto
- `scripts/city_builder.gd` — genera mesh di strade, marciapiedi, edifici e alberi
- `scripts/touch_controls.gd` — joystick e pulsanti touch
- `scripts/landmarks.gd` — modelli 3D dei monumenti
- `data/landmarks.json` — posizioni dei monumenti
- `shaders/` — shader di facciate e strade
- `data/teano_data.json` — geometria della città in coordinate locali (1 unità = 1 metro)

## Dati

Geometria derivata da **© OpenStreetMap contributors**, dati sotto **ODbL 1.0** — https://www.openstreetmap.org/copyright
Estratti via Overpass API (strade `highway=*`, edifici `building=*`) nell'area di Teano
(centro: 41.26205, 14.05577). Altezze edifici da tag `height` / `building:levels`, con default 7.5 m.
