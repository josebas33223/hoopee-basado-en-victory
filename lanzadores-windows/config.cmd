@echo off
rem ============================================================================
rem  CONFIGURACION: edita solo esta linea con la carpeta de TU dump de GTA 6
rem  (la que contiene game_scarlett_master.exe y shaders.rpf).
rem ============================================================================
set "VICTORY_GAME_DIR=C:\Juegos\GTA6"

rem ----------------------------------------------------------------------------
rem  No hace falta tocar lo de abajo.
rem  VIC = carpeta raiz del repositorio (la que tiene Cargo.toml).
rem  Cache de shaders/pipelines y partidas: en local\ dentro del repositorio
rem  (local\ esta en .gitignore: nunca se sube).
rem ----------------------------------------------------------------------------
for %%I in ("%~dp0..") do set "VIC=%%~fI"
if not defined VICTORY_CACHE_DIR set "VICTORY_CACHE_DIR=%VIC%\local\cache"
if not defined VICTORY_DATA_DIR set "VICTORY_DATA_DIR=%VIC%\local\partidas"

if not exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" (
  echo.
  echo No encuentro "%VICTORY_GAME_DIR%\game_scarlett_master.exe".
  echo Abri lanzadores-windows\config.cmd con el Bloc de notas y pone la carpeta de tu juego.
  echo.
  pause
  exit /b 1
)
if not exist "%VIC%\target\release\victory.exe" (
  echo.
  echo Falta compilar VIctory: corre lanzadores-windows\compilar.cmd primero.
  echo.
  pause
  exit /b 1
)
exit /b 0
