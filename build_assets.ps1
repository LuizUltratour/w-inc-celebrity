<#
  build_assets.ps1 — Regera assets/ (WebP) a partir dos renders originais.

  Os renders entregues (JPG/PNG de até 6000 px) ficam em `_originais/`, fora do
  git. Este script os converte para WebP em dois tamanhos:

    assets/<destino>.webp         imagem do lightbox  (lado maior <= 2600 px, q80)
    assets/thumbs/<destino>.webp  miniatura da grade  (lado maior <=  900 px, q72)

  O de-para origem -> destino está em assets-map.tsv (TAB entre as colunas;
  a origem é relativa a _originais/).

  Uso:
    ./build_assets.ps1          # gera só o que falta
    ./build_assets.ps1 -Force   # regera tudo
    ./build_assets.ps1 -Brand   # regera também o fundo (brand/bg.webp)

  Requisito: ffmpeg no PATH (https://ffmpeg.org). Sem outras dependências.
#>

param(
  [switch]$Force,
  [switch]$Brand
)

$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
  Write-Host 'ERRO: ffmpeg nao encontrado no PATH.' -ForegroundColor Red
  exit 1
}

$Src = '_originais'
if (-not (Test-Path -LiteralPath $Src)) {
  Write-Host "ERRO: pasta '$Src' nao encontrada (renders originais)." -ForegroundColor Red
  Write-Host 'Ela fica fora do git; copie os renders para la antes de rodar.' -ForegroundColor Yellow
  exit 1
}

function Convert-Image($from, $to, $maxSide, $quality) {
  $dir = Split-Path -Parent $to
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  # lado maior limitado a $maxSide, sem nunca ampliar
  $vf = "scale='if(gt(iw,ih),min($maxSide,iw),-2)':'if(gt(iw,ih),-2,min($maxSide,ih))':flags=lanczos"
  & ffmpeg -v error -y -i $from -vf $vf -c:v libwebp -quality $quality -compression_level 6 $to
  if ($LASTEXITCODE -ne 0) { throw "ffmpeg falhou em $from" }
}

$done = 0; $skipped = 0
foreach ($line in (Get-Content -LiteralPath 'assets-map.tsv')) {
  if ([string]::IsNullOrWhiteSpace($line) -or $line.StartsWith('#')) { continue }
  $cols = $line -split "`t"
  $from = Join-Path $Src $cols[0].Trim()
  $dest = $cols[1].Trim()
  if (-not (Test-Path -LiteralPath $from)) {
    Write-Host "  FALTA: $from" -ForegroundColor Yellow
    continue
  }
  $full  = "assets/$dest.webp"
  $thumb = "assets/thumbs/$dest.webp"
  if ($Force -or -not (Test-Path -LiteralPath $full)) {
    Convert-Image $from $full 2600 80; $done++
  } else { $skipped++ }
  if ($Force -or -not (Test-Path -LiteralPath $thumb)) {
    Convert-Image $from $thumb 900 72
  }
}

if ($Brand) {
  $bg = Join-Path $Src 'brand/bg.png'
  if (Test-Path -LiteralPath $bg) {
    Convert-Image $bg 'assets/brand/bg.webp' 1920 70
    Write-Host '  brand/bg.webp' -ForegroundColor DarkGray
  }
}

Write-Host "Build concluido: $done geradas, $skipped ja existiam." -ForegroundColor Green
