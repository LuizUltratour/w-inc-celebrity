# Galeria — W Celebrity

Galeria de imagens/plantas/vídeo + fachada interativa para injeção via script no 3DVista,
hospedada no AWS S3.

**Empreendimento:** W Celebrity · **Incorporadora:** W Inc
**Tema:** grafite quente + bronze (`#100E0C` / `#C4A076`) · Cormorant Garamond + Jost

- **GitHub:** https://github.com/LuizUltratour/w-inc-celebrity.git
- **S3:** `s3://skylineip/Tour Virtual/w-inc/celebrity/ferramentas/`

---

## URLs de produção

Base: `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/w-inc/celebrity/ferramentas/`

| Arquivo | Caminho |
|---------|---------|
| Galeria | `index.html` (`?mode=imagens` · `?mode=plantas`) |
| Vídeo   | `video-gallery.html` |
| Fachada Interativa | `fachada-interativa.html` |
| Script  | `inject.js` |

---

## Estrutura de arquivos

```
ferramentas/
├── index.html              ← galeria (Cinema · Mosaico · Plantas), auto-suficiente
├── video-gallery.html      ← player do filme
├── fachada-interativa.html ← torre por faixa de pavimentos (aguarda novos assets)
├── inject.js               ← loader leve para injeção no 3DVista
├── deploy.ps1              ← deploy para o S3 (Windows)
├── build_assets.ps1        ← regera assets/ a partir de _originais/ (ffmpeg)
├── assets-map.tsv          ← render original → caminho final (fonte do build)
└── assets/
    ├── brand/              ← logo.png (medalhão W) e bg.webp (render da marca)
    ├── fonts/              ← Cormorant Garamond (+ itálico) e Jost, auto-hospedadas
    ├── fachada/            ← fachada (2), aéreas (2), acessos (3)
    ├── areas-comuns/       ← 30 ambientes
    ├── decorados/          ← 6 imagens dos apartamentos
    ├── plantas/            ← 7 plantas humanizadas
    ├── fachada-interativa-assets/
    ├── video/              ← filme (gitignored; sobe ao S3 com -WithVideo)
    └── thumbs/             ← espelha a árvore acima, 900 px
```

> Nomes **minúsculos, sem espaços e sem acentos** (o S3 é case-sensitive).

---

## Assets — dos renders ao WebP

Os renders entregues (JPG/PNG de até 6000 px, ~340 MB) ficam em `_originais/`, **fora do
git**. A galeria consome WebP: lightbox ≤ 2600 px (q80) e miniaturas ≤ 900 px (q72) —
**51 imagens em ~19 MB**.

```powershell
./build_assets.ps1           # só o que falta
./build_assets.ps1 -Force    # tudo
./build_assets.ps1 -Brand    # inclui brand/bg.webp
```

O de-para render → caminho final está em **`assets-map.tsv`** (TAB entre as colunas, origem
relativa a `_originais/`). Para acrescentar uma imagem: jogue o arquivo em `_originais/`,
adicione a linha no TSV, rode o script e registre o item em `GALLERY_CONFIG.items`
(helpers `I(...)` e `P(...)` no `index.html`).

---

## Layout da galeria

Trilho lateral numerado (categorias) + palco. No celular o trilho vira barra superior.

| Vista | Para quê |
|-------|----------|
| **Cinema** | Palco grande com legenda, contador e fita de miniaturas; Ken Burns e crossfade; setas/teclado/deslize |
| **Mosaico** | Composição editorial em blocos (destaque + dois menores, alternando o lado) |
| **Plantas** | Prancheta clara com a planta + lista lateral dos pavimentos |

Clique em qualquer imagem abre o lightbox (zoom até 5×, arrastar, pinça, setas, `Esc`).

### Categorias

| Categoria | Conteúdo |
|-----------|----------|
| Fachada | Fachada diurna/noturna, aéreas, acessos |
| Lazer | Piscina, grill, bar molhado, piscina rooftop, quadra |
| Bem-Estar | Academia, yoga, pilates, SPA |
| Convívio | Hall, convivência, gourmet, salão de festas, coworking |
| Kids & Pet | Aqua kids, brinquedoteca, playground, pet care, pet place |
| Serviços | Market, delivery, bicicletário, garagem |
| Apartamentos | Decorados (tipo padrão e tipo 02) |
| Plantas | Apartamentos (3) · Pavimentos (térreo, lazer 1, lazer 2, tipo) |

---

## Fachada Interativa

> ⚠️ **Aguardando os novos assets do W Celebrity** — o HTML e as faixas abaixo ainda são do projeto anterior.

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

Cada cena existe em **trinca consecutiva** (diurno ·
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
## Deploy AWS S3

> Requer **AWS CLI** + `aws configure` (região `sa-east-1`).

```powershell
./deploy.ps1               # sync completo (sem o vídeo) + cache-control
./deploy.ps1 -QuickHtml    # atualiza só index.html e inject.js (rápido)
./deploy.ps1 -WithVideo    # inclui o filme (assets/video/teaser-celebrity.mp4)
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
  s.src = 'https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/w-inc/celebrity/ferramentas/inject.js?v=' + Date.now();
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

---

## Pendências

- **Fachada interativa** — aguardando os novos assets; `fachada-interativa.html` ainda
  usa logo, grafismos e fonte do projeto anterior.
- **Índices dos panoramas** — o mapa de `IDX_BASE`/`CENAS` em `fachada-interativa.html`
  assume a estrutura do projeto anterior (0-2 backgrounds · 3-5 Vista Geral · daí em
  diante passo de 3). **Confirme no tour** com o bloco 5 do `3dvista-snippets.md` antes
  de publicar; se a lista não tiver os backgrounds, basta `IDX_BASE = 0`.
- **Filme** — falta `assets/video/teaser-celebrity.mp4` (nome esperado por `video-gallery.html`).
- As funções de período no `inject.js` ainda se chamam `AfloraPeriodo` / `AFLORA_PERIODO`.
