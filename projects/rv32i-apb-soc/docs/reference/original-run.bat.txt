@echo off
rem usage : run.bat cpu ^| soc ^| bram     (Vivado 2020.2 bin folder must be on PATH)
setlocal enabledelayedexpansion
cd /d %~dp0
set RTL=..\..\..\rv32i_project.srcs\sources_1\imports\rtl
if "%1"=="cpu"  set MEM=..\..\cpu_test.mem
if "%1"=="soc"  set MEM=%RTL%\instruction_memory.mem
if "%1"=="bram" set MEM=..\..\soc_test.mem
if "%MEM%"=="" echo usage : run.bat cpu ^| soc ^| bram & exit /b 1

if not exist work\%1 mkdir work\%1
cd work\%1
copy /y %MEM% instruction_memory.mem >nul
set SRC=
for %%f in (%RTL%\*.sv) do set SRC=!SRC! %RTL%\%%~nxf
call xvlog -sv %RTL%\pkg\rv32i_pkg.sv !SRC! ..\..\data_memory.sv ..\..\tb_%1.sv >xvlog_out.txt || (type xvlog_out.txt & exit /b 1)
call xelab --relax tb_%1 -s tb_%1 >xelab_out.txt || (type xelab_out.txt & exit /b 1)
call xsim tb_%1 -R || exit /b 1
if "%1"=="cpu" python ..\..\check_cpu.py
