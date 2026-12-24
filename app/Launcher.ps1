param([switch]$SelfTest, [string]$GdsPath, [switch]$UiSmokeTest)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LiveSession.ps1')
$localPackage = Join-Path $PSScriptRoot 'viewer'
$package = if (Test-Path -LiteralPath $localPackage -PathType Container) {
    [IO.Path]::GetFullPath($localPackage)
} else {
    [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'viewer'))
}
$exe = Join-Path $package 'win32\GDS3D.exe'
$defaultTech = Join-Path $package 'techfiles\demo.txt'
$defaultGds = Join-Path $package 'gds\Bridge.gds'

function New-ViewerStartInfo([string]$Layout, [string]$Technology, [string]$SourceLayout = '') {
    foreach ($item in @($exe, $Layout, $Technology)) {
        if ([string]::IsNullOrWhiteSpace($item) -or -not [IO.File]::Exists($item)) {
            throw "File not found: $item"
        }
        if ($item.Contains('"')) { throw 'File paths must not contain quotation marks.' }
    }
    if ([IO.Path]::GetExtension($Layout) -notin @('.gds', '.gdsii')) {
        throw 'Select a GDS file (.gds or .gdsii).'
    }
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $exe
    $info.WorkingDirectory = $package
    $info.UseShellExecute = $false
    $nameSource = if ($SourceLayout) { $SourceLayout } else { $Layout }
    # Child viewers inherit this launcher-local value when started immediately below.
    $env:AUREO_GDS_NAME = [IO.Path]::GetFileNameWithoutExtension($nameSource)
    $info.Arguments = '-p "{0}" -i "{1}"' -f ([IO.Path]::GetFullPath($Technology)), ([IO.Path]::GetFullPath($Layout))
    return $info
}

if ($SelfTest) {
    $info = New-ViewerStartInfo $defaultGds $defaultTech
    if ($env:AUREO_GDS_NAME -ne 'Bridge') { throw 'Screenshot basename failed.' }
    $namedInfo = New-ViewerStartInfo $defaultGds $defaultTech 'C:\designs\中文 test.gds'
    if ($env:AUREO_GDS_NAME -ne '中文 test') { throw 'Original screenshot name lost.' }
    if ($info.WorkingDirectory -ne $package -or $info.UseShellExecute) { throw 'Launch configuration test failed.' }
    if (-not $info.Arguments.Contains('"' + $defaultGds + '"')) { throw 'Path quoting test failed.' }
    $rejected = $false
    try { New-ViewerStartInfo (Join-Path $package 'missing.gds') $defaultTech | Out-Null } catch { $rejected = $true }
    if (-not $rejected) { throw 'Missing file test failed.' }
    $rejected = $false
    try { New-ViewerStartInfo $defaultTech $defaultTech | Out-Null } catch { $rejected = $true }
    if (-not $rejected) { throw 'Extension test failed.' }
    Write-Output 'PASS: real input files, quoted paths, fixed working directory, missing input and invalid extension. No viewer launched.'
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$form = New-Object Windows.Forms.Form
$form.Text = 'Bridge - Open GDS in 2D + 3D (v0.8 PNG Names)'
$form.ClientSize = New-Object Drawing.Size(760, 475)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object Drawing.Font('Segoe UI', 10)

function Add-Label($Text, $X, $Y, $Width, $Height) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $Text
    $label.SetBounds($X, $Y, $Width, $Height)
    $form.Controls.Add($label)
    return $label
}
function Add-PathBox($Y, $Value) {
    $box = New-Object Windows.Forms.TextBox
    $box.SetBounds(20, $Y, 610, 28)
    $box.Text = $Value
    $form.Controls.Add($box)
    return $box
}
function Add-Button($Text, $X, $Y, $Width) {
    $button = New-Object Windows.Forms.Button
    $button.Text = $Text
    $button.SetBounds($X, $Y, $Width, 32)
    $form.Controls.Add($button)
    return $button
}
function Select-InputFile($Box, $Filter) {
    $dialog = New-Object Windows.Forms.OpenFileDialog
    try {
        $dialog.Filter = $Filter
        $dialog.CheckFileExists = $true
        $dialog.Multiselect = $false
        if ([IO.File]::Exists($Box.Text)) {
            $dialog.InitialDirectory = [IO.Path]::GetDirectoryName($Box.Text)
            $dialog.FileName = [IO.Path]::GetFileName($Box.Text)
        }
        if ($dialog.ShowDialog($form) -eq [Windows.Forms.DialogResult]::OK) { $Box.Text = $dialog.FileName }
    } finally { $dialog.Dispose() }
}

$null = Add-Label 'GDS layout' 20 16 700 24
$layoutBox = Add-PathBox 43 $(if ($GdsPath) { $GdsPath } else { $defaultGds })
$layoutBrowse = Add-Button 'Browse...' 640 41 100
$layoutBrowse.Add_Click({ Select-InputFile $layoutBox 'GDS layouts (*.gds;*.gdsii)|*.gds;*.gdsii' })
$null = Add-Label 'Process configuration (default: Bridge; not universal)' 20 87 700 24
$techBox = Add-PathBox 114 $defaultTech
$techBrowse = Add-Button 'Browse...' 640 112 100
$techBrowse.Add_Click({ Select-InputFile $techBox 'Process files (*.txt)|*.txt|All files (*.*)|*.*' })
$null = Add-Label 'Demo mapping: layers 1, 2 and 3. Save changes only on a test copy.' 20 154 720 25
$open = Add-Button 'Open 3D view' 20 195 170
$sample = Add-Button 'Reset to sample' 205 195 170
$sample.Add_Click({ $layoutBox.Text = $defaultGds; $techBox.Text = $defaultTech })
$null = Add-Label 'KLayout executable (installed separately)' 20 237 720 24
$klayoutBox = Add-PathBox 264 (Find-KLayout)
$klayoutBrowse = Add-Button 'Browse...' 640 262 100
$klayoutBrowse.Add_Click({ Select-InputFile $klayoutBox 'KLayout (klayout_app.exe)|klayout_app.exe' })
$live = Add-Button 'Edit selected GDS + 3D' 20 310 200
$folderButton = Add-Button 'Open GDS folder' 235 310 190
$folderButton.Enabled = $false
$null = Add-Label 'Edits are saved directly to YOUR SELECTED FILE. Use File > Save in KLayout.' 20 353 720 25
$null = Add-Label 'Keep this launcher open. After Save As, reopen the new file here to follow it.' 20 379 720 25
$status = Add-Label 'Ready. Choose a GDS and process configuration.' 20 410 720 58
$script:session = $null
$script:viewerProcess = $null
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({
    if (-not $script:session) { return }
    try {
        if ($script:viewerProcess -and $script:viewerProcess.HasExited) {
            $timer.Stop(); $live.Enabled=$true
            $status.Text='Viewer closed. Saved edits are in your selected GDS: ' + $script:session.Edit
            return
        }
        if (Update-LiveSession $script:session) {
            $status.Text='Saved geometry sent to viewer at ' + (Get-Date -Format 'HH:mm:ss') + '. Updates: ' + $script:session.Count
        }
    } catch { $status.Text='Waiting / sync issue (previous preview retained when possible): ' + $_.Exception.Message }
})
$folderButton.Add_Click({
    if ($script:session) { [Diagnostics.Process]::Start('explorer.exe', ('"' + $script:session.Folder + '"')) | Out-Null }
})
$startLive = {
    try {
        $null = New-ViewerStartInfo $layoutBox.Text.Trim() $techBox.Text.Trim()
        $editor = $klayoutBox.Text.Trim()
        if (-not [IO.File]::Exists($editor) -or [IO.Path]::GetFileName($editor) -ine 'klayout_app.exe') { throw 'Locate your installed klayout_app.exe using Browse.' }
        $script:session = New-LiveSession $layoutBox.Text.Trim() (Join-Path $env:LOCALAPPDATA 'Bridge-GDS3D\preview-cache')
        $folderButton.Enabled=$true
        $editorInfo = New-Object Diagnostics.ProcessStartInfo
        $editorInfo.FileName=$editor; $editorInfo.UseShellExecute=$false
        $editorInfo.Arguments='-e "' + $script:session.Edit + '"'
        $editorInfo.WorkingDirectory=[IO.Path]::GetDirectoryName($editor)
        $editorProcess=[Diagnostics.Process]::Start($editorInfo)
        $editorProcess.Dispose()
        $script:viewerProcess=[Diagnostics.Process]::Start((New-ViewerStartInfo $script:session.Preview $techBox.Text.Trim() $script:session.Edit))
        $layoutBox.Text=$script:session.Edit
        $live.Enabled=$false; $timer.Start()
        $status.Text='Editing and saving directly: ' + $script:session.Edit
    } catch {
        $status.Text='Could not start editor / viewer. No working copy was created.'
        [Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Live session', 'OK', 'Error') | Out-Null
    }
}
$live.Add_Click($startLive)
$form.Add_FormClosing({
    param($sender,$eventArgs)
    if ($timer.Enabled) {
        $answer=[Windows.Forms.MessageBox]::Show($form, 'Closing stops live synchronization. Editor, viewer and your GDS remain. Close?', 'Stop live sync?', 'YesNo', 'Question')
        if ($answer -eq 'No') { $eventArgs.Cancel=$true }
    }
})
$open.Add_Click({
    try {
        $info = New-ViewerStartInfo $layoutBox.Text.Trim() $techBox.Text.Trim()
        $process = [Diagnostics.Process]::Start($info)
        if ($process.WaitForExit(700)) {
            $status.Text = 'Viewer exited. Check its console output and the selected files. Exit code: ' + $process.ExitCode
        } else {
            $status.Text = 'Viewer started (PID ' + $process.Id + '). Opening again creates another viewer window.'
        }
        $process.Dispose()
    } catch {
        $status.Text = 'Could not start viewer.'
        [Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'GDS3D Launcher', 'OK', 'Error') | Out-Null
    }
})
# Simple front door. Keep the old controls available only under Advanced.
$advancedControls = @($form.Controls | Where-Object { $_ -ne $status -and $_ -ne $folderButton })
foreach ($control in $advancedControls) { $control.Visible=$false; $control.Top += 230 }
$form.ClientSize = New-Object Drawing.Size(760, 235)
$status.SetBounds(20, 165, 720, 60)
$status.Text='Choose a GDS. KLayout and live 3D will open automatically using the Bridge process.'
$folderButton.SetBounds(245, 110, 190, 32)
$null=Add-Label 'Open your layout in KLayout + live 3D' 20 15 720 26
$choose=Add-Button 'Choose GDS and open' 20 52 260
$choose.Height=42
$advanced=Add-Button 'Advanced settings' 20 110 210
$hint=Add-Label 'Edits save to the GDS you select. No automatic working copies. Use File > Save.' 300 52 430 48
$script:advancedVisible=$false
$advanced.Add_Click({
    $script:advancedVisible = -not $script:advancedVisible
    foreach ($control in $advancedControls) { $control.Visible=$script:advancedVisible }
    $form.ClientSize=New-Object Drawing.Size(760, $(if ($script:advancedVisible) { 710 } else { 235 }))
})
$choose.Add_Click({
    if ($timer.Enabled) {
        [Windows.Forms.MessageBox]::Show($form, 'A file is already open. Close its 3D window before opening another. Saved work is in your selected GDS.', 'File active') | Out-Null
        return
    }
    $dialog=New-Object Windows.Forms.OpenFileDialog
    try {
        $dialog.Filter='GDS layouts (*.gds;*.gdsii)|*.gds;*.gdsii'
        $dialog.InitialDirectory=[IO.Path]::GetDirectoryName($defaultGds)
        $dialog.Title='Choose GDS - opens KLayout and 3D together'
        if ($dialog.ShowDialog($form) -ne 'OK') { return }
        $layoutBox.Text=$dialog.FileName
    } finally { $dialog.Dispose() }
    if (-not [IO.File]::Exists($klayoutBox.Text.Trim())) {
        [Windows.Forms.MessageBox]::Show($form, 'First use: please locate klayout_app.exe. This location will be remembered.', 'Locate KLayout') | Out-Null
        Select-InputFile $klayoutBox 'KLayout (klayout_app.exe)|klayout_app.exe'
        if (-not [IO.File]::Exists($klayoutBox.Text.Trim())) { return }
    }
    try { [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'klayout-path.txt'), $klayoutBox.Text.Trim()) } catch { }
    & $startLive
})
$form.AcceptButton = $choose
if (-not $UiSmokeTest) { $form.Add_Shown({ $choose.PerformClick() }) }
if ($UiSmokeTest) {
    if ($form.Controls.Count -lt 15 -or $timer.Interval -ne 1000) { throw 'UI construction failed.' }
    $timer.Dispose(); $form.Dispose()
    Write-Output 'PASS: Windows Forms controls and event handlers constructed. No windows or external programs opened.'
    exit 0
}
try { [Windows.Forms.Application]::Run($form) } finally { $timer.Stop(); $timer.Dispose(); $form.Dispose() }

