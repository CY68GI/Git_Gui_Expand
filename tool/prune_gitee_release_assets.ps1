param(
  [Parameter(Mandatory = $true)][string]$Tag,
  [string]$Owner = "CY68EWZRY",
  [string]$Repo = "Git_Gui_Expand",
  [string]$Token = $env:GITEE_TOKEN,
  [int]$RetainStandardCount = 2,
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($Token)) {
  throw "GITEE_TOKEN is required to prune Gitee Release assets"
}
if ($RetainStandardCount -lt 1) {
  throw "RetainStandardCount must be at least 1"
}

$baseUrl = "https://gitee.com/api/v5/repos/$Owner/$Repo"
$authQuery = "access_token=" + [Uri]::EscapeDataString($Token)
$releases = @()
$page = 1
while ($true) {
  $response = Invoke-RestMethod -Method Get `
    -Uri "$baseUrl/releases?$authQuery&page=$page&per_page=100"
  $batch = @($response | ForEach-Object { $_ })
  if ($batch.Count -eq 0) { break }
  $releases += $batch
  if ($batch.Count -lt 100) { break }
  $page += 1
}

function Get-ReleaseVersion([string]$ReleaseTag) {
  $match = [regex]::Match($ReleaseTag, '^v?(\d+)\.(\d+)\.(\d+)$')
  if (-not $match.Success) { return $null }
  return [version]::new(
    [int]$match.Groups[1].Value,
    [int]$match.Groups[2].Value,
    [int]$match.Groups[3].Value
  )
}

$rankedTags = @(
  $releases |
    ForEach-Object {
      $version = Get-ReleaseVersion ([string]$_.tag_name)
      if ($null -ne $version) {
        [pscustomobject]@{Tag = [string]$_.tag_name; Version = $version}
      }
    } |
    Sort-Object Version -Descending |
    Select-Object -First $RetainStandardCount |
    ForEach-Object { $_.Tag }
)
$keepTags = @($Tag) + @($rankedTags) | Select-Object -Unique
$deleted = 0
$retainedWindows = 0
$retainedLinux = 0

foreach ($release in $releases) {
  $releaseTag = [string]$release.tag_name
  try {
    $assetResponse = Invoke-RestMethod -Method Get `
      -Uri "$baseUrl/releases/$($release.id)/attach_files?$authQuery"
    $assets = @($assetResponse | ForEach-Object { $_ })
  } catch {
    if ($_.Exception.Response.StatusCode.value__ -eq 404) {
      $assets = @()
    } else {
      throw
    }
  }
  $standardName = "Git_Gui_Expand-$releaseTag-windows-x64.zip"
  $linuxVersion = $releaseTag.TrimStart("v")
  $linuxDebName = "git-gui-expand_${linuxVersion}-1_amd64.deb"
  foreach ($asset in $assets) {
    $keepWindows = ($asset.name -eq $standardName)
    $keepLinux = ($asset.name -eq $linuxDebName)
    if (($keepTags -contains $releaseTag) -and ($keepWindows -or $keepLinux)) {
      if ($keepWindows) { $retainedWindows += 1 }
      if ($keepLinux) { $retainedLinux += 1 }
      continue
    }
    if ($DryRun) {
      Write-Output "Would delete $releaseTag/$($asset.name)"
    } else {
      Invoke-RestMethod -Method Delete `
        -Uri "$baseUrl/releases/$($release.id)/attach_files/$($asset.id)?$authQuery" |
        Out-Null
      Write-Output "Deleted $releaseTag/$($asset.name)"
    }
    $deleted += 1
  }
}

Write-Output "Gitee retention kept $retainedWindows Windows assets and $retainedLinux Linux DEBs; removed $deleted other assets."
Write-Output "Retained release tags: $($keepTags -join ', ')"
