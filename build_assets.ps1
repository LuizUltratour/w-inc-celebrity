<#
  build_assets.ps1 — Regera assets/ (WebP) a partir dos renders originais.

  Os renders entregues pela incorporadora somam ~1,4 GB e ficam em `_originais/`
  (fora do git). Este script os converte para WebP em dois tamanhos:

    assets/<destino>.webp         imagem do lightbox  (lado maior <= 2600 px, q80)
    assets/thumbs/<destino>.webp  miniatura da grade  (lado maior <=  900 px, q72)

  As plantas humanizadas recebem tratamento próprio (ver $PlanBox abaixo): vêm
  em letterbox sobre preto, cada uma numa área diferente do quadro, então são
  recortadas e recolocadas numa tela comum sobre branco. Isso tira as tarjas
  pretas e mantém os quatro pavimentos em registro entre as abas. Os números
  valem para o enquadramento da entrega atual — se a produção reenviar as
  plantas com outra moldura, meça de novo antes de rodar.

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
# As plantas da entrega OTIMIZADA vem em LETTERBOX sobre fundo PRETO num quadro
# de 1920 x 1080, e cada uma ocupa uma area DIFERENTE dele. Dois problemas:
#   1. preto nao serve — o card de planta tem fundo claro;
#   2. recortar cada uma na propria caixa faria o desenho "pular" entre as abas.
# Solucao: cada planta e recortada na SUA caixa e depois recolocada, na mesma
# posicao relativa, dentro de uma tela comum de 1734 x 732 pintada de branco.
# Assim o registro entre os pavimentos se mantem e o fundo combina com o card.
# Os numeros vieram de medir os pixels nao-pretos de cada arquivo; se a producao
# reenviar as plantas com outro enquadramento, meca de novo.
$PlanCanvasW = 1734
$PlanCanvasH = 732
$PlanOriginX = 93      # canto da tela comum dentro do quadro 1920 x 1080
$PlanOriginY = 174

# arquivo -> caixa do desenho (x, y, largura, altura) no quadro 1920 x 1080
$PlanBox = @{
  # ja com 2 px de folga para dentro: a linha de transicao entre a tarja preta
  # e o desenho fica antialiasada e apareceria como um fio escuro na borda.
  'pavimento-01' = @(95, 176, 1730, 728)
  'pavimento-02' = @(95, 272, 1715, 536)
  'pavimento-03' = @(139, 213, 1650, 654)
  'pavimento-04' = @(95, 272, 1715, 536)
}

$PlanFullW  = 1734
$PlanThumbW = 1200

function Get-PlanFilter($name, $targetW) {
  $b = $PlanBox[$name]
  if (-not $b) { throw "planta sem caixa medida: $name" }
  $x, $y, $w, $h = $b
  $padX = $x - $PlanOriginX
  $padY = $y - $PlanOriginY
  # recorta o desenho, assenta na tela comum sobre branco e so entao redimensiona
  "crop=${w}:${h}:${x}:${y}," +
  "pad=${PlanCanvasW}:${PlanCanvasH}:${padX}:${padY}:color=white," +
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
    $full  = Get-PlanFilter $plan $PlanFullW;  $fq = 88
    $thumb = Get-PlanFilter $plan $PlanThumbW; $tq = 78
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
