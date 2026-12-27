param(
    [switch]$Auto
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptPath = $PSCommandPath
$ScriptDir = $PSScriptRoot
$StartupLink = Join-Path ([Environment]::GetFolderPath('Startup')) 'CleanFolders.lnk'

function Get-KnownFolderPath {
    param(
        [string]$Guid,
        [string]$Fallback
    )
    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
    $props = Get-ItemProperty -LiteralPath $regPath -ErrorAction SilentlyContinue
    if ($null -ne $props) {
        $prop = $props.PSObject.Properties[$Guid]
        if ($null -ne $prop -and -not [string]::IsNullOrWhiteSpace([string]$prop.Value)) {
            return [Environment]::ExpandEnvironmentVariables([string]$prop.Value)
        }
    }
    return $Fallback
}

function Get-TargetFolders {
    $downloads = Get-KnownFolderPath `
        -Guid '{374DE290-123F-4565-9164-39C4925E467B}' `
        -Fallback (Join-Path $env:USERPROFILE 'Downloads')
    $screenshots = Get-KnownFolderPath `
        -Guid '{B7BEDE81-DF94-4682-A7D8-57A52620B86F}' `
        -Fallback (Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Screenshots')

    return [ordered]@{
        Downloads   = $downloads
        Screenshots = $screenshots
    }
}

function Test-SafeTargetFolder {
    param(
        [string]$Name,
        [string]$Path
    )
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $full = [IO.Path]::GetFullPath($Path).TrimEnd('\')
    $root = [IO.Path]::GetPathRoot($full).TrimEnd('\')
    $profile = [IO.Path]::GetFullPath($env:USERPROFILE).TrimEnd('\')
    if ($full -eq $root -or $full -eq $profile) { return $false }
    if ($Name -eq 'Screenshots') {
        $pictures = [IO.Path]::GetFullPath([Environment]::GetFolderPath('MyPictures')).TrimEnd('\')
        if ($full -eq $pictures) { return $false }
    }
    return $true
}

function Invoke-Clean {
    param([System.Collections.Specialized.OrderedDictionary]$Targets)

    Add-Type -AssemblyName Microsoft.VisualBasic

    $deleted = 0
    $errors = @()
    $missing = @()

    foreach ($name in $Targets.Keys) {
        $folder = $Targets[$name]
        if (-not (Test-SafeTargetFolder -Name $name -Path $folder)) {
            $errors += "$name`: refused unsafe path '$folder'"
            continue
        }
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
            $missing += $name
            continue
        }

        try {
            $items = Get-ChildItem -LiteralPath $folder -Force -ErrorAction Stop
        } catch {
            $errors += "$name`: $($_.Exception.Message)"
            continue
        }

        foreach ($item in $items) {
            if ($item.Name -ieq 'desktop.ini') { continue }
            try {
                if ($item.PSIsContainer) {
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory(
                        $item.FullName,
                        [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                        [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin
                    )
                } else {
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(
                        $item.FullName,
                        [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                        [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin
                    )
                }
                $deleted++
            } catch {
                $errors += "$($item.Name): $($_.Exception.Message)"
            }
        }
    }

    return [pscustomobject]@{
        Deleted = $deleted
        Errors  = $errors
        Missing = $missing
    }
}

function Test-StartupEnabled {
    return Test-Path -LiteralPath $StartupLink -PathType Leaf
}

function Set-StartupEnabled {
    param([bool]$Enabled)

    if (-not $Enabled) {
        if (Test-Path -LiteralPath $StartupLink -PathType Leaf) {
            Remove-Item -LiteralPath $StartupLink -Force -ErrorAction Stop
        }
        return
    }

    $psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if (-not (Test-Path -LiteralPath $psExe -PathType Leaf)) {
        $psExe = (Get-Command powershell.exe -ErrorAction Stop).Source
    }

    $ws = New-Object -ComObject WScript.Shell
    $lnk = $ws.CreateShortcut($StartupLink)
    $lnk.TargetPath = $psExe
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`" -Auto"
    $lnk.WorkingDirectory = $ScriptDir
    $lnk.WindowStyle = 7
    $lnk.Save()
}

$targets = Get-TargetFolders

if ($Auto) {
    $result = Invoke-Clean -Targets $targets
    if ($result.Errors.Count -gt 0) {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            ($result.Errors -join "`r`n"),
            'Clean Downloads & Screenshots - Some items skipped',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
    }
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Clean Downloads & Screenshots'
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.ClientSize = New-Object System.Drawing.Size(460, 205)

$lblDownloads = New-Object System.Windows.Forms.Label
$lblDownloads.Location = New-Object System.Drawing.Point(16, 14)
$lblDownloads.Size = New-Object System.Drawing.Size(428, 20)
$lblDownloads.AutoEllipsis = $true
$lblDownloads.Text = "Downloads: $($targets['Downloads'])"

$lblScreenshots = New-Object System.Windows.Forms.Label
$lblScreenshots.Location = New-Object System.Drawing.Point(16, 36)
$lblScreenshots.Size = New-Object System.Drawing.Size(428, 20)
$lblScreenshots.AutoEllipsis = $true
$lblScreenshots.Text = "Screenshots: $($targets['Screenshots'])"

$lblNote = New-Object System.Windows.Forms.Label
$lblNote.Location = New-Object System.Drawing.Point(16, 62)
$lblNote.Size = New-Object System.Drawing.Size(428, 20)
$lblNote.ForeColor = [System.Drawing.SystemColors]::GrayText
$lblNote.Text = 'Moves contents to Recycle Bin (keeps folders and desktop.ini).'

$chkStartup = New-Object System.Windows.Forms.CheckBox
$chkStartup.Location = New-Object System.Drawing.Point(16, 94)
$chkStartup.Size = New-Object System.Drawing.Size(428, 24)
$chkStartup.Text = 'Run automatically on Windows startup'
$chkStartup.Checked = Test-StartupEnabled

$btnClean = New-Object System.Windows.Forms.Button
$btnClean.Location = New-Object System.Drawing.Point(16, 128)
$btnClean.Size = New-Object System.Drawing.Size(130, 32)
$btnClean.Text = 'Clean Now'

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Location = New-Object System.Drawing.Point(16, 170)
$lblStatus.Size = New-Object System.Drawing.Size(428, 22)
$lblStatus.AutoEllipsis = $true
$lblStatus.Text = ''

$chkStartup.Add_Click({
    try {
        Set-StartupEnabled -Enabled $chkStartup.Checked
        if ($chkStartup.Checked) {
            $lblStatus.Text = 'Startup enabled.'
        } else {
            $lblStatus.Text = 'Startup disabled.'
        }
    } catch {
        $chkStartup.Checked = Test-StartupEnabled
        $lblStatus.Text = 'Could not update startup setting.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Startup Setting Error',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})

$btnClean.Add_Click({
    $btnClean.Enabled = $false
    $lblStatus.Text = 'Cleaning...'
    $form.Refresh()
    try {
        $result = Invoke-Clean -Targets $targets
        if ($result.Errors.Count -gt 0) {
            $lblStatus.Text = "Moved $($result.Deleted) item(s) to Recycle Bin; $($result.Errors.Count) skipped."
            [System.Windows.Forms.MessageBox]::Show(
                ($result.Errors -join "`r`n"),
                'Some items could not be moved',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
        } elseif ($result.Deleted -eq 0) {
            if ($result.Missing.Count -gt 0) {
                $lblStatus.Text = "Already clean (missing: $($result.Missing -join ', '))."
            } else {
                $lblStatus.Text = 'Already clean.'
            }
        } else {
            $lblStatus.Text = "Moved $($result.Deleted) item(s) to Recycle Bin."
        }
    } finally {
        $btnClean.Enabled = $true
    }
})

$form.AcceptButton = $btnClean
$form.Controls.AddRange(@($lblDownloads, $lblScreenshots, $lblNote, $chkStartup, $btnClean, $lblStatus))
$form.ShowDialog() | Out-Null
