---
name: rename
description: Batch rename photos, other images, and videos on Windows with a prefix and last-modified date. Use for the current folder, a named folder, or its subfolders when requested.
---

# Rename

1. Use the folder named in the request. If the user gives no folder, use the current working directory. Ask the user if the intended folder is unclear. Ask for a prefix if the request does not supply or clearly imply one. Use a prefix that is valid in a Windows filename.
2. Resolve [scripts/rename.ps1](scripts/rename.ps1) relative to this `SKILL.md`. The script operates on its working directory, so enter the target folder before invoking it.
3. Run the following in PowerShell with paths and prefix from the request. The example shows the defaults for subfolders and numbering.

```powershell
$scriptPath = (Resolve-Path -LiteralPath 'C:\path\to\rename\scripts\rename.ps1' -ErrorAction Stop).Path
$targetDirectory = 'D:\Media\Trip' # Use (Get-Location).Path for the current folder.
$renameOptions = @{ Prefix = 'Trip' }

Push-Location -LiteralPath $targetDirectory -ErrorAction Stop
try {
    & $scriptPath @renameOptions
} finally {
    Pop-Location
}
```

Add `Recurse = $true` inside `$renameOptions` when the user includes subfolders. If they ask for numbering, add `StartIndex = 1` or their requested nonnegative starting index. The script assigns five-digit numbers in last-modified order.

The default output name is `<prefix>-<yyyyMMdd>-<original-base-name><extension>`. For example, `IMG_01234.JPG` last modified on June 15, 2025 becomes `Trip-20250615-IMG_01234.JPG`. The script uses known image and video extensions and falls back to Windows file type registrations.

Read the PowerShell error output before reporting success. The script logs each rename before attempting it, and one failure can leave other files renamed. Report failed files and check which files already changed before retrying.
