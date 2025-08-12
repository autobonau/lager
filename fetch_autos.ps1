$ErrorActionPreference = "Stop"

# Pfade
$projectDir = "C:\Users\nicog\autoscout"
$outFile    = Join-Path $projectDir "autos.json"
$tmpFile    = Join-Path $projectDir "autos.tmp.json"

# Credentials aus Umgebungsvariablen
$clientId     = [Environment]::GetEnvironmentVariable("AS24_CLIENT_ID","User")
$clientSecret = [Environment]::GetEnvironmentVariable("AS24_CLIENT_SECRET","User")
$accountId    = [Environment]::GetEnvironmentVariable("AS24_ACCOUNT_ID","User")

if (-not $clientId -or -not $clientSecret) { throw "AS24_CLIENT_ID / AS24_CLIENT_SECRET nicht gesetzt." }
if (-not $accountId) { throw "AS24_ACCOUNT_ID (Haendler-ID) nicht gesetzt." }

# Endpunkte
$tokenUrl  = "https://api.autoscout24.ch/public/v1/clients/oauth/token"
# pageSize nach Bedarf anpassen; bei >100 baue ich dir Pagination
$searchUrl = "https://api.autoscout24.ch/public/v1/search?dealerId=$accountId&status=active&page=1&pageSize=100"

# 1) Token holen (form-url-encoded Body; audience ist url-encoded)
$tokenBody    = "grant_type=client_credentials&client_id=$clientId&client_secret=$clientSecret&audience=https%3A%2F%2Fapi.autoscout24.ch"
$headersToken = @{ "Content-Type" = "application/x-www-form-urlencoded" }
$tokenResp    = Invoke-RestMethod -Method Post -Uri $tokenUrl -Body $tokenBody -Headers $headersToken
$accessToken  = $tokenResp.access_token
if (-not $accessToken) { throw "Kein access_token erhalten." }

# 2) Listings holen
$headers = @{
  Authorization = "Bearer $accessToken"
  Accept        = "application/json"
}
$resp = Invoke-RestMethod -Method Get -Uri $searchUrl -Headers $headers

# 3) Items ermitteln (API kann items / results / data verwenden)
$items = $null
if ($resp.items)       { $items = $resp.items }
elseif ($resp.results) { $items = $resp.results }
elseif ($resp.data)    { $items = $resp.data }
else                   { $items = @() }

# 4) Mapping aufs Frontend-Schema
$autos = foreach ($it in $items) {
  $make     = $it.make;  if (-not $make -and $it.brand) { $make = $it.brand }
  $model    = $it.model

  $price = $null
  if ($it.price) {
    if ($it.price.amount) { $price = $it.price.amount }
    elseif ($it.price.value) { $price = $it.price.value }
    else { $price = $it.price }
  }

  $firstReg = $it.firstRegistration
  if (-not $firstReg -and $it.firstRegistrationDate) { $firstReg = $it.firstRegistrationDate }

  $mileage = $null
  if ($it.mileage) {
    if ($it.mileage.value) { $mileage = $it.mileage.value } else { $mileage = $it.mileage }
  }

  $fuel    = $it.fuelType;      if (-not $fuel -and $it.fuel) { $fuel = $it.fuel }
  $gearbox = $it.gearbox;       if (-not $gearbox -and $it.transmission) { $gearbox = $it.transmission }

  $imgs = @()
  if ($it.images) {
    foreach ($img in $it.images) {
      if ($img.url)  { $imgs += $img.url }
      elseif ($img.href) { $imgs += $img.href }
      elseif ($img -is [string]) { $imgs += $img }
    }
  } elseif ($it.imageUrls) {
    $imgs = $it.imageUrls
  }

  [pscustomobject]@{
    marke         = $make
    modell        = $model
    preis         = $price
    erstzulassung = $firstReg
    kilometer     = $mileage
    treibstoff    = $fuel
    getriebe      = $gearbox
    bilder        = $imgs
  }
}

# 5) Atomar schreiben
$autos | ConvertTo-Json -Depth 6 | Out-File -FilePath $tmpFile -Encoding utf8 -NoNewline
Move-Item -Force $tmpFile $outFile

# Log
$ts = (Get-Date).ToString("u")
Write-Host ("autos.json aktualisiert: {0} - Eintraege: {1}" -f $ts, $autos.Count)
