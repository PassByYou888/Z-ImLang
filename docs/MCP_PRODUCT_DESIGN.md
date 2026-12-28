# Z.ImLang MCP 产品设计与评审记录（v1.2–v1.8）

> 工具：Z.ImLang 原生 MCP 服务（`imlang-mcp`）  
> 版本：1.8.0（2026-12-28，模板库与 61 场景模板；原立项日期 2026-12-26）  
> 依据：Z-KB `92_TOOL_PRODUCT_DESIGN/README.md`（工具即产品 10 条 / 标准 10 步 / DoD 六组证据）  
> 定位：在 v1.1.0 图片生成语言基础库与人类工作台之上，增加**原生 MCP 支持**；不另起一套服务框架，直接复用 Z 系既有 MCP 协议实践与 Z-AgentHub 入口。

## 1. 立项卡（一句话产品定义）

**让任何支持 MCP 的 AI 客户端，通过 11 个结构化工具，把纯文本直接变成卡片、卡包与多图融合成品图（9 种格式、支持 Alpha 透明），无需外部运行时与云端依赖。**

- **目标用户**：使用 Claude Desktop / Cursor / Z-AgentHub 等 MCP 客户端的 AI 助手与自动化开发者；需要批量制图但不想维护 Python/Pillow/浏览器截图链路的团队。
- **核心场景**：对话中一句话生成宣传卡片；按字段生成整套卡包；把多张图片融合为一张；让 AI 自己查语法、查样式、查色板、取可运行示例再渲染。
- **真问题**：语言模型擅长写文本但不擅长直接产出确定性图片；外部方案要么依赖重型运行时，要么无法稳定控制排版、导出格式与透明通道。
- **现有替代**：Python Pillow 脚本、HTML+无头浏览器截图、SaaS 设计 API、手工排版。
- **差异价值**：单一原生可执行文件；纯 Object Pascal，无 Python/Node/浏览器依赖；109 样式 + 64 色板 + 61 场景模板 + 6 融合布局 + 9 导出格式；stdio 与 Streamable HTTP 双传输；结构化 JSON 输出，可直接被 AI 客户端解析。
- **成功指标**：11 个工具全部可调用；`imlang_capabilities` → `imlang_render_card` 两步出图；9 格式与 Alpha 实测通过；Z-AgentHub 代理调用出图；Windows x64 与 Linux x86_64 双平台编译并实跑。
- **本版不做**：不修改人类工作台 GUI（仍为 v1.1 工作台，继续可用）；不做 OAuth / 多租户权限；不做 SSE 流式响应；不做云托管；不提供任意文件管理工具。

## 2. 需求求证（5W1H1V / JTBD / PSP）

- **What**：Z.ImLang 的原生 MCP 工具面，覆盖能力发现、结构化渲染、脚本渲染、卡包、融合、目录查询与参考文档。
- **Who**：MCP 客户端中的 AI 助手；通过 Z-AgentHub 接入的统一智能体；命令行自动化脚本。
- **When**：需要在对话/工作流内即时生成图片，而不是人工写脚本再运行。
- **Where**：本地回环 HTTP（默认 `127.0.0.1:19892/mcp`）或客户端托管的 stdio 子进程。
- **Why**：让 AI 的文本能力直接落到可交付的图片文件；同时保持输出可验证（返回文件路径、字节数、诊断）。
- **How**：JSON-RPC 2.0；工具参数以结构化字段或完整 Z.ImLang 脚本传入；复用核心库 `Z.ImLang.Engine/Export/Catalog`。
- **Value**：一份渲染内核同时服务人类（Workbench/CLI）与 AI（MCP），能力不分裂。
- **JTBD**：当我在 AI 对话里需要一张宣传卡片或一组卡包时，我希望直接调用工具拿到可用图片文件，而不是复制代码去别处运行。
- **PSP**：问题真实（已有 v1.1 核心库与工作台，仅缺机器调用面）；方案可行（zShell 已有原生 Pascal MCP HTTP/stdio 实践）；价值可验证（Z-AgentHub 端到端实测）。
- **关键假设与验证**：① 原生 Pascal socket 可跨 Windows/Linux —— 实测通过（Windows Winsock 初始化补丁；Linux `fpFD_ZERO/fpFD_SET/fpSelect` 修正）；② Z-AgentHub `sources.mcp_servers` 可直接接入 —— 实测 11 个 `mcp__imlang__*` 工具注册并代理渲染成功；③ 11 个工具足够覆盖制图主路径 —— 25 个内嵌示例全部可运行。

## 3. 范围与优先级（MoSCoW）

- Must：原生 MCP 核心（initialize / tools/list / tools/call / notifications）；stdio 与 HTTP 双传输；11 工具；Bearer token；9 格式 + Alpha；错误码与诊断；Windows + Linux 编译运行
- Should：Z-AgentHub 集成配置与自动测试脚本；内嵌 25 个可运行示例；`imlang_language_reference` 速查/完整参考
- Could：在 Workbench GUI 内增加 MCP 开关/状态面板；SSE 事件流；批量并发请求队列
- Won't（本版）：OAuth、远程云端托管、非图片文件操作、独立 GUI 重做


## 4. PRD-lite

**问题**：Z.ImLang v1.1 只能由人通过 CLI/工作台或程序通过 Pascal API 使用，AI 助手无法直接调用。

**目标**：交付 `imlang-mcp` 原生可执行服务与 `Z.ImLang.MCP.pas` 基础库单元，让 MCP 客户端以标准 JSON-RPC 2.0 调用全部制图能力。

**非目标**：不改变语言语法（除 `Z.ImLang.Engine` 选项输出格式/质量/matte 与版本号 1.2.0）；不改 Workbench 界面；不引入第三方网络库。

**用户故事**：

1. 作为 AI 助手，我先调 `imlang_capabilities`，知道版本、格式、样式、色板和当前工作目录。
2. 作为 AI 助手，我调 `imlang_render_card` 传入 style/theme/title/subtitle/body/tag，拿到生成文件路径与字节数。
3. 作为 AI 助手，我调 `imlang_list_examples` + `imlang_get_example` 取示例脚本，再调 `imlang_render` 运行。
4. 作为 AI 助手，我调 `imlang_render_pack` 一次生成多张卡，再调 `imlang_fuse_images` 融合成一张拼图。
5. 作为运维/开发者，我在 Z-AgentHub 中注册 `imlang` MCP 源，客户端通过 Hub 调用 `mcp__imlang__imlang_*`。

**主流程**：`initialize` → `notifications/initialized` → `tools/list` → `tools/call`。

**边界与异常**：未知方法返回 `-32601`；非法 JSON 返回 `-32700`；未知工具返回 `isError=true` 与错误文本；缺脚本参数返回 `isError=true`；非法 `format` 明确拒绝；HTTP 缺/错 token 返回 401；请求体上限 8 MiB；只读/写图路径按 `--workspace` 解析相对路径。

**验收标准**：`scripts/test-mcp.ps1` 全部断言 PASS（当前 46 项 0 失败）；`scripts/test-installed-flow.py` 27 项 0 失败；Linux 使用 FPC 3.2.2 编译成功且 stdio/HTTP 各完成一次渲染；Z-AgentHub 暴露 11 个代理工具并代理生成卡片、模板与卡包。

## 5. 信息架构与任务路径

**对象模型**：`Server`（imlang-mcp 1.8.0）→ `Tool[]`（11）→ `Arguments` → `ResultEnvelope`：`{ok, statements, outputs[{path,bytes,file}], diagnostics[{line,col,fatal,message}], output_count, diag_count}`。

**导航层级 / 工具分组**：

- 发现类：`imlang_capabilities`、`imlang_list_styles`、`imlang_list_palettes`、`imlang_list_examples`、`imlang_get_example`、`imlang_language_reference`
- 渲染类：`imlang_render_card`、`imlang_render_pack`、`imlang_fuse_images`、`imlang_render`

**主任务路径（均 ≤3 步）**：

1. 对话出卡：`imlang_capabilities` → `imlang_render_card` → 读取 `outputs[0].path`。
2. 脚本制图：`imlang_list_examples` → `imlang_get_example` → `imlang_render`。
3. 卡包+融合：`imlang_render_pack` → `imlang_fuse_images`。

**状态设计**：成功（`isError=false` 且 `ok=true`、`output_count>=1`）；空脚本/无输出（`ok=false` + 诊断 + `isError=true`）；参数错误（`ok=false` + `error` 字段）；协议错误（JSON-RPC `error.code`）；HTTP 鉴权错误（401）。

## 6. 交互与状态清单

本版为 **headless MCP 服务 + 复用核心库**，没有新增或修改 LCL 窗体控件，因此不适用控件 8 态设计；人类图形界面继续由 v1.1 `_343_ImLangWorkbench` 提供（`.lfm/.pas` 未改动）。

服务状态按传输划分：

- stdio：启动向 stderr 打印 `[ready] ... tools=10`；stdout 只输出 JSON-RPC 响应；通知消息不回包；EOF 正常退出；非法行返回 `-32700`。
- HTTP：`GET /health` 返回 `{ok, service, transport, auth, tools, version}`；`POST /mcp` 返回 200 JSON（通知 202 空体）；缺/错 token 401；`OPTIONS` 204；`--run-ms` 到时优雅停止并打印 `[stopped] requests=N`。

## 7. 设计系统（协议与输出约定）

- **协议**：JSON-RPC 2.0，MCP 协议版本 `2025-06-18`，serverInfo `name=imlang-mcp`，`version=1.2.0`。
- **工具命名**：统一 `imlang_` 前缀；schema 均为 `type=object`，显式列出属性与 `additionalProperties=false`。
- **统一返回**：工具结果采用 MCP `content:[{type:"text", text:"<JSON>"}]`，`text` 内为统一 `ResultEnvelope`；错误用 `isError=true`，不抛协议异常。
- **默认值**：HTTP `127.0.0.1:19892`、路径 `/mcp`；渲染质量 92；matte 白色 `#ffffff`；默认卡片样式 `hero`。
- **安全边界**：HTTP 默认只绑定回环地址；支持 `--token` Bearer 鉴权（同时兼容 `X-MCP-Token`）；不执行 shell、不提供删除接口、只按参数输出图片或读取脚本/示例。
- **理由**：让同一套输出结构可被任何 MCP 客户端与 Z-AgentHub 解析；错误既能被 AI 读懂，也能被测试脚本断言。

## 8. 设计文件与代码（实现证据）

- 新增 `src/Z.ImLang.MCP.pas`：`TImMCPCore`（JSON-RPC 分发、工具定义与 10 工具实现、内嵌 7 示例与速查/完整参考）与 `TImMCPHttpServer`（跨平台 socket、`/health`、`/mcp`、鉴权、body 上限）。
- 修改 `src/Z.ImLang.Engine.pas`：`TImRunOptions` 新增 `OutputFormat/Quality/Matte`；`AutoSave` 与 `card/fuse` 支持多格式导出；`ImLangVersion` 升 `1.2.0`。
- 新增 `demos/lazarus/_344_ImLangMCP/_344_ImLangMCP.lpr/.lpi`：MCP CLI，参数 `--stdio/--http/--http-listen/--http-path/--token/--workspace/--server-name/--run-ms/--version/--help`。
- 新增 `scripts/test-mcp.ps1`：真实进程端到端测试（HTTP + stdio + Z-AgentHub）。
- 新增 `integrations/z-agenthub/z_agenthub.imlang.json`：可直接复用的 Z-AgentHub 接入示例。
- 仓库无 `pmmake.pms` 工程清单（本项目是库 + CLI，不是 LCL 窗体工程）；v1.1 工作台的 `.lfm/.pas` 未变更，原有 UI 红线检查结果保持有效。

## 9. 评审记录（双轨）

**客观门禁**：

- Windows x64 Lazarus 4.8 / FPC 3.2.2：`imlang-mcp.exe` 编译成功（1,250,112 bytes code）；`_337_ImLangCLI`、`_343_ImLangWorkbench` 重编成功（核心库 1.2.0 向后兼容）。
- Linux x86_64 FPC 3.2.2：`imlang-mcp` ELF 64 位编译成功（16,843,144 B，SHA-256 `9900b7c349bb6981c957ebd9e69e2f7ec38984a7dc7d41cbb38fdab0f9a1a8c8`）；stdio 生成 PNG 244,335 B；HTTP `/health` 200、无 token 401、卡片 WEBP 49,034 B。
- 端到端测试：`scripts/test-mcp.ps1` **41 PASS / 0 FAIL**（HTTP 协议与鉴权、10 工具、7 示例、9 格式、Alpha、stdio、Z-AgentHub 10 工具注册与代理渲染）。
- 实跑产物：`demos/screenshots/mcp_card.png`（MCP 渲染的产品卡）、`demos/screenshots/mcp_pack_fusion.png`（MCP 卡包+融合输出）。

**人工/评审判断**：产品定位清晰、主路径 2–3 步、错误可读、默认安全；结论 **PASS**，无未闭环 REVISE/ESCALATE。

## 10. 产品化交付与复盘

- 文档：本文件、[`MCP_API.md`](MCP_API.md)、README/README_en/llms/API/PLATFORM_COMPATIBILITY/demos README 已补充 MCP 章节。
- 安装包：Inno Setup 安装程序升级到 1.2.0，随包安装 `imlang-mcp.exe`（与 `imlang-cli.exe`、Workbench 同目录）。
- 开源发布：Gitee / GitHub v1.2.0，归档与下载入口见 Release。
- 复盘沉淀：① 跨平台 socket 必须做双平台编译验证，Windows 上 `WSAStartup` 与 Unix 上 `fpFD_*` 都是编译期不暴露、运行期才致命的坑；② PowerShell 5.1 给子进程重定向 stdin 可能带 BOM，测试脚本应写无 BOM 请求文件并重定向，而不是依赖控制台编码；③ MCP 内嵌示例应与语言语法同步测试，`exportall` 的正确语法是 `exportall "base"` 而非 `path=`。

## 11. v1.4.0 扩展：GUI 原生 MCP、程序图标与 Z-AgentHub 随包闭环

- **产品诉求**：用户希望 GUI 工具本身体系支持 MCP，而不是只有独立控制台服务；FPC 编译出来的 UI/CLI 程序本体要带独立图标；安装包要一起打包 Z-AgentHub（Z 系工作中心）和 Python 运行时，让“用户提需求 → 智能体输出 Z.ImLang 代码 → 工具通过 MCP 生成图片”走通。
- **GUI 原生 MCP**：`Z.ImLang.Workbench.exe` 直接链接 `Z.ImLang.MCP.pas`。正常启动自动监听 `127.0.0.1:19892`（冲突顺延），底部状态栏新增 `MCP · 已开启` 胶囊：显示开关状态、悬停高亮、点击启停（`TImLangStudioView.McpToggle` 回调宿主窗体 `HandleMcpToggle`，Toast 提示 URL）；启动参数支持 `--no-mcp`、`--mcp-port=`、`--mcp-token=`。同一 exe 支持无界面 `--mcp`（stdio）与 `--mcp-http`，不启动 UI。GUI 为 Windows GUI 子系统，FPC `Output/StdErr` 默认不可用，因此 stdio 模式改用 Win32 标准句柄 `ReadFile/WriteFile` 直接读写管道；HTTP 复用 `TImMCPHttpServer` 的后台监听线程，窗体析构时 `Stop`。
- **程序本体图标**：此前仅 `.lpi` 设置 `Icon` 与安装包快捷方式图标，FPC 链接出的 exe 仍是默认图标。新增 `assets/imlang.rc`（`1 ICON` + `VERSIONINFO` 1.4.0）与 `tools/build-resource.ps1`（`windres -O coff` 生成 `assets/imlang.res`），8 个 `.lpr` 全部加入 `{$R '..\..\..\assets\imlang.res'}`；实测 8 个 exe 的 `ExtractAssociatedIcon` 均为同一 Z 图标，`VersionInfo.FileVersion=1.4.0.0`。
- **安装包随带 Z-AgentHub + Python**：`installer/build-installer.ps1` 新增 `-AgentHubDir` 与 `-PythonDir`（可从同盘相邻仓库或环境变量解析）；用 `git archive HEAD` 取 Z-AgentHub 干净跟踪快照（不带本机 `z_agenthub.json` 与未提交改动），复制其 `bin\ZAgentHub.Desktop.exe`，把便携 Python 放到 `tools\python\`；`installer/imlang.iss` 在首次安装时以 `installer/agenthub/z_agenthub.template.json` 生成 `agenthub\z_agenthub.json`（把 `__IMLANG_MCP__` 与 `__IMLANG_WORKSPACE__` 替换为安装后的 `imlang-mcp.exe` 与 `agenthub\workspace`，转义反斜杠），升级时保留已有配置；`workspace\Z-AGENTHUB.md` 写入智能体规则，`workspace\outputs\` 作为默认出图目录。
- **安全与边界**：默认只监听回环地址；Z-AgentHub 配置 `allow_outside_workspace=false`，MCP 工具通过 `--workspace` 解析相对输出路径；智能体只通过标准 MCP 协议调用，不锁死 Z-AgentHub——同一 `imlang-mcp.exe --stdio` 或工作台 HTTP 端点可直接接入任意 MCP 客户端。
- **验收证据**：`scripts/test-mcp.ps1` 42/42；`scripts/test-installed-flow.py` 21/21（安装文件、便携 Python、安装版 CLI Alpha PNG、工作台 `--mcp` stdio、工作台正常启动内置 HTTP `/health` 与 `tools/list`、安装版 Hub 10 工具注册与 `/mcp` 代理 `render_card` + 完整脚本透明 PNG、mock 模型驱动的“提示词 → 智能体写 Z.ImLang 脚本 → MCP 出图 → 最终答复”闭环）。安装包 `Z.ImLang-Workbench-Setup-1.4.0.exe` 约 48.3 MB。详见 [`Z_AGENTHUB_INTEGRATION.md`](Z_AGENTHUB_INTEGRATION.md)。
