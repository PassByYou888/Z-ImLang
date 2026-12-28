# Z-ImLang 平台、编译器与兼容性统一规范

> 适用项目：`Z-ImLang`（Gitee：`passbyyou888/Z-ImLang`）
> 规范版本：Z 系 Gitee 开源项目《平台与编译器兼容性统一规范》v1.0（2026-12-21）
> 整理基线：`main` 分支 `v1.13.0` 版本

## 1. 规范摘要

- 项目定位：Object Pascal 图片生成语言基础库 + Lazarus/FPC 演示套件 + 原生 MCP 服务
- 实现语言：Object Pascal（FPC 3.2.2 / Lazarus 4.8 编译）
- 已验证平台与编译器：见第 3 节（只列仓库有记录者）。
- 源码设计或可移植目标：见第 4 节。
- 明确不支持或未实测：见第 4 节。
- 统一结论：Windows x64 上 Lazarus 4.8 / FPC 3.2.2 v1.13.0 八个演示（`_337`–`_344`）编译通过并逐一运行验证（MCP 端到端 49 项断言、自动匹配单元测试覆盖 2225 模板 / 70 行业、模板单元测试 2225 模板 / 136 色板通过）；`Z.ImLang.AutoMatch` 仅依赖 SysUtils/Classes/Math 等 FPC RTL 单元，并随 CLI / MCP / Studio 编译验证；字体生成与入库由独立 Z-FontStudio 项目提供，不再随本仓库编译。Linux x86_64（Ubuntu 22.04）上 FPC 3.2.2 于 v1.6.1 验证 CLI / Batch / API / MCP 四个控制台程序与 Z.ImLang 基础库（L1），MCP 完成 stdio 与 HTTP 实际渲染；v1.7.0 新增的 `Z.ImLang.ProjectFonts` 与 v1.11.0 新增的 `Z.ImLang.AutoMatch` 只依赖 FPC RTL，本轮未在 Linux 重编复测；3 个 LCL 图形界面演示与人类工作台未在 Linux 编译（未装 LCL）；macOS、FreeBSD、ARM64 与 Delphi 未验证。

## 2. 兼容性分级图例

- L1 运行级验证：已在目标 OS/CPU 上编译并实际运行测试、演示或自测通过。
- L2 编译级验证：已在目标 OS/CPU 上编译链接通过，但未运行或仅少量运行。
- L3 源码可用、未记录实测：源码或构建脚本面向该目标，但仓库内没有可核实的构建/运行记录；对外不宣称已支持。
- L4 明确不支持/不适用：编译期拒绝、文档明确不支持或不在项目职责范围。

## 3. 已验证环境

- **Windows x64**：Lazarus 4.8 / FPC 3.2.2，8/8 演示在仓库内相对路径下编译通过（v1.6 起移除内置 `_345_ImLangFontBuilder`；v1.7.0 起字体生成与入库由独立 Z-FontStudio 提供，安装包随带 `tools\zfontstudio-cli.exe`）。
  - v1.0 基线：`_337_ImLangCLI` 实测 `--version`、`--cheatsheet`、`--ref`、`-f` 运行五个示例脚本并出图；`_341_ImLangBatch` 实测输出 15 个卡包与联系表；`_342_ImLangAPI` 实测调用门面出图；`_338_ImLangStudio`、`_339_ImLangPack`、`_340_ImLangFusion` 三个 LCL 图形界面实测启动、交互与截图。
  - v1.1.0：`_343_ImLangWorkbench`（LCL 标准控件，窗体 `_343_ImLangWorkbenchForm.lfm`）启动、点击 14 个内置案例、实时预览与文档切换实测并截图；`_337_ImLangCLI` 实测 `export`/`exportall` 写出 9 种格式，PNG/WebP/BMP32/GIF/TGA 保留 alpha，JPG/PNG24/BMP24 按 matte 合成；GIF 252 色与透明索引经 System.Drawing 逐像素解码复核；`card bg=transparent` 透明卡片实测；安装包经 Inno Setup 6 打包并静默安装启动验证。29 套样式全部渲染并做视觉复检；多图融合 grid / row / column / hero / mosaic / overlay 六种布局实跑；hero 布局按 16:9 单元计算，右侧单列不裁切。
  - v1.2.0：新增 `Z.ImLang.MCP.pas`、`_344_ImLangMCP`（`imlang-mcp.exe`）与 `scripts/test-mcp.ps1`。`imlang-mcp.exe --version` 输出 `Z.ImLang MCP 1.2.0 language 1.2.0`；端到端测试启动真实 HTTP、stdio 与 Z-AgentHub 进程，**PASS=41 FAIL=0**：覆盖 `/health`、401 鉴权、`initialize`（协议 `2025-06-18`）、`tools/list`（10 工具）、`notifications` 202、畸形 JSON `-32700`、未知方法 `-32601`、未知工具 `isError`、9 格式 / 29 样式 / 15 色板、7 个内嵌示例全部渲染、卡包、多图融合（grid/overlay）、透明 PNG（color type 4/6）、`exportall` 9 文件、非法 format 拒绝、stdio 4 回复且通知不回复，以及 Z-AgentHub 注册 10 个 `mcp__imlang__*` 工具并代理渲染卡片与卡包；`_337_ImLangCLI` 与 `_343_ImLangWorkbench` 在核心库升级到 1.2.0 后重新编译通过；v1.2.0 安装包纳入 `imlang-mcp.exe` 并静默安装启动验证。
- **运行方式**：全部演示走纯软件光栅即可出图，不依赖 GPU。
- **Linux x86_64（Ubuntu 22.04，FPC 3.2.2 x86_64）**：L1 运行级验证。
  - `_337_ImLangCLI`、`_341_ImLangBatch`、`_342_ImLangAPI` 三个控制台演示用 `fpc` 从命令行源码目录直接编译并运行；5 个示例脚本全部 `ok=TRUE` 并正确出图（`card_pack` 4 图、`fusion_lab` 4 图、`canvas_shapes` 1 图、`variables` 1 图、`hello_card` 1 图）；`_341` 输出 15 张卡 + 1800x980 联系表；`_342` 输出门面 API 示例图。输出图片经 `file` 校验为正确 PNG（1200x630 RGBA / 1200x400 RGBA）。
  - v1.2.0 新增 `_344_ImLangMCP`：Linux 下 FPC 3.2.2 直接编译链接成功（需 PATH 含 `fpcres` 所在目录），产出 ELF 64-bit x86-64 可执行文件 `imlang-mcp`（16,843,144 字节，SHA-256 `9900b7c349bb6981c957ebd9e69e2f7ec38984a7dc7d41cbb38fdab0f9a1a8c8`），`--version` 输出 `Z.ImLang MCP 1.2.0 language 1.2.0`。
  - Linux stdio 实跑：`initialize` + `tools/list`（10 工具）+ `imlang_render_card`（`hero` PNG 244,335 B）成功，stdout 为合法 JSON-RPC。Linux HTTP 实跑（`127.0.0.1:19894`，token 鉴权）：`/health` 返回 `{"ok":true,"service":"imlang-mcp","transport":"streamable-http","mcp_path":"/mcp","auth":true,"tools":10,"version":"1.2.0"}`；无 token 返回 401；`initialize` 成功；`imlang_render_card`（`quote` + `sunset`，WEBP）写出 49,034 B。据此 `Z.ImLang.Export` 的 PNG/WebP 导出路径在 Linux 已实际运行验证（其余格式仅 Windows 实测）。
  - v1.6.1 重编复测（Linux x86_64，内核 6.6，FPC 3.2.2）：`_337_ImLangCLI`、`_341_ImLangBatch`、`_342_ImLangAPI`、`_344_ImLangMCP` 四个控制台演示清空输出目录后重新编译通过；`imlang-cli --version` 输出 `1.6.1`，`imlang-mcp --version` 输出 `Z.ImLang MCP 1.6.1 language 1.6.1`。CLI 实跑仓库内 21/21 个示例全部成功出图（含 `10_pack` 3 文件、`11_多图融合` 4 文件、`12_多格式导出` 9 文件、`20_系统字库.zFont`、`21_复合场景_MCP`）；`_341_ImLangBatch` 输出 `batch pack ok=TRUE cards=15` 及 16 张 PNG（15 卡 + 联系表）；`_342_ImLangAPI` 输出 `styles=69 palettes=46`、`script run ok=TRUE outputs=1 stmts=3` 并写出 PNG。MCP stdio 实跑：`initialize`（serverInfo `imlang-mcp` 1.6.1）+ `tools/list`（10 工具）+ `imlang_render_card`（中文标题「中文标题测试」PNG 207,938 B）+ `imlang_render`（含中文文案脚本 PNG），4 条回复均为纯 JSON；MCP HTTP（`127.0.0.1:19894`，Bearer 鉴权）`/health` 返回 `version=1.6.1, tools=10, auth=true`，`imlang_render_card`（quote + sunset WEBP 33,248 B）成功。证实 v1.6.1 的 UTF-8 参数与 stdio 原始字节读写在 Linux 下正常，不依赖 Windows 专用路径。
  - Linux 注意：控制台 `.lpr` 的 `uses` 首项已按 `{$IFDEF UNIX}cthreads,{$ENDIF}` 引入线程单元，否则 FPC 程序运行期报 232 错误；Unix 下 `TImMCPHttpServer` 的 `select` 使用 `fpFD_ZERO` / `fpFD_SET`（`uses Sockets, BaseUnix`），Windows 分支使用 Winsock 且启动前调用 `WSAStartup`。不要混用 Windows 下的 `.ppu`，切换平台后请清空编译输出目录重编。`Z.ImLang.Engine` 的输出路径拼接已统一用 `PathDelim`。
- **Linux 未覆盖**：三个 LCL 图形界面演示与 `_343_ImLangWorkbench` 依赖 LCL 与 Windows GDI 文字宿主，未在 Linux 编译运行；Linux 下中文文字渲染未验证（内置字体为拉丁字形）；macOS、FreeBSD、ARM64、Delphi 未验证。

## 4. 源码设计目标、未验证平台与不支持项

源码设计或可移植目标：

- `Z.ImLang.*` 八个基础库单元（含 `Z.ImLang.MCP.pas`）只依赖 Z 渲染栈与 FPC RTL，不直接调用 Windows 专用 API；MCP HTTP 服务通过 `{$IFDEF UNIX}` 区分 Unix socket 与 Winsock；`Z.ImLang.Export` 的 PNG/WebP/JPG/BMP 走现有光栅保存接口，GIF/TGA 编码器为纯 Pascal 位/字节操作。控制台演示（CLI / Batch / API / MCP）为纯 Pascal，可在具备 Z 渲染闭包的目标上移植。
- 三个图形界面演示与 `_343_ImLangWorkbench` 使用 LCL 与 Windows GDI 文字宿主（`demos/lazarus/Common/ZUIDemo.*`），仅面向 Windows LCL。

未验证或明确不支持：

- Linux GUI 演示与工作台：未在 Linux 编译（未装 LCL，且文字宿主依赖 GDI），不宣称支持。
- macOS、FreeBSD、ARM64 等其他平台：未验证，未在仓库内记录编译或运行结果，不宣称支持。
- Delphi：未验证（本轮仅按 Lazarus 4.8 / FPC 3.2.2 验证）。
- 中文文字渲染依赖宿主 GDI 文字光栅；纯控制台模式内置字体为拉丁字形，中文文案请使用图形界面演示或自行注入文字渲染器。

## 5. 编译器、语言模式与构建链

- 编译器：FPC 3.2.2（Lazarus 4.8 调用），`-MObjFPC -Scghi -O2`。
- 依赖包：LCL + LazOpenGLContext（图形界面演示）；控制台演示（含 MCP）只依赖 RTL。
- 构建入口：`lazbuild demos\lazarus\<demo>\<demo>.lpi`，单元搜索路径为相对路径 `..\Common;..\..\..\src;..\..\..\dep`。
- Linux 命令行构建（无 Lazarus 时）：在仓库根目录执行

  ```bash
  R=$PWD
  fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
    -FU/tmp/imlang_out -o/tmp/imlang_cli demos/lazarus/_337_ImLangCLI/_337_ImLangCLI.lpr
  fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
    -FU/tmp/imlang_mcp_out -o/tmp/imlang-mcp demos/lazarus/_344_ImLangMCP/_344_ImLangMCP.lpr
  ```

  `_341_ImLangBatch.lpr`、`_342_ImLangAPI.lpr` 同理；FPC 的 `-Fu/-Fi` 需传绝对路径，每次换平台/换编译器请先清空 `-FU` 输出目录。Linux 下如遇 `fpcres not found`，把含 `fpcres` 的目录加入 PATH。
- 构建产物：`demos/lazarus/Binary/`（可执行文件，含 `imlang-mcp.exe` / `imlang-mcp`）与 `demos/lazarus/Temp/`（中间文件），均由 `.gitignore` 忽略，不入库。

## 6. 变更记录

- 2026-12-26：首发 v1.0.0。Windows x64 Lazarus 4.8 / FPC 3.2.2 六个演示编译与运行验证；Linux、macOS、Delphi 标记未验证。
- 2026-12-26：v1.1.0。新增 `Z.ImLang.Export`（9 格式导出、GIF/TGA 纯 Pascal 编码、matte 合成）、`export`/`exportall` 语句与 `bg=transparent` 透明卡片；新增 `_343_ImLangWorkbench` 人类工作台（内嵌 9 篇教程 + 14 案例 + 完整参考）、程序化图标与 Inno Setup 6 安装程序；Windows x64 7/7 演示编译运行，Workbench 交互截图与安装包静默安装启动验证通过。
- 2026-12-26：v1.1 补丁版。Linux x86_64（Ubuntu 22.04，FPC 3.2.2）验证 3 个控制台演示与基础库：为 Unix 控制台程序补 `cthreads`，修复 `Z.ImLang.Engine` 在 Unix 下的输出路径分隔符，`_341`/`_342` 改用 `PathDelim` 拼接；Windows 侧重编 3 个控制台演示并回归 5 个示例脚本通过。
- 2026-12-26：v1.2.0。新增 `Z.ImLang.MCP.pas` 与 `_344_ImLangMCP` 原生 MCP 服务（stdio + Streamable HTTP、10 工具、7 内嵌示例、Bearer 鉴权、`/health`）；核心库升 1.2.0 并补充 `OutputFormat/Quality/Matte` 选项；Windows 41 项端到端测试通过、Linux x86_64 编译并完成 stdio/HTTP 实际渲染；安装包纳入 `imlang-mcp.exe`；macOS/ARM64/Delphi 与 Linux GUI 仍未验证。
- 2026-12-26：v1.3.0（Studio 2.0）。按最新 Z 系 UI 设计与 Z.DrawEngine 规范重构 `_343_ImLangWorkbench`：`.lfm` 仅声明宿主窗体与 OpenGL 视图，全部界面由 `ImLangStudioView`（5 个 Pascal 源文件/包含文件）自绘；新增活动栏、可筛选案例库、学习中心、29 张真实样式缩略图、语法着色编辑器、带标尺/网格/棋盘格与真实 Alpha 检测的实时预览、9 格式检查器、HSV/Alpha 颜色选择器、文档像素坐标状态栏；Windows x64 Lazarus 4.8 / FPC 3.2.2 编译通过，完成实机截图与点击/颜色选择/样式插入交互回归；语言核心与 MCP 服务保持 1.2.0 不变，Linux GUI 未编译。
- 2026-12-26：v1.4.0。① `_343_ImLangWorkbench` 内置原生 MCP（正常启动自动 HTTP 19892、状态栏可点击开关、`--no-mcp/--mcp-port/--mcp-token`；同 exe 支持 `--mcp` stdio 与 `--mcp-http` 无界面模式，stdio 用 Win32 标准句柄读写，仅 Windows GUI 构建需要）；② 新增 `assets/imlang.rc` + `tools/build-resource.ps1` 生成 `assets/imlang.res`，8 个 demo `.lpr` 全部 `{$R}` 嵌入图标与 1.4.0 版本信息（仅 Windows PE 资源；Linux 控制台 `fpc` 构建忽略或不使用该 .res）；③ 安装包 v1.4.0 随带 Z-AgentHub 运行时（`agenthub\`，`git archive HEAD` 干净快照 + 桌面 exe）与便携 Python（`tools\python\`），安装时生成 stdio MCP 配置与 `Z-AGENTHUB.md` 工作区规则；④ 测试：Windows `scripts/test-mcp.ps1` 41/41 通过，安装版 `scripts/test-installed-flow.py` 21/21 通过（含 mock 模型驱动的“提示词 → 智能体写 Z.ImLang 代码 → MCP 渲染出图”闭环）。语言核心与 MCP 协议版本仍 1.2.0，Linux 本轮未重编（v1.2.0 的 Linux CLI/MCP 验证结论保留，Linux GUI 不在支持范围）。
- 2026-12-27：v1.5.0。样式库 29→69 套；新增图片滤镜、16 种混合模式、文字特效与系统字体 `.zFont` 链路（`_345_ImLangFontBuilder` 加入演示套件，共 9 个 demo）；Studio 1.5 新增 4 种布局、独立预览、样式参数表单、效果面板与字体弹窗；4 个 v1.5 可执行文件与安装包构建验证，`test-mcp.ps1` 41/41、`test-installed-flow.py` 21/21 通过；Linux 沿用 v1.2.0 控制台验证结论，v1.5 未在 Linux 重编。
- 2026-12-27：v1.6.0。① 字体体系统一到独立 Z-FontBuilder：删除 `_345_ImLangFontBuilder` 源码/二进制/打包引用，运行时只读 `.zFont` 并光栅化；新增候选字体目录与多字体注册表（`font dir/name/family/file/list` + `text/para/pill/card/pack font=`），CLI `--font-dir`，MCP `font_dir/font_file/font`；Studio 字体弹窗改调外部 `zfontbuilder-cli.exe`；② 调色板 15→46 套；③ 新增 `arrow/connector`、`callout/bubble`、`hud/overlay` 复合场景原语与 `canvas theme=` 渐变起底；④ 8 个演示与安装脚本升级至 1.6.0，PE 资源版本 1.6.0，`scripts/test-mcp.ps1` 42/42 通过；Workbench 内嵌 21 个示例与 10 篇教程；Linux 沿用 v1.2.0 控制台验证结论，本轮未重编。
- 2026-12-27：v1.6.1。① Studio 字体弹窗修复中文系统字体名：CLI 入口 UTF-8 参数解码、.zFont 文件名采用 ASCII 安全 stem（非 ASCII 码元 `U<hex4>`，族名仍保留在 FontInfo）、MCP stdio 改用原始 UTF-8 字节读写；随包 Z-FontBuilder 升级至 1.1.2；② 8 个演示重编并嵌入 1.6.1 图标/PE 资源，安装包 `Z.ImLang-Workbench-Setup-1.6.1.exe` 构建并静默安装验收，`scripts/test-mcp.ps1` 42/42、`scripts/test-installed-flow.py` 24/24 通过；Linux x86_64 四个控制台演示重编并完成 CLI 21 示例、Batch/API、MCP stdio/HTTP 实跑；Linux GUI 与工作台仍不在支持范围（未安装 LCL，文字宿主依赖 GDI）。
- 2026-12-28：v1.7.0。① 字体体系接入独立 Z-FontStudio：新增 `src/Z.ImLang.ProjectFonts.pas` 工程字体打包单元（ASCII 安全命名、同内容复用、同名追加 `_2/_3`、相对路径改写、缺失报告），`TImRunOptions.BaseDir` 支持脚本基准目录；② Studio 字体弹窗升级为「字库 / 生成字体」双页，字库扫描用户与内置目录，生成页提供 6 预设调用 `zfontstudio-cli.exe` 入库；保存工程自动打包 `<工程名>.fonts/` 并显示统计；新增 `--open FILE.ims` 与无头 QA 钩子 `fontgen/fontapply/fontbuildfast/save`；③ 运行时版本、PE 资源、安装器与测试脚本升至 1.7.0，安装包随带 `tools\zfontstudio-cli.exe`（Z-FontStudio 1.0.0）、Z-AgentHub 与便携 Python；④ 验证：8 个演示重编为 1.7.0.0/1.7.0，`tests/test_project_fonts.lpr` 17 项 ALL PASS，`scripts/test-mcp.ps1` 42/42，Studio 无头全链路（FontStudio 真实生成 → 入库 → 应用 → 保存打包 → 工程拷出后用 CLI 便携渲染）通过；v1.7.0 Linux 未重编复测（沿用 v1.6.1 控制台结论）。

## v1.12.0 平台验证备注

- Windows x64 上 8 个 Lazarus 工程（`_337`–`_344`）已重编为 `1.12.0.0 / 1.12.0` 并通过单元测试与 MCP 回归；模板库扩充为 1805 个、主题扩充为 112 套，未新增平台相关依赖（仍仅使用 FPC RTL 与既有 Z.DrawEngine）。
- Linux/macOS 等平台的既有验证基线见上；本次未在非 Windows 平台重编复测。

## v1.13.0 平台验证备注

- Windows x64 上 8 个 Lazarus 工程（`_337`–`_344`）已重编为 `1.13.0.0 / 1.13.0` 并通过单元测试与 MCP 回归；模板库扩充为 2225 个、主题扩充为 136 套、行业库 70 个，未新增平台相关依赖（`Z.ImLang.Industries` 仅使用 FPC RTL，仍仅使用 FPC RTL 与既有 Z.DrawEngine）。
- 自动匹配新增行业识别与 24 套行业主题，均为纯数据/纯 Pascal 逻辑，不引入 GPU、网络或平台 API 依赖；Studio 新增无头状态 `--ui-state=autoindustry`。

## v1.14.0 平台验证备注

- 新增 `src/Z.ImLang.Graphs.pas` 仅依赖 `Z.ImLang.Surface` 与基础类型，未引入任何平台相关 API；`Z.ImLang.Syntax` / `Z.ImLang.Engine` / `Z.ImLang.MCP` / 门面单元同步更新。
- Windows x64（Lazarus 4.8 / FPC 3.2.2）8 个 Lazarus 工程重编为 `1.14.0.0 / 1.14.0`，CLI 实跑官方示例 26–35 输出 10 张图表样张；`tests/test_templates.lpr`、`tests/test_automatch.lpr` 与 `scripts/test-mcp.ps1` 回归通过。
