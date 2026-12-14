@echo off
setlocal
cd /d "%~dp0"

rem =============================================================
rem  Simple RISC-V CPU - one-click simulation script (Vivado xsim)
rem
rem  Usage:
rem    sim.bat          compile + run; all artifacts go to build\
rem    sim.bat gui      compile + open the xsim GUI
rem    sim.bat clean    remove build\ (no Vivado needed)
rem    sim.bat help     show this message (no Vivado needed)
rem
rem  IMPORTANT: keep this file ASCII-only.
rem  cmd.exe mis-parses UTF-8 batch files that contain non-ASCII
rem  text: its file position drifts and random fragments get
rem  executed as commands. All Chinese documentation lives in
rem  sim.md instead.
rem =============================================================

set "TOP=tb_cpu"
set "SNAP=cpu_sim"
set "BUILD=%~dp0build"
set "RC=0"

rem ---- keep the window open when done (SIM_NO_WAIT=1 disables) ----
set "KEEP=1"
if defined SIM_NO_WAIT set "KEEP=0"

rem -------------------------------------------------------------
rem Arguments (clean/help must work without Vivado installed)
rem -------------------------------------------------------------
if /i "%~1"=="clean" goto :clean
if /i "%~1"=="help"  goto :usage
if /i "%~1"=="/?"    goto :usage

rem -------------------------------------------------------------
rem Locate Vivado: %XILINX_VIVADO%\bin, otherwise xvlog.bat in PATH
rem -------------------------------------------------------------
set "VIVADO_BIN="
if defined XILINX_VIVADO (
    if exist "%XILINX_VIVADO%\bin\xvlog.bat" set "VIVADO_BIN=%XILINX_VIVADO%\bin"
)
if not defined VIVADO_BIN (
    for /f "delims=" %%I in ('where xvlog.bat 2^>nul') do (
        if not defined VIVADO_BIN set "VIVADO_BIN=%%~dpI"
    )
)
if not defined VIVADO_BIN (
    echo [ERROR] Cannot find the Vivado simulator: xvlog.bat
    if defined XILINX_VIVADO (
        echo         XILINX_VIVADO is "%XILINX_VIVADO%" but there is no bin\xvlog.bat in it.
        echo         It must point to the Vivado install root, not to the bin folder.
    ) else (
        echo         XILINX_VIVADO is not set.
    )
    echo.
    echo         Create a NEW environment variable named XILINX_VIVADO whose value
    echo         is the Vivado install root - the folder that contains bin - for example:
    echo             setx XILINX_VIVADO "E:\Vivado\2025.2\Vivado"
    echo         Do not put it in Path. Reopen the terminal afterwards.
    echo         See sim.md for details.
    set "RC=1"
    goto :bye
)

rem -------------------------------------------------------------
rem Pre-check: HEX_PATH should be "test.hex"
rem -------------------------------------------------------------
findstr /c:"HEX_PATH" "tb\src\tb_cpu.sv" | findstr /c:":/" >nul 2>&1
if not errorlevel 1 (
    echo [WARN] HEX_PATH in tb\src\tb_cpu.sv is not "test.hex".
    echo        test.hex is copied into build\, and xsim falls back to the
    echo        current directory when the original path is missing, so it
    echo        usually still works - but please prefer:
    echo            localparam string HEX_PATH = "test.hex";
    echo.
)

rem -------------------------------------------------------------
rem Prepare build\ and the source list (relative paths, ASCII only)
rem -------------------------------------------------------------
if not exist "%BUILD%" mkdir "%BUILD%"

rem Drop results from the previous run before compiling. Auto_Check.py
rem reads build\actual.csv, so a failed build must not leave a stale
rem CSV that could still produce a PASS.
if exist "%BUILD%\actual.csv" (
    del /f /q "%BUILD%\actual.csv" >nul 2>&1
    if exist "%BUILD%\actual.csv" (
        echo [ERROR] Cannot remove build\actual.csv - close anything using it.
        set "RC=1"
        goto :bye
    )
)
if exist "%BUILD%\xsim.log" del /f /q "%BUILD%\xsim.log" >nul 2>&1
if exist "%BUILD%\test.hex" del /f /q "%BUILD%\test.hex" >nul 2>&1

copy /y "tb\src\test.hex" "%BUILD%\test.hex" >nul
if errorlevel 1 (
    echo [ERROR] Cannot copy tb\src\test.hex into build\.
    echo         Make sure tb\src\test.hex exists.
    set "RC=1"
    goto :bye
)

> "%BUILD%\sources.f" (
    for %%f in (rtl\*.sv) do echo ..\%%f
    echo ..\tb\src\tb_cpu.sv
)

pushd "%BUILD%"

echo [1/3] xvlog: compiling RTL and testbench ...
call "%VIVADO_BIN%\xvlog.bat" --sv -f sources.f
if errorlevel 1 (
    set "RC=1"
    goto :fail_build
)

echo [2/3] xelab: building snapshot %SNAP% ...
call "%VIVADO_BIN%\xelab.bat" %TOP% -debug typical -s %SNAP% -timescale 1ns/1ps
if errorlevel 1 (
    set "RC=1"
    goto :fail_build
)

echo [3/3] xsim: running ...
if /i "%~1"=="gui" (
    call "%VIVADO_BIN%\xsim.bat" %SNAP% -gui
) else (
    call "%VIVADO_BIN%\xsim.bat" %SNAP% -R
)
if errorlevel 1 (
    set "RC=1"
    goto :fail_sim
)

echo.
if exist xsim.log (
    findstr /c:"FAIL:" xsim.log >nul 2>&1
    if not errorlevel 1 (
        echo [RESULT] FAIL detected - see the messages above
        set "RC=2"
    ) else (
        findstr /c:"PASS:" xsim.log >nul 2>&1
        if not errorlevel 1 (
            echo [RESULT] PASS detected
        ) else (
            findstr /c:"Fatal:" xsim.log >nul 2>&1
            if not errorlevel 1 (
                echo [RESULT] fatal error - simulation did not complete
            ) else (
                echo [RESULT] no PASS/FAIL marker - see the messages above
            )
            set "RC=1"
        )
    )
) else (
    echo [RESULT] xsim.log not found - simulation did not complete
    set "RC=1"
)
echo.
echo Artifacts: %BUILD%
echo   waveform  build\wave.vcd
echo   logs      build\xvlog.log / xelab.log / xsim.log
echo   csv       build\actual.csv  (per-cycle dump, for tools\Auto_Check.py)
popd
goto :bye

:fail_sim
echo.
echo [ERROR] Simulation failed to run - see the errors above.
popd
set "RC=1"
goto :bye

:fail_build
echo.
echo [ERROR] Compilation or elaboration failed - see the errors above.
popd
set "RC=1"
goto :bye

:clean
if exist "%BUILD%" (
    rmdir /s /q "%BUILD%"
    echo Removed %BUILD%
) else (
    echo build\ does not exist, nothing to clean
)
goto :bye

:usage
echo Usage: sim.bat [gui ^| clean ^| help]
goto :bye

:bye
if "%KEEP%"=="1" (
    echo.
    echo [INFO] Window stays open: type exit, or just close this window.
)
if "%KEEP%"=="1" cmd /k
exit /b %RC%
