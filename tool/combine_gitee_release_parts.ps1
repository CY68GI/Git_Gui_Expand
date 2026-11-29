param(
  [Parameter(Mandatory = $true)][string]$BaseAssetPath,
  [string]$ExpectedSha256 = ""
)

$ErrorActionPreference = "Stop"
$baseAssetPath = [IO.Path]::GetFullPath($BaseAssetPath)
$baseDirectory = [IO.Path]::GetDirectoryName($baseAssetPath)
$baseName = [IO.Path]::GetFileName($baseAssetPath)
$parts = @(
  Get-ChildItem -LiteralPath $baseDirectory `
    -Filter "$baseName.part*" -File |
    Sort-Object Name
)
if ($parts.Count -eq 0) {
  throw "No split parts found for $baseAssetPath"
}

$outputPath = "$baseAssetPath.combined"
if (Test-Path -LiteralPath $outputPath) {
  Remove-Item -LiteralPath $outputPath -Force
}

$output = [IO.File]::Create($outputPath)
try {
  foreach ($part in $parts) {
    $input = [IO.File]::OpenRead($part.FullName)
    try {
      $input.CopyTo($output)
    } finally {
      $input.Dispose()
    }
  }
} finally {
  $output.Dispose()
}

$actual = (Get-FileHash -LiteralPath $outputPath -Algorithm SHA256).Hash
$expected = $ExpectedSha256.Trim()
if ($expected.Length -eq 0 -and (Test-Path -LiteralPath $baseAssetPath)) {
  $expected = (Get-FileHash -LiteralPath $baseAssetPath -Algorithm SHA256).Hash
}
if ($expected.Length -eq 0) {
  throw "ExpectedSha256 is required when the original archive is not present"
}
if ($actual -ne $expected) {
  throw "Combined archive hash mismatch: expected $expected, got $actual"
}

Write-Output "Combined archive verified: $outputPath"
