param(
  [Parameter(Mandatory = $true)]
  [ValidatePattern('^https?://')]
  [string]$WorkerBaseUrl,
  [Parameter(Mandatory = $true)]
  [ValidatePattern('^[0-9]{4}$')]
  [string]$RoomCode
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($env:BRICK_RUSH_OFFICIAL_TOKEN)) {
  throw 'Set BRICK_RUSH_OFFICIAL_TOKEN in the service environment before starting the authority.'
}
$godotCommand = Get-Command godot -ErrorAction Stop
$scheme = if ($WorkerBaseUrl.StartsWith('https://')) { 'wss://' } else { 'ws://' }
$hostName = ($WorkerBaseUrl -replace '^https?://', '').TrimEnd('/')
$authorityUrl = "${scheme}${hostName}/rooms/${RoomCode}/authority"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
& $godotCommand.Source --headless --audio-driver Dummy --path $projectRoot --scene 'res://tools/online/ranked_authority.tscn' -- --url $authorityUrl
exit $LASTEXITCODE
