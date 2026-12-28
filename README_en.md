# Z-ImLang

> **Development philosophy: human-centered, AI-assisted.** All of Lao Zhang's projects follow this principle: without AI, people can still competently take over and continue the existing development. A repository's source code, documentation and standard engineering workflow are enough to carry on independently of AI; AI is a force that accelerates development, not a barrier to taking over a project.

**Z-ImLang is a pure Object Pascal image generation language**: plain one-line strings in the command line or a script file produce promo cards, card packs, posters, infographics and fused collages. It sits on the Z rendering stack (DrawEngine / MemoryRaster / Agg) and packages layout, palettes and drawing work behind a small text language, a modular core library, a human-facing graphical workbench and a native MCP server for AI clients.

- Repository: <https://gitee.com/passbyyou888/Z-ImLang> · <https://github.com/PassByYou888/Z-ImLang>
- Chinese main document: [`README.md`](README.md); machine-readable summary: [`llms.txt`](llms.txt)
- Language reference: [`docs/LANGUAGE_REFERENCE.md`](docs/LANGUAGE_REFERENCE.md); API: [`docs/API.md`](docs/API.md)
- MCP API: [`docs/MCP_API.md`](docs/MCP_API.md); MCP product design & review: [`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md); Z-AgentHub integration: [`integrations/z-agenthub/`](integrations/z-agenthub/)
- License: GPL-3.0-or-later (third-party components: [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) and [`LICENSES/`](LICENSES/))

---

## What this is

Z-ImLang is the procedural image language branch of the Z graphics stack. It targets the boring, repetitive part of visual work: the same card layout needs new copy, new theme, new output, hundreds of times. The language turns that into statements:

- **One-line cards**: `card style=hero title="..." subtitle="..." theme=ocean out="hero.png"`
- **109 built-in card styles (text / photo / layer / data / HD / portrait / skin)**: the classic 29, 40 v1.5 styles and 40 v1.8 styles (data-* 10, hd-* 8, wide-* 8, story-* 8, skin-* 6); run `--list-styles` for the full list
- **136 built-in palettes**: the original 64, plus 24 HD/premium themes, 24 ordinary/office-report themes (v1.12) and 24 industry themes (v1.13: healthcare, finance, education, manufacturing, agriculture, restaurant, logistics, retail, government, legal, energy, automotive and more); run `--list-palettes` for the full list
- **2225 scene templates (61 curated presets + 420 industry templates + 1744 full-size style presets)**: covers 70 industry verticals (healthcare, finance, education, manufacturing, agriculture, restaurant, retail, logistics, ...) plus data dashboards, weekly reports, rankings, slides, portrait social covers, squares, OG covers and skin posters. One line `card template=ind-healthcare-slide ...` or `card template=tpl-hero-classic ...` applies the base style, default size and palette; run `--list-templates` for all 2225 and `--list-industries` for the 70 industry verticals and keywords
- **Palette list (legacy)**:  dark, ocean, sunset, forest, candy, mono, gold, cyber, pastel, crimson, mint, ink, sand, lavender, plum plus aurora, synthwave, nebula, hologram, blueprint, obsidian, dusk, dawn and more; run `--list-palettes` for the full list
- **Card packs**: a `pack` block with `item` lines emits a numbered set of cards and inherits theme, author, tag and size
- **Multi-image fusion**: `fuse` offers six layouts (grid / row / column / hero / mosaic / overlay) to combine existing pictures or freshly rendered cards; overlay supports mixed blending
- **Drawing primitives**: canvas, rect / roundrect, ellipse / circle, line, polyline / polygon, star, image / photo, text, para, pill, vignette, noise, blur, stripes, grid, dots, rings, fade
- **Graph language primitives (v1.14.0)**: `diagram` flowcharts / structure / architecture / logic / business / economic / org-tree / swimlane (12 node shapes, straight/ortho edges, solid/dashed/dotted, single/double arrowheads, edge labels, automatic layered layout with back-edge routing); `blueprint` floor plans (rooms, walls, doors with swing arcs, windows, dimensions, grid and scale bar); `kline` stock candlestick charts (OHLCV, volume, MA5/10/20, price/date axes); `chart` statistical charts (line / area / bar / stacked / hbar / pie / donut / radar / scatter), all honoring themes, titles and fonts
- **Script features**: variables `let / var / set`, `$name` / `${name|default}` interpolation, `include` fragments, `theme`, `echo`, `end`
- **Image compositing**: cover / contain / stretch fit, rounded corners, circular avatars, shadow, opacity, grayscale, tint, focus point and sixteen blend modes
- **Multi-format export**: `export` / `exportall` / `save` write PNG, PNG24, WebP (lossless/lossy), JPG, BMP (32/24-bit), GIF and TGA (9 formats) with quality and matte colour controls
- **Alpha channel**: `canvas ... bg=transparent`, RGBA colours, alpha-preserving fusion and transparent card backgrounds for game UI, icons and stickers
- **Human workbench (Z.ImLang Studio 1.14.0)**: a dark professional IDE drawn entirely with Z.DrawEngine: example library (35 examples including 10 v1.14 graph examples), 11 embedded tutorials (including Graph Language), a dual style/template library (109 real style thumbnails + a scrollable list of all 2225 template presets with 8 category filters including HD/portrait aggregates and a template parameter form that inserts `card template=...`), syntax-highlighted editor with 60 keywords (diagram / blueprint / kline / chart and more), live preview with rulers/grid/alpha checkerboard, 4 layouts and a detachable preview window, a 9-format export matrix, quality slider and an HSV/alpha color picker; integrated **Z-FontStudio** font library and one-click generation, with automatic `<project>.fonts/` packaging on save so projects render cross-platform; top-bar **Auto Match / SD Image / AI Compose** dialogs: Auto Match reads folders, files or pasted text, profiles the data, ranks all 2225 templates after detecting the industry, fills slots and emits a portable `.ims` script plus preview; one script works across Studio, CLI, API and MCP
- **Embedded MCP in the GUI binary**: the normal Studio launch automatically exposes the built-in Streamable HTTP MCP server at `127.0.0.1:19892/mcp` (green status-bar pill toggles it); the same exe also runs headless as `--mcp` (stdio) or `--mcp-http`; the standalone `imlang-mcp.exe` exposes the same 16 tools (including `imlang_auto_compose`, `imlang_list_industries`, `imlang_sd_status`, `imlang_sd_generate` and `imlang_ai_compose`), 9 export formats and Alpha transparency
- **Bundled Z-AgentHub agent loop**: the installer ships the Z-AgentHub runtime (`agenthub\`) and portable Python (`tools\python\`) and generates `agenthub\z_agenthub.json` pointing at `imlang-mcp.exe --stdio`; a user describes a card in Z-AgentHub, the agent writes Z.ImLang code, and MCP renders the image (offline-capable with any model backend the user configures)

---

## What's new in Z.ImLang 1.14.0 (graph language: flow / architecture / floor plans / candlesticks / charts)

- **`diagram` relation and flow primitive**: `node` supports 12 shapes (box / round / pill / diamond / hex / cylinder / ellipse / circle / parallelogram / document / subroutine / terminator); `edge` supports straight/ortho routing, solid/dashed/dotted styles, single/double arrowheads, labels and node/edge fonts; `type=flow|flowchart|structure|architecture|logic|business|economic|org|tree` selects colour and layout style; automatic layered layout uses DFS back-edge-safe ranking so loops and feedback edges route along side channels with labels, LR falls back to TB when too wide, and `lane` creates swimlane rows.
- **`blueprint` floor plans**: `room` / `wall` / `door` / `window` / `dim` / `dimension` / `text` / `note` with grid, wall thickness, quarter-circle door swing arcs, dimension lines and scale bar; m²/㎡ falls back to 平米 to avoid missing glyphs.
- **`kline` stock candlestick chart**: `data="date,open,high,low,close[,volume];..."` or `datafile=`; draws candles, wicks, volume bars, MA5/10/20, price/date axes and last-price tag, red up / green down, dark and paper themes.
- **`chart` statistical charts**: `type=line|area|bar|stacked|hbar|pie|donut|radar|scatter` plus `linechart` / `barchart` / `piechart` / `areachart` / `radarchart` aliases; multi-series `series="Revenue:120,165,198|Profit:24,38,52"`, labels, custom colours, themes and titles; scatter points separated by `;`.
- **Parser upgrades**: indented continuation lines starting with `key=value` join the previous statement (for long kline `data=` / `ma=` and series); fixed an infinite loop in comma-separated argument parsing.
- **Studio 1.14.0 / examples / docs**: keyword highlighting expanded to 60 keywords; example library has 35 examples (new 26–35 graph examples) and 11 tutorials (new `11_图表语言.txt`); language reference gains section 19, synced to `--cheatsheet`, `--ref` and MCP `imlang_language_reference`.
- **MCP sync**: `imlang_render` description covers diagram / blueprint / kline / chart and continuations; `imlang_capabilities.scene_primitives` adds `diagram/node/edge/lane/blueprint/room/wall/door/window/kline/chart`; service and language versions are `1.14.0`, tool count stays 16.
- **Verification**: all eight Lazarus binaries rebuilt as `1.14.0.0 / 1.14.0`; CLI renders official examples 26–35 into ten reviewed samples (flow, architecture, swimlane, org, economic cycle, floor plan, K-line and basic/advanced/stacked charts) shown in the gallery at the end; `tests/test_templates.lpr`, `tests/test_automatch.lpr` and `scripts/test-mcp.ps1` pass.
- **Release artifact**: `release/Z.ImLang-Workbench-Setup-1.14.0.exe` (44,220,796 bytes, SHA-256 `4ED3E187B6FE05E53D0A32AEAC8E5798C1EFA0BE1673D0D0A75618B9FF10E677`; Studio 1.14.0, CLI, MCP with 16 tools, 109 style thumbnails, 2225 template presets, 136 palettes/themes, 70-industry keyword library, 35 examples, 11 tutorials and all graph examples); installed end-to-end test `scripts/test-installed-flow.py` passes 27/27 (PASS=27 FAIL=0).

## What's new in Z.ImLang 1.13.0 (industry packs: 70 verticals / 420 industry templates / 2225 templates / 136 themes)

- **70 industry keyword packs**: new `Z.ImLang.Industries.pas` covers healthcare, finance/securities, education, manufacturing, agriculture, restaurant, retail, logistics, government, legal, real estate, construction, energy, environment, chemicals, automotive, aviation, travel, hotel, media, gaming, e-commerce, SaaS, AI, security, HR, accounting, insurance, telecom, power, water, mining, metallurgy, textile, food, pharma, tobacco, defense, shipbuilding, railway, port, warehousing, supply chain, marketing, advertising, design, photography, film, music, publishing, research, testing, meteorology, marine, forestry, livestock, fishery, horticulture, sports, fitness, beauty, maternal care, elderly care, pets, wedding, exhibition, recruiting, training and consulting, each with Chinese/English keyword aliases and three recommended themes.
- **420 industry templates**: `scripts/industry_pack.py` emits six content-safe layouts per industry (`ind-<code>-report|slide|square|story|2k|poster`), registered in the unified template registry (2225 = 61 curated + 420 industry + 1744 full-size style presets); every template name is unique.
- **24 industry themes, 136 palettes total**: 24 industry themes are added for healthcare, finance, education, manufacturing, agriculture, restaurant, logistics, retail, government, legal, energy and automotive semantics, bringing the built-in palette count to 136; run `--list-palettes`.
- **Industry-aware Auto Match**: `Z.ImLang.AutoMatch` detects industry verticals from pasted text, data and file names and adds the score via a separate industry accumulator; only when `Score >= 20` and the vertical is not the cross-industry `data` bucket do `ind-*` templates get priority, so single generic keywords cannot steal KPI/dashboard templates and explicit 2K/4K intent still wins. `imlang_auto_compose` now returns `industry_line` and `industries[]` (`code`, `name`, `score`, `matched`).
- **Content-safe industry layouts**: industry templates use six content-safe layouts (dashboard / wide-slide / hd-feature / story-steps / data-report / checklist); `data-dashboard`, `data-report`, `hd-feature` and `story-steps` adapt to the real row count and fall back to metrics so plain text or image-free inputs never show empty placeholders or `Channel N` debug text.
- **CLI / MCP / Studio updates**: CLI adds `--list-industries`; MCP adds a 16th tool `imlang_list_industries` returning `code` / `name` / `keywords` for all 70 verticals; Studio 1.13.0 shows 2225 templates and an industry-aware auto-match dialog with a new headless state `--ui-state=autoindustry`.
- **Verification**: `tests/test_templates.lpr` (2225 templates / 136 palettes), `tests/test_automatch.lpr` (2225 templates / 70 industries / 7 industry auto-match cases), `scripts/test-mcp.ps1` (49 checks) and installed end-to-end `scripts/test-installed-flow.py` (27 checks) pass; all eight Lazarus binaries rebuilt as `1.13.0.0 / 1.13.0`.
- **Release artifact**: `release/Z.ImLang-Workbench-Setup-1.13.0.exe` (44,148,451 bytes, SHA-256 `7B2AEF397DE0B089486110F05F4891BC6754D84EEE44595618423893EECF172D`; bundling Studio 1.13.0, CLI, MCP with 16 tools, 109 style thumbnails, 2225 template presets including 420 industry templates, 136 themes, the 70-industry keyword library, examples and docs).
- **Docs**: full list of 70 industry verticals and 420 industry templates: [`docs/INDUSTRIES.md`](docs/INDUSTRIES.md).

---

## What's new in Z.ImLang 1.12.0 (1805 templates / 112 themes: HD, ordinary and portrait expansion)

- **Template library expanded from 582 to 1805**: the 61 curated scene templates are retained and `scripts/gen_template_registry.py` emits 1744 full-size presets across all 109 styles: multi-theme ordinary (classic / square), HD (720P / 1080P / 2K QHD 2560x1440 / 4K UHD 3840x2160) and portrait (story 1080x1920). A per-category theme cursor rotates palettes evenly and all 1805 template names are unique.
- **Palettes/themes expanded from 64 to 112**: 24 new HD/premium themes (`hdr`, `imax`, `quantum`, `titan`, `chrome`, `cinematic`, `neonwave`, `abyss`, `polar`, ...) and 24 ordinary/office-report themes (`agentblue`, `agentmint`, `agentamber`, `report`, `brief`, `ledger`, `canvas`, `snow`, `linen`, `meadow`, ...). Templates use 75 of them across scenes; the rest remain selectable manually.
- **Auto Match upgraded**: `Z.ImLang.AutoMatch` scores all 1805 templates and adds 2K/4K intent bonuses (`2k/1440/qhd/2.5k`, `4k/2160/uhd/超清`); plain `1080` intent still prefers 1080P.
- **Studio 1.12.0 HD/portrait template filters**: the template page's HD filter now includes all `hd`/`wide` styles and every landscape template at least 1280x720 (including 2K/4K); Portrait includes `story` styles and every preset with `H > W`. New headless states `--ui-state=templatehd` and `--ui-state=templatestory`.
- **Verification**: 19 checks in `tests/test_templates.lpr`, 15 in `tests/test_automatch.lpr` and 46 in `scripts/test-mcp.ps1` pass; all eight Lazarus binaries rebuilt as `1.12.0.0 / 1.12.0`; `--list-templates` prints 1805 lines.
- **Release artifact**: `release/Z.ImLang-Workbench-Setup-1.12.0.exe` (44,090,258 bytes, SHA-256 `2EC0A869E976F798A51FDE64F9E59514A2D1CB359DE56198F9D01A81508B095B`; bundling Studio, CLI, MCP, 109 style thumbnails, 1805 template presets, 112 themes, examples and docs).

## What's new in Z.ImLang 1.11.0 (template library expanded to 582: 61 curated presets + 521 full-size style presets)

- **582 templates across all 109 styles and 25 themes**: the 61 curated presets are kept in `src/Z.ImLang.Catalog.Registry.Curated.inc`; `scripts/gen_template_registry.py` parses every style in `src/Z.ImLang.Catalog.pas` and emits classic / 1080 / 720 / square / story presets (skipping sizes that duplicate a style's default), cycling palettes by category and writing `src/Z.ImLang.Catalog.Registry.inc`.
- **Auto Match at scale**: `Z.ImLang.AutoMatch` adds generic keyword boosts (people/team/resume, pricing/promo, quote, list/steps/timeline, code/terminal, announcement/update, photo editorial, collage) and de-duplicates candidates by base style after sorting so Top 3 are not filled by size variants of one style.
- **Studio 1.11.0 dual library**: a `样式 109 / 模板 582` tab switch in the left panel; the template page filters by the 8 categories, scrolls through all presets (name, scene, base style, size, recommended theme), and opens a template parameter form that generates and inserts `card template=...`; the Auto Match dialog and status text derive the template count dynamically.
- **Rendering fixes**: fixed `ImgFx` base values that turned photos into grayscale, the `hero` pill `out` alias bug and long-title/number overlap, and the collage header overlapping images; six preset renders (hero, photo-left, collage-square, data-dashboard, story-cover, skin-cinema) verified with real photos.
- **Verification**: `tests/test_automatch.lpr` 15 checks, `tests/test_templates.lpr` 16 checks, `scripts/test-mcp.ps1` 46 checks pass; all eight Lazarus binaries rebuilt as `1.11.0.0 / 1.11.0`; `--list-templates` prints 582 lines.
- **Release artifact**: `release/Z.ImLang-Workbench-Setup-1.11.0.exe` (44,007,502 bytes, SHA-256 `D9CF6976C4CFC8B57536AAA4F62EE9B2ACB8EB32812777F28C985F5218768464`); the installed end-to-end test `scripts/test-installed-flow.py` passes 27 checks (including `imlang_list_templates returns 582 templates`).

---

## What's new in Z.ImLang 1.10.0 (Auto Match mode: data → template → script → preview)

- **Auto Match core (`src/Z.ImLang.AutoMatch.pas`)**: accepts a data folder, a single file, inline text, images, Markdown / TXT / CSV / TSV / JSON; recursively scans and profiles the input (title, subtitle, tags, body, list items, metrics, table rows, image count and roles) and scores all 1805 templates, returning Top 3 candidates with human-readable Chinese reasons.
- **Slot filling and portable projects**: template families (`data-*` / `story-*` / `wide-*` / `compact-*` / skin posters / Full HD showcase) get tailored `title / body / number / image / avatar` fields; selected images are ranked (covers first, avatars/icons demoted), copied into `<script>.assets/` and referenced by relative paths so the whole folder can be moved and re-rendered anywhere.
- **CLI Auto Match**: `imlang-cli --auto <path> [--auto-text "<text>"] [--intent "<intent>"] [--top N] [--name <base>] [--no-render]` prints the profile summary, Top candidates, selected template, generated `.ims` script and rendered image.
- **MCP tool #15 `imlang_auto_compose`**: accepts `data_path` / `text` / `intent` / `top` / `theme` / `output_file` / `script_file` / `render` and returns structured `profile`, `candidates[]`, `selected`, `script_file`, `image_file` and `outputs`; agents can feed a pile of collected materials and get a composed image in one call.
- **Studio 1.10.0 Auto Match dialog**: new top-bar **自动匹配** button; pick a directory, pick a file or paste text, add intent keywords, and get the profile summary plus Top 3 candidates with scores, sizes and Chinese reasons; **插入脚本并渲染** writes the generated script into the editor and renders it. Headless states `--ui-state=auto`, `autorun` and `autoinsert` are available for screenshots and regression.
- **Verification**: `tests/test_automatch.lpr` passes 13 checks; `scripts/test-mcp.ps1` passes 46 checks including `imlang_auto_compose`; CLI smoke covers KPI dashboard, product hero, gallery, pricing and portrait cover scenarios, each hitting the expected template and writing `.ims`, `.png` and `.assets`; Studio screenshots are at the end of this file.
- **Release artifact**: `release/Z.ImLang-Workbench-Setup-1.10.0.exe` (43,972,564 bytes, SHA-256 `5A322C628D67F07BB6226FDB6E6E046B2DE704C8C6461009090ECB54A3000057`); the installed end-to-end test `scripts/test-installed-flow.py` passes 27 checks (CLI, GUI, built-in MCP and the bundled Z-AgentHub agent loop).

---

## What's new in Z.ImLang 1.9.0 (interoperable with zSD Studio and LLMs)

- **zSD Studio (stable-diffusion.cpp) integration**: new language statements `sd_image` / `ai_image` submit diffusion jobs to the local async HTTP API (`http://127.0.0.1:8795`, override with `Z_SD_API_URL`); with `draw=true` (default) the generated image is drawn straight onto the ImLang canvas (`x/y/w/h`, `radius`, `circle`, `opacity`, `fit=cover/contain/stretch`, `blend`, `gray`) and vector text/HUD/shapes/images are layered on top; `draw=false` outputs the raw image and stores its absolute path in `$sd_file`.
- **OpenAI-compatible LLM integration**: new `llm` / `ai_text` (completion into `$ai`) and `llm_script` / `ai_script` (natural language to executed ImLang script); auto-discovers `Z_IMLANG_LLM_URL` or local ports `1234 / 18080 / 19100 / 8080` (`/v1/models`), covering LM Studio, the Z-AgentHub bundled backend and a local Relay; the system prompt embeds ImLang syntax, 109 styles, 112 palettes, 1805 templates and `sd_image` guidance.
- **CLI collaboration switches**: `--sd-status`, `--llm-status`, and `--ai "<request>" [--theme NAME]` (LLM compose → script → render); Windows Unicode command-line arguments are decoded through `CommandLineToArgvW`.
- **14 MCP tools**: `imlang_sd_status`, `imlang_sd_generate` and `imlang_ai_compose` added; `imlang_capabilities` reports `sd_api`, `llm_api` and `ai_chain`; scripts passed to `imlang_render` may use `sd_image` / `llm` / `llm_script` for agent-driven multi-image + captions + connectors + HUD + mixed-font composites.
- **Studio 1.9.0**: top-bar **SD 生图** and **AI 编排** dialogs; SD inserts an `sd_image` statement and renders through zSD; AI Compose asks the LLM for a complete script, replaces the editor content and renders immediately; the dialog shows live zSD / LLM status.
- **Installer and Z-AgentHub**: still bundles Z-AgentHub, portable Python and `tools\zfontstudio-cli.exe` (now Z-FontStudio 1.1.0); `agenthub\workspace\Z-AGENTHUB.md` documents the 14 tools and zSD/LLM workflow, and the template forwards `Z_SD_API_URL` / `Z_IMLANG_LLM_URL` / `Z_IMLANG_LLM_MODEL`.
- **Verified**: on a CUDA-enabled Windows machine with `zSDStudio.exe --api-only --backend=cuda --workers=1 --api-port 8795`, `sd_image` produced a 512×512 sd-turbo image; diffusion background + HUD/text composed at 960×540; `--ai` composed through a local OpenAI-compatible service (`qwen3-vl-4b-instruct`); `scripts/test-mcp.ps1` 45 checks and `scripts/test-installed-flow.py` 27 checks pass.
- **Versions and installer**: all eight binaries rebuilt as `1.9.0.0 / 1.9.0`; `release/Z.ImLang-Workbench-Setup-1.9.0.exe` (43,934,717 B, SHA-256 `1F474B9CFEBBC9CD0087D65729E30DB7DE42AE64F292208EDFD8E140DA53AE4E`).

---

## What's new in Z.ImLang 1.8.0 (template library: 109 styles / 64 palettes / 61 scene templates)

- **Template-first workflow for non-coders and MCP agents**: 61 scene templates (`card template=NAME`) that bundle a base style, default width/height and recommended palette; users and agents only fill title/body/images fields.
- **40 new styles**: `data-*` (dashboard, ranking, compare, matrix, metrics, progress, timeline, report, scoreboard, pricing), `hd-*` 1920x1080 (keynote, gallery, split, product, event, quote, feature, cta), `wide-*` 1280x720 (slide, showcase, stats, agenda, compare, quote, team, poster), `story-*` 1080x1920 (cover, quote, steps, stats, product, profile, countdown, gallery), `skin-*` (neon, glass, paper, brutal, mesh, cinema).
- **Sizes for every daily scenario**: 22 Full-HD templates, 9 720p deck templates, 10 portrait templates, 2 square templates, 1 OG template and 6 compact low-res templates (640x360, 640x640, 800x450, 720x1280).
- **18 new palettes (64 total)**: matcha, terracotta, cobalt, burgundy, seafoam, mustard, lilac, mocha, emerald, tangerine, pearl, graphite, electric, festival, vapor, paperink, nordic, blush.
- **Engine/CLI/MCP/Studio parity**: `template=` resolves size and theme; CLI adds `--list-templates` and category/default-size columns in `--list-styles`; MCP adds `imlang_list_templates` (11 tools), `template`/`image2` card arguments, and capabilities fields `templates`, `template_count`, `style_count`; Studio has 8 category chips, 109 real thumbnails, style-aware default form fields/sizes and 25 examples (4 template examples).
- **Versions and installer**: all eight binaries rebuilt as `1.8.0.0 / 1.8.0`; installer still bundles Z-AgentHub, portable Python and `tools\zfontstudio-cli.exe`; `scripts/test-mcp.ps1` 45 checks, `tests/test_templates.lpr` 15 checks and installed-flow `scripts/test-installed-flow.py` 27 checks pass.

---

## What's new in Z.ImLang 1.7.0 (Z-FontStudio font system and project font packaging)

- **Font pipeline now uses Z-FontStudio**: Z-ImLang still only reads `.zFont` files and rasterizes them; font generation and library management are provided by the independent [Z-FontStudio](https://github.com/PassByYou888/Z-FontStudio) project. The installer bundles `tools\zfontstudio-cli.exe` (1.0.0).
- **Two-page font dialog in Studio**: the top-bar 字体 dialog has a Library page listing `.zFont` files from the user library (`data\fonts`) and built-in libraries (`fonts`, `data\fonts`) with metadata and one-click alias (title / body / mono / studio, "Apply to script"); the Generate page enumerates Windows system fonts and offers six presets (`core-sharp-36`, `core-sharp-28`, `core-bold-48`, `core-italic-32`, `sample-ascii-28`, `classic-gbk-32`), calling `zfontstudio-cli.exe` to build and add the result to the library.
- **Project font packaging (`Z.ImLang.ProjectFonts.pas`)**: saving a project copies every font referenced by the script into `<project>.fonts/` next to the project; names are ASCII-safe (non-ASCII code units become `U<hex4>`), different contents with the same name get `_2`/`_3`, identical contents are reused, and `font file=` lines are rewritten to relative paths. Missing fonts keep their original line and are reported. The whole project folder renders on any platform through CLI or MCP.
- **Workbench and CLI**: Studio adds `--open FILE.ims`; CLI keeps `--font-dir` / `--fonts`; MCP `imlang_capabilities.font_system` and `font_dir` descriptions now refer to Z-FontStudio `.zFont` files.
- **Versions and installer**: all eight demos are rebuilt as `1.7.0.0 / 1.7.0`; the installer bundles Z-AgentHub, portable Python and `tools\zfontstudio-cli.exe`; `scripts/test-mcp.ps1` passes 42 checks, project-font unit tests 17, installed-package flow 25.

---

## Z.ImLang 1.6.1 / 1.6.0 historical features

- **1.6.1 font-dialog fix (historical)**: Studio's font dialog then drove Z-FontBuilder 1.1.2; localized Chinese system font names (e.g. 微软雅黑) are persisted with an ASCII-safe `.zFont` stem (`U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`) while the original family name stays in `FontInfo`; Windows CLI UTF-8 params and MCP stdio UTF-8 are fixed too. Since v1.7.0 the font builder is Z-FontStudio.
- **Candidate font directories and multi-font typesetting**: scripts register candidate directories with `font dir="fonts"` and select fonts by family/alias with `font name="Tahoma" as="title"`, or load directly with `font file="x.zFont" as="body"`; `text`/`para`/`pill`/`card`/`pack` accept `font=` for multi-font layouts.
- **Palettes 15 → 46**: 31 new themes including aurora, synthwave, ember, glacier, volcano, midnightblue, nebula, coffee, steel, toxic, hologram, solar, blueprint, arcade, dusk, dawn, ivory, obsidian and neonlime; usable via `canvas theme=`, cards and packs.
- **Composite-scene primitives for MCP agents**: new `arrow|connector` (straight/curved/dashed/double arrow/label pill), `callout|bubble` (annotation card with leader arrow) and `hud|overlay` (corner brackets, panel, scanlines, grid, reticle, title/subtitle/text) for linking multiple images, annotations, connector lines, HUDs and fonts in one scene. `imlang_capabilities` adds `scene_primitives`, `palette_count` and `font_system`; `imlang_render` adds `font_dir` / `font_file`; `imlang_render_card` and `imlang_render_pack` add `font`.
- **CLI / Studio / examples synced**: CLI adds `--font-dir <dir>` / `--fonts <dir>`; Workbench embeds 21 examples and 10 tutorials (including `20` font candidates and `21` MCP composite scene); `scripts/test-mcp.ps1` passes 42 checks.

---

## Z.ImLang 1.5.0 feature history

- **Style library expanded to 69 styles**: 14 pure-typography layouts (editorial, manifesto, spotlight, type-wall, metric, agenda, testimonial, coupon, announce, gradient-quote, mono, sticker, summary, timeline), 16 photo layouts (photo-hero, photo-center, photo-top, photo-left, photo-right, photo-story, photo-card, photo-frame, photo-tint, photo-band, photo-split, photo-trio, photo-poster, photo-overlay, photo-badge, photo-banner) and 10 layer layouts (stack, layers, duo, pop, window, mirror, cutout, prism, collage, filmstrip). Studio filters them by all / text / photo / layer, and clicking a style opens a field form that generates an editable script.
- **Image filters and blend modes**: `image` adds brightness, contrast, saturation, hue, invert, sepia, duotone, vignette, grain, blur, sharpen, pixelate and flip; blend modes expand to 16 (normal, multiply, screen, overlay, softlight, hardlight, add, darken, lighten, difference, exclusion, colorburn, colordodge, hue, saturation, color, luminosity).
- **Text effects**: `text` / `para` support 16-way outline (`stroke`, `strokecolor`), double halo (`glow`, `glowcolor`), shadow, letter `spacing` and `uppercase`.
- **System font → `.zFont` → renderer rasterization (v1.5 history; now provided by Z-FontStudio)**: the bundled `_345_ImLangFontBuilder.exe` was later externalized; scripts load `.zFont` files directly or from candidate font directories, and Studio's top-bar 字体 dialog calls external `zfontstudio-cli.exe`.
- **Z.ImLang Studio 1.5**: four layouts (standard / wide preview / stacked / focus preview), draggable splitters, responsive scaling, a detachable live preview window (top-bar 独立预览, movable to any monitor, Esc closes), a new Effects panel with 10 insertable effect/filter snippets, a style parameter form and the font manager; save/open, 9 export formats and alpha transparency remain.
- **MCP parity**: `imlang_render` supports `font`, filters, text effects and all 69 styles through scripts; `imlang_render_card` gains `font_file` and `image2`.

---
## Quick start

```powershell
REM one inline statement
_337_ImLangCLI.exe -e "card style=hero theme=ocean title=\"Hello Z.ImLang\" subtitle=\"One line, one card\" out=\"hello.png\""

REM run a script file into an output folder
_337_ImLangCLI.exe -f demos\examples\hello_card.ims -d out

REM built-in help
_337_ImLangCLI.exe --cheatsheet
_337_ImLangCLI.exe --ref
_337_ImLangCLI.exe --list-styles
_337_ImLangCLI.exe --list-palettes
```

Fusion example ([`demos/examples/fusion_lab.ims`](demos/examples/fusion_lab.ims)):

```text
card style=blog title="Fusion source A" out="src_a.png"
card style=terminal title="Fusion source B" out="src_b.png"
card style=stat theme=sunset number="3" out="src_c.png"
fuse images="src_a.png,src_b.png,src_c.png" out="fusion_hero.png" w=1200 h=630 layout=hero gap=16 radius=18
```

---

## Native MCP server

`imlang-mcp` exposes the same interpreter to MCP (Model Context Protocol) clients with no Python/Node/browser dependency.

```powershell
REM stdio: spawned as a child process by the MCP client
imlang-mcp.exe --stdio --workspace .\imlang_out

REM Streamable HTTP: default 127.0.0.1:19892/mcp
imlang-mcp.exe --http 127.0.0.1:19892 --http-path /mcp --token mcp-demo-token --workspace .\imlang_out
```

16 tools: `imlang_capabilities`, `imlang_render`, `imlang_render_card`, `imlang_render_pack`, `imlang_fuse_images`, `imlang_list_styles`, `imlang_list_templates`, `imlang_list_palettes`, `imlang_list_industries`, `imlang_list_examples`, `imlang_get_example`, `imlang_language_reference`, `imlang_auto_compose`, `imlang_sd_status`, `imlang_sd_generate`, `imlang_ai_compose`. Protocol version `2025-06-18`, 7 embedded runnable examples, Bearer token auth and `/health`.

- MCP API reference: [`docs/MCP_API.md`](docs/MCP_API.md)
- Product design, review and test evidence: [`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md)
- Z-AgentHub sample config: [`integrations/z-agenthub/`](integrations/z-agenthub/)
- End-to-end test script: [`scripts/test-mcp.ps1`](scripts/test-mcp.ps1) (real HTTP/stdio + Z-AgentHub processes; 49 checks pass on Windows)
- Installed-package test: [`scripts/test-installed-flow.py`](scripts/test-installed-flow.py) (uses the bundled Python; 27 checks cover workbench `--mcp` stdio, built-in HTTP, bundled Z-FontStudio 1.0.0 version/font-list/build/render, installed Z-AgentHub + stdio MCP render, and the prompt → agent writes Z.ImLang code → image flow)

### Embedding the workbench GUI itself as an MCP server

The workbench binary now speaks MCP directly; the separate `imlang-mcp.exe` remains supported for clients that prefer a small console server:

```powershell
REM same exe as the GUI, headless MCP over stdio
Z.ImLang.Workbench.exe --mcp --workspace .\imlang_out

REM same exe, headless Streamable HTTP
Z.ImLang.Workbench.exe --mcp-http 127.0.0.1:19892 --token demo --workspace .\imlang_out

REM normal GUI launch: built-in HTTP MCP is on 127.0.0.1:19892 by default
Z.ImLang.Workbench.exe
Z.ImLang.Workbench.exe --no-mcp --mcp-port=19893 --mcp-token=demo
```

The status-bar `MCP · 已开启` pill shows the server state and toggles the listener on click. All eight FPC executables embed `assets/imlang.res` (custom icon + 1.13.0 version info via `assets/imlang.rc` compiled by `tools/build-resource.ps1`), so GUI, CLI and MCP binaries all display the Z.ImLang icon in Explorer.

---

## Module matrix

- `src/Z.ImLang.Types.pas`: colors, rectangles, breakpoints, diagnostics, options and results.
- `src/Z.ImLang.Syntax.pas`: lexer, statements, positional and key=value arguments, quoting, escapes and variable interpolation.
- `src/Z.ImLang.Surface.pas`: drawing surface wrapping Agg / Raster with shapes, images, gradients, blends, filters, text and panel primitives.
- `src/Z.ImLang.Catalog.pas`: registry of 109 card styles, 2225 scene templates (61 curated + 420 industry + 1744 full-size style presets incl. 2K/4K HD) and 136 palettes (`Catalog.Data/HD/Wide/Story/Skin/Registry/Industry/ExtraCommon.inc`).
- `src/Z.ImLang.Industries.pas` / `src/Z.ImLang.Industries.Data.inc`: 70 industry verticals with Chinese/English keyword aliases, detection/scoring and catalog text (`ImDetectIndustries` / `ImIndustryLine` / `ImIndustryCatalogText`).
- `src/Z.ImLang.Export.pas`: unified export layer for PNG / PNG24 / WebP lossless and lossy / JPG / BMP32 / BMP24 / GIF / TGA, including pure Pascal GIF and TGA encoders plus alpha/matte handling.
- `src/Z.ImLang.Graphs.pas`: graph rendering and layout unit (v1.14.0) implementing `diagram` (nodes/edges/lanes/layering/back-edge routing), `blueprint` (rooms/walls/doors/windows/dimensions), `kline` (candles/volume/MA) and `chart` (9 statistical chart types).
- `src/Z.ImLang.Engine.pas`: interpreter for canvas, shapes, images, cards, packs, fusion, graphs, variables, include, export and exportall.
- `src/Z.ImLang.pas`: facade with `ImRunText`, `ImRunScriptFile`, `ImLanguageReference`, `ImCheatSheet`, `ImStyleListText`, `ImPaletteListText`, `ZImLangVersion`.
- `src/Z.ImLang.ProjectFonts.pas`: project font packaging (`ImPackageProjectFonts`, directive parsing, ASCII-safe stems, collision suffixes, relative path rewriting).
- `src/Z.ImLang.MCP.pas`: native MCP server unit with `TImMCPCore` (JSON-RPC dispatch, 16 tools, 7 embedded examples) and `TImMCPHttpServer` (cross-platform socket, `/health`, `/mcp`, Bearer auth).
- The rest of `src/` and `dep/`: the Z rendering stack closure (DrawEngine, MemoryRaster, Agg, base libraries) reused unchanged.

---

## Demo suite (Lazarus 4.8 / FPC 3.2.2)

Sources for all 8 demos are under [`demos/lazarus/`](demos/lazarus/); notes are in [`demos/README.md`](demos/README.md):

- `_337_ImLangCLI`: command-line interpreter (`-e`, `-f`, `-d`, `--ref`, `--cheatsheet`, `--list-styles`, `--list-palettes`, `--list-templates`).
- `_338_ImLangStudio`: graphical card studio with field editors, style and palette lists, live preview and one-click pack export.
- `_339_ImLangPack`: pack factory rendering six multi-style cards with thumbnails and palette switching.
- `_340_ImLangFusion`: fusion lab with four source cards, six layouts, gap and radius sliders and one-click fusion.
- `_341_ImLangBatch`: batch pipeline rendering 15 themed packs and a contact sheet.
- `_342_ImLangAPI`: Pascal library API demo calling the facade directly.
- `_343_ImLangWorkbench`: Z.ImLang Studio 1.14.0 human development environment (LCL host + Z.DrawEngine custom-drawn UI): the `.lfm` declares only the host form and OpenGL view while `ImLangStudioView` draws the activity rail, example library (35 examples), tutorial directory (11 docs), dual style/template library (109 style thumbnails + 2225 template presets with 8 category filters, industry-aware auto-match and a template parameter form that inserts `card template=...`), editor, ruler/grid/checkerboard preview, inspector, color picker and the two-page Z-FontStudio font dialog, plus project-font packaging; **embedded native MCP server** (auto HTTP on launch, status-bar toggle, `--mcp` / `--mcp-http` headless modes); supports `--open FILE.ims`; dedicated icon and version resource embedded in the exe.
- `_344_ImLangMCP`: standalone native MCP server executable (`imlang-mcp.exe`, Windows / Linux) with stdio and Streamable HTTP transports, 16 tools, Bearer auth and `/health`; icon and version resource embedded.
- Font generation and library management are provided by the independent **Z-FontStudio** project (`zfontstudio-cli.exe`), installed at `tools\zfontstudio-cli.exe`; Z-ImLang no longer bundles a font builder. Sample `.zFont` files live in `demos/fonts/`.

Screenshots are in [`demos/screenshots/`](demos/screenshots/); MCP runtime outputs include `mcp_card.png`, `mcp_pack_fusion.png` and `mcp_hub_proxy_card.png`.

---

## Build

Requirements: Lazarus 4.8 / FPC 3.2.2 (Windows x64: all 8 demos verified; Linux x86_64 with FPC 3.2.2: CLI / Batch / API / MCP and the core library in console mode verified; see [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md)).

Windows:

```powershell
lazbuild demos\lazarus\_337_ImLangCLI\_337_ImLangCLI.lpi
lazbuild demos\lazarus\_341_ImLangBatch\_341_ImLangBatch.lpi
lazbuild demos\lazarus\_344_ImLangMCP\_344_ImLangMCP.lpi
```

Linux (console demos only need FPC, no Lazarus IDE):

```bash
R=$PWD
fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
  -FU/tmp/imlang_out -o/tmp/imlang_cli \
  demos/lazarus/_337_ImLangCLI/_337_ImLangCLI.lpr
fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
  -FU/tmp/imlang_mcp_out -o/tmp/imlang-mcp \
  demos/lazarus/_344_ImLangMCP/_344_ImLangMCP.lpr
```

On Unix the console programs pull in `cthreads` via `{$IFDEF UNIX}cthreads,{$ENDIF}` (required by FPC; otherwise you get runtime error 232). Pass absolute paths to `-Fu/-Fi` and clear the `-FU` output directory when switching platforms. The three LCL GUI demos (`_338`/`_339`/`_340`) remain Windows-only.

Every `.lpi` uses relative unit search paths (`..\..\..\src`, `..\..\..\dep`, `..\Common`), so the repository stays relocatable. Binaries go to `demos/lazarus/Binary/` and intermediates to `demos/lazarus/Temp/`, both ignored by git.

Windows PE icon/version resources: `assets/imlang.rc` references `assets/imlang.ico` and declares 1.13.0 metadata; `tools/build-resource.ps1` runs `windres.exe` to produce `assets/imlang.res`, and all eight `.lpr` files include it with `{$R '..\..\..\assets\imlang.res'}` so every GUI and console executable carries its own icon.

---

## Workbench and installer

`_343_ImLangWorkbench` is **Z.ImLang Studio 1.13.0**, turning the language into a desktop IDE people can learn, edit, preview and export from directly. The dark professional interface is custom-drawn with Z.DrawEngine; the `.lfm + .pas` design-file rule and its documented exception live in `docs/UI_DESIGN.md`.

- Activity rail (56 px): Examples, Tutorials, Styles, About; collapsible library panel (268 px).
- Example library: 25 runnable examples with category chips and keyword search; one click loads and renders.
- Learning center: 10 embedded syntax docs with scrolling and one-click example loading.
- Style and template library: 109 real style thumbnails with 8 category filters (All / Text / Photo / Layer / Data / HD / Portrait / Skin) plus a scrollable list of all 2225 template presets; click an item to fill fields and insert an editable script.
- Editor: line numbers, syntax highlighting, selection, copy/paste, undo/redo; 650 ms debounced live render, F5 / Ctrl+Enter to render now.
- Live preview: fit / 50% / 100% / 200% / wheel zoom, pan, rulers (Ctrl+R), adaptive grid (Ctrl+G), alpha checkerboard, true raster alpha detection with an ALPHA badge, and document pixel coordinates in the status bar.
- Inspector (308 px): 9-format export matrix (PNG, PNG24, WebP, WebP lossy, JPG, BMP, BMP24, GIF, TGA), quality slider, matte swatch plus HSV/hue/alpha/HEX/preset color picker, single export, export-all-9, view toggles and document info.
- Font library (v1.7.0): the top-bar 字体 dialog has Library and Generate pages. Library lists `.zFont` files from the user and built-in libraries with metadata and applies the selected font to the script under alias `title` / `body` / `mono` / `studio`; Generate enumerates system fonts with six presets and calls the bundled `zfontstudio-cli.exe`. Saving copies referenced fonts into `<project>.fonts/`, deduplicates identical files, suffixes conflicts with `_2`, and rewrites paths to relative.
- Headless hooks: `--shot`, `--soft`, `--open FILE.ims`, `--ui-state=...` and `--script "down x,y; up x,y; ..."` for opening projects, screenshots and real interaction regression (`--ui-state=fontgen|fontapply|fontbuildfast|save|templates|autoindustry`).
- Built-in MCP server: normal launch listens on `127.0.0.1:19892/mcp` and `/health` (falls over to the next free port if taken), with a clickable `MCP · 已开启` pill in the status bar; use `--no-mcp`, `--mcp-port=19892` or `--mcp-token=TOKEN` to change startup behaviour. `--mcp-help` prints the headless modes.

The icon is drawn programmatically by `tools/make-icon.ps1` and packed into a multi-size `assets/imlang.ico` (16/24/32/48/64/128/256); `assets/imlang.rc` + `tools/build-resource.ps1` compile `assets/imlang.res` embedded into every FPC executable. The installer is an Inno Setup 6 script (`installer/imlang.iss`) built through `installer/build-installer.ps1`, producing `Z.ImLang-Workbench-Setup-<version>.exe`. Version 1.13.0 bundles the workbench (with embedded MCP), CLI, standalone MCP server, font tool `tools\zfontstudio-cli.exe` (Z-FontStudio), 109 style thumbnails, 2225 template presets (including 420 industry templates), 136 themes and the 70-industry keyword library, font and photo samples, icon, docs and examples **plus the Z-AgentHub runtime (`agenthub\`) and portable Python (`tools\python\`)**; the installer generates `agenthub\z_agenthub.json` wiring `imlang-mcp.exe --stdio --workspace <install>\agenthub\workspace` into Z-AgentHub.

```powershell
powershell -ExecutionPolicy Bypass -File installer\build-installer.ps1 -IsccPath <ISCC.exe> `
  -WorkbenchExe <workbench.exe> -CliExe <cli.exe> -McpExe <imlang-mcp.exe> -FontStudioExe <zfontstudio-cli.exe> `
  -Version 1.13.0 -AgentHubDir <Z-AgentHub checkout> -PythonDir <portable python dir> -OutputDir <out>
```

### Installed flow: ask the agent for a promo card

1. Install `Z.ImLang-Workbench-Setup-1.13.0.exe`.
2. Configure a model backend in Z-AgentHub settings (default local OpenAI-compatible endpoint `http://127.0.0.1:1234/v1`, e.g. LM Studio).
3. Launch **Z-AgentHub 图片助手** from the Start Menu (or open Studio, whose embedded MCP is already running).
4. Ask: “Make an ocean-themed launch card titled 'Z.ImLang 1.7 Release' and export PNG.”
5. Following `agenthub\workspace\Z-AGENTHUB.md`, the agent writes Z.ImLang code and calls `mcp__imlang__imlang_render_card` / `imlang_render`; files land in `agenthub\workspace\outputs\` and the path is returned to the user.

From a source checkout, verify an installed directory with the bundled Python:
`tools\python\python.exe scripts\test-installed-flow.py --install-dir <install dir>` (27 checks, including bundled Z-FontStudio version/font enumeration/build-and-render, the prompt → model writes Z.ImLang code → MCP image flow).

---

## Z-Series Tool System and Repository Links

- Base of the tool system: Z-AgentHub (including the Z-AgentHub RAG information support subsystem).
- Tools that depend on Z-AgentHub: Z-AgentHub RAG, Z-AgentChat, ZSearch Studio, zWiki-LF.
- Layering: Z-AgentChat is the top-level application; below it sits ZSearch Studio in the middle; the base is Z-AgentHub (with RAG).
- Retrieval chain: when Z-AgentChat triggers a search, it forwards the request to ZSearch Studio; ZSearch Studio decides by environment whether to search zWiki-LF, and forwards the query to Z-AgentHub RAG at the same time.
- This repository: This repository is one of the tools in the Z-series tool system; it does not sit directly on the Z-AgentChat → ZSearch Studio → zWiki-LF / Z-AgentHub RAG retrieval chain.

### Other Z-series tool repositories

- Z-Studio Desktop: https://github.com/PassByYou888/Z-Studio
- Z-AgentHub (with RAG): https://github.com/PassByYou888/Z-AgentHub
- Z-AgentChat: https://github.com/PassByYou888/Z-AgentChat
- ZSearch Studio: https://github.com/PassByYou888/ZSearch-Studio
- Z-MediaStudio: https://github.com/PassByYou888/Z-MediaStudio
- zCaption Studio (zCaption-LF): https://github.com/PassByYou888/zCaption-LF
- zWiki-LF: https://github.com/PassByYou888/zWiki-LF
- zFileTunnel-LF: https://github.com/PassByYou888/zFileTunnel-LF
- Z-Snap: https://github.com/PassByYou888/Z-Snap
- zSDCPP-LF (zSDStudio): https://github.com/PassByYou888/zSDCPP-LF
- zShell (remote execution studio): https://github.com/PassByYou888/zShell

## License

GPL-3.0-or-later. Third-party components (AggPasMod / Anti-Grain Geometry 2.4, pascal_jls, IJG JPEG, libwebp derivatives and others) are registered in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) with full texts in [`LICENSES/`](LICENSES/).

---

## Demo gallery

> Every image below is a real Z.ImLang rendering or a screenshot of the shipped workbench. Click any image to open the full-size file; the complete set lives in [`demos/screenshots/`](demos/screenshots/) with notes in [`demos/README.md`](demos/README.md).

### Studio 1.5 workbench

**69-style library with category filters (All / Text / Photo / Layer)**

![Studio 1.5 style library](demos/screenshots/studio_v15_styles.png)

**Style parameter form: pick a style, fill the fields, generate an editable script**

![Studio 1.5 style parameter form](demos/screenshots/studio_v15_styleform.png)

**Live preview after inserting the generated script**

![Studio 1.5 style script live preview](demos/screenshots/studio_v15_styleform_insert.png)

**Effects and filters panel: insert text effects, image filters and blend snippets**

![Studio 1.5 effects and filters panel](demos/screenshots/studio_v15_effects.png)

**System font dialog: enumerate fonts, extract a `.zFont` and prepend the `font` command**

![Studio 1.5 system font dialog](demos/screenshots/studio_v15_font.png)

**Stacked layout**

![Studio 1.5 stacked layout](demos/screenshots/studio_v15_stacked.png)

**Focus preview layout**

![Studio 1.5 focus preview layout](demos/screenshots/studio_v15_focus.png)

### v1.5 language outputs

**Photo Hero: real photo with overlaid typography**

![Photo Hero card](demos/screenshots/demo_v15_photo_hero.png)

**Editorial: pure typography magazine layout**

![Editorial card](demos/screenshots/demo_v15_editorial.png)

**Text effects: outline, halo, shadow and letter spacing**

![Text effects demo](demos/screenshots/demo_v15_text_effects.png)

**Image filters: brightness, contrast, saturation, vignette and grain**

![Image filter demo](demos/screenshots/demo_v15_photo_filter.jpg)

**Multi-layer blending: screen, opacity and blur**

![Multi-layer blend demo](demos/screenshots/demo_v15_multi_layer.png)

**Custom font rendering after converting a system font to `.zFont`**

![Custom font rendering demo](demos/screenshots/demo_v15_custom_font.png)

### MCP, fusion and batch pipeline

**MCP runtime output: single product card**

![MCP single card output](demos/screenshots/mcp_card.png)

**MCP runtime output: card pack fusion**

![MCP card pack fusion output](demos/screenshots/mcp_pack_fusion.png)

**MCP + Z-AgentHub proxy output**

![MCP AgentHub output](demos/screenshots/mcp_hub_proxy_card.png)

**Multi-image fusion: hero layout**

![Multi-image hero fusion](demos/screenshots/fusion_lab_hero.png)

**Batch card-pack pipeline contact sheet**

![Batch contact sheet](demos/screenshots/batch_contact_sheet.png)

### More UI screenshots

**Earlier Studio 2.0 workbench (v1.3)**

![Earlier Studio 2.0 workbench](demos/screenshots/_343_ImLangStudio2_1.png)

**Earlier Studio 2.0 style thumbnails (v1.3)**

![Earlier Studio 2.0 style thumbnails](demos/screenshots/_343_ImLangStudio2_2.png)

**Earlier Studio 2.0 transparent game button example (v1.3)**

![Earlier Studio 2.0 transparent game button](demos/screenshots/_343_ImLangStudio2_6_alpha.png)

**Legacy card studio / pack factory / fusion lab**

![Legacy card studio](demos/screenshots/_338_ImLangStudio_1.jpg)

![Legacy pack factory](demos/screenshots/_339_ImLangPack_1.jpg)

![Legacy fusion lab](demos/screenshots/_340_ImLangFusion_3.jpg)

### v1.6 examples (Studio, candidate fonts and MCP composite scenes)

**Studio 1.6: 46-palette paginated picker (page 1/5)**

![Studio 1.6 palette paging and live preview](demos/screenshots/studio_v16_styles.png)

**Candidate `.zFont` directory: Tahoma / Segoe UI / Courier New mixed typesetting**

![v1.6 candidate font directory output](demos/screenshots/demo_v16_fonts.png)

**MCP composite graphics: multi-panel notes, connectors, callout and HUD**

![v1.6 MCP composite scene output](demos/screenshots/demo_v16_composite_scene.png)

### v1.6.1 fix verification (Studio CJK system font-name build)

**Studio 1.6.1: pick the Chinese system font "Microsoft YaHei", build a 40 pt CORE `.zFont` in one click and apply it to the live preview**

![Studio 1.6.1 CJK system font-name build succeeded](demos/screenshots/studio_v161_cjk.png)
### v1.8.0 verification (Studio 1.8.0: 109 styles / 64 palettes / 61 scene templates)

**Studio 1.8.0 data style library: dashboard / ranking / compare / matrix / metrics / progress / timeline / report / scoreboard / pricing**

![Studio 1.8.0 data style library](demos/screenshots/studio_v180_catdata.png)

**Studio 1.8.0 HD style library: 1920x1080 HD and 1280x720 Wide template thumbnails**

![Studio 1.8.0 HD style library](demos/screenshots/studio_v180_cathd.png)

**Studio 1.8.0 portrait style library: 1080x1920 Story templates**

![Studio 1.8.0 portrait style library](demos/screenshots/studio_v180_catstory.png)

**Studio 1.8.0 skin style library: neon / glass / paper / brutal / mesh / cinema**

![Studio 1.8.0 skin style library](demos/screenshots/studio_v180_catskin.png)

**Studio 1.8.0 template example: `card template=kpi-dashboard-fhd` resolves 1920x1080 and its recommended palette**

![Studio 1.8.0 KPI dashboard template example](demos/screenshots/studio_v180_tpl_kpi.png)

**Studio 1.8.0 portrait template example: `card template=story-cover` resolves 1080x1920**

![Studio 1.8.0 story-cover template example](demos/screenshots/studio_v180_tpl_story.png)

### v1.7.0 verification (Z-FontStudio font library and project font packaging)

**Studio 1.7.0 Library page: browse built-in and user `.zFont` files, inspect metadata and apply with one click**

![Studio 1.7.0 font library page](demos/screenshots/studio_v170_fontlib.png)

**Studio 1.7.0 Generate page: system fonts + six Z-FontStudio presets, build and add to library**

![Studio 1.7.0 font generation page](demos/screenshots/studio_v170_fontgen.png)

**Studio 1.7.0 full flow: Z-FontStudio builds an Arial `.zFont`, adds it to the library, applies it, then project save packages `fontflow.fonts/` with a copy report**

![Studio 1.7.0 full flow screenshot](demos/screenshots/studio_v170_fontflow.png)

### v1.9.0 verification (interoperability with zSD Studio and LLMs)

**Studio 1.9.0: new SD / AI Compose top-bar actions; describe an image in natural language and let the LLM compose and render an ImLang script**

![Studio 1.9.0 AI Compose dialog](demos/screenshots/studio_v190_ai.png)

### v1.10.0 verification (Auto Match mode: data → template → script)

**Studio 1.10.0 Auto Match dialog: paste task data and intent keywords, get a profile summary plus Top 3 template candidates with scores and Chinese reasons**

![Studio 1.10.0 Auto Match dialog](demos/screenshots/studio_v110_auto.png)

**Studio 1.10.0 Auto Match result: one click inserts the script and renders `kpi-dashboard-fhd` as a 1920x1080 KPI dashboard**

![Studio 1.10.0 Auto Match result](demos/screenshots/studio_v110_auto_result.png)

### v1.11.0 verification (582 template presets and the Studio template browser)

**Studio 1.11.0 template page: the left panel switches between `样式 109` and `模板 582`, filters by 8 categories and scrolls through all presets**

![Studio 1.11.0 template library](demos/screenshots/studio_v111_templates.png)

**Studio 1.11.0 Template Parameters dialog: clicking a template loads its base-style fields, preset size and recommended theme**

![Studio 1.11.0 template parameter dialog](demos/screenshots/studio_v111_tplform.png)

**Preset sample: `tpl-photo-left-1080` photo-left editorial (after the real-photo loading fix)**

![tpl-photo-left-1080 sample](demos/screenshots/sample_v111_photo_left.png)

**Preset sample: `tpl-collage-square` three-photo square collage**

![tpl-collage-square sample](demos/screenshots/sample_v111_collage.png)

**Preset sample: `tpl-story-cover-classic` 1080x1920 portrait cover**

![tpl-story-cover-classic sample](demos/screenshots/sample_v111_story_cover.png)

### v1.12.0 verification (1805 templates / 112 themes: 2K/4K HD and ordinary office themes)

**Studio 1.12.0 template page: the left panel switches between `样式 109` and `模板 1805`**

![Studio 1.12.0 template library](demos/screenshots/studio_v112_templates.png)

**Studio 1.12.0 HD filter: aggregates all HD landscape templates (1280x720 / 1080P / 2K QHD / 4K UHD)**

![Studio 1.12.0 HD template filter](demos/screenshots/studio_v112_templatehd.png)

**Studio 1.12.0 portrait filter: aggregates story styles and every H>W portrait template**

![Studio 1.12.0 portrait template filter](demos/screenshots/studio_v112_templatestory.png)

**2K QHD dashboard sample: `tpl-data-dashboard-2k-hdr` (HDR theme, 2560x1440)**

![2K HDR dashboard](demos/screenshots/sample_v112_dashboard_2k_hdr.png)

**2K QHD photo-left sample: `tpl-photo-left-2k-cloud` (Cloud theme, real photo)**

![2K Cloud photo card](demos/screenshots/sample_v112_photo_2k_cloud.png)

**4K UHD hero sample: `tpl-hero-4k-meadow` (Meadow theme, 3840x2160)**

![4K Meadow hero](demos/screenshots/sample_v112_hero_4k_meadow.png)

**2K QHD neon skin sample: `tpl-skin-neon-2k-hyper` (Hyper theme, 2560x1440)**

![2K Hyper neon skin](demos/screenshots/sample_v112_skin_2k_hyper.png)

**Ordinary office theme sample: `tpl-hero-classic-agentblue` (Agent Blue theme, 1200x630)**

![Agent Blue hero](demos/screenshots/sample_v112_hero_agentblue.png)

### v1.13.0 verification (70 industries / 420 industry templates / 2225 templates / 136 themes)

**Studio 1.13.0 template page: total presets now 2225 (including 420 industry templates)**

![Studio 1.13.0 template library](demos/screenshots/studio_v113_templates.png)

**Studio 1.13.0 industry-aware Auto Match: hospital text detects Healthcare and prefers `ind-healthcare-*`**

![Studio 1.13.0 industry Auto Match](demos/screenshots/studio_v113_autoindustry.png)

**Healthcare industry template: `ind-healthcare-report` (1920x1080, medcare theme)**

![Healthcare industry sample](demos/screenshots/sample_v113_healthcare.png)

**Manufacturing industry template: `ind-manufacturing-report` (1920x1080, factory theme)**

![Manufacturing industry sample](demos/screenshots/sample_v113_manufacturing.png)

**Securities industry template: `ind-securities-report` (1920x1080, fintech theme)**

![Securities industry sample](demos/screenshots/sample_v113_securities.png)

**Education industry template: `ind-education-report` (1920x1080, edtech theme)**

![Education industry sample](demos/screenshots/sample_v113_education.png)

**Restaurant industry template: `ind-restaurant-slide` (1280x720, sunset theme)**

![Restaurant industry slide sample](demos/screenshots/sample_v113_restaurant_slide.png)

**Agriculture industry template: `ind-agriculture-square` (1080x1080, agri theme)**

![Agriculture industry square sample](demos/screenshots/sample_v113_agriculture_sq.png)

### v1.14.0 verification (graph language: flow / architecture / swimlane / org / economic / blueprint / K-line / charts)

**Z.ImLang Studio 1.14.0: 35 examples (10 graph cases), live preview and graph syntax highlighting**

![Z.ImLang Studio 1.14.0 graph workbench](demos/screenshots/studio_v114_graphs.png)

**Flowchart: `diagram type=flow` (decision diamond, pass/reject branches, dashed retry loop routed around the side)**

![v1.14 flowchart](demos/screenshots/sample_v114_flow.png)

**Architecture: `diagram type=architecture` (four layers, hex gateway, cylinder database)**

![v1.14 architecture](demos/screenshots/sample_v114_architecture.png)

**Swimlane: `diagram type=flow` + `lane` (reimbursement approval across roles)**

![v1.14 swimlane](demos/screenshots/sample_v114_swimlane.png)

**Org chart: `diagram type=org` (three-level tree)**

![v1.14 org chart](demos/screenshots/sample_v114_org.png)

**Economic cycle: `diagram type=economic` (automatic TB layout with side-channel back edges)**

![v1.14 economic cycle](demos/screenshots/sample_v114_economic.png)

**Floor plan: `blueprint` (three-bedroom apartment: room areas, walls, door swing arcs, dimensions)**

![v1.14 floor plan](demos/screenshots/sample_v114_blueprint.png)

**Stock K-line: `kline` (30 trading days, volume, MA5/10/20, price and date axes)**

![v1.14 stock K-line](demos/screenshots/sample_v114_kline.png)

**Basic chart pack: line / area / grouped bar / pie**

![v1.14 basic charts](demos/screenshots/sample_v114_charts.png)

**Advanced chart pack: horizontal bar / donut / radar / scatter**

![v1.14 advanced charts](demos/screenshots/sample_v114_charts2.png)

**Stacked bar chart: `chart type=stacked`**

![v1.14 stacked bar](demos/screenshots/sample_v114_stacked.png)
