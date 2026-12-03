@echo off
setlocal EnableExtensions
title VIctory - compilando
rem Compila victory.exe en modo release, con el D3D12 Agility SDK
rem (necesario en Windows 10: sin el, la placa solo llega a shader model 6.5).
rem Necesita Rust (rustup) y las Build Tools de Visual Studio (C++).
for %%I in ("%~dp0..") do set "VIC=%%~fI"
cd /d "%VIC%"
where cargo >nul 2>&1 || (
  echo No encuentro cargo. Instala Rust desde https://rustup.rs y volve a probar.
  pause
  exit /b 1
)
echo Paso 1/2: descargando el D3D12 Agility SDK...
cargo xtask agility || goto :error
echo Paso 2/2: compilando victory.exe (tarda varios minutos la primera vez)...
cargo build --release --locked -p victory || goto :error
echo.
echo Listo: target\release\victory.exe
pause
exit /b 0
:error
echo.
echo La compilacion fallo. Revisa el mensaje de arriba.
pause
exit /b 1
