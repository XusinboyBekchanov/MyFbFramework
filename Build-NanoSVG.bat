@echo on
rem Build libnanosvg.a (SVG parser + rasterizer) from the vendored C sources
rem in mff\nanosvg, using the fbc C mixed-compilation backend (fbc drives its
rem bundled gcc itself, include paths included).
rem Output: lib\win-x64\libnanosvg.a (+ lib\win-x86\libnanosvg.a when the
rem installed fbc32 has the C backend too - the Nov 2026 fbc32 build predates
rem it and is skipped with a warning).
setlocal
set FBC64=D:\Reasonix\Project\VisualFBEditor\compiler\fbc64.exe
set FBC32=D:\Reasonix\Project\VisualFBEditor\compiler\fbc32.exe
set MFF=%~dp0
set SRC=%MFF%mff\nanosvg
rem The gcc bundled with fbc is header-less on this install; point fbc's C
rem backend at the w64devkit gcc that built the compiler itself.
set GCC=C:\GitHub\w64devkit64\bin\gcc.exe
rem The restored w64devkit64 gcc resolves its subprograms (as/ld) in the
rem 32-bit w64devkit32 tree - pin COMPILER_PATH to its own libexec + bin so
rem cc1/as/ld are the x86_64 ones.
set COMPILER_PATH=C:\GitHub\w64devkit64\libexec\gcc\x86_64-w64-mingw32\16.2.0\;C:\GitHub\w64devkit64\bin\

rem --- 64 bit ---
"%FBC64%" -lib "%SRC%\nanosvg_impl.c" -x "%MFF%lib\win-x64\libnanosvg.a" -i "%MFF%."
if errorlevel 1 goto :err

rem --- 32 bit: the installed fbc32 predates the C mixed-compilation backend,
rem so compile with the w64devkit32 gcc directly and archive with its ar.
set GCC32=C:\GitHub\w64devkit32\bin\gcc.exe
set AR32=C:\GitHub\w64devkit32\bin\ar.exe
set COMPILER_PATH=C:\GitHub\w64devkit32\libexec\gcc\i686-w64-mingw32\16.2.0\;C:\GitHub\w64devkit32\bin\
"%GCC32%" -c -O2 -DNDEBUG -o "%SRC%\nanosvg_impl_x86.o" "%SRC%\nanosvg_impl.c"
if errorlevel 1 goto :err
"%AR32%" rcs "%MFF%lib\win-x86\libnanosvg.a" "%SRC%\nanosvg_impl_x86.o"
if errorlevel 1 goto :err
del "%SRC%\nanosvg_impl_x86.o"

echo libnanosvg.a build finished
exit /b 0

:err
echo FAILED to build lib\win-x64\libnanosvg.a
exit /b 1
