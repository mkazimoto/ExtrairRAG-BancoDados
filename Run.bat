cd "C:\git\ExtrairRAG-BancoDados"

cmd.exe /c "git fetch"
cmd.exe /c "git pull"
cmd.exe /c "npm install"
cmd.exe /c "npm run build"
cmd.exe /c "npm run extract"

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Stop-McpHttps.ps1"
if errorlevel 1 exit /b 1

call "%~dp0Executar.bat"
exit /b %ERRORLEVEL%

