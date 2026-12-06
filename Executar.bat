@echo off
setlocal
cd /d "%~dp0"
if errorlevel 1 (
    echo ERRO: nao foi possivel acessar a pasta do projeto.
    exit /b 1
)

if not exist ".env" (
    echo ERRO: arquivo .env nao encontrado.
    exit /b 1
)

set "MCP_PORT=3001"
for /f "tokens=1,* delims==" %%A in ('findstr /b /c:"PORT=" ".env"') do set "MCP_PORT=%%~B"
set "SSL_PFX_PATH="
for /f "tokens=1,* delims==" %%A in ('findstr /b /c:"SSL_PFX_PATH=" ".env"') do set "SSL_PFX_PATH=%%~B"
set "SSL_PFX_PASSPHRASE="
for /f "tokens=1,* delims==" %%A in ('findstr /b /c:"SSL_PFX_PASSPHRASE=" ".env"') do set "SSL_PFX_PASSPHRASE=%%~B"

if not defined COMPUTERNAME (
    echo ERRO: nao foi possivel obter o hostname deste computador.
    exit /b 1
)
if not defined SSL_PFX_PATH (
    echo ERRO: configure SSL_PFX_PATH no .env.
    exit /b 1
)
if not defined SSL_PFX_PASSPHRASE (
    echo ERRO: configure SSL_PFX_PASSPHRASE no .env.
    exit /b 1
)
if not defined MCP_API_KEY (
    findstr /r /c:"^MCP_API_KEY=." ".env" >nul
    if errorlevel 1 (
        echo ERRO: configure MCP_API_KEY no .env.
        exit /b 1
    )
)

for %%I in ("%SSL_PFX_PATH%") do set "CONFIGURED_PFX=%%~fI"
for %%I in ("%~dp0certs\mcp-server.pfx") do set "EXPECTED_PFX=%%~fI"
if /i not "%CONFIGURED_PFX%"=="%EXPECTED_PFX%" (
    echo ERRO: SSL_PFX_PATH deve apontar para "%EXPECTED_PFX%".
    exit /b 1
)
if not exist "C:\MCP\totvs-rm-database-mcp-server\index.js" (
    echo ERRO: build do servidor nao encontrado em C:\MCP\totvs-rm-database-mcp-server.
    echo Execute npm run build antes de iniciar.
    exit /b 1
)

set "GENERATE_CERTIFICATE="
if not exist "%EXPECTED_PFX%" set "GENERATE_CERTIFICATE=1"
if exist "%EXPECTED_PFX%" if not exist "%~dp0certs\mcp-server.cer" (
    echo ERRO: certificado publico certs\mcp-server.cer nao encontrado.
    echo Regenere o par de certificados antes de iniciar.
    exit /b 1
)
if defined GENERATE_CERTIFICATE if exist "%~dp0certs\mcp-server.cer" (
    echo ERRO: PFX nao encontrado, mas o certificado publico ja existe.
    echo Regenere o par de certificados antes de iniciar.
    exit /b 1
)

set "PORT=%MCP_PORT%"
set "MCP_HOST=0.0.0.0"
set "MCP_TRANSPORT=http"

echo [1/3] Parando o servidor HTTPS, se estiver executando...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Stop-McpHttps.ps1"
if errorlevel 1 goto :failed

if defined GENERATE_CERTIFICATE (
    echo [2/3] Gerando e confiando o certificado para %COMPUTERNAME%...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\New-McpTlsCertificate.ps1" -DnsName "%COMPUTERNAME%" -TrustCertificate
    if errorlevel 1 goto :failed
) else (
    echo [2/3] Usando o certificado existente em certs\mcp-server.pfx.
)

echo [3/3] Iniciando o servidor HTTPS na porta %PORT%...
echo Use https://HOST_OU_IP_DO_CERTIFICADO:%PORT%/mcp a partir dos clientes.
call npm run start:https
set "EXIT_CODE=%ERRORLEVEL%"
endlocal & exit /b %EXIT_CODE%

:failed
echo ERRO: fluxo interrompido; verifique a mensagem acima.
endlocal
exit /b 1
