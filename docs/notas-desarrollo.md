# Notas de desarrollo

Registro de lo investigado y probado al adaptar VIctory a Windows 10 + GTX 1080 (sin mesh shaders).
Las rutas (B:\...) son las de la PC donde se hizo; los numeros son de esa PC.

---

# Estado del trabajo (2026-11-26) â€” para la prÃ³xima sesiÃ³n de Claude

PC: GTX 1080 8 GB, Ryzen 5 4500, 16 GB RAM, **Windows 10 19045**, juego en disco mecÃ¡nico B: (WD 5400 rpm).
Proyecto: `B:\VIctory\proyecto` (fork a-publier + cambios). Lanzador: `B:\VIctory\2-Jugar-GTA6-VIctory.cmd`.
VersiÃ³n nueva del autor (sin mis cambios): `B:\VIctory-Belobug-AMD-a-publier` (raÃ­z; la subcarpeta es la vieja).

## Ya resuelto (en `B:\VIctory\proyecto`)
1. **Modo SM 6.5** (Windows 10 / sin SM 6.6): `victory-shader/src/emit/shader.rs` (`LEGACY`, `to_sm65`),
   `emit/bitcode/legacy.rs`, `victory-gpu/src/pipeline/host.rs` (tablas en params 0/1), `draw.rs`
   (`legacy_heaps`), activaciÃ³n en `descriptor/host.rs::probe_view_limit` (`VICTORY_SM65=1/0`).
2. **Causa raÃ­z del crash +0xb5a5f8 / pantalla negra**: el runtime D3D12 de Windows 10 rechaza las root
   signatures DEL JUEGO con flags 0x400/0x800 (directly indexed). Arreglo: `victory-gpu/src/root.rs`
   reintenta sin esos flags (`DIRECTLY_INDEXED`). Con eso el juego llega a menÃºs y carga el mundo.
3. Lanzador: NO usar `VICTORY_OUTPUT=1280x720` (FSR4 del juego exige 1920x1080 â†’ divisiÃ³n por cero 0xC0000094).
4. DiagnÃ³sticos apagados por defecto: `VICTORY_SKIP_NULL_LOOKUP`, `VICTORY_LOOKUP_PROBE`,
   `VICTORY_FILL_EMPTY_PROGRAMS`, `VICTORY_BOTH_PROGRAMS`, `VICTORY_NO_PRECOMPILED`, `VICTORY_PSO_DUMP` (ya no hacen falta).

## Problema actual: sin memoria al entrar al mundo (~5 min de carga)
- Log 23:48:32: `no host texture ... 0x8007000E`, `no shared buffer 0x8007000E`, luego VIctory termina (0xC0000409 / antes `memory allocation failed`).
- LÃ­mite de memoria virtual 22 GB (16 RAM + pagefile C: 6,4 GB). Idle ya usa ~10 GB (Claude 2 GB, Discord, Chrome, overlays).
- Pagefile de 40 GB en B: estÃ¡ configurado en el registro pero Windows NO lo crea (B: monta ~7 s tarde en el arranque). C: solo tiene ~8 GB libres.
- TambiÃ©n: pipeline compute `02384a60fda6f2d0` rechazado en modo SM 6.5 ("parÃ¡metro incorrecto") â†’ investigar con `VICTORY_D3D12_DEBUG=1`.

## ActualizaciÃ³n (2026-11-26, 22:50)
- Root signatures del juego: resuelto. 4 fps al arrancar: `VICTORY_PIPELINE_WAIT_MS=30` en el lanzador.
- Memoria: el usuario puso pagefile C: 12000 MB (lÃ­mite ~28 GB); con eso entra al mundo.
- Imagen negra en el mundo: ~1.300 dibujos/cuadro descartados "sin pipeline"; el compilador de NVIDIA
  tarda 0,3â€“7 s por pipeline (no es la root signature: 8 vs 48 rangos da igual). SoluciÃ³n en curso:
  `3-Precompilar-pipelines.cmd` (`victory warm --jobs 10`, 60.168 pipelines anotados con
  `VICTORY_PIPELINE_BOOK=1`, retomable). TambiÃ©n `VICTORY_UPSCALER=6` (upscaler propio, no FSR 4).
- Si tras el warm sigue negro: ver quÃ© pipelines faltan (mesh shaders = la GTX 1080 no los tiene).

## VersiÃ³n nueva (2026-11-30): victory-amd + Agility SDK
- Fuente: `B:\victory-amd-main\victory-amd-main` (fork victory-amd). `cargo xtask agility` bajÃ³
  Agility SDK 1.620.2 â†’ con Ã©l la GTX 1080 reporta **SM 6.7** y atomic64 (el lÃ­mite 6.5 era el runtime
  de Windows 10). No necesita mi modo SM 6.5 ni el reintento de root signatures. Sin mesh shaders igual.
- Build Tools reinstaladas en `B:\VIctory\herramientas\BuildTools` (se habÃ­an borrado).
- Lanzador: `B:\VIctory\4-Jugar-GTA6-VIctory-nuevo.cmd` (config base del fork menos lo exclusivo de AMD/ReBAR;
  UPSCALER=6, PIPELINE_WAIT_MS=30, cachÃ© en `datos\cache-amd`). Precompilar: `5-Precompilar-nuevo.cmd`.
- Probado: arranca y llega al logo a 30 fps. Falta probar la entrada al mundo.

## EmulaciÃ³n de mesh shaders (empezada 2026-12-01) â€” GTX 1080 no tiene mesh shaders
Medido: ~30% de las pipelines usadas son mesh â†’ rechazadas ("no mesh shaders") â†’ mundo cortado.
DiseÃ±o: cada mesh shader â†’ (a) compute shader con el mismo grupo que escribe vÃ©rtices/primitivas
en un buffer, (b) vertex shader genÃ©rico que dibuja `grupos * max_prims * 3` vÃ©rtices (no indexado)
leyendo ese buffer; primitivas culled = Ã­ndices 0,0,0 (degeneradas). PS del juego sin cambios (enlaza por semÃ¡ntica).

HECHO (traductor, compila, sin probar en GPU) en `B:\victory-amd-main\victory-amd-main\crates\victory-shader`:
- `emit/mod.rs`: `pub fn translate_mesh_emulation(container) -> (cs, vs, MeshLayout)`, `SLOT_MESH_OUT`=252.
- `emit/lower.rs`: thread-local `MESH_COMPUTE`/`MESH_LAYOUT`, `with_mesh_compute`, `MeshLayout`
  (layout por grupo: vÃ©rtices `v*vertex_dwords + id*4+col`; luego primitivas `prim_dwords` = 3 Ã­ndices + 1 libre + elementos),
  `mesh_out_store/indices/element`; `mesh_prologue`, store de outputs y `emit_indices` escriben al buffer en modo compute.
  Grupo = `groupId.x` crudo (sin `mesh_stride`). MÃ¡ximos recortados a `threads`.
- `emit/shader.rs`: `mesh_compute` (finish lo emite como cs sin firmas). `emit/host.rs`: `mesh_vertex_shader`
  (SV_VertexID â†’ g, p, esquina; lee `t252`; filas de primitivas desplazadas debajo de las de vÃ©rtice).

ACTUALIZACIÃ“N 2Âª sesiÃ³n: la parte host YA ESTÃ (compila, falta probar en la placa):
- `pipeline.rs::translate_mesh_emulation`, `pipeline/host.rs::HostPipeline::{emulated, make(triangles)}` + campo `emul`.
- `draw.rs`: `MESH_EMULATING` (roots grÃ¡ficos al bindear el cs), `mesh_scratch` (256 MiB UAV), `mesh_draw_args`,
  `emulate_mesh` (directo, por partes), `mesh_part`, `emulate_mesh_indirect` (por registro: copia args â†’ {maxP*3, x, 1, 1},
  ExecuteIndirect dispatch + draw). Enganchado en `dispatch_mesh` y `execute_indirect` (kind MESH).
- Traductor: header de 16 bytes (dword 0 = grupo base), VS usa SV_InstanceID como grupo y SV_VertexID-1, lee por root UAV;
  escrituras recortadas al tamaÃ±o del buffer. Apagar: `VICTORY_MESH_EMULATION=0`.
- Si algo falla mirar en el log: "mesh emulation pipeline", "mesh emulation: no compute form", "host pipeline refused".
(Lo de abajo era el plan; quedÃ³ implementado asÃ­.)

FALTA (victory-gpu, la parte grande):
1. `pipeline/host.rs` (~lÃ­nea 514, donde rechaza "no mesh shaders"): si `!mesh_shaders()`, llamar
   `translate_mesh_emulation` con el contenedor de consola del MS; crear pipeline compute (root sig: params del MS
   con visibilidad ALL + root UAV u252) y pipeline grÃ¡fico VS+PS del juego (root SRV t252 + params del PS), topologÃ­a triÃ¡ngulos.
2. `draw.rs::dispatch_mesh` (~4138): Dispatch(x) del compute (mismos user data/root views que el MS, vÃ­a SetComputeRoot*),
   barrera UAVâ†’SRV, DrawInstanced(x*max_prims*3). Buffer de salida: `x*group_dwords*4` bytes (anillo por frame).
3. Indirectos (la mayorÃ­a: ~3.500 por frame, `draw.rs` ~5378, `indirect.rs` KIND_MESH): los args de DispatchMesh (x,1,1)
   sirven tal cual para ExecuteIndirect de Dispatch; para el draw hay que convertir args (VS puede usar SV_InstanceID
   como grupo: VertexCount=max_prims*3 fijo, InstanceCount=x) â€” extender el pase de compute que ya reescribe registros mesh.
4. Probar con `VICTORY_LOG=info`: errores de creaciÃ³n de PSO; validar DXIL del cs/vs.

Hallazgos de la 2Âª pasada (para no re-investigar):
- `pipeline.rs::translate_linked` es la plantilla: `Shader::from_translated` + `clone_meta` â†’ hacer igual
  `translate_mesh_emulation(ms)` (cs con stage "compute", threads=Some([layout.threads,1,1]); vs con used vacÃ­o).
- `HostPipeline::new` se puede llamar recursivamente: `new(&[cs], None)` arma el compute; `new(&[vs, ps], g)` el grÃ¡fico
  (forzar `PrimitiveTopologyType` TRIANGLE: agregar parÃ¡metro). Solo 3 literales `HostPipeline {` â†’ agregar campo
  `emul: Option<(Box<HostPipeline>, MeshLayout)>`; devolver el grÃ¡fico con `mesh: true`.
- `pipeline/host.rs` ~608 `ours`: sumar `SLOT_MESH_OUT` (root descriptor, no tabla). En `draw.rs::bind` (~2490 SRVs,
  ~2537 UAVs) saltear el slot 252 y setearlo a mano.
- Mejor que el VS lea con **root UAV** (no SRV): asÃ­ basta una barrera UAV entre dispatch y draw, sin transiciones.
  Cambiar `emit/host.rs::mesh_vertex_shader` a `root_uav_handle` y `root_uavs: vec![252]`.
- `draw.rs::bind(list, p, compute)` lee los roots del juego con `roots_ref(compute)` (~4249): para bindear el cs con los
  roots GRÃFICOS agregar un flag en `State` (`roots_from_graphics`) que haga que `roots_ref(true)` devuelva `&self.graphics`.
- PROBLEMA DE TAMAÃ‘O: un grupo ocupa ~decenas de KB (128 vÃ©rt Ã— filasÃ—4 dwords). No se puede reservar por draw (GBs/cuadro):
  usar UN buffer scratch reutilizado (dispatch â†’ barrera UAV â†’ draw â†’ barrera UAV â†’ siguiente). Para dispatches con
  muchos grupos: trozos de N grupos; el cs necesita un "grupo base" â†’ leerlo del dword 0 del scratch, escrito con
  `WriteBufferImmediate` (CommandList2) antes de cada trozo (falta agregarlo al traductor: hoy usa groupId crudo).
- INDIRECTOS (~95% de los mesh draws): ExecuteIndirect con firma Dispatch usa los mismos args (x,1,1). Para el draw:
  `WriteBufferImmediate(tmp, max_prims*3)` + `CopyBufferRegion(tmp+4, registro, 12)` â†’ args Draw = {max_prims*3, x, 1, 1}
  (InstanceCount = x â†’ el VS usa SV_InstanceID como grupo y SV_VertexID-1). Limitar x a lo que entra en el scratch.
  Integrar en el camino indirecto de `draw.rs` (~5182-5400, kind MESH=10) e `indirect.rs` (KIND_MESH), que no leÃ­ aÃºn.

## 2026-12-01 tarde: emulaciÃ³n probada en juego
- 1Âª prueba: geometrÃ­a aparece pero triÃ¡ngulos rotos, 2 fps. Arreglado: args del draw indirecto = {maxP*3, x, 0, 0}
  (solo se copia x; antes se usaban y,z del registro como start vertex/instance). Base de grupo ahora por root SRV
  t252 a una tabla 0..65535 (sin WriteBufferImmediate/transiciones); buffer de 2Ã—128 MiB alternando mitades.
- 2Âª prueba: "grÃ¡ficos decentes", pocos fps. Lanzador `7-Jugar-GTA6-rapido.cmd`: RENDER_SCALE=0.5, modo rendimiento
  (TEXTURE_MAX=512...), `VICTORY_MESH_EMULATION_DEPTH=0` (no emula mesh sin PS = sombras).
- HECHO (3Âª pasada, sin probar en juego): el cs escribe los args del draw (u251: {maxP*3, atomicMax(grupo+1), 0, 0};
  u250: cera el slot siguiente). Dos anillos de 4096 slots alternados por parte (`mesh_rings`, `MESH_LISTS` por lista,
  limpiados al primer uso de cada lista con copia de `mesh_zeros`). 1 sola llamada de barrera por dibujo
  [UAV, anillo h UAVâ†’IND, anillo 1-h INDâ†’UAV]; sin copias ni WriteBufferImmediate. Directo e indirecto unificados en `mesh_part`.
  Riesgo conocido: registro con count=0 no cera el slot siguiente.
- HECHO (4Âª pasada): modo indexado cuando el mesh no tiene salidas por primitiva (`MeshLayout::indexed`, u249 index buffer
  2Ã—32 MiB alternado, args DrawIndexed {grupos*maxP*3,1,0,0,0}, VS: g = vid/maxV): cada vÃ©rtice se sombrea 1 vez.
  `VICTORY_MESH_INDEXED=0` lo apaga. Salidas del VS = firma de entrada del PS (registro por registro).
  DiagnÃ³stico: `VICTORY_WARM_LOG=1` (logs de los workers de warm), `VICTORY_MESH_VALIDATE=1`.
- PENDIENTE: ~21 de cada 200 pipelines usadas siguen rechazadas: sus PS usan SV_Barycentrics + attributeAtVertex
  (Turing+, la GTX 1080 no lo tiene). SoluciÃ³n posible: variante del PS sin baricÃ©ntricos + el VS (no indexado, conoce la
  esquina) exporta baricÃ©ntricos propios y los 3 vÃ©rtices de los atributos leÃ­dos por vÃ©rtice (nointerpolation).
- Ideas pendientes de fps (antes): el costo es por draw mesh (~3.500/frame) por barrera UAV + transiciones de args en indirectos.
  Mejora grande posible: que el cs escriba los args del draw (lee x de un root SRV al registro) en un ring UAV y
  hacer una sola transiciÃ³n por lote.

## 2026-12-02: diagnÃ³stico de fps
- diagnostico.log: 3,5 fps, 285 ms/cuadro (65 CPU, 146 GPU). Causa principal: commit libre ~116 MB â†’
  `maybe_emergency_reclaim` cada 250 ms + `recording_concurrency_cap()`=1 (graba listas con UN hilo). Pagefile pico real 1,26 GB
  (no hay thrashing: es reserva). SoluciÃ³n: mÃ¡s pagefile (propuesto C: 12000â†’16000 MB, pedir permiso) y cerrar Discord/Riot.
- ~1.300-1.600 indirectos descartados/cuadro: motivo sin ver (8-Diagnostico ahora con VICTORY_DROP_LOG=1).
- VIctory-xmem (Linux+RADV parcheado, B:\VIctory-xmem): no portable; de ahÃ­ sale el preset de settings.xml del juego
  (B:\VIctory\datos\partidas\7952987A\storage\settings\settings.xml, original en .original): lodScale 0.5, grassLod 0.4,
  smallCull 2.0, vehicleLodBias 0.5, sin motion blur / sombras de partÃ­culas / rtDynamicShadows / SSR de agua.
  xmem `crates/victory-loader/src/detail.rs` tiene el parche + "hold" (el juego reescribe lodScale ~40 s despuÃ©s).

- Pagefile C: subido a 16000 MB (2026-12-02, por el usuario con 9-Subir-paginacion-ADMIN.cmd). DespuÃ©s: 2 fps, 4314
  draws/frame, GPU 3D 82 %, VRAM dedicada 8,0/8,0 GB llena.
- HECHO: `VICTORY_PRESSURE_CAP=0` (host.rs recording_concurrency_cap: no baja a 1 hilo). Portado `victory-loader/src/detail.rs`
  de xmem (LOD_SCALE, SMALL_CULL, VEHICLE_LOD_BIAS con hold, LOW_SHADOWS, SHADOW_CASCADES, SHADOW_DIST, GRASS_SHADOWS,
  SHADOW_EXTRAS, LOW_VOLUMETRIC, VOLUMETRIC_QUALITY, TREE_TESS, TREE_QUALITY, FOLIAGE_TIER, TESS_LOW, ITER_TIER,
  WORLD_DIST_SCALE), llamado en apps/victory/src/run.rs tras resolution::apply_asked. Lanzadores: 4- moderado
  (LOD 0.5, CARD_WINDOWS 1536, TEXTURE_BUDGET 1800), 7- agresivo. Sin probar en juego.

## PrÃ³ximos pasos sugeridos
1. Medir quiÃ©n consume: commit del sistema y VRAM (presupuesto 7,3 GB propia + 7,4 GB compartida) durante la carga.
2. Pagefile: liberar espacio en C: y subir pagefile de C:, o hacer que el de B: se cree (p. ej. tarea programada al iniciar sesiÃ³n no sirve para pagefile; investigar `PagingFiles` + letra/volumen).
3. Bajar uso de VRAM: `VICTORY_RENDER_SCALE`, texturas, `VICTORY_CARD_BUFFERS_MB`, cap de heaps; ver README del fork NVIDIA (16 GB / RTX 3060).
4. Arreglar el compute refusado en SM 6.5.
