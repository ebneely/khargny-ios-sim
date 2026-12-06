# Runs one iPhone check: newest finished Codemagic Simulator build -> short-lived link in the APP_URL secret
# -> GitHub workflow -> download and decrypt the results into the temp folder. Prints that folder.
param(
  [string]$BuildId,                                   # Codemagic build id; default = newest finished ios-simulator build
  [string]$Device = 'iPhone 16',
  [switch]$FlowsOnly,                                 # skip the variant screenshots and video (about 10 min faster)
  [string]$Repo = 'ebneely/khargny-ios-sim',
  [string]$Key = "$HOME\.khargny-ios-sim\key.txt"
)
$ErrorActionPreference = 'Stop'
$cm = @{ 'x-auth-token' = [Environment]::GetEnvironmentVariable('CODEMAGIC_TOKEN', 'User') }
$env:GH_TOKEN = (gh auth token -u VOLTA007)           # the account that administers the ebneely org

if (-not $BuildId) {
  $builds = (Invoke-RestMethod -Headers $cm -Uri 'https://api.codemagic.io/builds?appId=6a5e35c46e0e42e2cda40b7f').builds
  $BuildId = ($builds | ? { $_.fileWorkflowId -eq 'ios-simulator' -and $_.status -eq 'finished' } | Select -First 1)._id
  if (-not $BuildId) { throw 'no finished ios-simulator build on Codemagic' }
}
$b = (Invoke-RestMethod -Headers $cm -Uri "https://api.codemagic.io/builds/$BuildId").build
$art = @($b.artefacts | ? name -like '*sim*.tar.gz') + @($b.artefacts | ? name -like '*.zip') | Select -First 1
if (-not $art) { throw "build $BuildId has no simulator artifact" }
$secure = ($art.url -split '/artifacts/', 2)[1]
$exp = [DateTimeOffset]::UtcNow.AddHours(2).ToUnixTimeSeconds()
$pub = Invoke-RestMethod -Method Post -Headers ($cm + @{ 'Content-Type' = 'application/json' }) `
  -Uri "https://api.codemagic.io/artifacts/$secure/public-url" -Body (@{ expiresAt = $exp } | ConvertTo-Json)
$pub.url | gh secret set APP_URL -R $Repo                 # piped, never echoed
"build $BuildId ($($b.branch)), link valid 2 h"

$before = Get-Date
gh workflow run iphone-check.yml -R $Repo -f device="$Device" -f flows_only=$($FlowsOnly.IsPresent.ToString().ToLower())
do { Start-Sleep 5; $run = gh run list -R $Repo -w iphone-check.yml -L 1 --json databaseId,createdAt | ConvertFrom-Json } `
  until ($run -and [datetime]$run[0].createdAt -ge $before.ToUniversalTime().AddSeconds(-30))
$id = $run[0].databaseId
"run https://github.com/$Repo/actions/runs/$id"
gh run watch $id -R $Repo --exit-status > $null; $ok = $LASTEXITCODE -eq 0

$dir = Join-Path $env:TEMP "khargny-ios-sim\$id"
New-Item -ItemType Directory -Force $dir | Out-Null
gh run download $id -R $Repo -n results -D $dir
age -d -i $Key -o "$dir\results.tar.gz" "$dir\results.tar.gz.age"
& "$env:WINDIR\System32\tar.exe" -xzf "$dir\results.tar.gz" -C $dir   # Git tar misreads C: paths
"run ok=$ok  results: $dir\out"
