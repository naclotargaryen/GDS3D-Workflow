# Keep a stable preview file for viewers that monitor an open file handle.
function Read-CompleteGds([string]$Path) {
    $stream = [IO.File]::Open($Path, 'Open', 'Read', 'Read')
    try {
        $memory = New-Object IO.MemoryStream
        try { $stream.CopyTo($memory); $bytes = $memory.ToArray() } finally { $memory.Dispose() }
    } finally { $stream.Dispose() }
    # Validate record boundaries, HEADER and ENDLIB (not full semantic validation).
    if ($bytes.Length -lt 10 -or $bytes[2] -ne 0 -or $bytes[3] -ne 2) { throw 'Not a complete GDSII file yet.' }
    $offset = 0
    while ($offset -lt $bytes.Length) {
        if ($offset + 4 -gt $bytes.Length) { throw 'Incomplete GDS record.' }
        $length = 256 * [int]$bytes[$offset] + [int]$bytes[$offset + 1]
        if ($length -lt 4 -or $length % 2 -ne 0 -or $offset + $length -gt $bytes.Length) { throw 'Incomplete GDS record.' }
        if ($bytes[$offset + 2] -eq 4 -and $bytes[$offset + 3] -eq 0 -and $length -eq 4) {
            # Ignore optional trailing padding.
            return ,([byte[]]$bytes[0..($offset + 3)])
        }
        $offset += $length
    }
    throw 'GDS ENDLIB record not found; waiting for save to finish.'
}
function Get-ByteHash([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($Bytes)) } finally { $sha.Dispose() }
}
function Write-Preview([string]$Path, [byte[]]$Bytes) {
    # Do not replace the file: preserve the handle monitored by GDS3D.
    $stream = [IO.File]::Open($Path, 'OpenOrCreate', 'Write', 'ReadWrite')
    try { $stream.Write($Bytes, 0, $Bytes.Length); $stream.SetLength($Bytes.Length); $stream.Flush() }
    finally { $stream.Dispose() }
}
function New-LiveSession([string]$InputPath, [string]$Root) {
    $bytes = Read-CompleteGds $InputPath
    $edit = [IO.Path]::GetFullPath($InputPath)
    $key = Get-ByteHash ([Text.Encoding]::UTF8.GetBytes($edit.ToUpperInvariant()))
    $folder = Join-Path $Root ($key.Replace('-',''))
    $null = [IO.Directory]::CreateDirectory($folder)
    $preview = Join-Path $folder 'preview.gds'
    Write-Preview $preview $bytes
    return @{ Folder=[IO.Path]::GetDirectoryName($edit); Edit=$edit; Preview=$preview; Hash=(Get-ByteHash $bytes); Candidate=''; Stable=0; Count=0 }
}
function Update-LiveSession($Session) {
    $bytes = Read-CompleteGds $Session.Edit
    $hash = Get-ByteHash $bytes
    if ($hash -eq $Session.Hash) { $Session.Candidate=''; $Session.Stable=0; return $false }
    if ($hash -ne $Session.Candidate) { $Session.Candidate=$hash; $Session.Stable=1; return $false }
    $Session.Stable++
    if ($Session.Stable -lt 2) { return $false }
    Write-Preview $Session.Preview $bytes
    $Session.Hash=$hash; $Session.Candidate=''; $Session.Stable=0; $Session.Count++
    return $true
}
function Find-KLayout {
    $candidates = @()
    $saved = Join-Path $PSScriptRoot 'klayout-path.txt'
    if ([IO.File]::Exists($saved)) { $candidates += [IO.File]::ReadAllText($saved).Trim() }
    $candidates += @(Get-Process -Name klayout_app -ErrorAction SilentlyContinue | ForEach-Object { $_.Path })
    $command = Get-Command klayout_app.exe -ErrorAction SilentlyContinue
    if ($command) { $candidates += $command.Source }
    $candidates += @("$env:APPDATA\KLayout\klayout_app.exe", "$env:LOCALAPPDATA\Programs\KLayout\klayout_app.exe", "$env:ProgramFiles\KLayout\klayout_app.exe")
    foreach ($candidate in $candidates) { if ($candidate -and [IO.File]::Exists($candidate)) { return $candidate } }
    return ''
}

