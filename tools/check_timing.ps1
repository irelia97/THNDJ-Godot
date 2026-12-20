param([string]$Godot="godot")
$ErrorActionPreference="Stop"
$project=Split-Path $PSScriptRoot
$engine=(Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
$reports=Join-Path $project "verification"
New-Item -Path $reports -ItemType Directory -Force | Out-Null
# Assertions in a Godot SceneTree can leave the process alive with exit code 0.
# Require a completion marker in addition to checking stderr and the exit code.
$checks=[ordered]@{
 arrival_speed="Landing speed OK"
 ring_check="Ring checks OK"
 remedy_numbers="Revival and state display OK"
 trio_fx_check="Trio guard contact and aerial cues OK"
 all_skills="All skills OK"
}
foreach($name in $checks.Keys){
 $out=Join-Path $reports "timing-$name.log"
 $err=Join-Path $reports "timing-$name.err"
 $arguments="--headless --script tests/$name.gd --quit-after 3500 --"
 if($name -eq 'ring_check'){$arguments+=" --ring-test --test-sound"}
 if($name -eq 'all_skills'){$arguments+=" --phoenix-review"}
 $process=Start-Process -FilePath $engine -WorkingDirectory $project -ArgumentList $arguments -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError $err -Wait -PassThru
 if($process.ExitCode -ne 0 -or (Select-String -LiteralPath $err -Pattern 'ERROR:' -Quiet) -or !(Select-String -LiteralPath $out -SimpleMatch $checks[$name] -Quiet)){
  throw "Check failed in $name. See $out and $err"
 }
 Write-Output $checks[$name]
}
