@echo off
@REM ----------------------------------------------------------------------------
@REM Maven Wrapper (script seul) pour Windows - LAB12
@REM Telecharge Maven (une seule fois) dans %USERPROFILE%\.m2\wrapper\dists\
@REM puis execute Maven. Prerequis : un JDK 21 (JAVA_HOME ou java dans le PATH).
@REM ----------------------------------------------------------------------------
setlocal

set "BASE_DIR=%~dp0"
if "%BASE_DIR:~-1%"=="\" set "BASE_DIR=%BASE_DIR:~0,-1%"
set "PROPS=%BASE_DIR%\.mvn\wrapper\maven-wrapper.properties"

if not exist "%PROPS%" (
  echo Erreur : %PROPS% introuvable
  exit /b 1
)

for /f "usebackq tokens=1,* delims==" %%A in ("%PROPS%") do (
  if "%%A"=="distributionUrl" set "DIST_URL=%%B"
)
if "%DIST_URL%"=="" (
  echo Erreur : distributionUrl absent de %PROPS%
  exit /b 1
)

for %%F in ("%DIST_URL%") do set "DIST_FILE=%%~nxF"
set "DIST_NAME=%DIST_FILE:-bin.zip=%"
if "%MAVEN_USER_HOME%"=="" set "MAVEN_USER_HOME=%USERPROFILE%\.m2"
set "DIST_DIR=%MAVEN_USER_HOME%\wrapper\dists\%DIST_NAME%"
set "MAVEN_HOME=%DIST_DIR%\%DIST_NAME%"

if not exist "%MAVEN_HOME%\bin\mvn.cmd" (
  echo Telechargement de %DIST_URL%
  if not exist "%DIST_DIR%" mkdir "%DIST_DIR%"
  powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$ErrorActionPreference='Stop';" ^
    "[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12;" ^
    "$zip=Join-Path $env:DIST_DIR $env:DIST_FILE;" ^
    "Invoke-WebRequest -UseBasicParsing -Uri $env:DIST_URL -OutFile $zip;" ^
    "Expand-Archive -Force -Path $zip -DestinationPath $env:DIST_DIR;" ^
    "Remove-Item $zip"
  if errorlevel 1 (
    echo Erreur : echec du telechargement de Maven
    exit /b 1
  )
)

call "%MAVEN_HOME%\bin\mvn.cmd" -f "%BASE_DIR%\pom.xml" %*
exit /b %ERRORLEVEL%
