# Z-ImLang 测试脚本

## `test-mcp.ps1`

Z.ImLang 原生 MCP 服务的端到端测试脚本（Windows PowerShell 5.1 兼容）。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test-mcp.ps1 `
  -AgentHubDir <Z-AgentHub 路径> -PythonExe <python.exe 路径>
```

- 参数：`-Exe`（默认 `demos\lazarus\Binary\imlang-mcp.exe`）、`-AgentHubDir`（Z-AgentHub 仓库路径，用于联调）、`-PythonExe`（默认 `python`）、`-PortBase`（默认 `19892`）、`-KeepWork`（保留临时工作目录）。
- 行为：启动真实 `imlang-mcp --http`、`imlang-mcp --stdio` 与 `Z-AgentHub` 进程，逐项断言后清理临时目录并输出 `PASS=n FAIL=m`；存在失败时退出码非 0。
- 覆盖：HTTP 健康检查与鉴权、协议握手与错误码、10 工具列表与能力查询、样式/色板/示例/语言参考、卡片/卡包/融合/9 格式/Alpha 渲染、7 个内嵌示例、非法参数错误、stdio 往返与通知、Z-AgentHub 的 10 个 `mcp__imlang__*` 代理工具及代理渲染。
- 最近一次 Windows 实测：`PASS=42 FAIL=0`。
- 要求：仓库内已编译 `demos\lazarus\Binary\imlang-mcp.exe`；`-AgentHubDir` 指向可运行的 Z-AgentHub（含 `src\hub_server.py`）。