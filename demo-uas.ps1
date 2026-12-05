<#
.SYNOPSIS
  Launcher 1-klik untuk Demo UAS Numi di depan asisten praktikum.

.EXAMPLES
  .\demo-uas.ps1                     # Jalankan demo interaktif di Chrome (offline-ready)
  .\demo-uas.ps1 -Mode web-server    # Jalankan server lokal di http://localhost:8080
  .\demo-uas.ps1 -Mode bukti         # Jalankan bukti teknis langsung (analyze + 197 tes + probe crash-recovery)
#>
param(
  [ValidateSet('chrome', 'web-server', 'bukti')]
  [string]$Mode = 'chrome',
  [int]$Port = 8080
)

$ErrorActionPreference = 'Stop'

# Pastikan Flutter SDK & Dart tersedia di PATH.
$kandidatFlutter = @(
  'C:\src\flutter\bin',
  'E:\D\khalee\flutter\bin',
  "$env:USERPROFILE\flutter\bin"
)
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  foreach ($dir in $kandidatFlutter) {
    if (Test-Path (Join-Path $dir 'flutter.bat')) {
      $env:PATH = "$dir;$env:PATH"
      break
    }
  }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Error "Flutter SDK tidak ditemukan di PATH. Tambahkan folder flutter\bin lalu coba lagi."
  exit 1
}

$appDir = Join-Path $PSScriptRoot 'app'
Push-Location $appDir
try {
  switch ($Mode) {
    'chrome' {
      Write-Host "=== Menjalankan Demo UAS Numi di Chrome (Offline-First Local Demo) ===" -ForegroundColor Cyan
      Write-Host "Tips: tekan 'R' di terminal untuk restart bersih, 'q' untuk keluar." -ForegroundColor DarkGray
      flutter run -d chrome --dart-define=NUMI_LOCAL_DEMO=true
    }
    'web-server' {
      Write-Host "=== Menjalankan Server Demo UAS Numi di http://localhost:$Port ===" -ForegroundColor Cyan
      flutter run -d web-server --web-hostname localhost --web-port $Port --dart-define=NUMI_LOCAL_DEMO=true
    }
    'bukti' {
      Write-Host "=== [1/3] Analisis Statis (flutter analyze) ===" -ForegroundColor Cyan
      flutter analyze --no-pub
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

      Write-Host "`n=== [2/3] Suite Pengujian Otomatis (flutter test) ===" -ForegroundColor Cyan
      flutter test --no-pub -r compact
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

      Write-Host "`n=== [3/3] Probe Crash-Recovery Checkpoint (Sembast WAL) ===" -ForegroundColor Cyan
      dart run tool/verifikasi_checkpoint_proses.dart
      exit $LASTEXITCODE
    }
  }
} finally {
  Pop-Location
}
