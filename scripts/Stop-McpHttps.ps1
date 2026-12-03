$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path $PSScriptRoot -Parent
$envPath = Join-Path $projectRoot '.env'
$port = 3001

if (Test-Path $envPath) {
    $portLine = Get-Content $envPath | Where-Object { $_ -match '^\s*PORT\s*=' } | Select-Object -First 1
    if ($portLine) {
        $portValue = ($portLine -replace '^\s*PORT\s*=\s*', '').Trim()
        $parsedPort = 0
        if (-not [int]::TryParse($portValue, [ref]$parsedPort) -or $parsedPort -lt 1 -or $parsedPort -gt 65535) {
            throw 'PORT no .env não é uma porta TCP válida.'
        }
        $port = $parsedPort
    }
}

$expectedServerPath = 'C:\MCP\totvs-rm-database-mcp-server\index.js'
$listeners = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
if ($listeners.Count -eq 0) {
    Write-Host "Nenhum listener na porta $port."
    exit 0
}

$processIds = @($listeners | Select-Object -ExpandProperty OwningProcess -Unique)
$processes = foreach ($processId in $processIds) {
    $process = Get-CimInstance Win32_Process -Filter ('ProcessId=' + $processId)
    if (-not $process -or $process.Name -ne 'node.exe' -or
        [string]::IsNullOrWhiteSpace($process.CommandLine) -or
        $process.CommandLine.IndexOf($expectedServerPath, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "A porta $port está ocupada por outro processo; nenhum processo foi encerrado."
    }
    $process
}

foreach ($process in $processes) {
    Stop-Process -Id ([int]$process.ProcessId) -ErrorAction Stop
}

$deadline = (Get-Date).AddSeconds(10)
while ((Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 250
}
if (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) {
    throw "O servidor não liberou a porta $port após ser encerrado."
}

Write-Host "Servidor MCP encerrado na porta $port."
