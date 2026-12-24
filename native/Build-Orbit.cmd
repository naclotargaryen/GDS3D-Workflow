@echo off
setlocal
cd /d "%~dp0"
call "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if errorlevel 1 exit /b 1
msbuild win32\GDS3D.vcxproj /p:Configuration=Release /p:Platform=x64 /p:OutDir=orbit-build\ /p:IntDir=orbit-obj\ /v:minimal /nologo
if errorlevel 1 exit /b 1
cl /nologo /EHsc /O2 /MT orbit_math_test.cpp math\MATRIX4X4.cpp math\VECTOR3D.cpp math\VECTOR4D.cpp /Fe:win32\orbit-build\orbit_math_test.exe /Fo:win32\orbit-obj\
if errorlevel 1 exit /b 1
win32\orbit-build\orbit_math_test.exe
