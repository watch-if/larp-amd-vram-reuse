# SPDX-License-Identifier: GPL-3.0-or-later
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [ValidateSet('Check','Apply','Revert')][string]$Mode = 'Check'
)
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath $Repo).ProviderPath
$git = (Get-Command git -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
function Invoke-Git {
    $lines = & $git -C $repoRoot @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed ($LASTEXITCODE): $($args -join ' ')" }
    $lines
}
$actualRoot = [IO.Path]::GetFullPath((Invoke-Git rev-parse --show-toplevel))
if ($actualRoot.TrimEnd('\','/') -ine $repoRoot.TrimEnd('\','/')) { throw 'Pass the root directory of the source checkout.' }

$base = '3b762b79156dc5cef91aef785ef18b902bef998b'
if ((Invoke-Git rev-parse HEAD) -ne $base) { throw "Unsupported checkout. Required commit: $base" }

$patch = Join-Path $PSScriptRoot 'larp-amd-4.7.3-vram.patch'
$meta = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'files.json') -Raw | ConvertFrom-Json
$paths = @($meta | ForEach-Object { [string]$_.path })
if ($paths.Count -ne 8) { throw 'Unexpected manifest.' }
foreach ($item in $meta) {
    $rel = [string]$item.path
    if ($rel -notmatch '^crates/larp-gpu/src/[a-z_/]+\.rs$') { throw 'Unexpected manifest path.' }
    $itemPath = Join-Path $repoRoot $rel
    $status = @(Invoke-Git status --porcelain=v1 --untracked-files=all -- $rel)
    if ($Mode -eq 'Revert') {
        if (!$status.Count -or ($status | Where-Object { $_ -notmatch '^( M|\?\?) ' })) { throw "Source state changed or staged: $rel" }
        if (!(Test-Path -LiteralPath $itemPath -PathType Leaf)) { throw "Patched file missing: $rel" }
        if ((Invoke-Git hash-object "--path=$rel" -- $itemPath) -ne $item.patchedBlob) { throw "Patched file edited: $rel" }
    } elseif ($status.Count -or ($item.isNew -and (Test-Path -LiteralPath $itemPath))) {
        throw "Local file would be affected: $rel. Use a clean checkout."
    }
}
$flags = @()
if ($Mode -eq 'Revert') { $flags += '--reverse' }
Invoke-Git apply --check @flags -- $patch
if ($Mode -eq 'Check') {
    'Compatible checkout. No changes made.'
} else {
    Invoke-Git apply @flags -- $patch
    if ($Mode -eq 'Apply') {
        'Source patch applied. Nothing built or launched.'
    } else {
        'Source patch reverted. Any separately built binary was not changed.'
    }
}