# Hoopee — basado en VIctory

**VIctory para Windows 10 + NVIDIA sin mesh shaders (GTX 10xx).**

Hoopee es una versión de [VIctory AMD](docs/README-victory-amd.md), la capa de compatibilidad de Xbox Series para PC, adaptada para
correr el dump de GTA VI de Xbox Series en **Windows 10** con **placas NVIDIA que no tienen mesh shaders**, como la
GTX 1080.

> **Este repositorio no trae ningún archivo del juego.** Necesitás tu propio dump, sacado de una copia que hayas comprado.

> **Estado: experimental.** El juego arranca, entra al mundo y se dibuja casi completo, pero en una GTX 1080 anda a
> **pocos fps (2-5 en las pruebas)**. Sirve para verlo funcionar, no para jugarlo de corrido.

*English summary at the end.*

---

## Qué cambia respecto de VIctory AMD

La versión AMD necesita mesh shaders y SV_Barycentrics, que llegaron con las RTX 20 / RX 6000. En una GTX 10xx, cerca
del 30 % de lo que dibuja el juego se descartaba y el mundo se veía cortado. Esta versión agrega:

- **Emulación de mesh shaders.** Cada mesh shader del juego se traduce a:
  - un **compute shader** que calcula los vértices y triángulos de cada grupo y los guarda en un buffer;
  - un **vertex shader** que después los dibuja de la forma clásica.

  Funciona con dibujos directos e indirectos (`ExecuteIndirect`). El compute shader escribe él mismo los argumentos
  del dibujo, así que queda **una sola barrera por dibujo**. Cuando el mesh shader no tiene salidas por primitiva, se
  dibuja **indexado**, así que cada vértice se calcula una vez y no tres.
- **Ajustes de detalle del juego**, portados de VIctory-xmem: distancia de modelos detallados, descarte de objetos
  chicos, LOD de autos, resolución y cascadas de sombras, sombras del pasto, volumétricos y teselado de árboles. Se
  controlan con variables de entorno y se aplican al cargar el juego.
- **`VICTORY_PRESSURE_CAP=0`:** evita que VIctory pase a grabar los cuadros con un solo hilo cuando la memoria del
  sistema está justa.
- **Lanzadores `.cmd` listos**, con configuración pensada para una placa de 8 GB y 16 GB de RAM.

## Requisitos

| | Probado con |
|---|---|
| Sistema | Windows 10 22H2 (19045). En Windows 11 debería funcionar igual. |
| Placa | NVIDIA GTX 1080 8 GB. Otras GTX 10xx/16xx deberían andar parecido o peor. |
| Procesador | Ryzen 5 4500 (6 núcleos) |
| RAM | 16 GB. Hace falta un **archivo de paginación grande** (ver el paso 4). |
| Disco | ~10 GB libres para la caché de shaders y pipelines. Un SSD ayuda mucho. |
| Juego | Dump de GTA VI de Xbox Series, versión 1.0.2.1 (`game_scarlett_master.exe`, `shaders.rpf`, etc.) |

Para compilar hacen falta:

- [Rust](https://rustup.rs). La versión correcta se instala sola, por `rust-toolchain.toml`.
- [Build Tools de Visual Studio](https://visualstudio.microsoft.com/es/visual-cpp-build-tools/), con la carga de
  trabajo **"Desarrollo para el escritorio con C++"**.

## Instalación paso a paso

Todos los lanzadores están en [`lanzadores-windows/`](lanzadores-windows/).

1. **Descargá este repositorio** (botón *Code → Download ZIP*, o `git clone`) y descomprimilo en una carpeta con
   espacio libre.
2. **Compilá VIctory.** Ejecutá `lanzadores-windows\compilar.cmd`. Baja el D3D12 Agility SDK, que en Windows 10 hace
   falta para shader model 6.6+, y compila `target\release\victory.exe`. La primera vez tarda varios minutos.
3. **Configurá la carpeta del juego.** Abrí `lanzadores-windows\config.cmd` con el Bloc de notas y cambiá esta línea
   por la carpeta de tu dump:
   ```bat
   set "VICTORY_GAME_DIR=C:\Juegos\GTA6"
   ```
4. **Agrandá el archivo de paginación**, si tenés 16 GB de RAM o menos. Sin margen de memoria, VIctory entra en "modo
   emergencia" y se frena mucho. Hacé clic derecho en `lanzadores-windows\subir-paginacion-ADMIN.cmd` →
   **Ejecutar como administrador** y **reiniciá**. Lo deja fijo en 16.000 MB en C:, así que necesitás ~4 GB libres
   ahí. También lo podés hacer a mano: *Sistema → Configuración avanzada → Rendimiento → Memoria virtual*.
5. **Primera partida.** Ejecutá `lanzadores-windows\jugar.cmd` y llegá hasta el mundo. Va a ir muy lento y le van a
   faltar cosas: VIctory anota qué pipelines usa el juego. Después cerralo.
6. **Precompilá.** Ejecutá `lanzadores-windows\precompilar.cmd`. Traduce los shaders y compila las pipelines anotadas.
   Puede tardar mucho (en las pruebas fueron ~83.000 pipelines), pero se puede cortar y retomar. No abras el juego
   mientras corre.
7. **Jugá** con `jugar.cmd` (calidad normal) o `jugar-rapido-optimizado.cmd` (calidad reducida, más fps).

Después de actualizar VIctory (un `git pull` y otro `compilar.cmd`), volvé a correr `precompilar.cmd`.

## Lanzadores

| Archivo | Para qué |
|---|---|
| `config.cmd` | **El único que hay que editar:** la carpeta del juego. Los demás lo leen. |
| `compilar.cmd` | Baja el Agility SDK y compila `victory.exe`. |
| `precompilar.cmd` | Traduce shaders y compila pipelines, para que no se compilen mientras jugás. |
| `jugar.cmd` | El juego con la configuración normal. |
| `jugar-rapido-optimizado.cmd` | Igual, con calidad reducida: resolución interna 50 %, texturas de hasta 512, menos distancia de detalle, sombras más chicas, sin volumétricos altos y sin teselado. |
| `diagnostico.cmd` | Como `jugar-rapido-optimizado.cmd`, pero guarda un registro detallado en `local\diagnostico.log`: tiempo de cada cuadro, dibujos descartados y por qué. |
| `subir-paginacion-ADMIN.cmd` | Pone el archivo de paginación de C: en 16.000 MB. Necesita permisos de administrador y reiniciar. |

La caché, las partidas y los registros se guardan en `local\`, dentro del repositorio. Esa carpeta no se sube a GitHub.

## Ajustes útiles (variables de entorno)

Se ponen con `set "VARIABLE=valor"` al principio de `jugar.cmd` o `jugar-rapido-optimizado.cmd`.

| Variable | Qué hace |
|---|---|
| `VICTORY_MESH_EMULATION=0` | Apaga la emulación de mesh shaders: esos dibujos se descartan, como antes. |
| `VICTORY_MESH_EMULATION_DEPTH=0` | No emula los mesh shaders de solo profundidad (sombras de algunos objetos). Da más fps. |
| `VICTORY_MESH_INDEXED=0` | Apaga el dibujo indexado de la emulación, por si se ve mal. |
| `VICTORY_PRESSURE_CAP=0` | No baja a un solo hilo cuando la memoria está justa. |
| `VICTORY_RENDER_SCALE=0.5` | Resolución interna, de 0,5 a 1,0. La imagen se agranda con el upscaler propio del juego. |
| `VICTORY_LOD_SCALE=0.35` | Distancia de los modelos detallados, de 0,05 a 1,0 (1,0 = 1.000 m). |
| `VICTORY_SMALL_CULL=2.5` | Cuánto antes desaparecen los objetos chicos (el juego usa 1,0). |
| `VICTORY_VEHICLE_LOD_BIAS=1.0` | Autos lejanos más simples (el juego usa 0). |
| `VICTORY_LOW_SHADOWS=1024` | Resolución de sombras: `512`, `768`, `1024`, `1280`, `1536` o `2048`. |
| `VICTORY_SHADOW_CASCADES=3` | Cantidad de cascadas de sombras, de 1 a 3 (el juego usa 4). |
| `VICTORY_GRASS_SHADOWS=off` | Sin sombras del pasto. |
| `VICTORY_SHADOW_EXTRAS=off` | Sin sombras de partículas ni de objetos semitransparentes. |
| `VICTORY_VOLUMETRIC_QUALITY=low` | Calidad de niebla y rayos de luz: `low`, `med`, `high` o `ultra`. |
| `VICTORY_TREE_TESS=off`, `VICTORY_TESS_LOW=1` | Sin teselado de árboles; teselado de superficies bajo. |
| `VICTORY_TEXTURE_BUDGET_MB`, `VICTORY_CARD_WINDOWS_MB` | Cuánta memoria de la placa usa VIctory. Bajalos si la memoria de la GPU se llena. |
| `VICTORY_MESH_VALIDATE=1`, `VICTORY_WARM_LOG=1` | Diagnóstico: por qué se rechaza una pipeline emulada. |

Si un ajuste de detalle no coincide con tu versión del juego, VIctory no lo aplica y lo avisa en la consola
(`detail: not patched`). No rompe nada.

Las mismas opciones del juego también se pueden cambiar en su archivo de configuración, con el juego cerrado:
`local\partidas\<id>\storage\settings\settings.xml`, sección `advancedGraphics` (`lodScale`, `grassLod`,
`smallCullThreshold`, `motionBlur`, `rtDynamicShadows`…). Hacé una copia antes de tocarlo.

## Problemas conocidos

- **Pocos fps.** Emular mesh shaders es caro, y una GTX 1080 con 8 GB queda al límite: la memoria de la placa se llena.
  `jugar-rapido-optimizado.cmd` y un archivo de paginación grande son lo que más ayuda.
- **Algunos objetos no se dibujan.** Cerca de 1 de cada 10 pipelines usan `SV_Barycentrics`, que las GTX 10xx no
  tienen, así que esos dibujos se descartan. Su emulación todavía no está hecha.
- **Errores al compilar.** Revisá que estén las Build Tools con C++ y que `cargo` funcione en una consola nueva.
- **"memory allocation failed" o `0x8007000E` al entrar al mundo.** Falta memoria: agrandá el archivo de paginación
  (paso 4) y cerrá programas pesados (navegador, Discord…).
- **Pantalla negra en el mundo.** Faltan pipelines: corré `precompilar.cmd`.
- **No uses `VICTORY_OUTPUT=1280x720`** con FSR 4: el upscaler del juego divide por cero. Con `VICTORY_UPSCALER=6`,
  que es lo que ponen los lanzadores, no pasa.

## Créditos y licencia

- [VIctory](https://github.com/Marvisak/VIctory) y sus forks: VIctory AMD, que es la base de este código, y
  VIctory-xmem, de donde salen los parches de detalle (`crates/victory-loader/src/detail.rs`).
- Emulación de mesh shaders, ajustes para Windows 10 / NVIDIA y lanzadores: este fork.

Licencia **GPL v3** (ver [LICENSE](LICENSE)), la misma que el proyecto original.

Todo lo investigado y probado (causas de crashes, memoria, diagnóstico de fps, diseño de la emulación) está en
[`docs/notas-desarrollo.md`](docs/notas-desarrollo.md).

---

## English summary

Hoopee is a fork of VIctory AMD that runs the Xbox Series GTA VI dump on **Windows 10 with NVIDIA cards without mesh shaders**
(tested: GTX 1080 8 GB). It adds **mesh shader emulation**: each mesh shader becomes a compute pass writing
vertices and primitives to a buffer, plus a generic vertex shader that draws them. It works for direct and indirect
dispatches, with one barrier per draw and indexed drawing when there are no per-primitive outputs. It also adds the
title detail patches from VIctory-xmem and ready-made `.cmd` launchers in `lanzadores-windows/`. Experimental: 2-5
fps on a GTX 1080. No game files are included: bring your own legally obtained dump.

Quick start: install Rust and the VS C++ Build Tools, then run `lanzadores-windows\compilar.cmd`. Set your game
folder in `config.cmd`, enlarge the page file (`subir-paginacion-ADMIN.cmd`, as administrator), play once with
`jugar.cmd`, run `precompilar.cmd`, then play.
