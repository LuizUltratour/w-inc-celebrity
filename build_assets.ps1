<#
  build_assets.ps1 — Regera assets/ (WebP) a partir dos renders originais.

  Os renders entregues pela incorporadora somam ~1,4 GB e ficam em `_originais/`
  (fora do git). Este script os converte para WebP em dois tamanhos:

    assets/<destino>.webp         imagem do lightbox  (lado maior <= 2600 px, q80)
    assets/thumbs/<destino>.webp  miniatura da grade  (lado maior <=  900 px, q72)

  As plantas humanizadas recebem tratamento próprio, de dois jeitos:
    - subsolos e garagens (ver $PlanBox) vêm em letterbox sobre preto, cada uma
      numa área diferente do quadro; são recortadas e recolocadas numa tela
      comum sobre branco, para ficarem em registro entre as abas;
    - apartamentos, gardens e térreo/praça/rooftop (ver Get-CutoutFilter) vêm
      em PNG com transparência; são aparadas no desenho e assentadas sobre o
      papel das plantas.

  Uso:
    ./build_assets.ps1            # gera só o que falta
    ./build_assets.ps1 -Force     # regera tudo
    ./build_assets.ps1 -Brand     # regera também logo/grafismos/bg
    ./build_assets.ps1 -Fachada   # regera os assets da fachada interativa

  Requisito: ffmpeg no PATH (https://ffmpeg.org). Sem outras dependências.
#>

param(
  [switch]$Force,
  [switch]$Brand,
  [switch]$Fachada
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

# ── PLANTAS ────────────────────────────────────────────────────────
# Subsolos e garagens vem em LETTERBOX sobre fundo PRETO num quadro de 2500 x 1406, e
# cada uma ocupa uma area DIFERENTE dele. Dois problemas:
#   1. preto nao serve — o card de planta tem fundo claro;
#   2. recortar cada uma na propria caixa faria o desenho "pular" entre as abas.
# Solucao: cada planta e recortada na SUA caixa e recolocada, na mesma posicao
# relativa, numa tela comum pintada de branco — o registro so precisa valer
# entre as abas de um mesmo card.
# Os numeros vieram de medir os pixels nao-pretos de cada arquivo, ja com 2 px
# de folga para dentro (a transicao tarja->desenho e antialiasada e viraria um
# fio escuro na borda). Se a producao reenviar as plantas com outro
# enquadramento, meca de novo antes de rodar.

# grupo -> tela comum: largura, altura, origem X, origem Y no quadro 2500 x 1406
$PlanCanvas = @{
  'garagem' = @(2332, 1112, 97, 147)
}

# saida -> @(grupo, x, y, largura, altura) da caixa do desenho
$PlanBox = @{
  'subsolo-01'   = @('garagem', 108, 147, 2284, 1112)
  'subsolo-02'   = @('garagem', 108, 147, 2284, 1112)
  'garagem-01'   = @('garagem', 97, 221, 2332, 964)
  'garagem-02'   = @('garagem', 97, 221, 2332, 964)
  'garagem-03'   = @('garagem', 97, 221, 2332, 964)
}

$PlanFullW  = 2332   # nao ha o que ampliar: `min()` evita upscale
$PlanThumbW = 1200

function Get-PlanFilter($name, $targetW) {
  $b = $PlanBox[$name]
  if (-not $b) { throw "planta sem caixa medida: $name" }
  $grp, $x, $y, $w, $h = $b
  $c = $PlanCanvas[$grp]
  if (-not $c) { throw "grupo de planta desconhecido: $grp" }
  $cw, $ch, $ox, $oy = $c
  $padX = $x - $ox
  $padY = $y - $oy
  # recorta o desenho, assenta na tela do grupo sobre branco e so entao redimensiona
  "crop=${w}:${h}:${x}:${y}," +
  "pad=${cw}:${ch}:${padX}:${padY}:color=white," +
  "scale='min(${targetW},iw)':-2:flags=lanczos"
}

# Plantas da entrega de 18.11 (apartamentos, gardens, terreo/praca/rooftop):
# PNG com TRANSPARENCIA em volta do desenho, cada uma num tamanho. Nao ha tarja
# para medir — o recorte sai da caixa dos pixels nao-transparentes
# (`alphaextract,bbox`), com margem de 4 % do lado maior, e o transparente vira
# o papel das plantas (o --plan-paper do index.html). Sem isso o lightbox, que
# e escuro, mostraria o desenho sobre preto.
$PlanPaper = '0xFBFAF6'
$CutoutBox = @{}

function Get-CutoutFilter($in, $targetW) {
  if (-not $CutoutBox.ContainsKey($in)) {
    # o bbox sai no stderr; no PowerShell 5.1, `2>&1` com 'Stop' viraria erro
    $ErrorActionPreference = 'Continue'
    $log =(& ffmpeg -hide_banner -i $in -vf 'alphaextract,bbox=min_val=8' -f null - 2>&1) | Out-String
    $m = [regex]::Matches($log, 'x1:(\d+) x2:(\d+) y1:(\d+) y2:(\d+)')
    if ($m.Count -eq 0) { throw "nao achei o desenho em $in" }
    $g = $m[$m.Count - 1].Groups
    $x1 = [int]$g[1].Value; $x2 = [int]$g[2].Value
    $y1 = [int]$g[3].Value; $y2 = [int]$g[4].Value
    $CutoutBox[$in] = @($x1, $y1, ($x2 - $x1 + 1), ($y2 - $y1 + 1))
  }
  $x, $y, $w, $h = $CutoutBox[$in]
  $pad = [int]([math]::Max($w, $h) * 0.04)
  $pw = $w + 2 * $pad; $ph = $h + 2 * $pad
  "crop=${w}:${h}:${x}:${y}," +
  "split[fg][s];[s]drawbox=c=${PlanPaper}:t=fill,format=rgb24[bg];[bg][fg]overlay=format=auto," +
  "pad=${pw}:${ph}:${pad}:${pad}:color=${PlanPaper}," +
  "scale='min(${targetW},iw)':-2:flags=lanczos"
}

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
    $plan  = Split-Path -Leaf $dst
    if ($PlanBox.ContainsKey($plan)) {
      $full  = Get-PlanFilter $plan $PlanFullW;  $thumb = Get-PlanFilter $plan $PlanThumbW
    } else {
      $full  = Get-CutoutFilter $in $PlanFullW;  $thumb = Get-CutoutFilter $in $PlanThumbW
    }
    $fq = 88; $tq = 78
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

  # O GIF do logo vem com margem transparente (56 px a esquerda, 92 px no topo),
  # o que desalinhava o logo do texto abaixo dele no cabecalho. Este recorte
  # encosta o desenho nas bordas — mesmo retangulo no animado e no estatico,
  # senao os dois deixam de casar.
  $logoCrop = 'crop=979:315:54:90'

  # logo: `-loop 1` = toca UMA vez e congela no quadro final (a animacao escreve
  # o logo; em loop infinito ele apagaria e reescreveria para sempre no cabecalho)
  & ffmpeg -v error -y -i "$Src/LOGO-ANIMADA.gif" -vf "$key,$logoCrop,scale=720:-2:flags=lanczos" `
      -loop 1 -c:v libwebp_anim -quality 62 -compression_level 6 -method 4 'assets/brand/logo-animada.webp'

  # fallback estatico (prefers-reduced-motion): ultimo quadro da animacao
  & ffmpeg -v error -y -i "$Src/LOGO-ANIMADA.gif" `
      -vf "select='eq(n\,240)',setpts=PTS-STARTPTS,$key,$logoCrop,scale=720:-2:flags=lanczos" `
      -frames:v 1 -c:v libwebp -quality 88 'assets/brand/logo.webp'

  # grafismos: linhas que ondulam em ciclo fechado -> `-loop 0` (infinito)
  & ffmpeg -v error -y -i "$Src/grafs-left-top.gif"  -vf $key -loop 0 -c:v libwebp_anim -quality 55 -compression_level 6 -method 4 'assets/brand/graf-superior-esquerdo.webp'
  & ffmpeg -v error -y -i "$Src/grafs-right-top.gif" -vf $key -loop 0 -c:v libwebp_anim -quality 55 -compression_level 6 -method 4 'assets/brand/graf-inferior-direito.webp'

  & ffmpeg -v error -y -i "$Src/bg.png" -c:v libwebp -quality 72 -compression_level 6 -frames:v 1 'assets/brand/bg.webp'
  Write-Host 'Marca regerada.' -ForegroundColor Green
}

if ($Fachada) {
  Write-Host 'Regerando assets da fachada interativa...' -ForegroundColor Green
  $fs = "$Src/fachada-interativa"
  $fd = 'assets/fachada-interativa-assets'
  New-Item -ItemType Directory -Force -Path "$fd/partes-separadas" | Out-Null

  # O quadro de trabalho e 1914 x 2500, com a TORRE na metade DIREITA e o vao
  # da esquerda reservado para a peca que desliza. As imagens "-selected" ja
  # vem nesse quadro; a base vem so com a torre (957 px), entao e preenchida
  # a esquerda para todas as camadas compartilharem o mesmo canvas — e o que
  # mantem as faixas em registro sobre a fachada.
  & ffmpeg -v error -y -i "$fs/fachada-aflora.png" -vf 'pad=1914:2500:957:0:color=0x00000000' `
      -c:v libwebp -quality 85 -compression_level 6 -frames:v 1 "$fd/fachada-padrao.webp"

  foreach ($b in @('4-11', '12-17', '18-23', '24-29')) {
    & ffmpeg -v error -y -i "$fs/fachada-aflora-$b.png" `
        -c:v libwebp -quality 85 -compression_level 6 -frames:v 1 "$fd/$b-selected.webp"
    & ffmpeg -v error -y -i "$fs/partes-separadas/$b.png" `
        -c:v libwebp -quality 85 -compression_level 6 -frames:v 1 "$fd/partes-separadas/$b.webp"
  }
  Write-Host 'Fachada regerada (16 MB -> ~1,8 MB).' -ForegroundColor Green
  Write-Host 'Se um recorte mudar de enquadramento, recalibre o left/top/width em fachada-interativa.html.' -ForegroundColor Yellow
}
