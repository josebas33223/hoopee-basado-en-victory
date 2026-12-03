@echo off
setlocal EnableExtensions
call "%~dp0config.cmd" || exit /b 1
title VIctory - preparando shaders y pipelines (se puede cortar y retomar)
rem Paso 1: traduce todos los shaders del juego.
rem Paso 2: compila las pipelines que las partidas anotaron (jugar una vez antes).
rem Paso 3: rehace las pipelines usadas (necesario despues de actualizar VIctory:
rem         las de mesh shaders se emulan en placas sin mesh shaders).
rem No abras el juego mientras corre.
set "VICTORY_LOG=error"
cd /d "%VIC%"
echo Paso 1/3: traduciendo shaders...
"%VIC%\target\release\victory.exe" shaders "%VICTORY_GAME_DIR%\shaders.rpf" "%VICTORY_GAME_DIR%\game_scarlett_master.exe"
echo Paso 2/3: compilando pipelines nuevas...
"%VIC%\target\release\victory.exe" warm
echo Paso 3/3: rehaciendo las pipelines usadas...
"%VIC%\target\release\victory.exe" warm --again --used
echo.
echo Listo. Ya podes abrir jugar.cmd
pause
