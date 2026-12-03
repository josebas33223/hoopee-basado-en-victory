@echo off
rem Sube el archivo de paginacion de C: a 16000 MB (antes 12000).
rem Clic derecho -> "Ejecutar como administrador". Despues reinicia la PC.
net session >nul 2>&1
if errorlevel 1 (
  echo Este archivo necesita permisos de administrador.
  echo Clic derecho sobre el archivo -^> "Ejecutar como administrador".
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0subir-paginacion.ps1"
echo.
echo Si arriba dice 16000, reinicia la PC para que se aplique.
pause
