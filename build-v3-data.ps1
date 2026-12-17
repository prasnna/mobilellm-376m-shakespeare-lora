$ErrorActionPreference = 'Stop'
$root = 'C:\Users\Clubhouse1\Documents\mobilellm-lora'
$src  = Join-Path $root 'data\pg100.txt'
$out  = Join-Path $root 'data\train-v3.txt'

$utf8 = New-Object System.Text.UTF8Encoding($false)
$pg = [IO.File]::ReadAllText($src, [Text.Encoding]::UTF8)
$pg = $pg -replace "`r`n", "`n"

# Strip Gutenberg boilerplate
$s = $pg.IndexOf('*** START OF THE PROJECT GUTENBERG EBOOK')
if ($s -ge 0) { $s = $pg.IndexOf("`n", $s) + 1 } else { $s = 0 }
$e = $pg.IndexOf('*** END OF THE PROJECT GUTENBERG EBOOK')
if ($e -lt 0) { $e = $pg.Length }
$body = $pg.Substring($s, $e - $s)

# Exclude a generous window around the held-out Winter's Tale excerpt
$hpos = $body.IndexOf('whereon my services are now on foot')
if ($hpos -lt 0) { throw 'could not locate holdout anchor in pg100 body' }
$exStart = [Math]::Max(0, $hpos - 40000)
$exEnd   = [Math]::Min($body.Length, $hpos + 70000)
$body = $body.Substring(0, $exStart) + "`n`n" + $body.Substring($exEnd)
"body chars after exclusion: $($body.Length)"

# Stratified 1.8 MB sample: 18 chunks of ~100 KB, aligned to paragraph boundaries
$nChunks = 18
$chunkChars = 100000
$parts = New-Object System.Collections.Generic.List[string]
for ($i = 0; $i -lt $nChunks; $i++) {
    $center = [int]($body.Length * ($i + 0.5) / $nChunks)
    $start = $body.IndexOf("`n`n", $center)
    if ($start -lt 0) { $start = 0 } else { $start += 2 }
    $end = $body.IndexOf("`n`n", [Math]::Min($body.Length - 1, $start + $chunkChars))
    if ($end -lt 0) { $end = $body.Length }
    $chunk = $body.Substring($start, $end - $start).Trim()
    $parts.Add($chunk)
}
$text = ($parts -join "`n`n") + "`n"
[IO.File]::WriteAllText($out, $text, $utf8)

$paras = ([regex]::Matches($text, "`n`n")).Count + 1
"wrote $out"
"chars: $($text.Length)  bytes: $((Get-Item $out).Length)  paragraphs(approx): $paras"
"U+FFFD: $(([regex]::Matches($text, [char]0xFFFD)).Count)  em-dash: $(([regex]::Matches($text, [char]0x2014)).Count)"
"holdout anchor present in train-v3: $($text.IndexOf('whereon my services are now on foot') -ge 0)"
"first 300 chars:`n$($text.Substring(0,300))"
