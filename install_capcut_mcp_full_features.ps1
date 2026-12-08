[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$RepoUrl = "https://github.com/mynrd/capcut_mcp.git"
$RepoDir = Join-Path $env:USERPROFILE "capcut_mcp"
$ClaudeDir = Join-Path $env:APPDATA "Claude"
$ConfigPath = Join-Path $ClaudeDir "claude_desktop_config.json"

function Write-Step([string]$Message) {
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}
function Write-Ok([string]$Message) {
    Write-Host "[OK] $Message" -ForegroundColor Green
}
function Write-Warn([string]$Message) {
    Write-Host "[PERINGATAN] $Message" -ForegroundColor Yellow
}
function Refresh-Path {
    $machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machinePath;$userPath"
}
function Require-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget tidak ditemukan. Pasang/perbarui App Installer dari Microsoft Store, lalu jalankan installer ini lagi."
    }
}
function Install-WingetPackage([string]$Id, [string]$Label) {
    Write-Step "Memasang $Label"
    $existing = winget list --id $Id --exact 2>$null
    if ($LASTEXITCODE -eq 0 -and ($existing -join "`n") -match [regex]::Escape($Id)) {
        Write-Ok "$Label sudah terdeteksi."
        return
    }

    winget install --id $Id --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "Instalasi $Label gagal (winget exit code $LASTEXITCODE). Periksa pesan winget, lalu coba lagi."
    }
    Refresh-Path
    Write-Ok "$Label selesai diproses."
}
function Get-UvPath {
    $cmd = Get-Command uv -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $candidates = @(
        (Join-Path $env:USERPROFILE ".local\bin\uv.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\uv\uv.exe")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) { return $candidate }
    }
    return $null
}
function Find-CapCutVersion {
    $versions = @()
    $uninstallRoots = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($root in $uninstallRoots) {
        if (Test-Path ($root -replace '\\\*$', '')) {
            $versions += Get-ItemProperty $root -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -match "CapCut" -and $_.DisplayVersion } |
                ForEach-Object { $_.DisplayVersion }
        }
    }
    if ($versions.Count -gt 0) { return ($versions | Select-Object -First 1) }
    return $null
}

try {
    Write-Host "CAPCUT MCP - INSTALLER WINDOWS" -ForegroundColor Magenta
    Write-Host "Installer ini menyiapkan server MCP lokal untuk Claude Desktop."
    Write-Host "Tidak ada proyek CapCut yang akan diedit oleh installer ini."

    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        throw "Skrip ini hanya untuk Windows."
    }

    Write-Step "Memeriksa Claude Desktop dan CapCut"
    if (-not (Test-Path $env:APPDATA)) { throw "Folder AppData tidak ditemukan." }

    $capcutVersion = Find-CapCutVersion
    if ($capcutVersion) {
        Write-Host "Versi CapCut terdeteksi: $capcutVersion"
        if ($capcutVersion -match '^(10|[1-9][0-9])(\.|$)') {
            Write-Warn "Repository menyatakan CapCut versi 10 ke atas belum didukung untuk pengeditan proyek. MCP tetap dapat dipasang, tetapi jangan lakukan editing sebelum kompatibilitas dipastikan."
        } elseif ($capcutVersion -notmatch '^8\.3\.0') {
            Write-Warn "Versi yang terdeteksi bukan 8.3.0. Repository memberi peringatan untuk versi lain; lakukan pengujian pada salinan proyek."
        }
    } else {
        Write-Warn "Versi CapCut tidak berhasil dideteksi otomatis. Pastikan CapCut Desktop terpasang dan periksa versinya secara manual."
    }

    Write-Step "Memeriksa Windows Package Manager"
    Require-Winget
    Write-Ok "winget tersedia."

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Install-WingetPackage -Id "Git.Git" -Label "Git"
    } else {
        Write-Ok "Git sudah terpasang."
    }

    $uvPath = Get-UvPath
    if (-not $uvPath) {
        Write-Step "Memasang uv dari installer resmi Astral"
        $uvInstaller = Invoke-RestMethod "https://astral.sh/uv/install.ps1"
        Invoke-Expression $uvInstaller
        Refresh-Path
        $uvPath = Get-UvPath
        if (-not $uvPath) {
            throw "uv belum terdeteksi setelah instalasi. Tutup PowerShell, buka lagi, lalu jalankan skrip ini kembali."
        }
        Write-Ok "uv berhasil dipasang."
    } else {
        Write-Ok "uv sudah terpasang: $uvPath"
    }

    if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue) -or
        -not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
        Install-WingetPackage -Id "Gyan.FFmpeg.Shared" -Label "FFmpeg (Shared)"
        Refresh-Path
    } else {
        Write-Ok "FFmpeg dan FFprobe sudah tersedia."
    }

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        throw "Git belum tersedia pada PATH. Buka PowerShell baru lalu jalankan installer kembali."
    }
    $uvPath = Get-UvPath
    if (-not $uvPath) { throw "uv belum tersedia pada PATH." }

    if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue) -or
        -not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
        throw "FFmpeg/FFprobe belum terdeteksi pada PATH. Restart PowerShell dan jalankan installer ini lagi."
    }

    Write-Step "Mengunduh atau memeriksa repository CapCut MCP"
    if (Test-Path $RepoDir) {
        if (-not (Test-Path (Join-Path $RepoDir ".git"))) {
            throw "Folder $RepoDir sudah ada tetapi bukan repository Git. Pindahkan/ubah nama folder tersebut secara manual, lalu ulangi."
        }
        $origin = (& git -C $RepoDir remote get-url origin 2>$null)
        if ($origin -ne $RepoUrl) {
            throw "Folder $RepoDir memiliki remote berbeda. Installer tidak akan menimpa folder tersebut."
        }
        Write-Ok "Repository sudah ada; tidak melakukan git pull agar perubahan lokal tidak tertimpa."
    } else {
        & git clone $RepoUrl $RepoDir
        if ($LASTEXITCODE -ne 0) { throw "Git clone gagal." }
        Write-Ok "Repository berhasil diunduh."
    }

    Write-Step "Memasang dependency Python lengkap, termasuk transkripsi"
    & $uvPath sync --extra transcribe --directory $RepoDir
    if ($LASTEXITCODE -ne 0) {
        throw "Pemasangan dependency gagal. Periksa koneksi internet, ruang penyimpanan, dan pesan error di atas."
    }
    Write-Ok "Dependency utama dan fitur transkripsi berhasil diproses."

    Write-Step "Memeriksa apakah modul server dapat diimpor"
    & $uvPath run --no-sync --directory $RepoDir python -c "import capcut_mcp.server; print('Import server OK')"
    if ($LASTEXITCODE -ne 0) { throw "Pemeriksaan modul server gagal." }
    Write-Ok "Modul server dapat dijalankan oleh Python."

    Write-Step "Memverifikasi dependency transkripsi"
    & $uvPath run --no-sync --directory $RepoDir python -c "import faster_whisper; print('Modul faster-whisper OK')"
    if ($LASTEXITCODE -ne 0) {
        throw "Modul transkripsi faster-whisper belum dapat diimpor. Periksa hasil uv sync --extra transcribe."
    }
    Write-Ok "Dependency transkripsi tersedia."

    Write-Step "Mencadangkan dan memperbarui konfigurasi Claude Desktop"
    if (-not (Test-Path $ClaudeDir)) {
        New-Item -ItemType Directory -Path $ClaudeDir -Force | Out-Null
    }

    $config = $null
    if (Test-Path $ConfigPath) {
        try {
            $raw = Get-Content -LiteralPath $ConfigPath -Raw
            if ([string]::IsNullOrWhiteSpace($raw)) {
                throw "File konfigurasi kosong."
            }
            $config = $raw | ConvertFrom-Json
        } catch {
            throw "Konfigurasi Claude yang ada bukan JSON valid. Tidak ada perubahan dilakukan. Perbaiki file: $ConfigPath"
        }

        $backupPath = "$ConfigPath.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item -LiteralPath $ConfigPath -Destination $backupPath
        Write-Ok "Backup dibuat: $backupPath"
    } else {
        $config = [pscustomobject]@{}
    }

    if (-not $config.PSObject.Properties["mcpServers"]) {
        $config | Add-Member -MemberType NoteProperty -Name "mcpServers" -Value ([pscustomobject]@{})
    } elseif ($null -eq $config.mcpServers) {
        $config.mcpServers = [pscustomobject]@{}
    }

    $serverConfig = [pscustomobject]@{
        command = $uvPath
        args = @(
            "run",
            "--no-sync",
            "--directory",
            $RepoDir,
            "python",
            "-m",
            "capcut_mcp.server"
        )
    }

    if ($config.mcpServers.PSObject.Properties["capcut"]) {
        $config.mcpServers.capcut = $serverConfig
    } else {
        $config.mcpServers | Add-Member -MemberType NoteProperty -Name "capcut" -Value $serverConfig
    }

    $json = $config | ConvertTo-Json -Depth 100
    $utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText($ConfigPath, $json, $utf8NoBom)

    # Verify the written JSON before reporting success.
    Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json | Out-Null
    Write-Ok "Konfigurasi Claude berhasil diperbarui: $ConfigPath"

    Write-Step "Selesai"
    Write-Host "Restart Claude Desktop sepenuhnya, lalu buka Settings > Developer atau tombol + > Connectors." -ForegroundColor Green
    Write-Host "Periksa apakah server 'capcut' dan daftar tools-nya muncul."
    Write-Host "Pastikan tool transcribe_media tersedia untuk membaca ucapan dalam video."
    Write-Host "Setelah koneksi aktif, jalankan tool doctor dari Claude untuk memeriksa CapCut dan FFmpeg."
    Write-Host "Catatan: pemakaian transkripsi pertama dapat mengunduh model AI dan membutuhkan waktu serta koneksi internet."
    Write-Host "`nFolder repository: $RepoDir"
    Write-Host "File konfigurasi: $ConfigPath"
    Write-Warn "Installer belum mengedit proyek atau mengekspor video. Tutup proyek CapCut sebelum MCP mengubahnya, dan uji hanya pada salinan proyek."
}
catch {
    Write-Host "`nINSTALLASI TERHENTI: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Perbaiki masalah di atas, kemudian jalankan installer ini kembali."
    exit 1
}
