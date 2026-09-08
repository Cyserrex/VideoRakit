# ============================================================
#  VideoRakit - naikkan nomor versi di SEMUA berkas sekaligus.
#
#  Nomor versi tersebar di enam berkas, dan rilis GitHub terbit
#  otomatis berdasarkan angka di Models.cs. Satu berkas yang
#  tertinggal membuat CI menolak seluruh build - jadi angkanya
#  diubah dari satu tempat, bukan dengan cari-ganti manual.
#
#  Pakai lewat set_version.bat, mis.  set_version.bat 1.5.0
# ============================================================
param([Parameter(Mandatory = $true)][string]$Version)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "Versi harus berbentuk X.Y.Z, bukan '$Version'."
}

$models = Get-Content 'src/VideoMerger.Core/Models.cs' -Raw
if ($models -notmatch 'public const string Version = "(\d+\.\d+\.\d+)"') {
    throw "Versi lama tidak terbaca di src/VideoMerger.Core/Models.cs"
}
$old = $Matches[1]
if ($old -eq $Version) {
    Write-Host "Versi sudah $Version - tidak ada yang diubah."
    exit 0
}

# Pola dicocokkan lengkap dengan konteksnya, bukan sekadar angkanya:
# "1.4.0" polos juga muncul di tempat lain (mis. contoh perintah), dan
# mengganti semuanya membabi buta akan merusak berkas.
$edits = @(
    @{ File = 'src/VideoMerger.Core/Models.cs'
       Find = "public const string Version = `"$old`""
       Repl = "public const string Version = `"$Version`"" }
    @{ File = 'src/VideoMerger.App/VideoMerger.App.csproj'
       Find = "<Version>$old</Version>";  Repl = "<Version>$Version</Version>" }
    @{ File = 'src/VideoMerger.Core/VideoMerger.Core.csproj'
       Find = "<Version>$old</Version>";  Repl = "<Version>$Version</Version>" }
    @{ File = 'src/VideoMerger.Tests/VideoMerger.Tests.csproj'
       Find = "<Version>$old</Version>";  Repl = "<Version>$Version</Version>" }
    @{ File = 'installer/setup.iss'
       Find = "#define MyAppVersion `"$old`""
       Repl = "#define MyAppVersion `"$Version`"" }
    @{ File = 'build_installer.bat'
       Find = "set `"VERSION=$old`""
       Repl = "set `"VERSION=$Version`"" }
    # README menyebut nama berkas installer; kalau tidak ikut, petunjuk
    # unduhannya menunjuk berkas yang tidak ada di halaman Releases.
    @{ File = 'README.md'
       Find = "VideoRakit-$old-Setup";    Repl = "VideoRakit-$Version-Setup"; All = $true }
)

# UTF-8 TANPA BOM. Set-Content -Encoding UTF8 pada Windows PowerShell
# menambahkan BOM, dan BOM di depan berkas .bat membuat baris pertamanya
# tidak dikenali cmd - kerusakan yang tidak ada hubungannya dengan versi.
$utf8 = New-Object System.Text.UTF8Encoding($false)

# Diperiksa semua DULU, baru ditulis: berhenti di tengah akan
# meninggalkan repositori dengan versi campur aduk.
foreach ($e in $edits) {
    $e.Path = Join-Path $PSScriptRoot $e.File
    $e.Text = [IO.File]::ReadAllText($e.Path)
    if (-not $e.Text.Contains($e.Find)) {
        throw "Tidak ketemu di $($e.File): $($e.Find)"
    }
}

foreach ($e in $edits) {
    $n = ([regex]::Matches($e.Text, [regex]::Escape($e.Find))).Count
    # Akhiran baris ikut apa adanya karena isinya ditulis kembali utuh.
    [IO.File]::WriteAllText($e.Path, $e.Text.Replace($e.Find, $e.Repl), $utf8)
    Write-Host ("  {0,-46} {1}x" -f $e.File, $n)
}

Write-Host ""
Write-Host "Versi $old -> $Version"
Write-Host "Langkah berikutnya: commit lalu push ke main."
Write-Host "GitHub Actions akan menguji, membangun, dan menerbitkan rilis v$Version sendiri."
