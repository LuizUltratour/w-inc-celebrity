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

## Deploy

```powershell
./deploy.ps1             # sync completo
./deploy.ps1 -QuickHtml  # só index.html e inject.js
./deploy.ps1 -WithVideo  # inclui o filme (assets/video/teaser-celebrity.mp4)
```

Requer AWS CLI configurado (região `sa-east-1`).
