# Z-AgentHub 图片助手：安装版端到端流程（v1.13.0）

> 目标：用户在 Z-AgentHub 里用自然语言描述需求 → 智能体写出 Z.ImLang 代码 → 通过 MCP 调用 Z.ImLang 渲染成图 → 返回成品路径。  
> 相关文件：`installer/agenthub/z_agenthub.template.json`、`installer/agenthub/workspace/Z-AGENTHUB.md`、`integrations/z-agenthub/`、`scripts/test-installed-flow.py`。

## 1. 安装包随带什么

`Z.ImLang-Workbench-Setup-1.13.0.exe` 安装到用户选择的目录（默认当前用户目录，不需要管理员权限），包含：

- `Z.ImLang.Workbench.exe`：Studio 1.13.0 工作台（109 样式 / 136 色板 / 2225 场景模板 / 70 行业 / 25 示例），内嵌原生 MCP（正常启动自动开 HTTP，另支持 `--mcp` / `--mcp-http`），支持 Z-FontStudio 字库双页与工程字体打包。
- `imlang-cli.exe`：命令行解释器；`imlang-mcp.exe`：独立原生 MCP 服务（stdio / HTTP）；`tools\zfontstudio-cli.exe`：外部独立项目 Z-FontStudio 1.0.0 的字体工具，枚举系统字体并把系统字体生成 `.zFont` 字库（ImLang 不再内置字体构建器）。
- `imlang.ico`：工作台、CLI、MCP 服务 exe 本体内嵌的同一套图标与 1.13.0 版本资源。
- `agenthub\`：从 Z-AgentHub 仓库 `git archive HEAD` 取出的干净运行时（`src\`、`bin\ZAgentHub.Desktop.exe`、`docs\` 等），不含本机配置或未提交改动。
- `tools\python\`：便携 Python 3.12 运行时（标准库即可运行 Z-AgentHub 核心，无第三方依赖）。
- `agenthub\z_agenthub.json`：安装时由模板生成，把 `imlang` MCP 用 stdio 接进 Z-AgentHub；已有用户配置在升级时保留。
- `agenthub\workspace\Z-AGENTHUB.md`：智能体工作区规则，教它先查语法、再写代码、调用 MCP 渲染并回报真实路径；成品输出到 `agenthub\workspace\outputs\`。
- `examples\`、`fonts\`、`samples\`、`data\thumbs\`、`docs\`、`integrations\z-agenthub\`：示例脚本、字体与照片样本、样式缩略图、文档与手工接入示例。

安装版目录结构：

```text
<安装目录>\
  Z.ImLang.Workbench.exe
  imlang-cli.exe
  imlang-mcp.exe
  imlang.ico
  agenthub\
    bin\ZAgentHub.Desktop.exe
    src\...
    workspace\Z-AGENTHUB.md
    workspace\outputs\
    z_agenthub.json          （安装时生成，保留用户修改）
    z_agenthub.template.json
  tools\python\python.exe
  docs\Z_AGENTHUB_INTEGRATION.md
```

## 2. 生成的 MCP 配置

`agenthub\z_agenthub.json` 的关键片段（安装时把占位符替换成实际安装目录并转义反斜杠）：

```json
{
  "workspace": "workspace",
  "agent": {
    "provider": "local",
    "model": "",
    "max_steps": 12,
    "max_tool_calls": 40,
    "enable_tools": true
  },
  "context": { "rules": ["Z-AGENTHUB.md"] },
  "sources": {
    "builtin": { "enabled": true, "allow_write": false },
    "mcp_servers": [
      {
        "id": "imlang",
        "language": "pascal",
        "transport": "stdio",
        "command": [
          "<安装目录>/imlang-mcp.exe",
          "--stdio",
          "--workspace",
          "<安装目录>/agenthub/workspace"
        ],
        "risk": "execute",
        "timeout_s": 120
      }
    ]
  }
}
```

- 默认用 **stdio** 直接拉起 `imlang-mcp.exe`，不依赖工作台是否打开，也不会和 19892 端口冲突。
- 如果更想用工作台内置 HTTP MCP，把该条改为 `"transport": "http"`、`"url": "http://127.0.0.1:19892/mcp"`（带 `--mcp-token` 时加 `headers.Authorization`），并保持工作台运行即可。
- 配置是标准 Z-AgentHub 格式，第三方 MCP 客户端（Claude Desktop、Cursor、LM Studio 等）也能直接连接同一个 `imlang-mcp.exe --stdio` 或工作台内嵌 HTTP 端点。

## 3. 模型后端与首次使用

1. Z-AgentHub 默认使用 `provider=local`，指向本机 OpenAI 兼容端点 `http://127.0.0.1:1234/v1`（例如 LM Studio）。打开「设置」填写 `model` 或改为已配置的 provider。
2. 也可用环境变量覆盖本机后端地址（例如 `Z_AGENTHUB_BACKEND_URL`）后启动 Z-AgentHub。
3. 从开始菜单启动 **Z-AgentHub 图片助手**（桌面快捷方式可在安装时勾选）。
4. 直接对智能体说需求，例如：
   - “帮我做一张海洋主题的发布公告卡片，标题《Z.ImLang 1.4 发布》，输出 PNG。”
   - “把这张产品卡改成赛博朋克配色，再生成 4 张系列卡片打包。”
   - “做一张透明背景的游戏按钮，带 START 文字，要 PNG Alpha。”
5. 智能体按 `agenthub\workspace\Z-AGENTHUB.md` 的规则先查 `imlang_language_reference` / 样式 / 色板，再调用 `imlang_render_card`、`imlang_render_pack`、`imlang_fuse_images` 或 `imlang_render`，成品保存在 `agenthub\workspace\outputs\`，智能体把真实路径与格式回报给用户。

## 4. 工作区规则写了什么

`agenthub\workspace\Z-AGENTHUB.md` 约束智能体：

- 生成卡片/海报/卡包/融合图必须调用 `mcp__imlang__*` 真实出图，不能只回文字。
- 不确定语法先查语言参考、样式、色板与示例，不编造语法。
- 单卡用 `imlang_render_card`，系列用 `imlang_render_pack`，排版/叠加用 `imlang_fuse_images`，复杂自定义版式用 `imlang_render` 传入完整 Z.ImLang 脚本。
- `output_file` 用相对路径（如 `outputs/promo_card.png`），由 MCP 写到工作区并返回实际路径；透明 PNG 用 `bg=transparent` / `format=png`；多格式用 `exportall`。
- 出错按工具返回的 `error` / `message` 修正后最多重试 2 次，不编造结果。

## 5. 手工接入（从仓库源码或未安装环境）

仓库提供两种现成配置：

- [`integrations/z-agenthub/z_agenthub.imlang.json`](../integrations/z-agenthub/z_agenthub.imlang.json)：HTTP 示例，连接 `http://127.0.0.1:19892/mcp`（Bearer `mcp-demo-token`）。
- 安装版生成的 `agenthub\z_agenthub.json`：stdio 示例，连接 `imlang-mcp.exe --stdio --workspace <安装目录>\agenthub\workspace`。

手工使用时把配置复制为你的 `z_agenthub.json`，按实际路径修改 `mcp_servers`，确保 `workspace` 下有 `Z-AGENTHUB.md` 规则文件即可。自定义 MCP 客户端的 stdio 配置核心只有一行：

```json
{ "command": "<安装目录>\\imlang-mcp.exe", "args": ["--stdio", "--workspace", "<工作区目录>"] }
```

## 6. 验收与排障

- 仓库 MCP 全量回归：`powershell -ExecutionPolicy Bypass -File scripts\test-mcp.ps1 -AgentHubDir <Z-AgentHub 仓库>`（45 项：HTTP/stdio 协议、11 工具、25 示例、9 格式、模板尺寸、Alpha、Z-AgentHub 网关代理）。
- 安装版端到端（用随包 Python 运行）：

```powershell
<安装目录>\tools\python\python.exe scripts\test-installed-flow.py --install-dir <安装目录>
```

覆盖 27 项：安装文件与便携 Python、安装版 CLI Alpha PNG、随包 Z-FontStudio 1.0.0 版本/字体列表 JSON/生成 `.zFont`/以该字库渲染透明 PNG、工作台 `--mcp` stdio、工作台正常启动内置 HTTP `/health` 与 `tools/list`、安装版 Hub `/api/tools` 与 `/mcp` 代理渲染（含 `imlang_list_templates` 与 `template=story-cover` 1080×1920 出图）、以及“提示词 → 智能体写 Z.ImLang 脚本 → MCP 出图 → 最终答复”的智能体闭环（测试内置一个 OpenAI 兼容 mock 模型，仅用于离线验收，不替代用户自己的模型后端）。

常见问题：

- **Z-AgentHub 里看不到 `mcp__imlang__*` 工具**：在 `agenthub` 目录用随包 Python 运行 `tools\python\python.exe agenthub\src\z_agenthub.py --config z_agenthub.json --list-tools` 检查；确认 `imlang-mcp.exe` 路径与 `--workspace` 目录存在。
- **智能体不调用工具**：确认所用模型支持 function calling；在设置里换用支持工具调用的模型，或提高 `agent.max_steps` / `max_tool_calls`。
- **图片没有出现在预期目录**：检查工具调用里的 `output_file` 是否为相对路径（默认在 `agenthub\workspace\` 下解析），以及工具返回的 `outputs[].path`。
- **工作台内置 MCP 端口被占用**：会自动顺延到下一个可用端口；状态栏胶囊只显示是否开启，实际端口以启动日志或 `--mcp-port` 指定值为准；也可改用 `imlang-mcp.exe --stdio`。
- **Windows 图标缓存**：升级安装后如果资源管理器仍显示旧图标，刷新或重开目录即可；用 `(Get-Item <exe>).VersionInfo` 可确认 1.13.0 资源已嵌入。
## v1.9.0 增量：zSD Studio 与 LLM 协作

- 安装包携带 `tools\zfontstudio-cli.exe`（Z-FontStudio 1.1.0 CLI）、Z-AgentHub 运行时与便携 Python；`agenthub\workspace\Z-AGENTHUB.md` 已更新为 14 个 MCP 工具与两类生图分工。
- MCP 新增 `imlang_sd_status`、`imlang_sd_generate`、`imlang_ai_compose`；`imlang_render` 脚本可直接写 `sd_image` / `llm` / `llm_script`。
- zSD Studio 是独立工具（默认 `http://127.0.0.1:8795`），在 `agenthub\z_agenthub.json` 的 `security.execution.env_allowlist` 中透传 `Z_SD_API_URL`、`Z_IMLANG_LLM_URL`、`Z_IMLANG_LLM_MODEL`；设置 `Z_SD_API_URL` 即可把智能体发出的扩散生图请求路由到本机 zSD。

## v1.11.0 增量：自动匹配模式

- MCP 第 15 个工具 `imlang_auto_compose`：接收 `data_path` / `text` / `intent` / `output_file`，自动分析数据画像、匹配 582 个模板、填槽生成 `.ims` 脚本与图片；智能体拿到一批资料后可直接调用，不必自己逐个试模板。
- `installer/agenthub/workspace/Z-AGENTHUB.md` 已更新为 15 个工具，并写明“一批资料/自动配模板优先调用 `imlang_auto_compose`”。
- Studio 1.11.0 顶栏新增「自动匹配」按钮；安装版 `scripts/test-installed-flow.py` 的高层工具计数断言更新为 15。

## v1.12.0 增量：1805 模板与 112 主题

- 模板库扩至 1805 个（61 精选 + 1744 生成预设），新增普通多主题、720P/1080P 多主题、2K QHD、4K UHD 与竖屏多主题档位；主题库扩至 112 套（新增 24 套高清/高级 + 24 套普清/办公报告主题）。
- 智能体汇报场景：`imlang_auto_compose` 在 1805 个模板中匹配并支持 2K/4K 意图加分；智能体收集一批数据后可直接出图给用户看。
- Studio 1.12.0 模板页高清/竖屏筛选汇总全部对应分辨率的模板，无头状态新增 `templatehd` / `templatestory`；服务/语言版本 `1.12.0`，工具数保持 15。

## v1.13.0 增量：70 行业识别与 2225 模板

- 模板库扩至 2225 个（61 精选 + 420 行业模板 + 1744 生成预设），主题库扩至 136 套（新增 24 套行业主题）；行业识别内置于 `Z.ImLang.AutoMatch`，无需额外外部服务。
- 智能体收到医疗、金融、教育、制造、农业、餐饮、物流、零售等行业资料时，先调用 `mcp__imlang__imlang_list_industries` 了解 70 个行业代码与关键词，再调用 `mcp__imlang__imlang_auto_compose`；返回的 `industry_line` 与 `industries[]` 可核实识别结果，`selected.template` 应优先落在 `ind-<code>-*`。
- Studio 1.13.0 模板页计数为 2225，自动匹配弹窗新增行业匹配展示与 `--ui-state=autoindustry` 无头状态；服务/语言版本 `1.13.0`，工具数 16。

## v1.14.0 增量：图表语言（diagram / blueprint / kline / chart）

- `imlang_render` 新增图表语句：`diagram`（流程图 / 结构图 / 架构图 / 逻辑流 / 业务流 / 经济循环 / 组织树 / 泳道图）、`blueprint`（建筑平面图）、`kline`（股票 K 线图）、`chart`（折线 / 面积 / 柱状 / 堆叠柱 / 条形 / 饼图 / 环形 / 雷达 / 散点）。
- 智能体收到流程、架构、组织、循环、平面、K 线或统计数据时，可直接写上述脚本一次渲染成图；多节点图支持 `node` 形状与 `edge` 标签/虚线/双向箭头，长数据可用缩进续行。
- Studio / CLI / MCP 版本升至 `1.14.0`：CLI 可运行 26–35 官方图表示例，Studio 关键字高亮 60 项、案例库 35 个、教程 11 篇；安装包更新为 `Z.ImLang-Workbench-Setup-1.14.0.exe`。
