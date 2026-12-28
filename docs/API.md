# Z.ImLang API 参考（v1.14.0）

十个基础库单元位于 `src/`（含原生 MCP 服务单元、工程字体打包单元与自动匹配单元），门面单元为 `src/Z.ImLang.pas`。在工程 `OtherUnitFiles` 中加入 `src`（以及 Z 渲染闭包 `src`、`dep`）即可 `uses Z.ImLang;`。

## 1. 门面函数（Z.ImLang.pas）

- `function ZImLangVersion: string;` 返回版本字符串，例如 `1.14.0`。
- `function ImRunText(const Src: string; const OutputDir: string = ''): TImRunResult;` 执行一段脚本文本；`OutputDir` 为空时使用当前目录。返回 `TImRunResult`，含 `Ok`、`Outputs`、`Diags`、`StmtCount`。
- `function ImRunScriptFile(const FileName: string; const OutputDir: string = ''): TImRunResult;` 读取并执行脚本文件。
- `function ImLanguageReference: string;` 返回多行语言参考文本（由结构化的单元信息生成）。
- `function ImCheatSheet: string;` 返回速查文本。
- `function ImStyleListText(const Sep: string = ', '): string;` 返回全部样式名。
- `function ImPaletteListText(const Sep: string = ', '): string;` 返回全部调色板名。
- `const ImPaletteNames: string;` 逗号分隔的调色板名常量（不是数组；需要拆分时用 `ImSplit(ImPaletteNames, ',')`）。

调用示例（节选自 `_342_ImLangAPI`）：

```pascal
uses Z.ImLang;

var
  R: TImRunResult;
  Src: string;
begin
  Src :=
    'canvas 1200x630 bg=#0f172a' + LineEnding +
    'text "Hello from Pascal" 80 120 size=72 color=#ffffff' + LineEnding +
    'save "api_script.png"';
  R := ImRunText(Src, 'imlang_out\api');
  if R.Ok then
    WriteLn('outputs=', Length(R.Outputs));
end;
```

## 2. 底层接口

### Z.ImLang.Types.pas

基础类型：颜色 `TImRGBA`、点与矩形、字符串数组、`TImDiag`（`Line`、`Col`、`Msg`、`Fatal`）、`TImDiags`、`TImRunOptions`（`OutputFile`、`OutputDir`、`Width`、`Height`、`Theme`、`Quiet`、`OutputFormat`、`Quality`、`Matte`）、`TImRunResult`。v1.6 增加 `FontDir`（候选字体目录，`;`/`|` 分隔）与 `FontFile`（预加载 `.zFont`）。v1.2.0 新增 `OutputFormat/Quality/Matte`，让内嵌自动保存（未在脚本中写 `out=` 时）与 `save/export` 遵循调用方指定的格式、质量与 matte 底色。

### Z.ImLang.Syntax.pas

词法与语法解析：`TImStmt`（`Kw`、`KwRaw`、`Args`、`Line`、`Col`）、`TImArgs`（`Items`、`PosList`）以及参数读取辅助 `ImArg`、`ImArgInt`、`ImArgFloat`、`ImArgBool`、`ImArgAt`、`ImArgHas`、`ImSplit`、`ImSplitAny`、`ImTrim`、`ImParseScript`。

### Z.ImLang.Surface.pas

绘制表面 `TImSurface`：`Clear`、`Rect`、`RoundRect`、`RoundRectEx`、`Ellipse`、`StrokeEllipse`、`Line`、`PolyLine`、`Polygon`、`Star`、`DrawImage`、`DrawText`、`Paragraph`、`Pill`、`Vignette`、`Noise`、`Blur`、`Stripes`、`Grid`、`Dots`、`Rings`、`Fade`、`SaveToFile` 等；颜色解析 `ParseColor` / `ImParseColor`。v1.6 新增字体注册表：`RegisterFont(Name, Path, Activate)`、`UseFontAs(Name, Path)`、`SelectFont(Name)`、`HasFont`、`ResetFont`、`FontName`、`FindFontSlot`，支持多 `.zFont` 并存与按别名切换。

### Z.ImLang.Catalog.pas

卡片模板与调色板注册表：`ImCardStyleCount`、`ImCardStyleName`、`ImStyleExists`、`ImCanonStyle`、`ImPaletteOf`、`ImDrawCardWithPalette`、`ImCardFieldsInit`。

### Z.ImLang.Export.pas

统一多格式导出层（纯 Pascal，无外部运行时依赖）：

- `function ImExportNormalizeFormat(const S: string): string;` 规范化格式名：`png`、`png24`、`webp`、`webplossy`、`jpg`、`bmp`、`bmp24`、`gif`、`tga`（支持 `jpeg`、`webp-lossy`、`bmp32` 等别名及带点扩展名）。
- `function ImExportFormatList: string;` 返回可导出格式列表文本。
- `function ImExportKeepsAlpha(const Format: string): Boolean;` 判断格式是否保留 alpha 通道（png/webp/webplossy/bmp/gif/tga 为 True）。
- `function ImExportRaster(Ras: TMRaster; const FileName, FormatStr: string; Quality: Integer; const Matte: TImRGBA; out Res: TImExportResult): Boolean; overload;` 将光栅写入指定格式；`Quality` 1..100 用于 JPG 与 WebP 有损，`Matte` 是无 alpha 格式的合成底色。`TImExportResult` 含 `Ok`、`Format`、`Bytes`、`Note`。另有不带 `Matte` 的重载（默认白色）。
- `function ImExportAll(Ras: TMRaster; const BaseNoExt: string; Quality: Integer; const Matte: TImRGBA; out Files: TImStringArray): Integer;` 一次写出 9 个文件（`.png`、`.24.png`、`.webp`、`.lossy.webp`、`.jpg`、`.bmp`、`.24.bmp`、`.gif`、`.tga`），返回写入数量。

`TImSurface.SaveToFileEx(FileName, Format, Quality, Matte, ExportRes)` 与脚本 `export` / `exportall` 语句都调用这一导出层。

### Z.ImLang.Engine.pas

解释器：`TImRunOptions`、`ImDefaultOptions`、`ImRunScript`、`ImRunFile`、`ImRunFileSimple`；单条语句执行由内部解释器完成，外部一般通过门面或这些函数调用。v1.1 新增 `export` 与 `exportall` 语句，`save` 支持 `format=`、`quality=`、`matte=` 选项。

### Z.ImLang.MCP.pas（v1.2.0 新增）

原生 MCP 服务单元，不依赖第三方网络库：

- `TImMCPCore`：构造 `Create(const AServerName, AWorkspace: string)`；`HandleJson(const AReqText: string; out ARespText: string): Boolean` 处理一行 JSON-RPC 2.0（无回复的通知返回 False 且 `ARespText` 为空）；属性 `Workspace`。内部实现 MCP `initialize`、`notifications/*`、`tools/list`、`tools/call`，内置 16 个工具、7 个可运行示例与语言参考。
- `TImMCPHttpServer`：构造 `Create(ACore: TImMCPCore; const ABindAddr: string; const APath: string = '/mcp'; const AToken: string = '')`（`ABindAddr` 形如 `127.0.0.1:19892`）；`Start: Boolean` / `Stop`；属性 `BindHost`、`Port`、`Path`、`LastError`、`RequestCount`。提供 `POST <Path>`（JSON-RPC）、`GET /health`（健康状态，无需鉴权）、`OPTIONS` 204 与 Bearer / `X-MCP-Token` 鉴权。
- 常量：`C_IMLANG_MCP_PROTOCOL_DEFAULT='2025-06-18'`、`C_IMLANG_MCP_VERSION='1.14.0'`、`C_IMLANG_MCP_TOOL_COUNT=16`、`C_IMLANG_MCP_HTTP_PATH='/mcp'`。
- 工具调用的返回信封与各工具参数见 [`MCP_API.md`](MCP_API.md)。

## 3. 典型集成方式

1. **脚本驱动**：把 `.ims` 脚本交给 `ImRunScriptFile`，读取 `R.Ok`、`R.Outputs` 与 `R.Diags`。
2. **文本驱动**：在软件里拼接语句字符串交给 `ImRunText`，适合模板填空、批量换文案。
3. **模板驱动**：直接用 `ImPaletteOf` + `ImDrawCardWithPalette` 绘制单张卡片，或调用 `TImSurface` 原语完全自绘。
4. **嵌入图形界面**：参考 `_338_ImLangStudio`、`_339_ImLangPack`、`_340_ImLangFusion` 与 `_343_ImLangWorkbench` 的窗体实现，把脚本编辑、学习文档、实时预览与多格式导出绑定到门面调用。
5. **接入 AI 客户端（MCP）**：运行 `imlang-mcp --stdio` 或 `imlang-mcp --http 127.0.0.1:19892 --token ...`，由 MCP 客户端调用 `imlang_render_card` / `imlang_render` / `imlang_render_pack` / `imlang_fuse_images` 等 16 个工具；协议与参数见 [`MCP_API.md`](MCP_API.md)。
## v1.5.0 接口增量
- `TImImageFx`（`Z.ImLang.Surface.pas`）：`Brightness / Contrast / Saturation` 改为倍率语义（默认 1.0），新增 `Hue / Blur / Sharpen / Pixelate / Vignette / Grain / Invert / Sepia / Duotone / DuoDark / DuoLight / FlipX / FlipY`；`ImImageFxInit` 返回中性滤镜，`ImImageFxIdentity` 判断是否无效果。
- `TImImageFx` 通过 `TImSurface.DrawImageEx` 应用；16 种混合模式由 `TImBlendMode` / `ImBlendOf` 映射到 AGG 图像混合。
- `TImTextFx`：`Shadow* / StrokeW / StrokeColor / GlowW / GlowColor / Spacing / Uppercase`，由 `TImSurface.TextEx` 渲染。
- `TImSurface.UseFont(Path)` / `HasCustomFont` / `FontPath`：加载 `.zFont` 字库并替换文本光栅器；`TImRunOptions.FontFile` 可在运行脚本前预加载字库。
- `Z.ImLang.Catalog.pas`：109 套样式（v1.8 起含 data / hd / wide / story / skin 分类），提供 `ImCardStyleCat / ImCardStyleDesc / ImCardStyleFields / ImCardStyleCount / ImCardStyleDefaultW / ImCardStyleDefaultH / ImCardStyleScene / ImStyleSampleField` 查询接口。
- `Z.Agg.pas` 修复：`TAggSpanConvImageBlend.Convert` 按 `SizeOf(TAggColor)`（5 字节）步进，修复图片半透明/混合模式下的像素错位与半幅花屏。
- 新增 `_345_ImLangFontBuilder` 工具（系统字体 → `.zFont`；v1.6 已移除外置，现由独立 Z-FontStudio 提供），MCP 新增/扩展参数见 `docs/MCP_API.md`。

## v1.6.0 接口增量
- `Z.ImLang.Surface.pas`：新增 `TImFontSlot` 字体槽与 `RegisterFont / UseFontAs / SelectFont / HasFont / ResetFont / FontName / FindFontSlot`；修复 `EnsureSurfaceFont` 加载成功却返回 False 的缺陷。
- `Z.ImLang.Types.pas`：`TImRunOptions` 新增 `FontDir`、`FontFile`。
- `Z.ImLang.Engine.pas`：解释器新增候选字体目录登记与解析（`font dir= / font list / font name= / font family= / font file= / as=`）、`text/para/pill/card/pack` 的 `font=` 别名切换、`canvas theme=` 主题渐变起底，以及 `arrow|connector`、`callout|bubble`、`hud|overlay` 原语；`ImLangVersion='1.6.0'`。
- `Z.ImLang.Catalog.pas`：调色板 15 → 46 套，`ImPaletteNames` 同步。
- `Z.ImLang.MCP.pas`：`C_IMLANG_MCP_VERSION='1.6.0'`；`imlang_capabilities` 增加 `scene_primitives`（30 个原语名）、`palette_count`、`font_system`；`imlang_render` 增加 `font_dir`/`font_file`，`imlang_render_card`/`imlang_render_pack` 增加 `font`/`font_dir`/`font_file`。
- 字体构建器 `_345_ImLangFontBuilder` 已从仓库移除，改由独立开源字体项目承担（v1.7.0 起为 **Z-FontStudio**，`zfontstudio-cli.exe`）；`Z.ImLang` 运行时只负责 `.zFont` 读取与光栅化。

## v1.7.0 接口增量
- `src/Z.ImLang.ProjectFonts.pas`（新增）：工程字体打包单元。
  - `ImParseFontFileDirective(const Line: string): TImFontDirective`：解析 `font file= / src= / 位置路径` 行，返回 `IsFontFile`、`FilePath`、`Alias`。
  - `ImProjectFontsDirName(const ProjectFile: string): string`：返回工程旁 `<工程名>.fonts` 目录名。
  - `ImSafeFontFileStem(const FileName: string): string`：生成 ASCII 安全文件名 stem（非 ASCII 码元转 `U<hex4>`）。
  - `MakeImFontFileLine(const RelPath, Alias: string): string`：生成规范 `font file="..." as="..."` 行。
  - `ImPackageProjectFonts(var Code: string; const ProjectFile, SourceBaseDir: string; const SearchDirs: array of string; out Report: string; out CopiedCount, ReusedCount, MissingCount: Integer): Boolean`：把脚本引用的 `.zFont` 复制到 `<工程名>.fonts/`，同内容复用、同名不同内容追加 `_2/_3`，并把指令改写为相对路径；无缺失返回 True。
- `src/Z.ImLang.Engine.pas`：`TImRunOptions` 增加 `BaseDir`（脚本引用解析基准目录）；`ImLangVersion='1.7.0'`。
- `src/Z.ImLang.MCP.pas`：`C_IMLANG_MCP_VERSION='1.7.0'`；`font_dir` 与 `font_system` 描述改为 Z-FontStudio `.zFont` 口径。
- `tests/test_project_fonts.lpr`（新增）：工程字体打包回归测试 17 项（解析、Unicode ASCII-safe、重名 `_2`、同内容复用、保存/另存为、缺失报告等）。
- `demos/lazarus/_343_ImLangWorkbench`：新增 `--open FILE.ims`，字体弹窗字库/生成双页 UI，保存工程时调用 `ImPackageProjectFonts`。


## v1.8.0 接口增量

- `Z.ImLang.Catalog` 新增模板注册与解析接口：
  - `ImTemplateCount: Integer`、`ImTemplateName(Idx)`、`ImTemplateStyle(Idx)`、`ImTemplateScene(Idx)`、`ImTemplateTheme(Idx)`、`ImTemplateWidth(Idx)`、`ImTemplateHeight(Idx)`。
  - `ImResolveTemplate(Name, Style, W, H, Theme)`、`ImResolveCardKind(Name, Style, DefW, DefH, DefTheme)`：统一的样式/模板解析入口；模板名优先于同名样式。
  - `ImCardStyleDefaultW(Idx)`、`ImCardStyleDefaultH(Idx)`、`ImCardStyleScene(Idx)`：样式默认尺寸与场景；`ImStyleSampleField(Style, Field, DataDir)` 返回样式专属示例字段。
- `ImCardStyleCount = 109`、`ImTemplateCount = 61`、`ImPaletteNames` 共 64 套。
- `Z.ImLang.Engine`：`ImLangVersion = '1.8.0'`；`card` 语句支持 `template=NAME`，无显式 w/h/theme 时采用模板默认尺寸与推荐主题。
- `Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.8.0'`、`C_IMLANG_MCP_TOOL_COUNT = 14`；新增 `imlang_list_templates`；`imlang_render_card` 新增 `template` 与 `image2` 参数；`imlang_capabilities` 新增 `templates`、`template_count`、`style_count`。

## v1.9.0 接口增量（zSD / LLM 集成）

- 新增单元 `Z.ImLang.Integrations`：`ImSDHealth`、`ImSDRequestInit`、`ImSDGenerate`、`ImLLMResolveConfig`、`ImLLMHealth`、`ImLLMChat`、`ImComposeSystemPrompt`、`ImJsonEscape/ImJsonQuote/ImJsonGetStr` 等。
- `Z.ImLang.Engine`：`ImLangVersion = '1.9.0'`；新增语句 `sd_image` / `ai_image`、`llm` / `ai_text`、`llm_script` / `ai_script`。
- `Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.9.0'`、`C_IMLANG_MCP_TOOL_COUNT = 14`；新增 `imlang_sd_status`、`imlang_sd_generate`、`imlang_ai_compose`；`imlang_capabilities` 增加 `sd_api`、`llm_api`、`ai_chain`。
- 环境变量：`Z_SD_API_URL`（默认 `http://127.0.0.1:8795`）、`Z_SD_API_TOKEN`、`Z_IMLANG_LLM_URL`、`Z_IMLANG_LLM_MODEL`、`Z_IMLANG_LLM_KEY` / `OPENAI_API_KEY`。

## v1.10.0 接口增量（自动匹配模式）

- 新增单元 `Z.ImLang.AutoMatch`：
  - `TImAutoProfile`：数据画像（`Title`、`Subtitle`、`Tag`、`Body`、`Number`、`Quote`、`Author`、`Date`、`Footer`、`Items`、`Paragraphs`、`Metrics`、`TableRows`、`Images`、`AvatarIndex`、`TextChars`、`MetricCount`、`TableRowCount` 等）。
  - `TImAutoCandidate`：候选模板（`Template`、`Style`、`Theme`、`W`、`H`、`Score`、`Reason`）。
  - `TImAutoResult`：`Ok`、`Profile`、`Candidates`、`SelectedIndex`、`Selected`、`ScriptPath`、`ImagePath`、`Script`、`Error`、`Intent`、`RenderOk`、`Outputs`。
  - `ImAutoAnalyze(const DataSource, InlineText, Intent: string; TopN: Integer; out Res: TImAutoResult): Boolean`：只分析画像并给模板打分，不写文件。
  - `ImAutoRun(const DataSource, InlineText, Intent, ThemeOverride, OutDir, OutName: string; TopN: Integer; Render: Boolean; out Res: TImAutoResult): Boolean`：完整流水线：分析 → 选模板 → 填槽 → 复制图片到 `<OutName>.assets/` → 写 `<OutName>.ims` → 可选渲染 `<OutName>.png`。
  - `ImAutoProfileLine(const P: TImAutoProfile): string`：返回中文画像摘要（文本字符数 / 图片数 / 指标数 / 表格行数）。
- 数据源：目录（递归 3 层、最多 400 文件，忽略 `.git/node_modules/__pycache__/release/demos/assets` 与隐藏文件）、单文件或内联文本；支持图片 `.png/.jpg/.jpeg/.webp/.bmp/.gif/.tga/.tif` 与文本 `.txt/.md/.csv/.tsv/.json/.log/.ini/.yaml/.yml/.xml/.html/.rst`。
- `Z.ImLang.Engine`：`ImLangVersion = '1.10.0'`。
- `Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.10.0'`、`C_IMLANG_MCP_TOOL_COUNT = 15`；新增 `imlang_auto_compose`（参数 `data_path` / `text` / `intent` / `top` / `theme` / `output_file` / `script_file` / `render`）。
- CLI：`imlang-cli --auto <路径> [--auto-text <文本>] [--intent <意图>] [--top N] [--name <基点名>] [--no-render]`。
- Studio：顶栏「自动匹配」弹窗；无头状态 `--ui-state=auto` / `autorun` / `autoinsert`。

## v1.12.0 接口增量（1805 模板 / 112 主题 / 2K·4K）

- `src/Z.ImLang.Catalog.Registry.inc` 扩充到 1805 个模板（61 个精选 + 1744 个生成预设），仍使用 `ImTemplateCount` 与既有访问函数；模板新增普通多主题、720P/1080P 多主题、2K QHD（2560×1440）、4K UHD（3840×2160）与竖屏多主题预设。
- `Z.ImLang.Catalog`：`ImPaletteNames` 扩充到 112 套（新增 24 套高清/高级主题与 24 套普清/办公报告主题），`ImPaletteOf` 同步支持。
- `Z.ImLang.AutoMatch`：按 1805 个模板打分，新增 2K/4K 意图加分（`2k/1440/qhd/2.5k`、`4k/2160/uhd/超清`），普通 1080 意图仍优先 1080P。
- `Z.ImLang.Engine`：`ImLangVersion = '1.12.0'`；`Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.12.0'`、`C_IMLANG_MCP_TOOL_COUNT = 15`。
- Studio：模板页 `hd` 筛选汇总全部高清横屏模板（≥1280×720 且 W>H，含 2K/4K），`story` 筛选汇总全部竖屏模板（H>W）；无头状态新增 `--ui-state=templatehd`、`--ui-state=templatestory`。

## v1.11.0 接口增量（模板库扩充到 582 个）

- 新增 `src/Z.ImLang.Catalog.Registry.Curated.inc`（61 个精选模板）与 `scripts/gen_template_registry.py`（从 `Z.ImLang.Catalog.pas` 的 109 套样式生成 521 个全尺寸预设，合并为 `Z.ImLang.Catalog.Registry.inc`），`ImTemplateCount = 582`。
- `Z.ImLang.AutoMatch`：`AutoScoreTemplate` 增加人物/团队/简历、价格/促销、金句/引语、清单/步骤/时间线、代码/终端、公告/更新、摄影图文、叠图/拼贴等通用关键词加分；排序后按基样式去重抽取 TopN。
- `Z.ImLang.Engine`：`ImLangVersion = '1.11.0'`；`Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.11.0'`、`C_IMLANG_MCP_TOOL_COUNT = 15`。
- `Z.ImLang.Catalog`：修复 `ImgFx` 基准值（`Brightness=1+Bright`、`Contrast=1+Contrast`、`Saturation=(1+Sat)*(1-Gray)`）、`StyleHero` 标签胶囊 `PW/PH` 别名覆盖与长标题/数字重叠、`collage` 标题压图。

## v1.13.0 接口增量（70 行业 / 2225 模板 / 136 主题）

- 新增单元 `Z.ImLang.Industries.pas`（数据在 `Z.ImLang.Industries.Data.inc`）：`ImIndustryCount`、`ImIndustryRecAt`、`ImDetectIndustries`、`ImIndustryLine`、`ImIndustryCatalogText`，提供 70 个行业的中英文关键词识别、行业行文本与目录文本。
- `src/Z.ImLang.Catalog.Registry.inc` 扩充到 2225 个模板（61 个精选 + 420 个行业模板 + 1744 个生成预设），模板记录带 `Industry` 字段；`ImTemplateIndustry` 可查询行业归属，原有 `ImTemplateCount` / 访问函数不变。
- `Z.ImLang.Catalog`：`ImPaletteNames` 扩充到 136 套（原 112 套 + 24 套行业主题），`ImPaletteOf` 同步支持。
- `Z.ImLang.AutoMatch`：先按 70 行业关键词识别并累计行业加分，`TImAutoResult` 新增 `IndustryLine` 与 `Industries` 列表；仅在 `Score >= 20` 且非 `data` 行业时命中行业模板，保留 2K/4K 意图约束。
- `Z.ImLang.Engine`：`ImLangVersion = '1.13.0'`；CLI 新增 `--list-industries`；`Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.13.0'`、`C_IMLANG_MCP_TOOL_COUNT = 16`，新增 `imlang_list_industries`，`imlang_capabilities` 新增 `industry_count=70`。
- 测试：`tests/test_templates.lpr`（2225 模板 / 136 色板）、`tests/test_automatch.lpr`（2225 模板 / 70 行业）、`scripts/test-mcp.ps1`（49 项）通过。

## v1.14.0 接口增量（图表语言）

- 新增单元 `src/Z.ImLang.Graphs.pas`：实现 `diagram`（节点形状、边、泳道、自动分层与回边绕行）、`blueprint`（房间、墙体、门窗、尺寸）、`kline`（蜡烛、成交量、均线）与 `chart`（9 类统计图）的解析结果渲染与布局。
- `Z.ImLang.Engine`：`ImLangVersion = '1.14.0'`；ExecStmt 新增 `diagram` / `blueprint` / `kline` / `chart` 及 `linechart/barchart/piechart/areachart/radarchart` 分支，支持缩进 `key=value` 续行。
- `Z.ImLang.Syntax`：修复逗号分隔参数死循环；新增续行合并。
- `Z.ImLang.MCP`：`C_IMLANG_MCP_VERSION = '1.14.0'`、`C_IMLANG_MCP_TOOL_COUNT = 16`；`scene_primitives` 增加图表关键字；工具数不变。
- `Z.ImLang.pas`：`ImCheatSheet` 与 `ImLanguageReference` 补充图表语法与示例。
- 测试：8 个 Lazarus 工程重编为 `1.14.0.0 / 1.14.0`；`tests/test_templates.lpr`、`tests/test_automatch.lpr`、`scripts/test-mcp.ps1` 回归通过。
