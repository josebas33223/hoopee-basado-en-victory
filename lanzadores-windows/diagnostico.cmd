@echo off
rem Igual que jugar-rapido-optimizado.cmd, pero guarda el registro detallado (en que se va el
rem tiempo de cada cuadro, dibujos descartados y por que) en local\diagnostico.log.
rem Juga 1-2 minutos caminando en el mundo y cerra el juego.
for %%I in ("%~dp0..") do set "VIC=%%~fI"
if not exist "%VIC%\local" mkdir "%VIC%\local"
set "VICTORY_LOG=info"
set "VICTORY_DROP_LOG=1"
call "%~dp0jugar-rapido-optimizado.cmd" 2> "%VIC%\local\diagnostico.log"
