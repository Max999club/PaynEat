# Copyright 2026 Suruch Chakrapeesirisuk
# SPDX-License-Identifier: Apache-2.0
# Modified by MaxIT Chanthaburi (POS MaxIT), 2027: lan.env with this PC's LAN addresses for QR links.

# PaynEat for a real restaurant on Windows + Docker Desktop -- no git, no Node, no Flutter, no build.
#
# Paste this one line into PowerShell and press Enter (Docker Desktop must be running):
#
#   [Net.ServicePointManager]::SecurityProtocol = 3072; iex ((New-Object Net.WebClient).DownloadString('https://github.com/Max999club/PaynEat/releases/download/shop/install-shop.ps1'))
#
# What it does (step-by-step guide in Thai: deploy/shop/SHOP-INSTALL.md):
#   - downloads the images that .github/workflows/shop-images.yml built and loads them into Docker Desktop
#   - first run only: creates .env with a new random JWT_SECRET and new random passwords for the
#     6 staff accounts, and writes them to PaynEat-passwords.txt (no demo accounts, no sample menu)
#   - starts PaynEat so tablets and phones on the shop Wi-Fi can open http://<this PC>:8080
#   - asks Windows (one admin prompt) to let the shop network reach port 8080
#   - copies every automatic backup to the "backups" folder next to this file
# Paste it again later to update: .env, passwords and all data are kept.
# Keep this file ASCII-only: Windows PowerShell 5.1 decodes the downloaded script with the ANSI
# code page, so any Thai text here would turn into garbage.

function New-PaynEatSecret([int]$length) {
  # 32 symbols, so every random byte maps evenly; no l/o/0/1 to keep passwords easy to read aloud
  $alphabet = 'abcdefghijkmnpqrstuvwxyz23456789'
  $bytes = New-Object byte[] $length
  $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
  $rng.GetBytes($bytes)
  -join ($bytes | ForEach-Object { $alphabet[$_ % 32] })
}

function New-PaynEatHex([int]$byteCount) {
  $bytes = New-Object byte[] $byteCount
  $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
  $rng.GetBytes($bytes)
  -join ($bytes | ForEach-Object { $_.ToString('x2') })
}

function Get-PaynEatLanAddress {
  # Skip loopback, link-local and the virtual adapters of WSL / Hyper-V / Docker
  try {
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction Stop |
      Where-Object {
        $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and
        $_.InterfaceAlias -notmatch 'vEthernet|WSL|Docker|Loopback|VirtualBox|VMware'
      } |
      Select-Object -ExpandProperty IPAddress
  } catch {
    @()
  }
}

function Install-PaynEatShop {
  $release = 'https://github.com/Max999club/PaynEat/releases/download/shop'
  if ($env:PAYNEAT_SHOP_RELEASE) { $release = $env:PAYNEAT_SHOP_RELEASE }
  $root = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
  $dir = Join-Path $root 'PaynEat-Shop'
  $ProgressPreference = 'SilentlyContinue'
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
  } catch { }

  Write-Host ''
  Write-Host '=== PaynEat for your restaurant ===' -ForegroundColor Cyan

  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host 'Docker Desktop is not installed (the "docker" command was not found).' -ForegroundColor Red
    Write-Host 'Install it from https://www.docker.com/products/docker-desktop/ and try again.'
    return
  }
  docker info *> $null
  if ($LASTEXITCODE -ne 0) {
    Write-Host 'Docker Desktop is not running.' -ForegroundColor Yellow
    Write-Host 'Open Docker Desktop, wait until the bottom-left says "Engine running", then paste the command again.'
    return
  }

  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $dir 'backups') | Out-Null
  $compose = Join-Path $dir 'docker-compose.yml'
  $images = Join-Path $dir 'payneat-shop-images.tar.gz'
  $envFile = Join-Path $dir '.env'
  $passwordFile = Join-Path $dir 'PaynEat-passwords.txt'

  Write-Host '[1/6] Downloading PaynEat (about 200 MB) ...'
  try {
    Invoke-WebRequest -UseBasicParsing -Uri "$release/docker-compose.shop.yml" -OutFile $compose
    Invoke-WebRequest -UseBasicParsing -Uri "$release/payneat-shop-images.tar.gz" -OutFile $images
  } catch {
    Write-Host "Download failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'Check the internet connection and paste the command again.'
    return
  }

  Write-Host '[2/6] Loading it into Docker Desktop ...'
  docker load -i $images
  if ($LASTEXITCODE -ne 0) {
    Write-Host 'Docker could not load the images (see the message above).' -ForegroundColor Red
    return
  }
  Remove-Item -Force $images -ErrorAction SilentlyContinue

  $firstInstall = -not (Test-Path $envFile)
  if ($firstInstall) {
    Write-Host '[3/6] Creating this shop''s secret key and staff passwords ...'
    $users = [ordered]@{
      admin = 'SEED_ADMIN_PASSWORD'
      manager = 'SEED_MANAGER_PASSWORD'
      cashier = 'SEED_CASHIER_PASSWORD'
      kitchen = 'SEED_KITCHEN_PASSWORD'
      waiter1 = 'SEED_WAITER1_PASSWORD'
      waiter2 = 'SEED_WAITER2_PASSWORD'
    }
    $envLines = @(
      '# PaynEat secrets for this shop. Do not share, upload or email this file.',
      "JWT_SECRET=$(New-PaynEatHex 32)"
    )
    $passwordLines = @(
      'PaynEat staff accounts (created when PaynEat started for the first time)',
      'Open PaynEat, log in as admin, then change every password under Staff.',
      'After that, delete this file or keep it somewhere locked.',
      ''
    )
    foreach ($user in $users.Keys) {
      $password = New-PaynEatSecret 12
      $envLines += "$($users[$user])=$password"
      $passwordLines += ('{0,-8}  {1}' -f $user, $password)
    }
    Set-Content -Path $envFile -Value $envLines -Encoding ASCII
    Set-Content -Path $passwordFile -Value $passwordLines -Encoding ASCII
  } else {
    Write-Host '[3/6] Keeping the existing secret key, passwords and data (update only) ...'
  }

  # The API runs inside Docker and cannot see this PC's own addresses, so QR codes made on a screen
  # opened as localhost would point phones at localhost. Rewritten on every run (update), no secrets.
  $lanFile = Join-Path $dir 'lan.env'
  $lanLines = @(
    '# This PC''s addresses on the shop network, for QR links. Rewritten by every install and update.',
    "SHOP_LAN_ADDRESSES=$(@(Get-PaynEatLanAddress) -join ',')"
  )
  Set-Content -Path $lanFile -Value $lanLines -Encoding ASCII

  Write-Host '[4/6] Starting PaynEat ...'
  # The demo (deploy/demo) uses port 8080 too. Stop it, but keep its data in case it is needed again.
  docker stop payneat-api payneat-web *> $null
  docker compose -f $compose up -d
  if ($LASTEXITCODE -ne 0) {
    Write-Host 'PaynEat could not start (see the message above).' -ForegroundColor Red
    Write-Host 'If it says "port is already allocated": close whatever uses port 3000 or 8080 and paste the command again.'
    return
  }

  $c = "docker compose -f `"%~dp0docker-compose.yml`""
  $cmd = @{
    'Start PaynEat.cmd' = "@echo off`r`n$c up -d`r`nstart http://localhost:8080`r`n"
    'Stop PaynEat.cmd' = "@echo off`r`n$c stop`r`npause`r`n"
    'Open backups folder.cmd' = "@echo off`r`nstart `"`" `"%~dp0backups`"`r`n"
    'Restore a backup.cmd' = (
      "@echo off`r`n" +
      "echo Backups in %~dp0backups :`r`n" +
      "dir /b /o-d `"%~dp0backups\*.sqlite`"`r`n" +
      "echo.`r`n" +
      "echo Restoring replaces ALL current data with the chosen backup.`r`n" +
      "echo PaynEat keeps a copy of the current data first (pre-restore) so this can be undone.`r`n" +
      "set /p FILE=Type or paste the backup file name, then press Enter (empty = cancel): `r`n" +
      "if `"%FILE%`"==`"`" goto :eof`r`n" +
      "$c stop api`r`n" +
      "$c run --rm --no-deps api npm run db:restore -- /backup-copy/%FILE%`r`n" +
      "$c up -d`r`n" +
      "pause`r`n"
    )
    # Re-runs this installer: downloads the newest fixes and keeps .env, passwords and all data.
    # The server backs up the database by itself before it changes the database structure.
    'Update PaynEat.cmd' = (
      "@echo off`r`n" +
      "echo Updating PaynEat. Sales data, passwords and backups are kept.`r`n" +
      "powershell -NoProfile -ExecutionPolicy Bypass -Command `"[Net.ServicePointManager]::SecurityProtocol = 3072; iex ((New-Object Net.WebClient).DownloadString('$release/install-shop.ps1'))`"`r`n" +
      "pause`r`n"
    )
    # Collects what is needed to find a problem into support\PaynEat-support.zip.
    # It never includes .env or PaynEat-passwords.txt.
    'Collect logs for support.cmd' = (
      "@echo off`r`n" +
      "set OUT=%~dp0support`r`n" +
      "if not exist `"%OUT%`" mkdir `"%OUT%`"`r`n" +
      "set LOG=%OUT%\PaynEat-support.txt`r`n" +
      "echo PaynEat support log> `"%LOG%`"`r`n" +
      "date /t>> `"%LOG%`"`r`n" +
      "time /t>> `"%LOG%`"`r`n" +
      "echo ---- containers ---->> `"%LOG%`"`r`n" +
      "$c ps>> `"%LOG%`" 2>&1`r`n" +
      "echo ---- images ---->> `"%LOG%`"`r`n" +
      "docker image ls --filter reference=payneat-*>> `"%LOG%`" 2>&1`r`n" +
      "echo ---- newest backups ---->> `"%LOG%`"`r`n" +
      "dir /o-d `"%~dp0backups\*.sqlite`">> `"%LOG%`" 2>&1`r`n" +
      "echo ---- logs ---->> `"%LOG%`"`r`n" +
      "$c logs --no-color --timestamps --tail 3000>> `"%LOG%`" 2>&1`r`n" +
      "powershell -NoProfile -Command `"Compress-Archive -Force -Path '%LOG%' -DestinationPath '%OUT%\PaynEat-support.zip'`"`r`n" +
      "echo.`r`n" +
      "echo Done. Send this file to whoever helps you with PaynEat:`r`n" +
      "echo     %OUT%\PaynEat-support.zip`r`n" +
      "start `"`" `"%OUT%`"`r`n" +
      "pause`r`n"
    )
  }
  foreach ($name in $cmd.Keys) {
    Set-Content -Path (Join-Path $dir $name) -Value $cmd[$name] -Encoding ASCII -NoNewline
  }

  Write-Host '[5/6] Letting tablets and phones on the shop network reach PaynEat (port 8080) ...'
  $ruleName = 'PaynEat (TCP 8080)'
  $hasRule = $false
  try { $hasRule = [bool](Get-NetFirewallRule -DisplayName $ruleName -ErrorAction Stop) } catch { }
  if (-not $hasRule) {
    Write-Host '      Windows will ask for permission. Click "Yes".' -ForegroundColor Yellow
    $ruleCommand = "New-NetFirewallRule -DisplayName '$ruleName' -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Private,Domain"
    try {
      Start-Process powershell -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList @('-NoProfile', '-Command', $ruleCommand)
    } catch {
      Write-Host '      Skipped. Other devices may not connect until port 8080 is allowed (see SHOP-INSTALL.md).' -ForegroundColor Yellow
    }
  }
  try {
    $public = Get-NetConnectionProfile -ErrorAction Stop | Where-Object { $_.NetworkCategory -eq 'Public' }
    if ($public) {
      Write-Host "      The network '$($public[0].Name)' is set to Public, so other devices cannot connect." -ForegroundColor Yellow
      Write-Host '      If this is the shop Wi-Fi, set it to Private: Settings > Network & internet > Wi-Fi/Ethernet > Private network.'
    }
  } catch { }

  Write-Host '[6/6] Waiting for PaynEat to be ready ...'
  $ready = $false
  for ($i = 0; $i -lt 90 -and -not $ready; $i++) {
    try {
      $api = Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:3000/health' -TimeoutSec 3
      $web = Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:8080/health' -TimeoutSec 3
      if ($api.StatusCode -eq 200 -and $web.StatusCode -eq 200) { $ready = $true }
    } catch { }
    if (-not $ready) { Start-Sleep -Seconds 2 }
  }
  if (-not $ready) {
    Write-Host 'PaynEat started but is not answering yet. Open Docker Desktop > Containers > payneat-shop to see its logs.' -ForegroundColor Yellow
    return
  }

  Write-Host ''
  Write-Host 'PaynEat is ready on this PC:  http://localhost:8080' -ForegroundColor Green
  $addresses = @(Get-PaynEatLanAddress)
  if ($addresses.Count -gt 0) {
    Write-Host 'On tablets and phones connected to the shop Wi-Fi, open:' -ForegroundColor Green
    foreach ($ip in $addresses) { Write-Host "    http://${ip}:8080" -ForegroundColor Green }
  }
  if ($firstInstall) {
    Write-Host ''
    Write-Host "Staff usernames and passwords are in: $passwordFile" -ForegroundColor Cyan
    Write-Host 'Log in as admin first: set the shop name, tax info and PromptPay number, add your menu, then change all passwords.'
    try { Start-Process notepad.exe $passwordFile } catch { }
  }
  Write-Host "Start / Stop / Update / Backups / Restore / Collect logs shortcuts are in: $dir"
  try { Start-Process 'http://localhost:8080' } catch { }
}

Install-PaynEatShop
