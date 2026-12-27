# Z.ImLang MCP 集成：Z-AgentHub

本目录提供 Z-ImLang 原生 MCP 服务接入 Z-AgentHub 的示例配置。

## 文件

- `z_agenthub.imlang.json`：基于 Z-AgentHub 官方示例生成的完整配置，`sources.mcp_servers` 仅注册一个 `imlang` 服务（端口 `19892`、路径 `/mcp`、演示 token `mcp-demo-token`）。

## 使用步骤

1. 启动 Z.ImLang MCP HTTP 服务（token 与配置保持一致）：

   ```powershell
   imlang-mcp.exe --http 127.0.0.1:19892 --http-path /mcp --token mcp-demo-token --workspace .\imlang_out
   ```

2. 把本目录的 `z_agenthub.imlang.json` 复制为 Z-AgentHub 的 `z_agenthub.json`（或合并其中的 `sources.mcp_servers` 条目），按需修改端口、token 与 `workspace`。
3. 启动 Z-AgentHub，确认日志中注册了 11 个 `mcp__imlang__*` 工具：

   ```text
   mcp__imlang__imlang_capabilities
   mcp__imlang__imlang_render
   mcp__imlang__imlang_render_card
   mcp__imlang__imlang_render_pack
   mcp__imlang__imlang_fuse_images
   mcp__imlang__imlang_list_styles
   mcp__imlang__imlang_list_templates
   mcp__imlang__imlang_list_palettes
   mcp__imlang__imlang_list_examples
   mcp__imlang__imlang_get_example
   mcp__imlang__imlang_language_reference
   ```

4. 客户端连接 Hub 的 `/mcp` 后，即可让 AI 调用上述工具；输出文件写入的是 `imlang-mcp` 服务进程的 `--workspace` 目录，而不是 Hub 的工作目录。

## 端到端验证

仓库自带测试脚本会启动真实 `imlang-mcp` 与 Z-AgentHub 进程，覆盖 11 工具注册与代理渲染：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\test-mcp.ps1 -AgentHubDir <Z-AgentHub 路径>
```

最近一次实测结果：HTTP + stdio + Z-AgentHub 共 45 项断言全部通过（FAIL=0）。详见 [`docs/MCP_API.md`](../../docs/MCP_API.md) 与 [`docs/MCP_PRODUCT_DESIGN.md`](../../docs/MCP_PRODUCT_DESIGN.md)。

> 注意：示例中的 `mcp-demo-token` 只是占位符，请替换为你自己的随机 token，并不要把真实 token 提交到仓库。

## stdio 方式与 v1.8.0 安装版

从 v1.4.0 起（当前 v1.8.0），安装包自带 Z-AgentHub 运行时（`agenthub\`）、便携 Python（`tools\python\`）与工作区规则，安装时自动生成 `agenthub\z_agenthub.json`，默认用 stdio 拉起 `imlang-mcp.exe --stdio --workspace <安装目录>\agenthub\workspace`，无需手工复制本目录配置，并随包提供 Z-FontStudio 1.0.0 的 `tools\zfontstudio-cli.exe` 字体工具。完整流程、工作区规则、智能体调用规则与排障见 [`docs/Z_AGENTHUB_INTEGRATION.md`](../../docs/Z_AGENTHUB_INTEGRATION.md)；安装版端到端验收跑 `scripts/test-installed-flow.py`（27 项，含随包 Z-FontStudio 1.0.0 字体枚举/生成/渲染，以及“提示词 → 智能体写 Z.ImLang 代码 → MCP 出图”闭环）。

若继续使用本目录的 HTTP 示例，也可以把 `imlang` 服务换成工作台内置 MCP：直接打开 `Z.ImLang.Workbench.exe`（自动监听 `127.0.0.1:19892/mcp`，无需额外 `imlang-mcp.exe` 进程），或使用 `Z.ImLang.Workbench.exe --mcp-http 127.0.0.1:19892 --token mcp-demo-token` 的无界面模式。