param([Parameter(Mandatory)][string]$Source)
$ErrorActionPreference='Stop'
$env:TH_MOD=(Resolve-Path -LiteralPath $Source).Path
Push-Location $PSScriptRoot
try {
 if (Test-Path assets) {
  $archive=Join-Path (Split-Path $PSScriptRoot) '历史归档/素材备份'
  New-Item -ItemType Directory -Force -Path $archive | Out-Null
  $backup=Join-Path $archive ('TH813-assets-'+(Get-Date -Format yyyyMMdd-HHmmssfff))
  Move-Item -LiteralPath (Join-Path $PSScriptRoot assets) -Destination $backup
 }
 New-Item -ItemType Directory assets | Out-Null
 New-Item -ItemType File assets/.gdignore | Out-Null
 foreach ($script in 'title.py','build.py') {
  python -X utf8 "tools/$script"
  if ($LASTEXITCODE) {throw "$script failed"}
 }
} finally {Pop-Location}
