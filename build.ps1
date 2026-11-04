# Compila HotspotTray.exe usando o compilador C# que ja vem com o Windows (.NET Framework 4.x).
#
# Assinatura digital (opcional): o Controle Inteligente de Aplicativos do Windows bloqueia executaveis
# sem assinatura. Com um certificado de assinatura de codigo de uma CA confiavel instalado no
# repositorio do usuario (Certificados - Usuario Atual > Pessoal), passe a impressao digital dele:
#   .\build.ps1 -CertThumbprint <impressao digital>
# ou defina a variavel de ambiente HOTSPOTTRAY_CERT_THUMBPRINT.
param(
    [string]$CertThumbprint = $env:HOTSPOTTRAY_CERT_THUMBPRINT,
    [string]$TimestampServer = 'http://time.certum.pl'
)
$ErrorActionPreference = 'Stop'
$fw  = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$wmd = "$env:WINDIR\System32\WinMetadata"
$out = Join-Path $PSScriptRoot 'HotspotTray.exe'

& "$fw\csc.exe" /nologo /target:winexe /optimize+ /platform:anycpu "/out:$out" `
    "/r:$fw\System.Runtime.dll" `
    "/r:$wmd\Windows.Foundation.winmd" `
    "/r:$wmd\Windows.Networking.winmd" `
    /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Core.dll `
    (Join-Path $PSScriptRoot 'Program.cs')
if ($LASTEXITCODE -ne 0) { throw "Falha na compilacao" }
Write-Host "OK: $out"

if ($CertThumbprint) {
    $cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
        Where-Object { $_.Thumbprint -eq ($CertThumbprint -replace '\s', '').ToUpper() }
    if (-not $cert) { throw "Certificado de assinatura de codigo nao encontrado: $CertThumbprint" }

    $files = @($out) + (Get-ChildItem $PSScriptRoot -Filter *.ps1 | ForEach-Object FullName)
    foreach ($f in $files) {
        $sig = Set-AuthenticodeSignature -FilePath $f -Certificate $cert -HashAlgorithm SHA256 `
            -TimestampServer $TimestampServer -IncludeChain NotRoot
        if ($sig.Status -ne 'Valid') { throw "Falha ao assinar ${f}: $($sig.StatusMessage)" }
        Write-Host "Assinado: $f"
    }
} else {
    Write-Warning 'Executavel SEM assinatura: o Controle Inteligente de Aplicativos (se ativado) vai bloquea-lo.'
}
