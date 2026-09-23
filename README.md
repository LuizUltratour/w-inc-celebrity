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
| Script  | `https://skylineip.s3.sa-east-1.amazonaws.com/Tour+Virtual/up-inc/aflora-marista/ferramentas/inject.js` |

**S3 path:** `s3://skylineip/Tour Virtual/up-inc/aflora-marista/ferramentas/`

> A fachada interativa ainda **não** está publicada — ver *Pendências*.

---

## Estrutura de arquivos

```
ferramentas/  (up-inc / aflora-marista)
├── index.html              ← galeria de imagens + plantas (auto-suficiente)
├── video-gallery.html      ← player do vídeo teaser
├── fachada-interativa.html ← a remontar (fora do deploy — ver Pendências)
├── inject.js               ← loader leve para injeção no 3DVista
├── deploy.ps1              ← deploy para o S3 (Windows)
├── build_assets.ps1        ← regera assets/ a partir de _originais/ (ffmpeg)
├── assets-map.tsv          ← render original → caminho final (fonte do build)
└── assets/
    ├── brand/               ← bg, logo animada (+ fallback estático), grafismos
    ├── fachada/             ← torre (05) + acessos (02)
    ├── aereas/              ← vistas de drone (02)
    ├── areas-comuns/        ← 34 ambientes (categorizados no index.html)
    ├── decorados/
    │   ├── 57m2/  59m2/  60m2/  75m2/  122m2/
    │   └── 116m2-op1/  116m2-op2/    ← duas opções de decoração do mesmo 116 m²
    ├── plantas/             ← 4 pavimentos humanizados, em registro
    ├── fachada-interativa-assets/   ← do projeto anterior, a substituir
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
| Lightbox | lado maior ≤ 2600 px | q80 | ~36 MB |
| Grade (`thumbs/`) | lado maior ≤ 900 px | q72 | ~4,8 MB |

**1,4 GB → 44 MB (−97 %)**, 100 imagens. Para regerar (precisa de `ffmpeg` no PATH):

```powershell
./build_assets.ps1           # só o que falta
./build_assets.ps1 -Force    # tudo
./build_assets.ps1 -Brand    # inclui logo/grafismos/bg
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
| `decorados` | Decorados | 57 · 59 · 60 · 75 · 116 · 122 m² |

> As áreas comuns ficam todas na mesma pasta; o agrupamento vem do campo
> `subCategory` de cada item em `GALLERY_CONFIG`. As duas opções de decoração do
> 116 m² moram em pastas separadas mas caem no mesmo filtro, distinguidas pelo
> `subtitle` (`116 m² · Opção 01` / `Opção 02`).

### Modo `plantas`

Um único card de abas (`type: 'cobertura-plan'`) com os quatro pavimentos
humanizados. No modo `plantas` o filtro principal são as `subs` da categoria.

---

## Sobreposição de plantas

Os quatro pavimentos saem do **mesmo enquadramento** do render (7500 × 4218) e são
recortados no build com o **mesmo retângulo** (`crop=6846:2932:327:643`). Por isso
ficam em registro perfeito e podem ser empilhados.

O botão **“Sobrepor pavimentos”** (rodapé do card) abre o comparador no lightbox:

| Controle | O que faz |
|----------|-----------|
| **Planta base** / **Sobreposta** | escolhe quais dois pavimentos comparar |
| **Transparência** | a sobreposta ganha opacidade de 0 a 100 % (0 % = só a base, 100 % = só a sobreposta) |
| **Cortina** | divisor arrastável: base à esquerda, sobreposta à direita |
| **Alternar** | inverte as duas — é o “pisca” que revela as diferenças |
| Roda do mouse / duplo clique | zoom; arrastar dá pan quando ampliado |
| `espaço` · `←` `→` · `Esc` | alternar · mover o controle · fechar |

Habilitado por item: `overlay: true` + `overlayLabel` no `GALLERY_CONFIG`. Funciona com
qualquer quantidade de `floors` ≥ 2, **desde que estejam no mesmo enquadramento** —
recortes diferentes desalinham a sobreposição.

### Nomenclatura dos pavimentos

Os arquivos vieram como `PH_TIPO 01..04`, sem legenda de pavimento. Os rótulos atuais
descrevem o que o desenho mostra:

| Aba | O que o desenho traz |
|-----|----------------------|
| Pavimento 01 | unidades garden com piscina privativa (`GARDEN 03`–`08`) |
| Pavimento 02 | unidades com balcão (`BALCÃO / L.T.`) |
| Pavimento 03 | unidades ampliadas com varanda e escada de U.H. |
| Pavimento 04 | metade com balcão, metade com varanda |

> **Confirmar com a incorporadora** a numeração real dos pavimentos e trocar os
> `label`/`note` em `GALLERY_CONFIG` se houver nomenclatura oficial.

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

Os grafismos são `position: fixed` colados nas bordas, `pointer-events: none` e
`z-index: 40` — decorativos, nunca capturam clique. O cabeçalho tem folga à esquerda
(`clamp(92px, 10vw, 168px)`) para o logo não passar por baixo do grafismo.

> O logo animado **precisa** de `loop 1`: a animação escreve as letras a partir do
> nada, então em loop infinito ele apagaria e reescreveria para sempre no cabeçalho.

---

## Cores e tipografia

| Token CSS | Valor | Papel |
|-----------|-------|-------|
| `--bg` | `#212D25` | verde profundo — cor primária |
| `--bg-2` / `--dark-bg` | `#1A231D` / `#161E18` | palco do lightbox |
| `--surface` / `--surface-2` | `#2B382F` / `#35443A` | card (skeleton) / hover |
| `--dark` (foreground) | `#EFEEE6` | texto sobre o verde |
| `--accent` | `#999783` | sálvia — cor secundária / estado ativo |
| `--accent-ink` | `#1A231D` | texto sobre o sálvia |
| `--plan-paper` / `--plan-ink` | `#FBFAF6` / `#212D25` | papel e tinta dos cards de planta |
| Fonte títulos | Cormorant Garamond | — |
| Fonte UI | Inter | — |

> Cards de plantas mantêm **fundo claro** (o desenho precisa), com texto verde.

---

## Deploy AWS S3

> Requer **AWS CLI** + `aws configure` (região `sa-east-1`).

```powershell
./deploy.ps1               # sync completo (sem vídeo e sem fachada) + cache-control
./deploy.ps1 -QuickHtml    # atualiza só index.html e inject.js (rápido)
./deploy.ps1 -WithVideo    # inclui o teaser — necessário na 1ª vez / ao trocá-lo
./deploy.ps1 -WithFachada  # inclui a fachada interativa (só quando remontada)
```

Ficam fora do sync padrão: `_originais/`, `assets/video/`, `fachada-interativa.html`
e `assets/fachada-interativa-assets/` (os `--exclude` também os protegem do `--delete`).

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
```

Trechos prontos para colar em `3dvista-snippets.md`.

### Comunicação com o tour (`postMessage`)

| Mensagem | Efeito no `inject.js` |
|----------|-----------------------|
| `{ action:'goToPanorama', mediaIndex:N }` | `setMediaByIndex(N)` + `toggleAny(hide/show)` + fecha a fachada |
| `{ action:'closeGallery' }` | Fecha o overlay |

---

## Pendências

- **Fachada interativa** — `fachada-interativa.html` e
  `assets/fachada-interativa-assets/` ainda são do projeto anterior (outra torre,
  outro mapa de pavimentos). Estão **fora do deploy** até serem remontados com os
  recortes do Aflora. As funções `AfloraPeriodo()` / `AfloraDebug()` no `inject.js`
  já foram renomeadas, mas o deslocamento de período assume o tour montado em trincas
  (diurno · entardecer · noturno) — **conferir o mapa de índices do tour do Aflora**
  (bloco 5 do `3dvista-snippets.md`) antes de usar.
- **`assets/video/`** — o teaser ainda não foi entregue. `video-gallery.html` aponta
  para `assets/video/teaser-aflora.mp4`; suba o arquivo com esse nome e rode
  `./deploy.ps1 -WithVideo`.
- **Nomenclatura dos pavimentos** — confirmar com a incorporadora (ver acima).
