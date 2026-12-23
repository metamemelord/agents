param(
    [string]$Prefix,

    [switch]$Recurse,

    [int]$StartIndex = -1
)

if ([string]::IsNullOrWhiteSpace($Prefix)) {
    throw 'Pass a non-empty prefix with -Prefix.'
}

$extensions = @(
    ".apng", ".avif", ".bmp", ".dib", ".emf", ".gif", ".heic", ".heif", ".hif", ".ico",
    ".jfif", ".jp2", ".jpe", ".jpeg", ".jpg", ".jxl", ".jxr", ".png",
    ".svg", ".svgz", ".tga", ".tif", ".tiff", ".webp", ".wmf",
    ".dcm", ".dds", ".exr", ".hdr", ".icns", ".pam", ".pbm", ".pcx",
    ".pgm", ".pnm", ".ppm", ".psd", ".psb", ".qoi", ".xbm", ".xpm",
    ".3fr", ".arw", ".cr2", ".cr3", ".crw", ".dcr", ".dng", ".erf",
    ".fff", ".iiq", ".kdc", ".mef", ".mos", ".mrw", ".nef", ".nrw",
    ".orf", ".pef", ".raf", ".raw", ".rw2", ".rwl", ".sr2", ".srf", ".srw", ".x3f",
    ".3g2", ".3gp", ".asf", ".avi", ".braw", ".divx", ".dv", ".f4v", ".flv",
    ".m1v", ".m2p", ".m2t", ".m2ts", ".m2v", ".m4v", ".mjpeg", ".mjpg", ".mkv", ".mov",
    ".mp4", ".mpe", ".mpeg", ".mpg", ".mts", ".mxf", ".ogv", ".qt",
    ".r3d", ".rm", ".rmvb", ".tod", ".ts", ".vob", ".webm", ".wmv", ".wtv"
)

if ($Recurse) {
    $files = Get-ChildItem -File -Recurse
} else {
    $files = Get-ChildItem -File
}

$files = $files | Sort-Object LastWriteTime

$counter = $StartIndex

foreach ($file in $files) {

    $nameWithoutExt = $file.BaseName
    $ext = $file.Extension

    if ($extensions -notcontains $ext) {
        $registration = if ($ext) {
            Get-Item -LiteralPath "Registry::HKEY_CLASSES_ROOT\$ext" -ErrorAction SilentlyContinue
        }
        if (!$registration -or $registration.GetValue('Content Type') -notmatch '^(image|video)/') {
            Write-Host "Skipping (unsupported extension): $($file.Name)"
            continue
        }
    }

    $date = $file.LastWriteTime
    $dateStr = $date.ToString("yyyyMMdd")

    if ($StartIndex -ge 0) {
        $numericPart = "{0:D5}" -f $counter
        $nameWithoutExt = if ($nameWithoutExt -match '^[A-Za-z]{3}\d{5}$') {
            $nameWithoutExt.Substring(0, 3) + $numericPart
        } else {
            "$nameWithoutExt-$numericPart"
        }
    }

    $newName = "$Prefix-$dateStr-$nameWithoutExt$ext"

    Write-Host "Renaming: $($file.Name) → $newName"
    
    Rename-Item -LiteralPath $file.FullName -NewName $newName

    if ($StartIndex -ge 0) {
        $counter++
    }
}
