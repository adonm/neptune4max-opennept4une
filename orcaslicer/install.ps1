$ErrorActionPreference = "Stop"
$PrinterHost = if ($env:PRINTER_HOST) { $env:PRINTER_HOST } else { "192.168.8.124" }
$PrinterZip = "http://$PrinterHost/orcaslicer/Neptune4Max-OrcaSlicer-Profiles.zip"
$GitHubZip = "https://github.com/adonm/neptune4max-opennept4une/archive/refs/heads/main.zip"
$Tmp = Join-Path $env:TEMP ("orca_n4max_" + [guid]::NewGuid().ToString("N"))
$ZipPath = Join-Path $Tmp "profiles.zip"
$ExtractDir = Join-Path $Tmp "extracted"
$Dest = Join-Path $env:APPDATA "OrcaSlicer\user\default"

try {
    New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
    $SrcDir = $null
    if ($env:SOURCE -ne "github") {
        try {
            Write-Host "==> Trying printer at $PrinterZip"
            Invoke-WebRequest -Uri $PrinterZip -OutFile $ZipPath -TimeoutSec 4
            Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force
            $SrcDir = $ExtractDir
        } catch {
            Write-Host "==> Printer unreachable, falling back to GitHub..."
        }
    }
    if (-not $SrcDir) {
        Write-Host "==> Downloading profiles from GitHub ($GitHubZip)"
        Invoke-WebRequest -Uri $GitHubZip -OutFile $ZipPath
        Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force
        $SrcDir = Join-Path $ExtractDir "neptune4max-opennept4une-main\orcaslicer"
    }

    if ($PrinterHost -ne "192.168.8.124") {
        Get-ChildItem (Join-Path $SrcDir "machine\*.json") | ForEach-Object {
            (Get-Content $_.FullName -Raw) -replace "http://192\.168\.8\.124", "http://$PrinterHost" | Set-Content $_.FullName -NoNewline
        }
    }

    foreach ($sub in @("machine", "filament", "process")) {
        $d = Join-Path $Dest $sub
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        Copy-Item -Path (Join-Path $SrcDir "$sub\*.json") -Destination $d -Force
    }
    Write-Host "Installed presets into $Dest"
    Write-Host "Restart OrcaSlicer to use them."
} finally {
    Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue
}
