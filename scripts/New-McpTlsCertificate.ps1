param(
    [string]$DnsName,
    [string]$IpAddress,
    [switch]$TrustCertificate
)

$ErrorActionPreference = 'Stop'

if (-not $DnsName -and -not $IpAddress) {
    $DnsName = $env:COMPUTERNAME
    if (-not $DnsName) {
        throw 'Informe -DnsName ou -IpAddress com o endereço usado pelos clientes MCP.'
    }
}

$opensslCommand = Get-Command openssl.exe -CommandType Application -ErrorAction SilentlyContinue
if (-not $opensslCommand) {
    $programFilesDirectories = @(
        [Environment]::GetFolderPath('ProgramFiles'),
        [Environment]::GetFolderPath('ProgramFilesX86')
    ) | Where-Object { $_ }
    $opensslCandidates = foreach ($directory in $programFilesDirectories) {
        Join-Path $directory 'Git\usr\bin\openssl.exe'
        Join-Path $directory 'Git\mingw64\bin\openssl.exe'
        Join-Path $directory 'OpenSSL-Win64\bin\openssl.exe'
        Join-Path $directory 'OpenSSL\bin\openssl.exe'
    }
    $opensslPath = $opensslCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $opensslPath) {
        throw 'OpenSSL não foi encontrado. Instale o OpenSSL ou adicione openssl.exe ao PATH.'
    }
} else {
    $opensslPath = $opensslCommand.Source
}

$openssl = $opensslPath
$subjectAlternativeNames = @()
if ($DnsName) {
    if ([System.Uri]::CheckHostName($DnsName) -ne [System.UriHostNameType]::Dns) {
        throw 'DnsName deve ser um hostname DNS válido.'
    }
    $subjectAlternativeNames += "DNS:$DnsName"
}
if ($IpAddress) {
    $parsedIpAddress = [System.Net.IPAddress]::Parse($IpAddress)
    $subjectAlternativeNames += "IP:$($parsedIpAddress.ToString())"
}
$certificateSubject = if ($DnsName) { $DnsName } else { $parsedIpAddress.ToString() }
$certDirectory = Join-Path $PSScriptRoot '..\certs'
New-Item -ItemType Directory -Path $certDirectory -Force | Out-Null

$pfxPath = Join-Path $certDirectory 'mcp-server.pfx'
$publicCertPath = Join-Path $certDirectory 'mcp-server.cer'
$temporaryId = [guid]::NewGuid().ToString('N')
$temporaryKeyPath = Join-Path $certDirectory "mcp-server-$temporaryId.key"
$temporaryCertPath = Join-Path $certDirectory "mcp-server-$temporaryId.cer"
$temporaryPfxPath = Join-Path $certDirectory "mcp-server-$temporaryId.pfx"
$temporaryPublicCertPath = Join-Path $certDirectory "mcp-server-$temporaryId-public.cer"
$promptedForPassphrase = $false
$originalOpenSslConfig = $env:OPENSSL_CONF
$restoreOpenSslConfig = $false

if (-not $env:SSL_PFX_PASSPHRASE) {
    $securePassphrase = Read-Host 'Senha para proteger a chave privada PFX' -AsSecureString
    if ($securePassphrase.Length -eq 0) {
        throw 'A senha do PFX não pode estar vazia.'
    }
    $env:SSL_PFX_PASSPHRASE = (New-Object System.Net.NetworkCredential('', $securePassphrase)).Password
    $promptedForPassphrase = $true
}

if ($originalOpenSslConfig -and -not (Test-Path -LiteralPath $originalOpenSslConfig)) {
    $openSslDirectory = Split-Path $openssl -Parent
    $configCandidates = @(
        (Join-Path $openSslDirectory '..\ssl\openssl.cnf'),
        (Join-Path $openSslDirectory '..\..\ssl\openssl.cnf')
    )
    $availableConfig = $configCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($availableConfig) {
        $env:OPENSSL_CONF = (Resolve-Path -LiteralPath $availableConfig).Path
    } else {
        Remove-Item Env:\OPENSSL_CONF -ErrorAction SilentlyContinue
    }
    $restoreOpenSslConfig = $true
}

try {
    $requestArguments = @(
        'req', '-x509', '-newkey', 'rsa:2048', '-sha256', '-days', '730',
        '-passout', 'env:SSL_PFX_PASSPHRASE',
        '-keyout', $temporaryKeyPath,
        '-out', $temporaryCertPath,
        '-subj', "/CN=$certificateSubject",
        '-addext', "subjectAltName=$($subjectAlternativeNames -join ',')"
    )
    & $openssl @requestArguments
    if ($LASTEXITCODE -ne 0) {
        throw 'OpenSSL falhou ao gerar o certificado TLS.'
    }

    $pfxArguments = @(
        'pkcs12', '-export',
        '-inkey', $temporaryKeyPath,
        '-passin', 'env:SSL_PFX_PASSPHRASE',
        '-in', $temporaryCertPath,
        '-out', $temporaryPfxPath,
        '-name', 'TOTVS RM MCP Server',
        '-passout', 'env:SSL_PFX_PASSPHRASE'
    )
    & $openssl @pfxArguments
    if ($LASTEXITCODE -ne 0) {
        throw 'OpenSSL falhou ao empacotar o certificado e a chave no PFX.'
    }

    & $openssl x509 -in $temporaryCertPath -outform DER -out $temporaryPublicCertPath
    if ($LASTEXITCODE -ne 0) {
        throw 'OpenSSL falhou ao exportar o certificado público.'
    }

    Move-Item -LiteralPath $temporaryPfxPath -Destination $pfxPath -Force
    Move-Item -LiteralPath $temporaryPublicCertPath -Destination $publicCertPath -Force

    if ($TrustCertificate) {
        & certutil.exe -user -addstore -f Root $publicCertPath | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw 'Falha ao confiar no certificado no repositório do usuário atual.'
        }
    }

    Write-Host "PFX privado: $pfxPath"
    Write-Host "Certificado público: $publicCertPath"
    if ($TrustCertificate) {
        Write-Host 'Certificado confiado no Windows do usuário atual.'
    } else {
        Write-Host 'Importe o CER no repositório de autoridades raiz confiáveis dos computadores clientes.'
    }
} finally {
    Remove-Item -LiteralPath $temporaryKeyPath, $temporaryCertPath, $temporaryPfxPath, $temporaryPublicCertPath -Force -ErrorAction SilentlyContinue
    if ($promptedForPassphrase) {
        Remove-Item Env:\SSL_PFX_PASSPHRASE -ErrorAction SilentlyContinue
    }
    if ($restoreOpenSslConfig) {
        $env:OPENSSL_CONF = $originalOpenSslConfig
    }
}
