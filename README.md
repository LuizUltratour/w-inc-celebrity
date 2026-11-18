# Galeria — Aflora Marista (UP Incorporadora)

Galeria de imagens/plantas/vídeo + fachada interativa para injeção via script no 3DVista,
hospedada no AWS S3.

**Empreendimento:** Aflora Marista — Setor Marista · Goiânia / GO
**Incorporadora:** UP Incorporadora
**Tema:** verde profundo + sálvia (`#212D25` / `#999783`)

---

## URLs de produção

| Arquivo | URL |
|---------|-----|
| Galeria | `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/index.html` |
| Vídeo   | `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/video-gallery.html` |
| Fachada Interativa | `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/fachada-interativa.html` |
| Script  | `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/inject.js` |

**S3 path:** `s3://skylineip/Tour Virtual/up-inc/aflora-marista/ferramentas/`

---

## Estrutura de arquivos

```
ferramentas/  (up-inc / aflora-marista)
├── index.html              ← galeria de imagens + plantas (auto-suficiente)
├── video-gallery.html      ← player do vídeo teaser
├── fachada-interativa.html ← torre por faixa de pavimentos (auto-suficiente)
├── inject.js               ← loader leve para injeção no 3DVista
├── deploy.ps1              ← deploy para o S3 (Windows)
├── build_assets.ps1        ← regera assets/ a partir de _originais/ (ffmpeg)
├── assets-map.tsv          ← render original → caminho final (fonte do build)
└── assets/
    ├── brand/               ← bg, logo animada (+ fallback estático), grafismos
    ├── fonts/               ← Effra Trial (arquivo variável, auto-hospedado)
    ├── fachada/             ← torre (06) + acessos (03)
    ├── aereas/              ← drone (02) + fotomontagens (03)
    ├── areas-comuns/        ← 40 ambientes (categorizados no index.html)
    ├── decorados/
    │   └── 56m2/ 58m2/ 59m2/ 75m2/ 119m2/ 122m2/
    ├── plantas/             ← 23 plantas humanizadas (apartamentos, gardens, comuns, garagens)
    ├── fachada-interativa-assets/   ← base + 4 destaques + 4 recortes (WebP)
    │   └── partes-separadas/        ← as peças que deslizam para fora
    ├── video/               ← teaser (gitignored; sobe ao S3 com -WithVideo)
    └── thumbs/              ← espelha a árvore acima, 900 px
```

> **Pastas = categorias.** Nomes **minúsculos, sem espaços e sem acentos**
> (o S3 é case-sensitive e nomes acentuados quebram a URL).

---

## Assets — dos renders ao WebP

Os renders entregues somam **1,4 GB** (PNG/JPG de até 7500 px). Eles ficam em
`_originais/`, **fora do git** (`.gitignore`), e a galeria consome a versão WebP:

| Uso | Tamanho | Qualidade | Peso total |
|-----|---------|-----------|------------|
| Lightbox | lado maior ≤ 2600 px | q80 | ~19 MB |
| Grade (`thumbs/`) | lado maior ≤ 900 px | q72 | ~4,4 MB |

**763 MB → 24 MB (−97 %)**, 94 imagens. O vídeo conceito vai à parte: 536 MB em
4K viram 41 MB em 1080p (`assets/video/teaser-aflora.mp4`, fora do git).

Para regerar (precisa de `ffmpeg` no PATH):

```powershell
./build_assets.ps1           # só o que falta
./build_assets.ps1 -Force    # tudo
./build_assets.ps1 -Brand    # inclui logo/grafismos/bg
./build_assets.ps1 -Fachada  # inclui os assets da fachada interativa
```

O de-para render → caminho final está em **`assets-map.tsv`** (TAB entre as colunas).
Para acrescentar imagens: jogue o arquivo em `_originais/`, adicione a linha no TSV,
rode o script e registre o item em `GALLERY_CONFIG.items`.

---

## Categorias da galeria

### Modo `imagens`

| Categoria | Label | Sub-categorias |
|-----------|-------|----------------|
| `fachada` | Fachada | — |
| `aereas` | Aéreas | — |
| `areas-comuns` | Áreas Comuns | Convívio · Lazer & Piscina · Bem-Estar · Kids · Serviços |
| `decorados` | Decorados | 56,70 · 58,33 · 59,56 · 75,80 · 119,05 · 122,89 m² |

> As áreas comuns ficam todas na mesma pasta; o agrupamento vem do campo
> `subCategory` de cada item em `GALLERY_CONFIG`.

### Modo `plantas`

Quatro cards de abas (`type: 'cobertura-plan'`), um por grupo. No modo `plantas`, o
filtro principal são as `subs` da categoria:

| Sub | Card | Abas |
|-----|------|------|
| `pl-aptos` | Apartamentos | 56,70 · 58,33 · 59,56 · 75,80 (+ decorado) · 114,68 · 119,05 · 122,89 (+ decorado) m² |
| `pl-gardens` | Gardens | 80,73 · 90,25 · 90,43 · 94,67 · 111,92 · 183,18 m² |
| `pl-comuns` | Térreo, Praça e Rooftop | Térreo · Praça 23º andar · Lazer no Rooftop |
| `pl-garagem` | Subsolos e Garagens | Subsolo 01-02 · Garagem 01-03 |

A legenda de cada aba (tipologia, finais e número de unidades) vem da tabela enviada
pela incorporadora em 18.11.2026.

---

## Plantas

As plantas chegam em dois formatos, e o build trata cada um de um jeito.

**Apartamentos, gardens, térreo, praça e rooftop** (entrega de 18.11): são PNGs com
**transparência** em volta do desenho, cada um num tamanho. O build acha a caixa dos
pixels não transparentes (`alphaextract,bbox`), recorta nela, deixa 4 % de margem e
pinta o transparente com o papel das plantas (`#FBFAF6`, o `--plan-paper` do
`index.html`). Sem isso o lightbox, que é escuro, mostraria o desenho sobre preto.
Não há números para medir; ver `Get-CutoutFilter` no `build_assets.ps1`.

**Subsolos e garagens** vêm em **letterbox sobre fundo preto** num quadro de
2500 × 1406, e cada uma ocupa uma área diferente dele. Recortar cada uma na própria
caixa faria o desenho pular ao trocar de aba. Então o build recorta cada planta na
sua caixa e a recoloca, na mesma posição relativa, numa **tela comum pintada de
branco** (2332 × 1112, origem (97, 147) no quadro).

As caixas de cada arquivo estão em `$PlanBox` (`build_assets.ps1`), já com 2 px de
folga para dentro, porque a transição da tarja para o desenho é antialiasada e
viraria um fio escuro na borda. **Se a produção reenviar essas plantas com outro
enquadramento, meça de novo antes de rodar o build.**

### Gardens: número do desenho × final

Os desenhos dos gardens trazem `GARDEN 01..08`, que **não** é o final da unidade.
Conferido pelo layout contra as plantas tipo, o `GARDEN 0N` é o **final N+1**
(`GARDEN 08` = final 1). Os pares espelhados com a mesma área (finais 1-2 e 5-6)
mostram uma planta só:

| Aba | Final | Arquivo |
|-----|-------|---------|
| 80,73 m² | 7 | `PLANTA_GARDEN_06` |
| 90,25 m² | 4 | `PLANTA_GARDEN_03` |
| 90,43 m² | 3 | `PLANTA_GARDEN_02` |
| 94,67 m² | 8 | `PLANTA_GARDEN_07` |
| 111,92 m² | 5 e 6 | `PLANTA_GARDEN_04` |
| 183,18 m² | 1 e 2 | `PLANTA_GARDEN_08` |

---

## Fachada Interativa

Tela auto-suficiente que apresenta a torre e permite abrir a vista 360° de um
pavimento. Passar o mouse numa faixa faz cross-fade da torre sólida para a versão
com aquela faixa em **lâmina de vidro**; o clique trava a faixa e a **peça desliza
para fora**, para o vão do quadro.

### Assets — `assets/fachada-interativa-assets/` (WebP, quadro 1914 × 2500)

| Arquivo | Papel |
|---------|-------|
| `fachada-padrao.webp` | torre sólida — estado de repouso |
| `{4-11,12-17,18-23,24-29}-selected.webp` | torre com a faixa em vidro (camadas de cross-fade) |
| `partes-separadas/{…}.webp` | recorte isolado de cada faixa — a peça que desliza |

> **A torre ocupa a metade DIREITA do quadro**; a metade esquerda é o vão para onde
> a peça desliza. O render da base vem só com a torre (957 px), então o build a
> preenche à esquerda para todas as camadas compartilharem o mesmo canvas — é isso
> que mantém tudo em registro. **16 MB de PNG → 1,8 MB em WebP.**

A posição de cada peça (`.fi-band-img[data-band]` no CSS) foi calibrada por
*template matching* contra a `fachada-padrao` e conferida sobrepondo a peça à sua
camada `-selected` (a peça tem de tapar exatamente a lâmina de vidro):

| Faixa | left | top | width |
|-------|------|-----|-------|
| `b24-29` | 60,55 % | 0,00 % | 29,83 % |
| `b18-23` | 60,50 % | 20,04 % | 29,89 % |
| `b12-17` | 59,51 % | 39,56 % | 31,03 % |
| `b4-11` | 50,00 % | 58,56 % | 50,00 % |

### Faixas e panoramas

Faixas, de baixo para cima: **4-11 · 12-17 · 18-23 · 24-29**. O tour tem panorama
só para **parte** dos pavimentos (a tabela entregue pela produção), então cada faixa
lista apenas os que existem:

| Setor | Pavimentos com vista 360° (idx diurno) |
|-------|----------------------------------------|
| **D** · 24º ao 29º | 29º=6 · 28º=9 · 27º=12 · 26º=15 · 25º=18 · 24º=21 |
| **C** · 18º ao 23º | 23º=24 · 22º=27 · 21º=30 · 20º=33 · 18º=36 |
| **B** · 12º ao 17º | 17º=39 · 16º=42 · 13º=45 · 12º=48 |
| **A** · 4º ao 11º | 11º=51 · 8º=54 · 7º=57 · 5º=60 · 4º=63 |

Sem panorama: 19º, 14º, 15º, 9º, 10º, 6º — simplesmente não aparecem na lista.

Os índices **não são digitados um a um**: vêm de `CENAS` (a tabela pavimento → altura,
na ordem do tour) com `IDX_BASE` e passo de 3. A altura de cada pavimento aparece no
chip, abaixo do número. Trocar `IDX_BASE` desloca tudo junto.

> **Vista Geral (120 m) = `LOC_IDX`**, destino do botão "Conheça a localização".

### Período do dia

Como no projeto anterior, cada cena existe em **trinca consecutiva** (diurno ·
entardecer · noturno). A fachada manda sempre o índice **diurno** e o `inject.js`
soma o período em `_goToPanorama`. Para conferir/forçar, use `AfloraPeriodo()` —
detalhes no bloco 4 do `3dvista-snippets.md`.

### Responsividade

- **Desktop** — hover faz o cross-fade; o clique trava e a peça desliza para o vão
  **à esquerda**, assentando depois da régua de pavimentos. O painel lateral lista
  as vistas 360°.
- **Mobile (≤ 820 px)** — fachada em tela cheia, toque direto nas regiões da torre
  e um **bottom-sheet** com os pavimentos. O vão fica fora da tela, então a peça
  **levanta no lugar** em vez de deslizar, e a torre sobe (`panTower`) para a faixa
  escolhida não ficar atrás do popup.

---

## Marca

`assets/brand/` — os GIFs entregues vêm com **fundo branco**; o build aplica
`lumakey` (e não `colorkey`, que escurece o sálvia) para transformar o branco em
transparência preservando o antialias dos traços.

| Arquivo | Papel |
|---------|-------|
| `bg.webp` | fundo verde texturizado (1920 × 1080), `cover` na tela |
| `logo-animada.webp` | logo que se escreve — **`loop 1`**: toca uma vez e congela no quadro final |
| `logo.webp` | último quadro, estático — entra em `prefers-reduced-motion: reduce` |
| `graf-superior-esquerdo.webp` | grafismo do canto **superior esquerdo**, `loop 0` |
| `graf-inferior-direito.webp` | grafismo do canto **inferior direito**, `loop 0` |

Os grafismos são `position: fixed` colados nas bordas e `pointer-events: none` —
decorativos, nunca capturam clique. O empilhamento da tela é **fundo → grafismos
(`z-index: 1`) → conteúdo (`#g-root`, `z-index: 2`)**: por isso o `background` mora
no `body` e o `#g-root` fica transparente; se o root tivesse fundo próprio, ele
taparia os grafismos. O cabeçalho tem folga à esquerda (`clamp(92px, 10vw, 168px)`)
para o logo não encostar no grafismo do canto.

> O logo animado **precisa** de `loop 1`: a animação escreve as letras a partir do
> nada, então em loop infinito ele apagaria e reescreveria para sempre no cabeçalho.

---

## Cores e tipografia

**Tipografia: Effra Trial**, em todos os papéis (UI e títulos). O arquivo é o
**variável** (`assets/fonts/effra-trial-variable.ttf`, eixo `wght` 100–900) — um
download de 475 KB cobre todos os pesos, e o `@font-face` tenta `local()` antes,
então quem já tem a fonte instalada não baixa nada. Os três HTML não dependem mais
do Google Fonts.

> ⚠️ **Licença.** É a versão *Trial* da Effra. Licenças de avaliação normalmente
> **não** cobrem uso em produção nem incorporação em site — a fonte está
> auto-hospedada num bucket público. Antes de divulgar o tour, troque pelo arquivo
> web da licença comercial (basta substituir o `.ttf` em `assets/fonts/`, o nome
> da família no CSS continua o mesmo).

| Token CSS | Valor | Papel |
|-----------|-------|-------|
| `--bg` | `#212D25` | verde profundo — cor primária |
| `--bg-2` / `--dark-bg` | `#1A231D` / `#161E18` | palco do lightbox |
| `--surface` / `--surface-2` | `#2B382F` / `#35443A` | card (skeleton) / hover |
| `--dark` (foreground) | `#EFEEE6` | texto sobre o verde |
| `--accent` | `#999783` | sálvia — cor secundária / estado ativo |
| `--accent-ink` | `#1A231D` | texto sobre o sálvia |
| `--plan-paper` / `--plan-ink` | `#FBFAF6` / `#212D25` | papel e tinta dos cards de planta |
| `--font-sans` / `--font-serif` | `Effra Trial` | os dois tokens apontam para a mesma família |

> Cards de plantas mantêm **fundo claro** (o desenho precisa), com texto verde.

---

## Deploy AWS S3

> Requer **AWS CLI** + `aws configure` (região `sa-east-1`).

```powershell
./deploy.ps1               # sync completo (sem o vídeo) + cache-control
./deploy.ps1 -QuickHtml    # atualiza só index.html e inject.js (rápido)
./deploy.ps1 -WithVideo    # inclui o teaser — necessário na 1ª vez / ao trocá-lo
```

Ficam fora do sync padrão: `_originais/` e `assets/video/` (os `--exclude` também os
protegem do `--delete`).

> **`--cache-control "no-cache,no-store,must-revalidate"`** no HTML/JS — garante que o
> 3DVista nunca sirva uma versão cacheada da galeria ou do script.

---

## Integração 3DVista

### Passo 1 — Loader (JavaScript global do projeto)

```js
(function(){
  var s = document.createElement('script');
  s.src = 'https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/inject.js?v=' + Date.now();
  document.head.appendChild(s);
})();
```

> **`?v=` + `Date.now()`** — cache-busting: força o browser a baixar sempre a versão
> mais recente do script.

### Passo 2 — Acionar nos hotspots/botões

```js
GaleriaImagens(1);      // abre galeria de imagens   · GaleriaImagens(0) fecha
GaleriaPlantas(1);      // abre galeria de plantas    · GaleriaPlantas(0) fecha
AbrirGaleriaVideos(1);  // abre o vídeo teaser         · AbrirGaleriaVideos(0) fecha
AbrirFachada(this);     // abre a fachada interativa   · AbrirFachada(0) fecha
```

Trechos prontos para colar em `3dvista-snippets.md`.

### Comunicação com o tour (`postMessage`)

| Mensagem | Efeito no `inject.js` |
|----------|-----------------------|
| `{ action:'goToPanorama', mediaIndex:N }` | `setMediaByIndex(N)` + `toggleAny(hide/show)` + fecha a fachada |
| `{ action:'closeGallery' }` | Fecha o overlay |

---

## Pendências

- **Índices dos panoramas** — o mapa de `IDX_BASE`/`CENAS` em
  `fachada-interativa.html` assume a mesma estrutura do projeto anterior
  (0-2 backgrounds · 3-5 Vista Geral · daí em diante passo de 3). **Confirme no
  tour** com o bloco 5 do `3dvista-snippets.md` antes de publicar; se a lista não
  tiver os backgrounds, basta `IDX_BASE = 0`.
- **Licença da Effra Trial** — trocar pelo arquivo web da licença comercial antes
  de divulgar o tour (ver *Cores e tipografia*).

