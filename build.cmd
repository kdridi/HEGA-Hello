@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if defined HEGA_GHC_BIN set "PATH=%HEGA_GHC_BIN%;%PATH%"
if defined HEGA_CABAL_BIN set "PATH=%HEGA_CABAL_BIN%;%PATH%"
where ghc.exe >nul 2>nul || set "PATH=D:\GB\_private\toolchains\ghc-9.6.7-x86_64-unknown-mingw32\bin;%PATH%"
where cabal.exe >nul 2>nul || set "PATH=D:\Dev\.haskell-tools\cabal;%PATH%"
if not defined CABAL_DIR if exist "D:\Dev\.haskell-tools\cabal-dir\config" set "CABAL_DIR=D:\Dev\.haskell-tools\cabal-dir"
where ghc.exe >nul 2>nul || goto :missing
where cabal.exe >nul 2>nul || goto :missing
cabal run --offline hega-hello -- hello.gb
if errorlevel 1 exit /b 1
if /i not "%~1"=="play" exit /b 0
if not defined HEGA_EMULATOR for /d %%D in ("%LOCALAPPDATA%\GBLab\tools\sameboy-*") do if exist "%%~fD\SameBoy.exe" set "HEGA_EMULATOR=%%~fD\SameBoy.exe"
if not exist "%HEGA_EMULATOR%" (
    echo Open hello.gb in your emulator or set HEGA_EMULATOR to its executable.
    exit /b 1
)
start "" "%HEGA_EMULATOR%" "%CD%\hello.gb"
exit /b %ERRORLEVEL%
:missing
echo Set HEGA_GHC_BIN and HEGA_CABAL_BIN to the directories containing ghc.exe and cabal.exe.
exit /b 1
