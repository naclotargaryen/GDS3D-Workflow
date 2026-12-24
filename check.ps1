param([string]$Editor)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/app/LiveSession.ps1"
if (!$Editor) { $Editor=Find-KLayout }
if (!$Editor) {throw 'Pass -Editor with the full path to klayout_app.exe'}
$work=Join-Path $env:TEMP ('Bridge-'+[guid]::NewGuid())
New-Item -ItemType Directory $work | Out-Null
$env:DEMO_FILE=Join-Path $work 'Bridge.gds'
Copy-Item "$PSScriptRoot/app/viewer/gds/Bridge.gds" $env:DEMO_FILE
$s=New-LiveSession $env:DEMO_FILE $work
$log=Join-Path $work 'render.log'
$viewer=Start-Process -FilePath "$PSScriptRoot/app/viewer/win32/GDS3D.exe" -ArgumentList ('-p "'+$PSScriptRoot+'/app/viewer/techfiles/demo.txt" -i "'+$s.Preview+'"') -RedirectStandardOutput $log -PassThru
try {
Start-Sleep -Seconds 5
$env:DEMO_EDIT='1'
& $Editor -b -r "$PSScriptRoot/demo.py" | Out-Host
if ($LASTEXITCODE -or (Update-LiveSession $s) -or !(Update-LiveSession $s)) {throw 'KLayout edit sync failed'}
if((Get-FileHash $s.Preview).Hash -ne (Get-FileHash $s.Edit).Hash){throw 'Preview mismatch'}
Write-Output "PASS KLayout batch save -> preview: $($s.Preview)"
Start-Sleep -Seconds 4
} finally {
if(!$viewer.HasExited){$null=$viewer.CloseMainWindow()
if(!$viewer.WaitForExit(3000)){ $viewer.Kill() }}
}
Get-Content $log -Tail 18
if(!(Select-String -Path $log -Pattern '228 triangles')){throw 'Reload not confirmed'}

