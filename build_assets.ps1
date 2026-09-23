<#
  build_assets.ps1 — Regera assets/ (WebP) a partir dos renders originais.

  Os renders entregues pela incorporadora somam ~1,4 GB e ficam em `_originais/`
  (fora do git). Este script os converte para WebP em dois tamanhos:

    assets/<destino>.webp         imagem do lightbox  (lado maior <= 2600 px, q80)
    assets/thumbs/<destino>.webp  miniatura da grade  (lado maior <=  900 px, q72)

  As plantas humanizadas recebem tratamento próprio: são recortadas todas com o
  MESMO retângulo (PLAN_CROP abaixo) para (a) tirar a margem branca e (b) manter
  os quatro pavimentos em registro — é isso que faz a ferramenta de sobreposição
  da galeria funcionar. Mexer no recorte de um exige refazer os quatro.

  Uso:
    ./build_assets.ps1            # gera só o que falta
    ./build_assets.ps1 -Force     # regera tudo
    ./build_assets.ps1 -Brand     # regera também logo/grafismos/bg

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

# Recorte comum das plantas: x, y, largura, altura sobre o render 7500 x 4218.
# Veio da uniao das bounding boxes dos quatro pavimentos + 40 px de folga.
$PlanCrop = 'crop=6846:2932:327:643'

function Convert-One($in, $out, $filter, $quality) {
  if ((-not $Force) -and (Test-Path -LiteralPath $out) -and
      ((Get-Item -LiteralPath $out).LastWriteTime -gt (Get-Item -LiteralPath $in).LastWriteTime)) {
    return $false
  }
  $dir = Split-Path -Parent $out
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  & ffmpeg -v error -y -i $in -vf $filter -c:v libwebp -quality $quality -compression_level 5 -frames:v 1 $out
  if ($LASTEXITCODE -ne 0) { throw "ffmpeg falhou em $in" }
  return $true
}

$done = 0; $skip = 0
foreach ($line in (Get-Content -LiteralPath 'assets-map.tsv' -Encoding UTF8)) {
  if (-not $line.Trim()) { continue }
  $parts = $line -split "`t"
  $in  = Join-Path $Src $parts[0]
  $dst = $parts[1]

  if (-not (Test-Path -LiteralPath $in)) {
    Write-Host "  falta: $($parts[0])" -ForegroundColor Yellow
    continue
  }

  if ($dst -like 'plantas/*') {
    $full  = "$PlanCrop,scale=4200:-2:flags=lanczos"; $fq = 86
    $thumb = "$PlanCrop,scale=1400:-2:flags=lanczos"; $tq = 76
  } else {
    $full  = "scale='min(2600,iw)':-2:flags=lanczos"; $fq = 80
    $thumb = "scale='min(900,iw)':-2:flags=lanczos";  $tq = 72
  }

  $a = Convert-One $in "assets/$dst.webp"        $full  $fq
  $b = Convert-One $in "assets/thumbs/$dst.webp" $thumb $tq
  if ($a -or $b) { $done++; Write-Host "  $dst" -ForegroundColor DarkGray } else { $skip++ }
}

Write-Host "Imagens: $done geradas, $skip ja atualizadas." -ForegroundColor Green

if ($Brand) {
  Write-Host 'Regerando marca (logo, grafismos, fundo)...' -ForegroundColor Green
  # Os GIFs entregues vem com FUNDO BRANCO. O `lumakey` transforma o branco em
  # transparencia preservando o antialias dos tracos — por isso nao usamos
  # `colorkey`, que escurece o proprio sálvia do desenho.
  $key = 'format=rgba,lumakey=threshold=1.0:tolerance=0.12:softness=0.2'

  # logo: `-loop 1` = toca UMA vez e congela no quadro final (a animacao escreve
  # o logo; em loop infinito ele apagaria e reescreveria para sempre no cabecalho)
  & ffmpeg -v error -y -i "$Src/LOGO-ANIMADA.gif" -vf "$key,scale=720:-2:flags=lanczos" `
      -loop 1 -c:v libwebp_anim -quality 62 -compression_level 6 -method 4 'assets/brand/logo-animada.webp'

  # fallback estatico (prefers-reduced-motion): ultimo quadro da animacao
  & ffmpeg -v error -y -i "$Src/LOGO-ANIMADA.gif" `
      -vf "select='eq(n\,240)',setpts=PTS-STARTPTS,$key,scale=720:-2:flags=lanczos" `
      -frames:v 1 -c:v libwebp -quality 88 'assets/brand/logo.webp'

  # grafismos: linhas que ondulam em ciclo fechado -> `-loop 0` (infinito)
  & ffmpeg -v error -y -i "$Src/grafs-left-top.gif"  -vf $key -loop 0 -c:v libwebp_anim -quality 55 -compression_level 6 -method 4 'assets/brand/graf-superior-esquerdo.webp'
  & ffmpeg -v error -y -i "$Src/grafs-right-top.gif" -vf $key -loop 0 -c:v libwebp_anim -quality 55 -compression_level 6 -method 4 'assets/brand/graf-inferior-direito.webp'

  & ffmpeg -v error -y -i "$Src/bg.png" -c:v libwebp -quality 72 -compression_level 6 -frames:v 1 'assets/brand/bg.webp'
  Write-Host 'Marca regerada.' -ForegroundColor Green
}
