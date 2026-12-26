# Z-ImLang

> **Development philosophy: human-centered, AI-assisted.** All of Lao Zhang's projects follow this principle: without AI, people can still competently take over and continue the existing development. A repository's source code, documentation and standard engineering workflow are enough to carry on independently of AI; AI is a force that accelerates development, not a barrier to taking over a project.

**Z-ImLang is a pure Object Pascal image generation language**: plain one-line strings in the command line or a script file produce promo cards, card packs, posters, infographics and fused collages. It sits on the Z rendering stack (DrawEngine / MemoryRaster / Agg) and packages layout, palettes and drawing work behind a small text language, eight library units, a human-facing graphical workbench and a native MCP server for AI clients.

- Repository: <https://gitee.com/passbyyou888/Z-ImLang>
- Chinese main document: [`README.md`](README.md); machine-readable summary: [`llms.txt`](llms.txt)
- Language reference: [`docs/LANGUAGE_REFERENCE.md`](docs/LANGUAGE_REFERENCE.md); API: [`docs/API.md`](docs/API.md)
- MCP API: [`docs/MCP_API.md`](docs/MCP_API.md); MCP product design & review: [`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md); Z-AgentHub integration: [`integrations/z-agenthub/`](integrations/z-agenthub/)
- License: GPL-3.0-or-later (third-party components: [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) and [`LICENSES/`](LICENSES/))

---

## What this is

Z-ImLang is the procedural image language branch of the Z graphics stack. It targets the boring, repetitive part of visual work: the same card layout needs new copy, new theme, new output, hundreds of times. The language turns that into statements:

- **One-line cards**: `card style=hero title="..." subtitle="..." theme=ocean out="hero.png"`
- **29 built-in card styles**: hero, blog, minimal, quote, stat, magazine, product, event, social, profile, terminal, code, newsletter, changelog, checklist, podcast, promo, pricing, steps, note, tweet, art, split, emblem, video, launch, glass, banner, end
- **15 built-in palettes**: dark, ocean, sunset, forest, candy, mono, gold, cyber, pastel, crimson, mint, ink, sand, lavender, plum
- **Card packs**: a `pack` block with `item` lines emits a numbered set of cards and inherits theme, author, tag and size
- **Multi-image fusion**: `fuse` offers six layouts (grid / row / column / hero / mosaic / overlay) to combine existing pictures or freshly rendered cards; overlay supports mixed blending
- **Drawing primitives**: canvas, rect / roundrect, ellipse / circle, line, polyline / polygon, star, image / photo, text, para, pill, vignette, noise, blur, stripes, grid, dots, rings, fade
- **Script features**: variables `let / var / set`, `$name` / `${name|default}` interpolation, `include` fragments, `theme`, `echo`, `end`
- **Image compositing**: cover / contain / stretch fit, rounded corners, circular avatars, shadow, opacity, grayscale, tint, focus point and eight blend modes
- **Multi-format export**: `export` / `exportall` / `save` write PNG, PNG24, WebP (lossless/lossy), JPG, BMP (32/24-bit), GIF and TGA (9 formats) with quality and matte colour controls
- **Alpha channel**: `canvas ... bg=transparent`, RGBA colours, alpha-preserving fusion and transparent card backgrounds for game UI, icons and stickers
- **Human workbench (Z.ImLang Studio 2.0)**: a dark professional IDE drawn entirely with Z.DrawEngine: example library, 10 embedded tutorials, 29 real card-style thumbnails, syntax-highlighted editor, live preview with rulers/grid/alpha checkerboard, a 9-format export matrix, quality slider and an HSV/alpha color picker; one script works across Studio, CLI, API and MCP
- **Native MCP server (`imlang-mcp`, v1.2.0)**: a single pure Object Pascal executable exposing 10 structured tools over stdio or Streamable HTTP (default `127.0.0.1:19892/mcp`): capabilities, script render, card, card pack, multi-image fusion, styles, palettes, examples and language reference; 9 export formats and Alpha transparency; works with Claude Desktop, Cursor, Z-AgentHub and any MCP client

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

## Native MCP server (v1.2.0)

`imlang-mcp` exposes the same interpreter to MCP (Model Context Protocol) clients with no Python/Node/browser dependency.

```powershell
REM stdio: spawned as a child process by the MCP client
imlang-mcp.exe --stdio --workspace .\imlang_out

REM Streamable HTTP: default 127.0.0.1:19892/mcp
imlang-mcp.exe --http 127.0.0.1:19892 --http-path /mcp --token mcp-demo-token --workspace .\imlang_out
```

10 tools: `imlang_capabilities`, `imlang_render`, `imlang_render_card`, `imlang_render_pack`, `imlang_fuse_images`, `imlang_list_styles`, `imlang_list_palettes`, `imlang_list_examples`, `imlang_get_example`, `imlang_language_reference`. Protocol version `2025-06-18`, 7 embedded runnable examples, Bearer token auth and `/health`.

- MCP API reference: [`docs/MCP_API.md`](docs/MCP_API.md)
- Product design, review and test evidence: [`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md)
- Z-AgentHub sample config: [`integrations/z-agenthub/`](integrations/z-agenthub/)
- End-to-end test script: [`scripts/test-mcp.ps1`](scripts/test-mcp.ps1) (real HTTP/stdio + Z-AgentHub processes; 41 checks pass on Windows)

---

## Module matrix

- `src/Z.ImLang.Types.pas`: colors, rectangles, breakpoints, diagnostics, options and results.
- `src/Z.ImLang.Syntax.pas`: lexer, statements, positional and key=value arguments, quoting, escapes and variable interpolation.
- `src/Z.ImLang.Surface.pas`: drawing surface wrapping Agg / Raster with shapes, images, gradients, blends, filters, text and panel primitives.
- `src/Z.ImLang.Catalog.pas`: registry of 29 card styles and 15 palettes.
- `src/Z.ImLang.Export.pas`: unified export layer for PNG / PNG24 / WebP lossless and lossy / JPG / BMP32 / BMP24 / GIF / TGA, including pure Pascal GIF and TGA encoders plus alpha/matte handling.
- `src/Z.ImLang.Engine.pas`: interpreter for canvas, shapes, images, cards, packs, fusion, variables, include, export and exportall.
- `src/Z.ImLang.pas`: facade with `ImRunText`, `ImRunScriptFile`, `ImLanguageReference`, `ImCheatSheet`, `ImStyleListText`, `ImPaletteListText`, `ZImLangVersion`.
- `src/Z.ImLang.MCP.pas`: native MCP server unit with `TImMCPCore` (JSON-RPC dispatch, 10 tools, 7 embedded examples) and `TImMCPHttpServer` (cross-platform socket, `/health`, `/mcp`, Bearer auth).
- The rest of `src/` and `dep/`: the Z rendering stack closure (DrawEngine, MemoryRaster, Agg, base libraries) reused unchanged.

---

## Demo suite (Lazarus 4.8 / FPC 3.2.2)

Sources under [`demos/lazarus/`](demos/lazarus/), notes in [`demos/README.md`](demos/README.md):

- `_337_ImLangCLI`: command-line interpreter (`-e`, `-f`, `-d`, `--ref`, `--cheatsheet`, `--list-styles`, `--list-palettes`).
- `_338_ImLangStudio`: graphical card studio with field editors, style and palette lists, live preview and one-click pack export.
- `_339_ImLangPack`: pack factory rendering six multi-style cards with thumbnails and palette switching.
- `_340_ImLangFusion`: fusion lab with four source cards, six layouts, gap and radius sliders and one-click fusion.
- `_341_ImLangBatch`: batch pipeline rendering 15 themed packs and a contact sheet.
- `_342_ImLangAPI`: Pascal library API demo calling the facade directly.
- `_343_ImLangWorkbench`: Z.ImLang Studio 2.0 human development environment (LCL host + Z.DrawEngine custom-drawn UI): the `.lfm` declares only the host form and OpenGL view while `ImLangStudioView` draws the activity rail, example library, tutorial directory, 29 style thumbnails, editor, ruler/grid/checkerboard preview, inspector and color picker; dedicated application icon.
- `_344_ImLangMCP`: native MCP server executable (`imlang-mcp.exe`, Windows / Linux) with stdio and Streamable HTTP transports, 10 tools, Bearer auth and `/health`.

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

---

## Workbench and installer

`_343_ImLangWorkbench` is **Z.ImLang Studio 2.0**, turning the language into a desktop IDE people can learn, edit, preview and export from directly. The dark professional interface is custom-drawn with Z.DrawEngine; the `.lfm + .pas` design-file rule and its documented exception live in `docs/UI_DESIGN.md`.

- Activity rail (56 px): Examples, Tutorials, Styles, About; collapsible library panel (268 px).
- Example library: 14 runnable examples with category chips and keyword search; one click loads and renders.
- Learning center: 10 embedded syntax docs with scrolling and one-click example loading.
- Style library: 29 real thumbnails; pick a palette and click a thumbnail to insert an editable card template.
- Editor: line numbers, syntax highlighting, selection, copy/paste, undo/redo; 650 ms debounced live render, F5 / Ctrl+Enter to render now.
- Live preview: fit / 50% / 100% / 200% / wheel zoom, pan, rulers (Ctrl+R), adaptive grid (Ctrl+G), alpha checkerboard, true raster alpha detection with an ALPHA badge, and document pixel coordinates in the status bar.
- Inspector (308 px): 9-format export matrix (PNG, PNG24, WebP, WebP lossy, JPG, BMP, BMP24, GIF, TGA), quality slider, matte swatch plus HSV/hue/alpha/HEX/preset color picker, single export, export-all-9, view toggles and document info.
- Headless hooks: `--shot`, `--soft`, `--ui-state=...` and `--script "down x,y; up x,y; ..."` for screenshots and real interaction regression.

The icon is drawn programmatically by `tools/make-icon.ps1` and packed into a multi-size `assets/imlang.ico` (16/24/32/48/64/128/256). The installer is an Inno Setup 6 script (`installer/imlang.iss`) built through `installer/build-installer.ps1`, producing `Z.ImLang-Workbench-Setup-<version>.exe` with the workbench, CLI, MCP server `imlang-mcp.exe`, 29 style thumbnails, icon, docs (UI design + MCP API) and example scripts (v1.3.0 / Studio 2.0).

```powershell
powershell -ExecutionPolicy Bypass -File installer\build-installer.ps1 -IsccPath <ISCC.exe> -WorkbenchExe <workbench.exe> -CliExe <cli.exe> -McpExe <imlang-mcp.exe> -Version 1.3.0 -OutputDir <out>
```

---

## License

GPL-3.0-or-later. Third-party components (AggPasMod / Anti-Grain Geometry 2.4, pascal_jls, IJG JPEG, libwebp derivatives and others) are registered in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) with full texts in [`LICENSES/`](LICENSES/).