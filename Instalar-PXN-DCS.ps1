$ErrorActionPreference = 'Stop'

function Select-DcsFolder {
    $base = Join-Path $env:USERPROFILE 'Saved Games'
    $candidates = @(Get-ChildItem $base -Directory -ErrorAction Stop | Where-Object { $_.Name -like 'DCS*' })
    if ($candidates.Count -eq 0) { throw "Nenhuma pasta DCS foi encontrada em $base" }
    if ($candidates.Count -eq 1) { return $candidates[0] }

    Write-Host 'Pastas DCS encontradas:' -ForegroundColor Cyan
    for ($i = 0; $i -lt $candidates.Count; $i++) {
        Write-Host "[$($i + 1)] $($candidates[$i].FullName)"
    }
    $choice = 0
    $answer = Read-Host 'Escolha o numero'
    if (-not [int]::TryParse($answer, [ref]$choice) -or $choice -lt 1 -or $choice -gt $candidates.Count) {
        throw 'Escolha invalida.'
    }
    return $candidates[$choice - 1]
}

try {
    Write-Host 'PXN-2113 Pro DCS Bridge - instalador 1.0 Experimental' -ForegroundColor Cyan
    Write-Host 'Feche o DCS antes de continuar.' -ForegroundColor Yellow
    $dcs = Select-DcsFolder
    $scripts = Join-Path $dcs.FullName 'Scripts'
    $bridgeDir = Join-Path $scripts 'PXN-DCS'
    $export = Join-Path $scripts 'Export.lua'
    New-Item -ItemType Directory -Path $bridgeDir -Force | Out-Null
    Copy-Item (Join-Path $PSScriptRoot 'PXN-DCS-Export.lua') (Join-Path $bridgeDir 'PXN-DCS-Export.lua') -Force

    if (Test-Path $export) { $content = Get-Content $export -Raw -ErrorAction Stop }
    else { $content = '' }

    $begin = '-- BEGIN PXN-2113 DCS BRIDGE'
    $end = '-- END PXN-2113 DCS BRIDGE'
    $markedPattern = '(?ms)^-- BEGIN PXN-2113 DCS BRIDGE.*?^-- END PXN-2113 DCS BRIDGE\r?\n?'
    $legacyPattern = '(?ms)^-- PXN-2113 DCS vibration bridge\r?\nlocal pxn_lfs = require\(''lfs''\)\r?\ndofile\(pxn_lfs\.writedir\(\)\.\.\[\[Scripts\\PXN-DCS\\PXN-DCS-Export\.lua\]\]\)\r?\n?'
    $clean = [regex]::Replace($content, $markedPattern, '')
    $clean = [regex]::Replace($clean, $legacyPattern, '')
    $hook = @"
$begin
pcall(function()
    local pxn_lfs = require('lfs')
    dofile(pxn_lfs.writedir()..[[Scripts\PXN-DCS\PXN-DCS-Export.lua]])
end)
$end
"@
    $updated = $clean.TrimEnd("`r", "`n") + "`r`n`r`n" + $hook.Trim() + "`r`n"

    if ($updated -ne $content) {
        if (Test-Path $export) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            Copy-Item $export "$export.backup-$stamp" -Force
        }
        [IO.File]::WriteAllText($export, $updated, [Text.UTF8Encoding]::new($false))
        Write-Host 'Export.lua atualizado com backup.' -ForegroundColor Green
    } else {
        Write-Host 'O hook da versao atual ja estava instalado.' -ForegroundColor Green
    }

    Write-Host "Modulo instalado em: $bridgeDir" -ForegroundColor Green
} catch {
    Write-Host ('ERRO: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
} finally {
    Read-Host 'Pressione Enter para fechar'
}
