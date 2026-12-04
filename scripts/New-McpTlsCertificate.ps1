param(
    [string]$DnsName = 'desktop-marcos',
    [string]$IpAddress,
    [switch]$TrustCertificate
)

$ErrorActionPreference = 'Stop'

if (-not $DnsName -and -not $IpAddress) {
    throw 'Informe -DnsName ou -IpAddress com o endereço usado pelos clientes MCP.'
}

$certificateParams = @{
    CertStoreLocation = 'Cert:\CurrentUser\My'
    KeyAlgorithm = 'RSA'
    KeyLength = 2048
    HashAlgorithm = 'SHA256'
    NotAfter = (Get-Date).AddYears(2)
    KeyExportPolicy = 'Exportable'
    Type = 'SSLServerAuthentication'
    FriendlyName = 'TOTVS RM MCP Server'
}

$subjectAlternativeNames = @()
if ($DnsName) {
    if ([System.Uri]::CheckHostName($DnsName) -ne [System.UriHostNameType]::Dns) {
        throw 'DnsName deve ser um hostname DNS válido.'
    }
    $subjectAlternativeNames += "DNS=$DnsName"
}
if ($IpAddress) {
    $parsedIpAddress = [System.Net.IPAddress]::Parse($IpAddress)
    $subjectAlternativeNames += "IPAddress=$($parsedIpAddress.ToString())"
}
$certificateSubject = if ($DnsName) { $DnsName } else { $parsedIpAddress.ToString() }
$certificateParams.Subject = "CN=$certificateSubject"
$certificateParams.TextExtension = @("2.5.29.17={text}$($subjectAlternativeNames -join '&')")

$certificate = New-SelfSignedCertificate @certificateParams
$certDirectory = Join-Path $PSScriptRoot '..\certs'
New-Item -ItemType Directory -Path $certDirectory -Force | Out-Null

$pfxPath = Join-Path $certDirectory 'mcp-server.pfx'
$publicCertPath = Join-Path $certDirectory 'mcp-server.cer'
$pfxPassword = if ($env:SSL_PFX_PASSPHRASE) {
    ConvertTo-SecureString -String $env:SSL_PFX_PASSPHRASE -AsPlainText -Force
} else {
    Read-Host 'Senha para proteger a chave privada PFX' -AsSecureString
}

Export-PfxCertificate -Cert $certificate -FilePath $pfxPath -Password $pfxPassword -Force | Out-Null
Export-Certificate -Cert $certificate -FilePath $publicCertPath -Force | Out-Null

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
