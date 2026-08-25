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
    Write-Host 'PXN-2113 Pro DCS Bridge - desinstalador' -ForegroundColor Cyan
    Write-Host 'Feche o DCS e a ponte antes de continuar.' -ForegroundColor Yellow
    $dcs = Select-DcsFolder
    $scripts = Join-Path $dcs.FullName 'Scripts'
    $bridgeDir = Join-Path $scripts 'PXN-DCS'
    $export = Join-Path $scripts 'Export.lua'

    if (Test-Path $export) {
        $content = Get-Content $export -Raw -ErrorAction Stop
        $markedPattern = '(?ms)^-- BEGIN PXN-2113 DCS BRIDGE.*?^-- END PXN-2113 DCS BRIDGE\r?\n?'
        $legacyPattern = '(?ms)^-- PXN-2113 DCS vibration bridge\r?\nlocal pxn_lfs = require\(''lfs''\)\r?\ndofile\(pxn_lfs\.writedir\(\)\.\.\[\[Scripts\\PXN-DCS\\PXN-DCS-Export\.lua\]\]\)\r?\n?'
        $updated = [regex]::Replace($content, $markedPattern, '')
        $updated = [regex]::Replace($updated, $legacyPattern, '')
        if ($updated -ne $content) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            Copy-Item $export "$export.backup-before-pxn-uninstall-$stamp" -Force
            [IO.File]::WriteAllText($export, $updated.TrimEnd("`r", "`n"), [Text.UTF8Encoding]::new($false))
            Write-Host 'Bloco do Bridge removido do Export.lua; backup criado.' -ForegroundColor Green
        } else {
            Write-Host 'Nenhum bloco do Bridge foi encontrado no Export.lua.' -ForegroundColor Yellow
        }
    }

    if (Test-Path $bridgeDir) {
        Remove-Item -LiteralPath $bridgeDir -Recurse -Force
        Write-Host "Modulo removido: $bridgeDir" -ForegroundColor Green
    }
    Write-Host 'As outras integracoes do Export.lua foram preservadas.' -ForegroundColor Green
} catch {
    Write-Host ('ERRO: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
} finally {
    Read-Host 'Pressione Enter para fechar'
}
