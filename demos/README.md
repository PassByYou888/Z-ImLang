# Z-ImLang 演示套件

本目录收录 8 个 Lazarus 4.8 / FPC 3.2.2 演示，以及示例脚本、截图与宿主公共单元。

## 目录结构

- `lazarus/_337_ImLangCLI`：命令行解释器（控制台）。
- `lazarus/_338_ImLangStudio`：卡片工作室（LCL 图形界面）。
- `lazarus/_339_ImLangPack`：卡包工厂（LCL 图形界面）。
- `lazarus/_340_ImLangFusion`：多图融合实验室（LCL 图形界面）。
- `lazarus/_341_ImLangBatch`：批量卡包生产线（控制台）。
- `lazarus/_342_ImLangAPI`：门面 API 调用示例（控制台）。
- `lazarus/_343_ImLangWorkbench`：人类图片生成语言工作台（LCL 图形界面，代码编辑 + 学习文档 + 实时预览 + 案例库 + 多格式导出）。
- `lazarus/_344_ImLangMCP`：原生 MCP 服务（控制台，stdio + Streamable HTTP，16 个工具）。
- `lazarus/Common`：LCL 图形界面演示使用的宿主公共单元（`ZUIDemo.Host.pas`、`ZUIDemo.GDIText.pas`、`ZUIDemo.IME.pas`）。
- `examples`：可直接运行的 `.ims` 脚本示例。
- `screenshots`：演示截图与示例输出图。

## 编译

在仓库根目录执行：

```powershell
lazbuild demos\lazarus\_337_ImLangCLI\_337_ImLangCLI.lpi
lazbuild demos\lazarus\_338_ImLangStudio\_338_ImLangStudio.lpi
lazbuild demos\lazarus\_339_ImLangPack\_339_ImLangPack.lpi
lazbuild demos\lazarus\_340_ImLangFusion\_340_ImLangFusion.lpi
lazbuild demos\lazarus\_341_ImLangBatch\_341_ImLangBatch.lpi
lazbuild demos\lazarus\_342_ImLangAPI\_342_ImLangAPI.lpi
lazbuild demos\lazarus\_343_ImLangWorkbench\_343_ImLangWorkbench.lpi
lazbuild demos\lazarus\_344_ImLangMCP\_344_ImLangMCP.lpi
```

可执行文件输出到 `demos/lazarus/Binary/`，中间文件输出到 `demos/lazarus/Temp/`。

## 各演示说明

### _337_ImLangCLI

命令行解释器，支持内联语句、脚本文件、输出目录与信息查询：

```powershell
_337_ImLangCLI.exe -e "card style=hero title=\"Hello\" out=\"hello.png\""
_337_ImLangCLI.exe -f ..\examples\hello_card.ims -d out
_337_ImLangCLI.exe --ref
_337_ImLangCLI.exe --cheatsheet
_337_ImLangCLI.exe --list-styles
_337_ImLangCLI.exe --list-palettes
_337_ImLangCLI.exe --list-templates
```

### _338_ImLangStudio

左侧编辑标题、副标题、正文、标签、作者、页脚、数字与引用等字段；右侧上方是样式与色板列表（核心库当前 109 套样式 / 136 套色板 / 2225 模板 / 70 行业），下方是实时预览图；按钮 `RENDER` 渲染当前卡片，`STYLE`、`THEME` 同步选中项到字段，`PACK` 直接把当前配置导出为卡包。

### _339_ImLangPack

卡包工厂：默认用 6 种不同样式生成一组卡片并显示 6 张缩略图；点击右侧色板列表切换主题后按 `BUILD PACK` 重新生成整套卡片。

### _340_ImLangFusion

多图融合实验室：先生成 4 张不同风格的源卡，右侧选择 `grid`、`row`、`column`、`hero`、`mosaic`、`overlay` 六种布局之一，调节 `GAP` 与 `RADIUS` 滑块后点 `FUSE` 得到融合图并预览。

### _341_ImLangBatch

控制台批量演示：用 15 个卡包配置批量渲染卡片，并输出一张 3 列联系表 `batch_sheet.png` 便于整体检查。

### _342_ImLangAPI

控制台 API 演示：直接调用 `ImRunText`、`ImLanguageReference`、`ZImLangVersion`、`ImStyleListText` 等门面函数，展示在 Pascal 代码中嵌入 Z.ImLang 的方式。

### _343_ImLangWorkbench

人类图片生成语言工作台（窗体在 `_343_ImLangWorkbenchForm.lfm` 中设计，正文不小于 12pt）：

- Studio 1.14.0 人类图片生成语言开发环境：深色专业界面，活动栏、案例库（35 个示例，含 10 个图表语言示例）、11 篇内嵌教程与完整语言参考、109 套样式真实缩略图（8 类筛选）、2225 个模板预设（含 420 个行业模板）、70 行业自动匹配弹窗、语法着色编辑器、带标尺/网格/透明棋盘格的实时预览、检查器、HSV/Alpha 颜色选择器。
- 4 种可切换布局：标准布局、宽预览、上下分栏、专注预览；分栏线可拖拽，窗口缩放自适应；顶栏「独立预览」可把预览拖到第二显示器，轮询刷新、Esc 关闭。
- 样式库按「全部 / 文字 / 图文 / 叠图 / 数据 / 高清 / 竖屏 / 皮肤」筛选；点击样式打开参数表单，逐字段填写后生成可编辑脚本并插入编辑器。
- 「效果」面板内置 10 个文字特效、图片滤镜、混合片段，一键插入脚本。
- 「字体」弹窗（v1.7.0 双页）：字库页列出用户字库（`data\fonts`）与内置字库中的 `.zFont`，显示字体详情，支持别名 `title/body/mono/studio` 一键「应用到脚本」；生成字体页枚举 Windows 系统字体，提供 6 个预设（`core-sharp-36` / `core-sharp-28` / `core-bold-48` / `core-italic-32` / `sample-ascii-28` / `classic-gbk-32`），调用外部独立项目 **Z-FontStudio** 的 `zfontstudio-cli.exe`（安装版位于 `tools/zfontstudio-cli.exe`）生成 `.zFont` 并入库；候选目录中的 `.zFont` 也可用 `font dir=` + `font name=` 按字体族查找。
- 工程字体随存：保存工程时自动把脚本引用的字体复制到 `<工程名>.fonts/`，ASCII 安全命名、同名不同内容追加 `_2/_3`、同内容复用，并把 `font file=` 改写为相对路径，整个工程目录可拷贝到其他平台直接渲染；支持 `--open FILE.ims` 直接打开工程。
- 顶部工具栏：「渲染 F5」「导出...」「导出全格式」「打开...」「保存...」、导出格式（9 种）、质量与 matte 设置；支持 PNG / PNG24 / WebP / JPG / BMP32 / BMP24 / GIF / TGA，保留 Alpha 透明通道。
- 点击路径：启动程序 → 样式面板筛选并点击样式 → 填写参数表单 → 生成并插入脚本 → 中间即时预览 → 顶部选 `webp` 点「导出...」保存透明素材；或点「导出全格式」一次写出 9 个文件；顶栏「字体」→ 生成字体页选字体与预设生成入库 → 字库页选中并应用到脚本 → 保存工程自动打包 `<工程名>.fonts/`。
- 数据来源：`data/examples/*.ims`、`data/docs/*.txt`、`data/thumbs/style_*.png`，通过 `tools/build_workbench_data.ps1` 生成 `ImLangWorkbenchData.pas` 打包进可执行文件。

### _344_ImLangMCP

原生 MCP 服务命令行程序（目录与可执行文件名为 `imlang-mcp.exe`，Windows / Linux 双平台，纯 Pascal）：

- 传输：`--stdio`（默认，按行 JSON-RPC 2.0）或 `--http 127.0.0.1:19892`（Streamable HTTP：`POST /mcp`、`GET /health`）。
- 常用参数：`--http-path /mcp`、`--token TOKEN`（Bearer 鉴权）、`--workspace DIR`（相对路径基准）、`--server-name NAME`、`--run-ms N`（到时停止，测试用）、`--version`、`--help`。
- 工具（16）：`imlang_capabilities`、`imlang_render`、`imlang_render_card`（支持 `template` / `image2`）、`imlang_render_pack`、`imlang_fuse_images`、`imlang_list_styles`、`imlang_list_templates`、`imlang_list_palettes`、`imlang_list_examples`、`imlang_get_example`、`imlang_language_reference`。
- 内嵌 35 个可运行示例（含 10 个 v1.14 图表示例）；支持 `font_dir`/`font_file`、`arrow`/`callout`/`hud` 复合场景原语、diagram/blueprint/kline/chart 图表原语与 `template` 场景模板。
- 点击路径 / 调用路径：启动 `imlang-mcp.exe --http 127.0.0.1:19892 --token mcp-demo-token` → 浏览器或 curl 访问 `http://127.0.0.1:19892/health` 确认 `tools=16` → MCP 客户端接入 `http://127.0.0.1:19892/mcp`，或按 `integrations/z-agenthub/` 注册到 Z-AgentHub。
- 测试：`powershell -ExecutionPolicy Bypass -File scripts\test-mcp.ps1`（真实 HTTP/stdio/Z-AgentHub 进程，49 项断言）。
- 文档：[`docs/MCP_API.md`](../docs/MCP_API.md)、[`docs/MCP_PRODUCT_DESIGN.md`](../docs/MCP_PRODUCT_DESIGN.md)。

### 外部字体工具：Z-FontStudio

v1.6 起 ImLang 不再内置字体构建器；v1.7.0 起字体统一由独立开源项目 **Z-FontStudio** 的 `zfontstudio-cli.exe` 生成与管理工作台 `.zFont`：

```powershell
zfontstudio-cli.exe --version
zfontstudio-cli.exe fonts --json --limit=200
zfontstudio-cli.exe build Tahoma --preset=sample-ascii-28 --out=demos\fonts --overwrite --json
zfontstudio-cli.exe build "Microsoft YaHei" --preset=classic-gbk-32 --out=demos\fonts --overwrite --json
```

- 常用命令：`fonts --json --limit=N` 枚举系统字体；`build <族名> --preset=<预设> --out=<目录> --overwrite --json` 生成 `.zFont`；`--version` / `--help` 查看版本与用法。
- 安装版随包位于 `tools\zfontstudio-cli.exe`，Studio 字体弹窗可直接调用。
- 示例：`data/examples/20_系统字库.zFont.ims`（候选字体目录 + 多字体）与 `data/examples/21_复合场景_MCP.ims`（箭头/callout/HUD 复合场景）。
- 随仓 ASCII 字体样本：`demos/fonts/Tahoma_32(ASCII).zFont`、`Courier_New_30(ASCII).zFont`、`Segoe_UI_44(ASCII).zFont`。

## 示例脚本

- `examples/hello_card.ims`：最小可用卡片。
- `examples/card_pack.ims`：一个 `pack` 生成 4 张不同样式卡片。
- `examples/fusion_lab.ims`：先生成 3 张源卡，再用 `fuse layout=hero` 融合。
- `examples/canvas_shapes.ims`：画布、渐变面板、斜纹、文字、标签、星形、圆环、暗角与噪点综合示例。
- `examples/variables.ims` 与 `examples/parts/badge.ims`：变量、插值默认值、`include` 片段示例。

## 截图

根目录 README 末尾直接嵌入了 Demo 图库；完整文件均位于 `screenshots/`：

- Studio 1.11.0：`studio_v180_catdata.png`、`studio_v180_cathd.png`、`studio_v180_catstory.png`、`studio_v180_catskin.png`、`studio_v180_tpl_kpi.png`、`studio_v180_tpl_story.png`（109 样式 / 582 模板 / 64 色板）
- Studio 1.7.0：`studio_v170_fontlib.png`（Z-FontStudio 字库页：内置 `.zFont` 列表、元数据、别名与应用）、`studio_v170_fontgen.png`（系统字体 + 6 预设生成页）、`studio_v170_fontflow.png`（生成入库、应用、保存工程并打包 `<工程名>.fonts/` 全链路）
- Studio 1.6.1：`studio_v161_cjk.png`（中文系统字体名「微软雅黑」一键构建 .zFont 并应用）
- Studio 1.6：`studio_v16_styles.png`
- v1.6 字体与 MCP 复合场景：`demo_v16_fonts.png`、`demo_v16_composite_scene.png`
- Studio 1.5：`studio_v15_styles.png`、`studio_v15_styleform.png`、`studio_v15_styleform_insert.png`、`studio_v15_effects.png`、`studio_v15_font.png`、`studio_v15_stacked.png`、`studio_v15_focus.png`
- v1.5 语言能力出图：`demo_v15_photo_hero.png`、`demo_v15_editorial.png`、`demo_v15_text_effects.png`、`demo_v15_photo_filter.jpg`、`demo_v15_multi_layer.png`、`demo_v15_custom_font.png`
- MCP 与生产线实跑：`mcp_card.png`、`mcp_pack_fusion.png`、`mcp_hub_proxy_card.png`、`fusion_lab_hero.png`、`batch_contact_sheet.png`
- Studio 2.0：`_343_ImLangStudio2_1.png` 至 `_343_ImLangStudio2_6_alpha.png`
- 旧版界面：`_338_ImLangStudio_1.jpg` 至 `_3.jpg`、`_339_ImLangPack_1.jpg` 至 `_3.jpg`、`_340_ImLangFusion_1.jpg` 至 `_2.jpg`、`_343_ImLangWorkbench_1.png`

## 平台说明

八个演示均已在 Windows x64、Lazarus 4.8 / FPC 3.2.2 上编译并运行验证；Linux x86_64（Ubuntu 22.04，FPC 3.2.2）已验证 `_337_ImLangCLI`、`_341_ImLangBatch`、`_342_ImLangAPI`、`_344_ImLangMCP` 四个控制台演示的编译与运行出图（MCP 完成 stdio 与 HTTP 实际渲染），三个 LCL 图形界面演示与人类工作台仅支持 Windows；字体生成与入库由独立项目 Z-FontStudio 提供。详见根目录 [`PLATFORM_COMPATIBILITY.md`](../PLATFORM_COMPATIBILITY.md)。