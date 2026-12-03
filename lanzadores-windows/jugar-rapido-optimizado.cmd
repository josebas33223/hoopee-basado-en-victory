@echo off
rem GTA 6 con VIctory, calidad reducida para mas fps en la GTX 1080.
rem Usa la misma configuracion que jugar.cmd, mas:
rem  - resolucion interna 50%% (960x540 escalado a 1080p por el upscaler del juego)
rem  - modo rendimiento del lanzador oficial: texturas maximo 512, menos memoria
rem  - sin emular mesh shaders de solo profundidad (sombras de algunos objetos)
rem  - detalle del juego mas bajo (parches de VIctory-xmem): distancia, sombras, volumetricos, arboles
rem Si algo se ve mal, borra la linea que corresponda y proba de nuevo.
set "VICTORY_RENDER_SCALE=0.5"
set "VICTORY_TEXTURE_MAX=512"
set "VICTORY_STAGING_MAX_MB=96"
set "VICTORY_READ_KEEP_MB=8"
set "VICTORY_LIST_IDLE_MOST=128"
set "VICTORY_MESH_EMULATION_DEPTH=0"
set "VICTORY_CARD_WINDOWS_MB=1024"
set "VICTORY_TEXTURE_BUDGET_MB=1200"
set "VICTORY_LOD_SCALE=0.35"
set "VICTORY_SMALL_CULL=2.5"
set "VICTORY_VEHICLE_LOD_BIAS=1.0"
set "VICTORY_LOW_SHADOWS=1024"
set "VICTORY_SHADOW_CASCADES=3"
set "VICTORY_GRASS_SHADOWS=off"
set "VICTORY_SHADOW_EXTRAS=off"
set "VICTORY_VOLUMETRIC_QUALITY=low"
set "VICTORY_LOW_VOLUMETRIC=1"
set "VICTORY_TREE_TESS=off"
set "VICTORY_TESS_LOW=1"
call "%~dp0jugar.cmd"
