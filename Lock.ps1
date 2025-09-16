# ----------------------------
# Multi-folder Lock/Unlock Script with Compact Dark Theme
# ----------------------------

$clsid        = "{21EC2020-3AEA-1069-A2DD-08002B30309D}"  
$passwordFile = Join-Path (Get-Location) "password.dat"
$foldersFile  = Join-Path (Get-Location) "folders.dat"
$maxTries     = 3

# ----------------------------
# Encryption helpers
# ----------------------------
function Get-FixedKey($str) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($str)
    if ($bytes.Length -gt 32) { $bytes = $bytes[0..31] }
    elseif ($bytes.Length -lt 32) { $bytes = $bytes + (0..(31-$bytes.Length) | ForEach-Object {0}) }
    return $bytes
}

function Encrypt-String($plainText, $key) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($plainText)
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.Key = $key
    $aes.GenerateIV()
    $iv = $aes.IV
    $encryptor = $aes.CreateEncryptor()
    $cipher = $encryptor.TransformFinalBlock($bytes, 0, $bytes.Length)
    $result = New-Object byte[] ($iv.Length + $cipher.Length)
    [Array]::Copy($iv, 0, $result, 0, $iv.Length)
    [Array]::Copy($cipher, 0, $result, $iv.Length, $cipher.Length)
    return [System.Convert]::ToBase64String($result)
}

function Decrypt-String($cipherText, $key) {
    $data = [System.Convert]::FromBase64String($cipherText)
    $iv = New-Object byte[] 16
    $cipher = New-Object byte[] ($data.Length - 16)
    [Array]::Copy($data, 0, $iv, 0, 16)
    [Array]::Copy($data, 16, $cipher, 0, $cipher.Length)
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.Key = $key
    $aes.IV = $iv
    $decryptor = $aes.CreateDecryptor()
    $bytes = $decryptor.TransformFinalBlock($cipher, 0, $cipher.Length)
    return [System.Text.Encoding]::UTF8.GetString($bytes)
}

$keyString = "SuperSecretDriveKey123456789012"
$key       = Get-FixedKey $keyString

# ----------------------------
# Compact Dark Theme Styling
# ----------------------------
function Set-DarkTheme($control) {
    $darkBg = [System.Drawing.Color]::FromArgb(32, 32, 32)
    $textColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
    $inputBg = [System.Drawing.Color]::FromArgb(62, 62, 62)
    $accent = [System.Drawing.Color]::FromArgb(0, 120, 215)
    
    if ($control -is [System.Windows.Forms.Form]) {
        $control.BackColor = $darkBg
        $control.ForeColor = $textColor
        $control.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Regular)
    }
    elseif ($control -is [System.Windows.Forms.Label]) {
        $control.BackColor = $darkBg
        $control.ForeColor = $textColor
    }
    elseif ($control -is [System.Windows.Forms.Button]) {
        $control.ForeColor = [System.Drawing.Color]::White
        $control.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
        $control.FlatAppearance.BorderSize = 0
        $control.Cursor = [System.Windows.Forms.Cursors]::Hand
        $control.Height = 28
    }
    elseif ($control -is [System.Windows.Forms.TextBox] -or $control -is [System.Windows.Forms.MaskedTextBox]) {
        $control.BackColor = $inputBg
        $control.ForeColor = $textColor
        $control.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    }
    elseif ($control -is [System.Windows.Forms.ListView]) {
        $control.BackColor = $inputBg
        $control.ForeColor = $textColor
        $control.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    }
}

# Helper function to create rounded buttons
function Set-RoundedButton($button, $radius) {
    $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $button.FlatAppearance.BorderColor = [System.Drawing.Color]::Black
    $button.FlatAppearance.BorderSize = 1
    
    # Create a rounded rectangle path
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $radius, $radius, 180, 90)
    $path.AddArc($button.Width - $radius, 0, $radius, $radius, 270, 90)
    $path.AddArc($button.Width - $radius, $button.Height - $radius, $radius, $radius, 0, 90)
    $path.AddArc(0, $button.Height - $radius, $radius, $radius, 90, 90)
    $path.CloseFigure()
    
    $button.Region = New-Object System.Drawing.Region($path)
}

# ----------------------------
# Compact GUI password prompt
# ----------------------------
function PromptForPassword($prompt="Enter Password") {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $prompt
    $form.Size = New-Object System.Drawing.Size(320, 150)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    Set-DarkTheme $form

    $label = New-Object System.Windows.Forms.Label
    $label.Text = $prompt
    $label.Location = New-Object System.Drawing.Point(10, 15)
    $label.AutoSize = $true
    $form.Controls.Add($label)
    Set-DarkTheme $label

    $pwdBox = New-Object System.Windows.Forms.MaskedTextBox
    $pwdBox.UseSystemPasswordChar = $true
    $pwdBox.Location = New-Object System.Drawing.Point(10, 40)
    $pwdBox.Size = New-Object System.Drawing.Size(290, 23)
    $form.Controls.Add($pwdBox)
    Set-DarkTheme $pwdBox

    $okBtn = New-Object System.Windows.Forms.Button
    $okBtn.Text = "OK"
    $okBtn.Size = New-Object System.Drawing.Size(75, 28)
    $okBtn.Location = New-Object System.Drawing.Point(135, 75)
    $okBtn.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $okBtn.BackColor = [System.Drawing.Color]::FromArgb(46, 125, 50)  # Dark green
    $okBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(56, 142, 60)
    $okBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(27, 94, 32)
    $form.Controls.Add($okBtn)
    Set-RoundedButton $okBtn 5

    $cancelBtn = New-Object System.Windows.Forms.Button
    $cancelBtn.Text = "Cancel"
    $cancelBtn.Size = New-Object System.Drawing.Size(75, 28)
    $cancelBtn.Location = New-Object System.Drawing.Point(220, 75)
    $cancelBtn.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $cancelBtn.BackColor = [System.Drawing.Color]::FromArgb(192, 0, 0)  # Dark red
    $cancelBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(211, 47, 47)
    $cancelBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(154, 0, 7)
    $form.Controls.Add($cancelBtn)
    Set-RoundedButton $cancelBtn 5

    $form.AcceptButton = $okBtn
    $form.CancelButton = $cancelBtn

    if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { 
        return $pwdBox.Text 
    }
    return $null
}

# ----------------------------
# Lock/Unlock functions
# ----------------------------
function LockFolder($folderName) {
    $folderPath = Join-Path (Get-Location) $folderName
    $lockName   = "$folderName.$clsid"
    if (Test-Path $folderPath -PathType Container) {
        try { 
            Rename-Item -Path $folderPath -NewName $lockName -ErrorAction Stop
            attrib +h +s $lockName 
        } catch { Write-Host "Failed to lock ${folderName}: $($_.Exception.Message)" }
    }
}

function UnlockFolder($folderName) {
    $lockName = Join-Path (Get-Location) "$folderName.$clsid"
    if (Test-Path $lockName -PathType Container) {
        try { 
            attrib -h -s $lockName
            Rename-Item -Path $lockName -NewName $folderName -ErrorAction Stop 
        } catch { Write-Host "Failed to unlock ${folderName}: $($_.Exception.Message)" }
    }
}

# ----------------------------
# Compact Folder Selection GUI
# ----------------------------
function FolderSelectionGUI {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $folders = New-Object System.Collections.Generic.List[string]

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Select Folders to Lock"
    $form.Size = New-Object System.Drawing.Size(450, 250)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    Set-DarkTheme $form

    $label = New-Object System.Windows.Forms.Label
    $label.Text = "Selected Folders:"
    $label.Location = New-Object System.Drawing.Point(10, 10)
    $label.AutoSize = $true
    $form.Controls.Add($label)
    Set-DarkTheme $label

    # ListView for folders
    $listView = New-Object System.Windows.Forms.ListView
    $listView.Location = New-Object System.Drawing.Point(10, 30)
    $listView.Size = New-Object System.Drawing.Size(420, 100)
    $listView.View = [System.Windows.Forms.View]::Details
    $listView.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::None
    $listView.FullRowSelect = $true
    $listView.MultiSelect = $false
    $listView.Columns.Add("Folders", 400) | Out-Null
    $form.Controls.Add($listView)
    Set-DarkTheme $listView

    # Input section
    $textBox = New-Object System.Windows.Forms.TextBox
    $textBox.Location = New-Object System.Drawing.Point(10, 140)
    $textBox.Size = New-Object System.Drawing.Size(330, 23)
    $textBox.ForeColor = [System.Drawing.Color]::Gray
    $textBox.Text = "Add folders here"
    $textBox.Add_GotFocus({
        if ($this.Text -eq "Add folders here") {
            $this.Text = ""
            $this.ForeColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
        }
    })
    $textBox.Add_LostFocus({
        if ([string]::IsNullOrWhiteSpace($this.Text)) {
            $this.Text = "Add folders here"
            $this.ForeColor = [System.Drawing.Color]::Gray
        }
    })
    $form.Controls.Add($textBox)
    Set-DarkTheme $textBox

    $browseBtn = New-Object System.Windows.Forms.Button
    $browseBtn.Text = "Browse"
    $browseBtn.Location = New-Object System.Drawing.Point(350, 140)
    $browseBtn.Size = New-Object System.Drawing.Size(75, 23)
    $browseBtn.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)
    $browseBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(28, 151, 234)
    $browseBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 84, 153)
    $form.Controls.Add($browseBtn)
    Set-RoundedButton $browseBtn 5

    # Action buttons
    $addBtn = New-Object System.Windows.Forms.Button
    $addBtn.Text = "Add"
    $addBtn.Location = New-Object System.Drawing.Point(10, 174)
    $addBtn.Size = New-Object System.Drawing.Size(75, 28)
    $addBtn.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)
    $addBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(28, 151, 234)
    $addBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 84, 153)
    $form.Controls.Add($addBtn)
    Set-RoundedButton $addBtn 5

    $removeBtn = New-Object System.Windows.Forms.Button
    $removeBtn.Text = "Remove"
    $removeBtn.Location = New-Object System.Drawing.Point(95, 174)
    $removeBtn.Size = New-Object System.Drawing.Size(75, 28)
    $removeBtn.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)
    $removeBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(28, 151, 234)
    $removeBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(0, 84, 153)
    $form.Controls.Add($removeBtn)
    Set-RoundedButton $removeBtn 5

    $cancelBtn = New-Object System.Windows.Forms.Button
    $cancelBtn.Text = "Cancel"
    $cancelBtn.Location = New-Object System.Drawing.Point(263, 174)
    $cancelBtn.Size = New-Object System.Drawing.Size(75, 28)
    $cancelBtn.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $cancelBtn.BackColor = [System.Drawing.Color]::FromArgb(192, 0, 0)
    $cancelBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(211, 47, 47)
    $cancelBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(154, 0, 7)
    $form.Controls.Add($cancelBtn)
    Set-RoundedButton $cancelBtn 5

    $finishBtn = New-Object System.Windows.Forms.Button
    $finishBtn.Text = "Finish"
    $finishBtn.Location = New-Object System.Drawing.Point(350, 174)
    $finishBtn.Size = New-Object System.Drawing.Size(75, 28)
    $finishBtn.BackColor = [System.Drawing.Color]::FromArgb(46, 125, 50)  # Dark green
    $finishBtn.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(56, 142, 60)
    $finishBtn.FlatAppearance.MouseDownBackColor = [System.Drawing.Color]::FromArgb(27, 94, 32)
    $form.Controls.Add($finishBtn)
    Set-RoundedButton $finishBtn 5

    # Browse click
    $browseBtn.Add_Click({
        $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
        $folderBrowser.Description = "Select a folder to lock"
        $folderBrowser.ShowNewFolderButton = $false
        if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $textBox.Text = Split-Path $folderBrowser.SelectedPath -Leaf
            $textBox.ForeColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
        }
    })

    # Add selected click
    $addBtn.Add_Click({
        $name = $textBox.Text.Trim()
        if ($name -and $name -ne "Add folders here" -and -not $folders.Contains($name)) {
            $folders.Add($name)
            $listView.Items.Add($name) | Out-Null
            $textBox.Clear()
            $textBox.ForeColor = [System.Drawing.Color]::Gray
            $textBox.Text = "Add folders here"
        }
    })

    # Remove selected click
    $removeBtn.Add_Click({
        if ($listView.SelectedItems.Count -gt 0) {
            $selectedItem = $listView.SelectedItems[0].Text
            $folders.Remove($selectedItem)
            $listView.Items.Remove($listView.SelectedItems[0])
        }
    })

    # Finish click
    $finishBtn.Add_Click({
        if ($folders.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("Please add at least one folder.", "No Folders", 
                [System.Windows.Forms.MessageBoxButtons]::OK, 
                [System.Windows.Forms.MessageBoxIcon]::Warning)
            return
        }
        $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $form.Close()
    })

    # Handle Enter key in textbox
    $textBox.Add_KeyDown({
        if ($_.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
            $addBtn.PerformClick()
            $_.SuppressKeyPress = $true
        }
    })

    # Set form buttons
    $form.AcceptButton = $finishBtn
    $form.CancelButton = $cancelBtn

    if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return $folders
    }
    return $null
}

# ----------------------------
# Main logic
# ----------------------------

# 1) Read or create password
if (Test-Path $passwordFile) {
    $storedPassword = Decrypt-String (Get-Content $passwordFile -Raw) $key
} else {
    $newPass = PromptForPassword "Create a password"
    if ([string]::IsNullOrWhiteSpace($newPass)) { exit }
    $cipher = Encrypt-String $newPass $key
    Set-Content -Path $passwordFile -Value $cipher
    attrib +h +s $passwordFile
    $storedPassword = $newPass
}

# 2) Read or create folders list
if (Test-Path $foldersFile) {
    $encryptedContent = Get-Content $foldersFile -Raw
    $decryptedContent = Decrypt-String $encryptedContent $key
    $folders = $decryptedContent -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
} else {
    $folders = FolderSelectionGUI
    if (-not $folders -or $folders.Count -eq 0) { 
        exit 
    }
    $cipherFolders = Encrypt-String ($folders -join "`n") $key
    Set-Content -Path $foldersFile -Value $cipherFolders
    attrib +h +s $foldersFile
}

# 3) Check locked folders
$lockedFolders = @()
foreach ($f in $folders) {
    $lockPath = Join-Path (Get-Location) "$f.$clsid"
    if (Test-Path $lockPath) { $lockedFolders += $f }
}

if ($lockedFolders.Count -gt 0) {
    $attempts = 0
    $unlocked = $false
    while ($attempts -lt $maxTries -and -not $unlocked) {
        $attempts++
        $pw = PromptForPassword
        if ($pw -ne $null -and $pw.Trim() -eq $storedPassword) {
            foreach ($lf in $lockedFolders) { UnlockFolder $lf }
            $unlocked = $true
            break
        } else {
            if ($attempts -ge $maxTries) { exit }
        }
    }
    if ($unlocked) { exit } else { exit }
}

# 4) Lock or create folders
foreach ($f in $folders) {
    $folderPath = Join-Path (Get-Location) $f
    $lockPath   = Join-Path (Get-Location) "$f.$clsid"

    if (Test-Path $lockPath) { continue; }
    if (Test-Path $folderPath) { LockFolder $f; }
    else { 
        try {
            New-Item -ItemType Directory -Path $folderPath -ErrorAction Stop | Out-Null
            LockFolder $f
        } catch {
            Write-Host "Failed to create folder '$f': $($_.Exception.Message)"
        }
    }
}