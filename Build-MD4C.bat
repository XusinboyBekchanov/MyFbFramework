@echo on
rem Build libmd4c.a (MD4C Markdown parser) from the vendored C source in
rem mff\md4c\md4c.c. This intentionally does NOT use fbc's C header
rem translation / C mixed compilation: gcc compiles the C file directly
rem and ar archives it, so the framework only links a static library.
rem Output: lib\win-x64\libmd4c.a and lib\win-x86\libmd4c.a
setlocal
set MFF=%~dp0
set SRC=%MFF%mff\md4c

rem Override any of these from the environment on other machines.
if "%GCC64%"=="" set GCC64=C:\GitHub\w64devkit64000\bin\gcc.exe
if "%AR64%"=="" set AR64=C:\GitHub\w64devkit64000\bin\ar.exe
if "%GCC32%"=="" set GCC32=C:\GitHub\w64devkit32\bin\gcc.exe
if "%AR32%"=="" set AR32=C:\GitHub\w64devkit32\bin\ar.exe

rem --- 64 bit ---
if not exist "%GCC64%" goto :nox64
if not exist "%MFF%lib\win-x64" mkdir "%MFF%lib\win-x64"
set COMPILER_PATH=C:\GitHub\w64devkit64000\libexec\gcc\x86_64-w64-mingw32\16.2.0\;C:\GitHub\w64devkit64000\bin\
"%GCC64%" -c -O2 -DNDEBUG -I"%SRC%" -o "%SRC%\md4c_x64.o" "%SRC%\md4c.c"
if errorlevel 1 goto :err
if exist "%MFF%lib\win-x64\libmd4c.a" del "%MFF%lib\win-x64\libmd4c.a"
"%AR64%" rcs "%MFF%lib\win-x64\libmd4c.a" "%SRC%\md4c_x64.o"
if errorlevel 1 goto :err
del "%SRC%\md4c_x64.o"
echo Built lib\win-x64\libmd4c.a
:nox64

rem --- 32 bit ---
if not exist "%GCC32%" goto :nox86
if not exist "%MFF%lib\win-x86" mkdir "%MFF%lib\win-x86"
set COMPILER_PATH=C:\GitHub\w64devkit32\libexec\gcc\i686-w64-mingw32\16.2.0\;C:\GitHub\w64devkit32\bin\
"%GCC32%" -c -O2 -DNDEBUG -I"%SRC%" -o "%SRC%\md4c_x86.o" "%SRC%\md4c.c"
if errorlevel 1 goto :err
if exist "%MFF%lib\win-x86\libmd4c.a" del "%MFF%lib\win-x86\libmd4c.a"
"%AR32%" rcs "%MFF%lib\win-x86\libmd4c.a" "%SRC%\md4c_x86.o"
if errorlevel 1 goto :err
del "%SRC%\md4c_x86.o"
echo Built lib\win-x86\libmd4c.a
:nox86

echo libmd4c.a build finished
exit /b 0

:err
echo FAILED to build libmd4c.a
if exist "%SRC%\md4c_x64.o" del "%SRC%\md4c_x64.o"
if exist "%SRC%\md4c_x86.o" del "%SRC%\md4c_x86.o"
exit /b 1
