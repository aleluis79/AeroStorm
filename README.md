# AERO STORM

Shmup vertical arcade estilo *Aero Fighters* hecho con **Godot 4.7**, 100%
código y assets generados o libres: pixelfx para los VFX, pixel art original
generado por script con paleta unificada y audio chiptune sintetizado.

![viewport](assets/sprites/player.png)

## Ejecutar

```bash
godot --path .                      # editor
godot --path . res://scenes/main.tscn   # jugar
```

Ventana 576x1024 (viewport interno 288x512, pixel art con filtro nearest).

## Controles

| Acción | Teclado | Gamepad |
|---|---|---|
| Mover | WASD / flechas | stick izquierdo / cruz |
| Disparo | automático | automático |
| Focus (precisión) | Shift | R1/R2 |
| Bomba | Espacio / X / clic | A / B |
| Pausa | P / Esc | Start |
| Salir del juego | Q (en título, pausa o game over) | — |
| Volver al título | T (en pausa o game over) | — |
| Confirmar | Enter / Espacio | A |
| Mute | M | — |
| Fullscreen | F11 / Alt+Enter / F | — |
| Captura PNG | F12 | — |

Si el window manager ignora la petición de fullscreen (XWayland bajo
GNOME/mutter y algunos WMs en tiling lo hacen), el juego verifica la
geometría real de la ventana a los 0.4 s y, si no cambió, aplica
borderless+maximizado como respaldo. El HUD muestra el estado
(`FULLSCREEN ON/OFF/(MAX)`) para diagnosticar de un vistazo.

## Mecánicas

- **Chain de score**: cada kill dentro de 2.5 s sube el multiplicador
  (+0.1, máx x10). Un hit del jugador lo rompe. Los gems y bonos de
  tiempo puntúan con el multiplicador actual sin tocar el chain.
- **Power-ups**: `POWER` sube el nivel de arma (4 niveles, misiles teledirigidos
  desde el 3), `BOMB` da bomba extra, `GEM` da puntos. Imán a 64 px del jugador.
- **Bomba**: limpia balas, daña todo en pantalla e invencibilidad breve
  (shield pixelfx `divine_shield`).
- **5 enemigos** con IA propia (drone, weaver, kamikaze que te persigue,
  gunship en abanico, bomber con bombas pesadas) y **jefe por stage** con
  3 fases y 4 patrones de ataque.
- **Olas deterministas**: la misma semilla genera siempre el mismo timeline
  (formaciones line/vee/column/sine_stream/pincer/burst).
- **Records** persistentes en `user://aerostorm.cfg`.

## Arquitectura

```
scripts/
  autoload/    EventBus, GameState, AudioManager, FxManager, Juice
  logic/       ScoreSystem, WeaponTable, EnemyStats, WaveGenerator,
               SaveSystem  (puros, sin nodos, 100% testeados)
  *.gd         entidades y sistemas de escena
  ui/          HUD y TitleScreen construidos en código
scenes/        player, bullet, enemy, boss, powerup, main
assets/
  fx/          hojas pixelfx (Aseprite JSON + PNG)
  sprites/     hojas generadas por tools/gen_sprites.gd
  audio/       SFX y música generados por tools/gen_audio.gd
  fonts/       Press Start 2P (OFL)
tests/         suite unitaria + smoke de gameplay headless
tools/         generadores y captura visual (ver abajo)
```

Convenciones: tipado estático estricto, comunicación por señales
(`EventBus`), nada de referencias cruzadas entre escenas, FX pooled
(`FxManager`, máx 96 activos), hit-stop/shake/flash centralizados (`Juice`).

## Tests

```bash
godot --headless --path . --script res://tests/test_runner.gd    # 588 asserts
godot --headless --path . --script res://tests/smoke_gameplay.gd # run completo:
                                                                 # spawn, boss,
                                                                 # stage+, muerte
```

Ambos salen con código != 0 si algo falla (CI-ready).

## Herramientas

```bash
godot --headless --path . --script res://tools/gen_sprites.gd  # regenera sprites
godot --headless --path . --script res://tools/gen_audio.gd    # regenera audio
godot --path . --script res://tools/capture.gd -- play /tmp/shot.png  # captura real
godot --headless --path . --script res://tools/inspect_png.gd -- /tmp/shot.png  # QA ASCII
godot --path . --script res://tools/probe_keys.gd    # pausa/fullscreen end-to-end
godot --path . --script res://tools/probe_boom2.gd   # ciclo de vida de explosiones
godot --headless --path . --script res://tools/probe_blob.gd -- /tmp/shot.png  # blobs de una captura
godot --path . --script res://tools/probe_quit.gd  # salir al titulo/exit end-to-end
godot --headless --path . --import                 # reimporta assets tras regenerarlos
```

**Importante**: el juego carga los recursos *importados* (`.godot/imported/`),
no los ficheros fuente; Godot no reimporta en tiempo de ejecución. Tras
regenerar audio o sprites hay que pasar `--import` (o abrir el proyecto una
vez en el editor), si no el juego seguirá usando la versión vieja en caché.
El smoke test lo vigila con una aserción de duración; `tools/probe_music.gd`
imprime lo que el juego carga realmente para diagnosticar.

`capture.gd`, `probe_keys.gd` y `probe_boom2.gd` necesitan display
(`DISPLAY=:0`); `inspect_png.gd` re-muestrea un PNG a ASCII para revisar
composición sin ver la imagen. `probe_keys.gd` inyecta teclas sintéticas y
verifica pausa (incluido auto-repeat/echo) y fullscreen; `probe_boom2.gd`
imprime el timeline de frame/visibilidad/brillo de una `big_explosion`.
`probe_blob.gd` segmenta una captura por luminancia y reporta centro, tamaño
y color medio de cada blob: sirve para identificar qué entidad aparece en un
reporte visual sin poder ver la imagen.

## Assets y licencias

- **VFX**: hojas renderizadas con [pixelfx](https://github.com/patch-gg/pixelfx)
  (`node_modules/pixelfx`).
- **Sprites y audio**: generados por scripts propios de este repo. La música
  se compone por secciones (no un loop corto): stage1 ~59 s con ocho secciones
  de acordes/motivos distintos y title ~30 s en tres pasadas con capas
  acumulativas; regenerar con `gen_audio.gd`.
- **Fuente**: Press Start 2P (SIL OFL).
- Para añadir assets free de itch.io (tag *Godot*), colócalos en
  `assets/` y registra las escenas/hojas en los scripts correspondientes;
  `SheetCache` y `FxManager` cargan cualquier hoja Aseprite-JSON compatible.