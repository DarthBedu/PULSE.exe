# Publish a trained PULSE chat model to GitHub as a release file, so the app can download it on any phone.
# Usage (PowerShell):
#   .\tools\publish_model.ps1 -Repo OWNER/pulse-models -Model C:\Users\haika\pulse-train-env\out\pulse-base-1.7b-v4-q4_0.gguf -Tag model-v4-ep1
# Needs the GitHub CLI (gh), signed in once with:  gh auth login
# The file is uploaded as "pulse-base-q4_0.gguf" so the app's link
#   https://github.com/OWNER/pulse-models/releases/latest/download/pulse-base-q4_0.gguf
# always points at the newest release. The SHA-256 goes in the release notes and in model-latest.txt.
param(
  [Parameter(Mandatory = $true)] [string] $Repo,
  [Parameter(Mandatory = $true)] [string] $Model,
  [Parameter(Mandatory = $true)] [string] $Tag,
  [string] $Notes = ''
)
$ErrorActionPreference = 'Stop'
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'GitHub CLI (gh) not found. Install it, then run: gh auth login' }
if (-not (Test-Path $Model)) { throw "Model file not found: $Model" }

$head = [System.IO.File]::ReadAllBytes($Model)[0..3]
if ([System.Text.Encoding]::ASCII.GetString($head) -ne 'GGUF') { throw 'Not a GGUF file.' }
$size = (Get-Item $Model).Length
if ($size -ge 2GB) { throw 'GitHub release files must be under 2 GB.' }

$sha = (Get-FileHash -Algorithm SHA256 $Model).Hash.ToLower()
$stage = Join-Path $env:TEMP "pulse-model-publish"
New-Item -ItemType Directory -Force $stage | Out-Null
$asset = Join-Path $stage 'pulse-base-q4_0.gguf'
Copy-Item $Model $asset -Force
$info = Join-Path $stage 'model-latest.txt'
"tag=$Tag`nsize=$size`nsha256=$sha`nsource=$(Split-Path $Model -Leaf)" | Set-Content -Encoding ascii $info

$body = "PULSE chat model (Qwen3-1.7B base, persona-tuned, Q4_0 GGUF). Apache-2.0 base licence.`n`nsize: $size bytes`nsha256: $sha`n`n$Notes"
Write-Host "Uploading $([math]::Round($size / 1MB)) MB to $Repo as release $Tag ..."
gh release create $Tag $asset $info --repo $Repo --title "PULSE model $Tag" --notes $body --latest
Write-Host "Done. App link: https://github.com/$Repo/releases/latest/download/pulse-base-q4_0.gguf"
Write-Host "SHA-256: $sha"
Remove-Item $stage -Recurse -Force
