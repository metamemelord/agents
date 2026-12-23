---
name: convert
description: Use the installed FFmpeg to convert audio, video, and images between supported formats, change containers, extract audio, or save a still frame.
---

# Convert

1. Identify the input file and the target format or output filename. Ask if either is unclear. If the user gives only a format, build the output path beside the source using its base name and the target extension.
2. Confirm the source exists and the output path differs from it. Use the FFmpeg already installed on PATH. If an output file already exists, choose an unused filename or use `-y` in place of `-n` when the user authorizes overwriting it.
3. Run the conversion. This PowerShell example converts WAV to FLAC. Substitute the source path, output extension, and any output options needed for the user's request.

```powershell
$ffmpeg = (Get-Command ffmpeg -CommandType Application -ErrorAction Stop).Source
$sourcePath = (Resolve-Path -LiteralPath 'D:\Media\input audio.wav' -ErrorAction Stop).Path
$outputPath = [IO.Path]::ChangeExtension($sourcePath, '.flac')
$outputOptions = @()

if (!(Test-Path -LiteralPath $sourcePath -PathType Leaf) -or $sourcePath -eq $outputPath) {
    throw 'Use an existing source file and a different output path.'
}
& $ffmpeg -nostdin -n -i $sourcePath @outputOptions $outputPath
if ($LASTEXITCODE -ne 0) {
    throw "FFmpeg failed with exit code $LASTEXITCODE. Check the error above."
}
```

Most conversions can use the output extension and FFmpeg's default codecs. Set `$outputOptions` when the request needs specific streams or output settings:

| Request | Output extension | `$outputOptions` |
| --- | --- | --- |
| Extract the first audio track from a video | `.mp3` | `@('-map', '0:a:0')` |
| Save one video frame | `.png` | `@('-map', '0:v:0', '-frames:v', '1')` |
| Copy streams into another container when compatible | Target container extension | `@('-map', '0', '-c', 'copy')` |

For an unfamiliar format, use `ffmpeg -demuxers`, `ffmpeg -muxers`, or `ffmpeg -encoders` to check what the local installation supports. Add `-f` with the output format when the filename is ambiguous, or select a compatible encoder with `-c:a` or `-c:v` when needed. For an output image sequence, give FFmpeg a filename pattern such as `frame-%04d.png`.

After a successful exit, check that the expected file or sequence exists and has content. Use `ffprobe`, if available, to verify the output streams when the request specifies them. Report the output path. On failure, report the actionable FFmpeg error and identify any partial output.
