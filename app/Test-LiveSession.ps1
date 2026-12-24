$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'LiveSession.ps1')
$local = Join-Path $PSScriptRoot 'viewer\gds\Bridge.gds'
$inputFile = if (Test-Path -LiteralPath $local) { $local } else { Join-Path $PSScriptRoot 'viewer\gds\Bridge.gds' }
$root = Join-Path $env:TEMP ('GDS3D live tests ' + [guid]::NewGuid().ToString('N'))
$before = (Get-FileHash -LiteralPath $inputFile).Hash
$null=[IO.Directory]::CreateDirectory($root)
$testInput=Join-Path $root 'my-design.gds'
[IO.File]::Copy([IO.Path]::GetFullPath($inputFile),$testInput)
$cache=Join-Path $root 'cache'
$s = New-LiveSession $testInput $cache
if($s.Edit -ne $testInput) { throw 'Editor is not using selected file.' }
if (Update-LiveSession $s) { throw 'Unchanged input updated.' }
$original=Read-CompleteGds $s.Edit
$changed=[byte[]]$original.Clone()
# Modify a timestamp byte, preserving legal GDS record boundaries.
$changed[17] = ($changed[17] + 1) % 28
[IO.File]::WriteAllBytes($s.Edit, $changed)
if (Update-LiveSession $s) { throw 'Debounce failed.' }
if (-not (Update-LiveSession $s)) { throw 'Save did not sync.' }
if ((Get-ByteHash (Read-CompleteGds $s.Preview)) -ne (Get-ByteHash $changed)) { throw 'Preview mismatch.' }
$again=New-LiveSession $testInput $cache
if($again.Preview -ne $s.Preview -or $again.Hash -ne $s.Hash) { throw 'Reopen failed to retain edits or reuse preview.' }
if(@(Get-ChildItem -LiteralPath $cache -Directory).Count -ne 1) { throw 'Repeated open created additional cache folders.' }
if(Test-Path -LiteralPath (Join-Path $root 'EDIT-ME.gds')) { throw 'Unexpected working copy.' }
[IO.File]::WriteAllBytes($s.Edit, [byte[]]@(0,6,0))
$rejected=$false
try { Update-LiveSession $s | Out-Null } catch { $rejected=$true }
if (-not $rejected) { throw 'Partial write accepted.' }
if ((Get-ByteHash (Read-CompleteGds $s.Preview)) -ne (Get-ByteHash $changed)) { throw 'Partial write damaged preview.' }
# Restore (undo + save), while simulating an editor replacing the file.
$replacement=Join-Path $s.Folder 'replacement.gds'
[IO.File]::WriteAllBytes($replacement,$original)
[IO.File]::Replace($replacement,$s.Edit,(Join-Path $s.Folder 'replaced-backup.gds'))
$null=Update-LiveSession $s
if (-not (Update-LiveSession $s)) { throw 'Replacement/undo failed.' }
if ((Get-ByteHash (Read-CompleteGds $s.Preview)) -ne (Get-ByteHash $original)) { throw 'Undo mismatch.' }
if ((Get-FileHash -LiteralPath $inputFile).Hash -ne $before) { throw 'Original input changed.' }
Write-Output 'PASS: direct selected-file editing, reopen saved changes, cache reuse, save sync, debounce, partial-save rejection, replacement save, undo sync. Bundled sample untouched.'
Write-Output "Test copies retained at: $root"

