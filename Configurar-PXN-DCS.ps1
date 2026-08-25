$ErrorActionPreference = 'Stop'
$config = Join-Path $PSScriptRoot 'PXN-DCS-Config.ini'
Write-Host 'PXN-2113 Pro DCS Bridge 1.0 Experimental - Configuracao' -ForegroundColor Cyan
Write-Host '0 = desligado | 100 = intensidade original'
$value = Read-Host 'Intensidade geral (0-100)'
$master = 0
if (-not [int]::TryParse($value, [ref]$master) -or $master -lt 0 -or $master -gt 100) {
    Write-Host 'Valor invalido. Use um numero inteiro entre 0 e 100.' -ForegroundColor Red
    Read-Host 'Pressione Enter para fechar'
    exit 1
}
Set-Content -Path $config -Encoding ASCII -Value "MasterIntensity=$master"
Write-Host "Intensidade geral salva em $master%." -ForegroundColor Green
Read-Host 'Pressione Enter para fechar'
