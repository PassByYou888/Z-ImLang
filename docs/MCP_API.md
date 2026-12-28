# Z.ImLang MCP API 参考（v1.14.0）

> 服务名：`imlang-mcp` · MCP 协议版本：`2025-06-18` · 语言版本：`1.14.0`
> 基础库单元：`src/Z.ImLang.MCP.pas`（`TImMCPCore`、`TImMCPHttpServer`）  
> 可执行文件：`Z.ImLang.Workbench.exe`（GUI 自带同款 MCP）与 `imlang-mcp.exe`（独立命令行服务，Windows x64 / Linux x86_64）

## 1. 传输方式

**stdio（默认）**：客户端把 `imlang-mcp --stdio` 作为子进程启动，按行写入/读取 JSON-RPC 2.0；stdout 只输出协议 JSON，启动日志与诊断写入 stderr。

```text
imlang-mcp --stdio [--workspace DIR] [--server-name NAME]
```

**Streamable HTTP**：`POST /mcp` 接收 JSON-RPC 2.0，`GET /health` 返回健康状态；默认监听 `127.0.0.1:19892`。

```text
imlang-mcp --http 127.0.0.1:19892 [--http-path /mcp] [--token TOKEN]
           [--workspace DIR] [--server-name NAME] [--run-ms 0]
```

- `--http-listen HOST:PORT` 等价于 `--http`。
- `--token TOKEN` 启用 Bearer 鉴权：请求头 `Authorization: Bearer <TOKEN>`（也接受 `X-MCP-Token: <TOKEN>`）；未带或错误返回 HTTP 401。`GET /health` 不需要鉴权。
- `OPTIONS` 返回 204；请求体上限 8 MiB；`--run-ms` > 0 时到时优雅停止（测试用），0 表示常驻。
- `--version` 打印 `Z.ImLang MCP 1.14.0 language 1.14.0`；`--help` 打印用法。

### 1.1 工作台 GUI 自带 MCP（v1.4.0 起，当前 v1.14.0）

`Z.ImLang.Workbench.exe` 与 `imlang-mcp.exe` 链接同一套 `Z.ImLang.MCP` 单元，因此 GUI 程序本体就是 MCP 服务：

- **正常启动 GUI**：自动启动内置 Streamable HTTP 服务，默认 `http://127.0.0.1:19892/mcp` 与 `http://127.0.0.1:19892/health`；默认端口被占用时顺延到下一个可用端口。状态栏出现绿色 `MCP · 已开启` 胶囊，点击可停止/重新开启服务并弹 Toast 提示。
- **GUI 启动参数**：`--no-mcp` 不自动启动、`--mcp-port=19893` 指定起始端口、`--mcp-token=TOKEN` 开启 Bearer / `X-MCP-Token` 鉴权。
- **无界面 MCP 模式**（不创建窗口，可被 MCP 客户端/智能体直接拉起，stdout 只输出协议 JSON）：
  - `Z.ImLang.Workbench.exe --mcp [--workspace DIR] [--server-name NAME]`（stdio）
  - `Z.ImLang.Workbench.exe --mcp-http [127.0.0.1:19892] [--http-path /mcp] [--token TOKEN] [--workspace DIR] [--run-ms 0]`
  - `--mcp-help` / `--version` 查看帮助与版本。
- **实现说明**：GUI 是 Windows GUI 子系统程序，无控制台时 FPC 文本输出不可用；`--mcp` 模式改用 Win32 标准句柄（`ReadFile`/`WriteFile`）读写管道，因此对 stdio 客户端完全透明。HTTP 模式复用 `TImMCPHttpServer` 的监听线程，退出时在窗体析构里停止监听并释放核心。
- **独立服务 `imlang-mcp.exe`** 继续保留且协议、工具、参数完全兼容；安装版 Z-AgentHub 默认通过 stdio 拉起 `imlang-mcp.exe --stdio --workspace <安装目录>\agenthub\workspace`，不依赖 GUI 是否打开。

## 2. JSON-RPC 方法

- `initialize`：返回 `protocolVersion=2025-06-18`、`capabilities.tools`、`serverInfo={name:"imlang-mcp",version:"1.13.0"}`、`instructions`
- `notifications/initialized`：无 `id` 通知；HTTP 返回 202 空体，stdio 不回包
- `tools/list`：返回 16 个工具及其 JSON Schema（`additionalProperties=false`）
- `tools/call`：参数 `{name, arguments}`；结果 `content:[{type:"text",text:"<ResultEnvelope JSON>"}]`，失败时 `isError=true`


协议错误码：`-32700` 非法 JSON；`-32601` 未知方法；`-32602` 参数结构错误；`-32001` 内部错误。工具级错误（未知工具、样式不存在、脚本无输出、非法格式等）通过 `isError=true` + JSON 文本返回。

## 3. 返回信封（ResultEnvelope）

```json
{
  "ok": true,
  "statements": 1,
  "outputs": [
    { "path": "/workspace/card_hero.png", "bytes": 245316, "file": "card_hero.png" }
  ],
  "diagnostics": [],
  "output_count": 1,
  "diag_count": 0
}
```

失败时 `ok=false`，`diagnostics` 带 `{line,col,fatal,message}`，或顶层返回 `{ok:false,error:"..."}`。

## 4. 工具清单（16）

### 4.1 发现类

- `imlang_capabilities`：无；`{ok,name,version,language_version,protocol,workspace,formats[9],styles[109],style_count,templates[2225],template_count,palettes[136],palette_count,industry_count[70],scene_primitives[30],font_system,fusion_layouts,tool_count,...}`
- `imlang_list_styles`：无；`{ok,styles[109],count}`
- `imlang_list_palettes`：无；`{ok,palettes[136],count}`
- `imlang_list_templates`：无；`{ok,templates:[{name,style,scene,theme,width,height,industry}],count:2225}`
- `imlang_list_industries`：无；`{ok,industries:[{code,name,keywords[]}],count:70}`，列出 70 个行业的中文名、代码与中英文关键词别名
- `imlang_list_examples`：无；`{ok,examples:[{name,title,description}],count}`（7 个）
- `imlang_get_example`：`name`（必填）；`{ok,name,title,description,script}`；未知名称返回错误
- `imlang_language_reference`：`mode`：`cheatsheet`（默认）或 `full`；`{ok,mode,text}` 语言速查/完整参考


内嵌示例：`hello_card`、`transparent_game_button`、`card_pack`、`fusion_lab`、`poster_glass`、`export_all`、`badge_alpha`。全部可直接交给 `imlang_render` 运行。

### 4.2 渲染类

**`imlang_render`** — 运行完整 Z.ImLang 脚本。

- `script`：string；内联脚本源码（与 `script_file` 二选一）
- `script_file`：string；`.ims` 脚本路径；相对路径按 workspace 解析
- `output_file`：string；无 `out/save` 的 canvas 脚本自动保存路径
- `output_dir`：string；相对输出目录（默认 workspace）
- `format`：string；`png/png24/webp/webplossy/jpg/bmp/bmp24/gif/tga`；非法值报错
- `quality`：integer；1–100，默认 92（jpg/webplossy）
- `matte`：string；无 alpha 格式的合成底色，如 `#ffffff`
- `theme`：string；默认色板（v1.13 共 136 套）
- `font_dir`：string；候选字体目录（多个用 `;`/`|` 分隔；目录内放 `.zFont`）
- `font_file`：string；直接指定一个 `.zFont` 文件
- `width` / `height`：integer；未在脚本中指定画布时的默认尺寸


**`imlang_render_card`** — 用结构化字段生成单张卡片。

- `title`（必填）：主标题
- `template`：场景模板名（v1.13，2225 个，见 `imlang_list_templates`）；自动套用基样式、默认宽高与推荐主题，优先级高于 `style`
- `style`：卡片样式（109 套）或模板名，默认 `hero`；未知样式/模板报错
- `subtitle` / `body` / `tag` / `author` / `date` / `footer` / `number` / `quote`：卡片字段；`body` 中以 `-` 开头的行转为项目符号
- `image` / `image2` / `avatar`：封面图 / 第二张图片（前后对比、左右分栏模板）/ 头像路径
- `font`：候选字体别名（写入 `card ... font=`）；v1.6 新增
- `font_dir` / `font_file`：候选字体目录 / `.zFont` 文件
- `theme`：色板名
- `width` / `height`：卡片尺寸
- `output_file`：输出路径；默认 `card_<style-or-template>.png`
- `format` / `quality` / `matte`：导出格式与选项（同 `imlang_render`）


**`imlang_render_pack`** — 生成整套编号卡包。

- `items`（必填）：卡片对象数组；每项支持 `style,title,subtitle,body,tag,author,date,footer,number,quote,image,avatar`
- `output_dir` / `dir`：输出根目录 / 子目录（默认 `imlang_pack`）
- `prefix`：文件名前缀（默认 `card_`）
- `theme` / `author` / `tag`：卡包级默认字段
- `font` / `font_dir` / `font_file`：卡包默认字体别名与候选字体来源
- `width` / `height`：卡包尺寸


**`imlang_fuse_images`** — 融合多张图片。

- `images`（必填）：两张及以上图片路径数组
- `output_file`（必填）：输出文件路径；默认 `fused.png`
- `layout`：`grid/row/column/hero/mosaic/overlay`，默认 `grid`
- `width` / `height` / `cols`：画布尺寸与网格列数
- `gap` / `pad` / `radius`：间距、内边距、圆角
- `fit`：`cover/contain/stretch`
- `bg` / `theme`：背景色 / 色板
- `opacity` / `mix` / `blend`：overlay 不透明度、混合比例与混合模式（`normal,multiply,screen,overlay,softlight,plus,darken,lighten,difference`）
- `format` / `quality` / `matte`：导出格式与选项


### 4.3 自动匹配类（v1.10.0 起）

**`imlang_auto_compose`** — 自动分析输入数据并匹配模板、生成脚本与图片。

- `data_path`：string；数据文件夹或单个文件路径（目录递归最多 3 层、最多 400 文件；支持图片与 `.txt/.md/.csv/.tsv/.json` 等文本）
- `text`：string；内联文本 / 数据（与 `data_path` 至少填一个；两者都有时路径优先生效）
- `intent`：string；可选意图关键词（如 `季度看板` / `产品海报` / `竖屏封面` / `报价单`），用于提高模板排序精度
- `top`：integer；返回候选数量，默认 3，限制 1–10
- `theme`：string；可选，覆盖选中模板的推荐色板
- `output_file`：string；输出图片路径，默认 `auto_match.png`；同时决定输出目录与脚本基点名
- `script_file`：string；可选脚本路径，默认与 `output_file` 同目录同基点名 `.ims`
- `render`：boolean；默认 true，生成 `.ims` 后立即渲染图片
- 返回：`{ok, source_kind, source_path, summary, profile{title,subtitle,tag,body,number,image_count,text_chars,metric_count,table_rows,bullets}, candidates[{rank,template,style,theme,width,height,score,reason,selected}], selected, script_file, script, image_file, rendered, outputs, error}`；选中的图片会复制到 `<脚本名>.assets/`，脚本内使用相对路径，整个目录可搬移。

```json
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{
  "name":"imlang_auto_compose",
  "arguments":{"text":"标题: 2026 Q4 经营指标\n- 营收: 1280万\n- 活跃用户: 42万\n- 留存率: 68%","intent":"季度数据看板 KPI 1080","output_file":"auto_kpi.png"}}}
```
## 5. 调用示例

**stdio**（一行一个 JSON-RPC）：

```json
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"demo","version":"1"}}}
{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"imlang_render_card","arguments":{"style":"glass","theme":"ocean","title":"Hello MCP","tag":"MCP","output_file":"card.png"}}}
```

**HTTP**：

```bash
curl -s http://127.0.0.1:19892/health

curl -s http://127.0.0.1:19892/mcp \
  -H "Authorization: Bearer mcp-demo-token" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"imlang_render_card","arguments":{"style":"hero","theme":"ocean","title":"HTTP Card","output_file":"http_card.webp","format":"webp","quality":90}}}'
```

**Z-AgentHub 接入**（`sources.mcp_servers`）：

```json
{
  "id": "imlang",
  "language": "pascal",
  "transport": "http",
  "url": "http://127.0.0.1:19892/mcp",
  "headers": { "Authorization": "Bearer mcp-demo-token" },
  "risk": "execute",
  "timeout_s": 120
}
```

启动 Hub 后，客户端在 Hub `/mcp` 看到 `mcp__imlang__imlang_capabilities` 等代理工具（数量取决于 Hub 的源配置，随安装包配置可暴露全部 15 个）；完整示例配置见 `integrations/z-agenthub/z_agenthub.imlang.json`。

## 6. 安全与路径规则

- 相对路径（`script_file`、`output_file`、`output_dir`、`images`、`image`、`avatar`）按服务启动时的 `--workspace` 解析；绝对路径按原样使用。
- HTTP 默认只绑定 `127.0.0.1`；对外监听请自行加 `--token` 并置于可信网络。
- 工具只读取脚本/图片并写出图片，不执行系统命令、不提供删除或目录遍历接口。
- 单次 HTTP 请求体最大 8 MiB；超限拒绝。

## 7. 集成测试

```powershell
lazbuild demos\lazarus\_344_ImLangMCP\_344_ImLangMCP.lpi
powershell -ExecutionPolicy Bypass -File scripts\test-mcp.ps1 -AgentHubDir <Z-AgentHub 路径>
```

测试脚本启动真实 `imlang-mcp`（HTTP/stdio）与 Z-AgentHub 进程，覆盖协议、鉴权、16 工具（含 `imlang_list_templates`、`imlang_list_industries` 与 `imlang_auto_compose`）、7 示例、9 格式、Alpha、模板渲染、错误路径与 Hub 代理调用；Windows 实测 46 项全部通过。

## 8. 平台与版本

- Windows x64（Lazarus 4.8 / FPC 3.2.2）：编译、stdio、HTTP、Z-AgentHub 联调通过。
- Linux x86_64（FPC 3.2.2，内核 6.x）：编译、stdio、HTTP 渲染通过；未测试 macOS / ARM64（L3）。
- 版本：MCP 服务与语言均为 `1.13.0`；C API 常量 `C_IMLANG_MCP_PROTOCOL_DEFAULT='2025-06-18'`、`C_IMLANG_MCP_VERSION='1.13.0'`、`C_IMLANG_MCP_TOOL_COUNT=16`。
## 9. v1.7.0 增量
- 字体工具链切换为 **Z-FontStudio**：`imlang_capabilities.font_system`、`font_dir`、`font_file` 参数描述统一改为 Z-FontStudio `.zFont` 口径；服务与语言版本升至 `1.7.0`。
- 字体生成由独立项目 `zfontstudio-cli.exe` 完成（如 `fonts --json --limit=N`、`build <族名> --preset=sample-ascii-28 --out=<目录> --overwrite --json`）；MCP 渲染端继续只读取 `.zFont` 并光栅化，支持在脚本中使用 `font dir=` + `font name=` 或 `font file="demo.fonts/xxx.zFont"`。
- Studio 保存工程时会把引用字体打包到 `<工程名>.fonts/` 并使用相对路径；智能体生成的脚本可复用该相对路径，与 CLI / MCP 渲染结果一致。
- 回归测试：`scripts/test-mcp.ps1` 42 项全部通过（版本断言同步为 1.7.0）。

## 10. v1.6.1 修复

- Studio 字体弹窗调用外部字体 CLI（当时为 Z-FontBuilder 1.1.2）：中文系统字体名（如「微软雅黑」）以 ASCII 安全文件名落盘（`U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`），原始族名保留在 `FontInfo`，不再因 FPC Windows `fmCreate` 非 ASCII 路径而失败；MCP stdio 原始 UTF-8 读写，服务版本与语言版本升至 1.6.1。

## 11. v1.6.0 增量
- `imlang_render` / `imlang_render_card` 继续使用同一套 `.ims` 语法，现支持 `font file=` 字库参数、`image`/`image2` 滤镜与 `blend` 混合、`text/para` 描边/光晕/阴影/字距效果。
- `imlang_list_styles` 返回 69 套样式，并附带 `category`（text / photo / layer）、`description`、`fields` 字段，便于智能体按分类选样式并自动填表。
- MCP 服务内嵌字库解析：相对路径先按当前脚本目录解析，再按工作目录/可执行目录查找；`.zFont` 随工程分发时请使用相对路径。
- 推荐智能体流程：`imlang_list_styles` 选样式 → 按 fields 填文案/图片 → 输出 `.ims` 脚本 → `imlang_render` 生成图片。Studio 顶栏「MCP 开关」与安装包内置 Z-AgentHub + 便携 Python 的联调流程保持不变。

## 12. v1.6.0 增量：候选字体、46 主题与 MCP 复合制图场景
- 字体：`imlang_render` 新增 `font_dir`、`font_file`；`imlang_render_card` / `imlang_render_pack` 新增 `font`、`font_dir`、`font_file`。脚本内推荐流程：
  ```text
  font dir="fonts"
  font name="Tahoma" as="title"
  font name="Courier New" as="mono"
  text "标题" 60 40 size=44 font="title" color=#ffffff
  ```
  候选目录内的 `.zFont` 由外部独立项目 Z-FontStudio 的 `zfontstudio-cli.exe` 生成（v1.6 历史版本为 Z-FontBuilder）；`imlang_capabilities.font_system` 会说明该约定。
- 主题：调色板 15 → 46 套，`imlang_list_palettes` 与 `imlang_capabilities.palettes/palette_count` 同步。
- 复合场景原语（`scene_primitives` 共 30 个）：新增 `arrow`/`connector`、`callout`/`bubble`、`hud`/`overlay`。智能体可把多张图、旁注文字、连接线、HUD 与多字体混排写入同一段 `imlang_render` 脚本，输出一张复杂场景图，示例：
  ```text
  canvas 1200x700 theme="midnightblue"
  font dir="fonts"
  font name="Tahoma" as="title"
  arrow from="120,260" to="420,260" curve=-20 double=true label="flow"
  callout "模型输出说明" 460 190 w=360 h=110 target="420,260" accent=#facc15
  hud 700 80 420 260 style=frame title="HUD" subtitle="LIVE DATA" text="v1.6" font="title"
  save out="scene.png"
  ```
- 回归测试：`scripts/test-mcp.ps1` 增加候选字体目录 + `arrow/callout/hud` 复合场景断言，共 42 项通过。


## v1.8.0 模板示例

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{
  "name":"imlang_render_card",
  "arguments":{"template":"kpi-dashboard-fhd","title":"季度经营数据看板","subtitle":"核心指标与趋势一览","output_file":"kpi.png"}}}
```

- `imlang_list_templates` 返回 2225 个模板的 `{name,style,scene,theme,width,height,industry}`；模板名与样式重名时优先按模板解析（例如 `story-cover` 默认 1080×1920 + `sunset`）。
- `imlang_render_card` 不传 `width` / `height` 时采用模板默认尺寸（如 1920×1080、1280×720、1080×1920、640×360）。

## v1.9.0 新增 MCP 工具（共 14 个）

- `imlang_sd_status`：无参数；检查 `Z_SD_API_URL`（默认 `http://127.0.0.1:8795/health`），返回 `{ok, endpoint, info, error}`。
- `imlang_sd_generate`：参数 `prompt`、`negative_prompt`、`model`、`width`、`height`、`steps`、`cfg_scale`、`seed`、`timeout_seconds`、`output_file`，可选 `endpoint`、`token`；调用 zSD 异步任务并等待结果，返回 `{ok, path, file, job_id, width, height, elapsed_ms, error, bytes}`。
- `imlang_ai_compose`：参数 `prompt`、`template`、`theme`、`width`、`height`、`output_file`、`script_file`、`render`（默认 true）、`endpoint`、`model`、`max_tokens`；让本地 OpenAI 兼容 LLM 生成 ImLang 脚本（可包含 `sd_image`），写 `.ims` 并按需渲染，返回 `{ok, script_file, script, llm{endpoint,model,elapsed_ms}, rendered, render:{...}}`。
- `imlang_capabilities` 的 `scene_primitives` 增加 `sd_image` / `llm` / `llm_script`，并返回 `sd_api`、`llm_api`、`ai_chain`。

## v1.10.0 新增 MCP 工具（共 15 个）

- `imlang_auto_compose`：数据（文件夹/单文件/内联文本/图片/Markdown/CSV/JSON）→ 数据画像 + 行业识别 → 2225 模板打分 Top N → 自动填槽 → 复制资源到 `<name>.assets/` → 写 `.ims` → 可选渲染。参数与返回字段见 §4.3。
- 服务版本与语言版本升至 `1.10.0`，`C_IMLANG_MCP_TOOL_COUNT = 15`；`scripts/test-mcp.ps1` 增至 46 项并全部通过。

## v1.11.0 模板库扩充（582 个模板）

- `imlang_list_templates` 与 `imlang_capabilities.templates` / `template_count` 返回 582 个模板（61 个精选模板 + 521 个全尺寸样式预设），模板项仍为 `{name,style,scene,theme,width,height}`。
- `imlang_auto_compose` 在 582 个模板范围内打分并按基样式去重；`imlang_render_card` 的 `template` 同时接受精选名（如 `hero`、`kpi-dashboard-fhd`）与预设名（如 `tpl-hero-classic`、`tpl-photo-left-1080`）。
- 服务版本与语言版本升至 `1.11.0`；工具数保持 15；测试 46 项通过。
## v1.12.0 模板与主题扩充（1805 个模板 / 112 套主题）

- `imlang_list_templates` 与 `imlang_capabilities.templates` / `template_count` 返回 1805 个模板（61 个精选模板 + 1744 个全尺寸样式预设，含 720P/1080P/2K QHD/4K UHD 多种主题档位）。
- `imlang_list_palettes` 与 `palette_count` 返回 112 套主题（原 64 套 + 24 套高清/高级主题 + 24 套普清/办公报告主题）。
- `imlang_auto_compose` 在 1805 个模板范围内评分，新增 2K/4K 意图加分；`imlang_render_card` 可传 `template=tpl-hero-4k-meadow` 等高清预设名。
- 服务版本与语言版本升至 `1.12.0`；工具数保持 15；`scripts/test-mcp.ps1` 46 项通过。

## v1.13.0 行业识别与 2225 模板（70 行业 / 136 主题）

- 新增第 16 个工具 `imlang_list_industries`：无参数，返回 `{ok:true,industries:[{code,name,keywords:[...]}],count:70}`。
- `imlang_capabilities` 新增/更新：`templates=2225`、`template_count=2225`、`palettes=136`、`palette_count=136`、`industry_count=70`；`imlang_list_palettes` 返回 136 套；`imlang_list_templates` 每项新增 `industry` 字段。
- `imlang_auto_compose` 返回新增 `industry_line`（例如 `行业 医疗健康 62 医院/医疗/门诊/住院`）与 `industries:[{code,name,score,matched}]`；只有行业评分 `Score >= 20` 且行业不是 `data` 时才给行业模板优先加分，单关键词命中不会误抢 KPI/看板模板。
- `imlang_render_card` 可直接传行业模板名，例如 `template=ind-healthcare-report`、`template=ind-restaurant-slide`。
- 服务版本与语言版本升至 `1.13.0`，工具数 16；`scripts/test-mcp.ps1` 49 项全部通过。

## v1.14.0 图表语言原语（diagram / blueprint / kline / chart）

- `imlang_render` 工具描述补充 v1.14 图表原语：`diagram`（流程图/结构图/架构图/组织树/泳道/经济循环/逻辑流）、`blueprint`（房间/墙体/门窗/尺寸）、`kline`（OHLCV 蜡烛 + 成交量 + 均线）、`chart`（line/area/bar/stacked/hbar/pie/donut/radar/scatter），以及缩进续行。
- `imlang_capabilities.scene_primitives` 新增：`diagram`、`node`、`edge`、`lane`、`blueprint`、`room`、`wall`、`door`、`window`、`kline`、`chart`。
- `imlang_language_reference`（`cheatsheet` 与 `full`）同步图表语法：`cheatsheet` 增加 4 条示例行（diagram / blueprint / kline / chart），`full` 增加「GRAPH, BLUEPRINT, KLINE AND CHART PRIMITIVES (v1.14)」章节。
- 服务版本与语言版本升至 `1.14.0`，工具数保持 16；`imlang_render` 可直接执行官方示例 26–35（流程图、架构图、泳道、组织、经济循环、建筑平面、K 线、基础/高级/堆叠统计图）。
