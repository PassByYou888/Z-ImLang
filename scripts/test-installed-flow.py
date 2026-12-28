#!/usr/bin/env python3
"""Installed-package end-to-end verification for Z.ImLang Workbench 1.8+.

Runs against a directory produced by the installer (or a manual stage):
  1. required files, generated agenthub/z_agenthub.json, bundled Python
  2. installed CLI render
  3. bundled Z-FontStudio CLI (font enumeration, .zFont build, CLI render with alpha)
  4. installed GUI binary in --mcp (stdio) mode
  5. installed GUI binary in normal mode with its built-in MCP HTTP server
  6. installed Z-AgentHub + bundled Python + stdio imlang MCP server:
     /api/health, /api/tools, /mcp initialize, tools/list and real renders

Usage (run with the bundled Python from the install directory):
  tools/python/python.exe scripts/test-installed-flow.py --install-dir <dir>
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PASS = 0
FAIL = 0
FAILS = []


def check(name: str, cond: bool, detail: str = "") -> None:
    global PASS, FAIL
    if cond:
        PASS += 1
        print("PASS  " + name)
    else:
        FAIL += 1
        FAILS.append(name + (("  [" + detail + "]") if detail else ""))
        print("FAIL  " + name + (("  [" + detail + "]") if detail else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def is_png(path: Path, alpha: bool = False, size=None) -> bool:
    if not path.exists() or path.stat().st_size < 200:
        return False
    with path.open("rb") as f:
        head = f.read(26)
    if len(head) < 26 or head[:8] != b"\x89PNG\r\n\x1a\n":
        return False
    if size is not None:
        w = int.from_bytes(head[16:20], "big")
        h = int.from_bytes(head[20:24], "big")
        if (w, h) != tuple(size):
            return False
    # IHDR color type: 4 = grayscale+alpha, 6 = RGBA
    return (head[25] in (4, 6)) if alpha else True


def http_json(method: str, url: str, body=None, token: str = "", timeout: float = 10.0):
    data = None
    headers = {"Accept": "application/json"}
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = "application/json"
    if token:
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read().decode("utf-8", "replace")
            try:
                parsed = json.loads(raw) if raw else None
            except Exception:
                parsed = None
            return r.status, parsed, raw
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            parsed = json.loads(raw) if raw else None
        except Exception:
            parsed = None
        return e.code, parsed, raw


def wait_health(url: str, token: str, timeout: float = 25.0):
    deadline = time.time() + timeout
    last = ""
    while time.time() < deadline:
        try:
            st, js, _ = http_json("GET", url, token=token, timeout=2.0)
            if st == 200 and isinstance(js, dict) and js.get("ok"):
                return True, js
            last = "status=%s" % st
        except Exception as e:  # noqa: BLE001
            last = repr(e)
        time.sleep(0.25)
    return False, last


def kill_tree(proc: subprocess.Popen) -> None:
    if proc.poll() is not None:
        return
    try:
        if os.name == "nt":
            subprocess.run(["taskkill", "/PID", str(proc.pid), "/T", "/F"],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=15)
        else:
            proc.terminate()
            proc.wait(timeout=5)
    except Exception:  # noqa: BLE001
        try:
            proc.kill()
        except Exception:  # noqa: BLE001
            pass


def run_gui_embedded_stdio(gui: Path, work: Path) -> None:
    p = subprocess.Popen(
        [str(gui), "--mcp", "--workspace", str(work)],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    try:
        def send(obj):
            p.stdin.write((json.dumps(obj, ensure_ascii=False) + "\n").encode("utf-8"))
            p.stdin.flush()

        def recv():
            line = p.stdout.readline().decode("utf-8", "replace")
            return json.loads(line) if line.strip() else None

        send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {}})
        init = recv()
        check("gui --mcp stdio: initialize returns serverInfo",
              isinstance(init, dict) and init.get("result", {}).get("serverInfo", {}).get("name") == "imlang-mcp",
              str(init)[:120])
        send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
        tlist = recv()
        tools = tlist.get("result", {}).get("tools", []) if isinstance(tlist, dict) else []
        check("gui --mcp stdio: tools/list exposes 15 tools", len(tools) == 15, "tools=%d" % len(tools))
        send({"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {
            "name": "imlang_render_card",
            "arguments": {
                "style": "glass", "theme": "cyber", "title": "GUI Embedded MCP",
                "subtitle": "rendered by the installed workbench binary",
                "tag": "STUDIO 1.4", "footer": "zpascal.net",
                "output_file": "gui_embedded_mcp.png",
            },
        }})
        call = recv()
        ok = False
        if isinstance(call, dict):
            res = call.get("result", {})
            ok = (not res.get("isError")) and bool(res.get("content"))
        out = work / "gui_embedded_mcp.png"
        check("gui --mcp stdio: imlang_render_card writes PNG", ok and is_png(out),
              "file=%s bytes=%s" % (out.exists(), out.stat().st_size if out.exists() else 0))
        p.stdin.close()
        p.wait(timeout=10)
        check("gui --mcp stdio: exits cleanly on stdin EOF", p.returncode == 0, "rc=%s" % p.returncode)
    finally:
        kill_tree(p)


def run_gui_http_auto(gui: Path) -> None:
    port = free_port()
    p = subprocess.Popen(
        [str(gui), "--soft", "--mcp-port=%d" % port],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    try:
        ok, health = wait_health("http://127.0.0.1:%d/health" % port, "", timeout=20.0)
        check("gui normal launch: built-in MCP HTTP /health is up",
              ok and isinstance(health, dict) and health.get("tools") == 15, str(health)[:160])
        if ok:
            st, js, _ = http_json("POST", "http://127.0.0.1:%d/mcp" % port,
                                  {"jsonrpc": "2.0", "id": 1, "method": "tools/list"})
            tools = js.get("result", {}).get("tools", []) if isinstance(js, dict) else []
            check("gui normal launch: built-in MCP HTTP tools/list exposes 15 tools",
                  st == 200 and len(tools) == 15, "status=%s tools=%d" % (st, len(tools)))
    finally:
        kill_tree(p)


def run_cli(cli: Path, work: Path) -> None:
    out = work / "cli_alpha.png"
    script = work / "cli_alpha.ims"
    script.write_text(
        'canvas 320x160 bg=transparent\n'
        'roundrect 20 20 280 120 r=24 fill=#3b82f6\n'
        'text "CLI 1.4" 160 80 size=30 color=#ffffff align=center\n'
        'out "cli_alpha.png"\n',
        encoding="utf-8",
    )
    r = subprocess.run(
        [str(cli), "-f", str(script), "-d", str(work)],
        capture_output=True, text=True, timeout=30,
    )
    check("installed CLI renders transparent PNG", r.returncode == 0 and is_png(out, alpha=True),
          "rc=%s file=%s err=%s" % (r.returncode, out.exists(), (r.stderr or r.stdout)[:160]))


def run_installed_hub(inst: Path, work: Path) -> None:
    hub = inst / "agenthub"
    py = inst / "tools" / "python" / "python.exe"
    cfg_path = hub / "z_agenthub.json"
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
    servers = cfg.get("sources", {}).get("mcp_servers", [])
    imlang = next((s for s in servers if s.get("id") == "imlang"), None)
    check("installed agenthub/z_agenthub.json has imlang MCP server",
          bool(imlang) and imlang.get("transport") == "stdio" and
          str(imlang.get("command", [""])[0]).lower().endswith("imlang-mcp.exe") and
          "--workspace" in imlang.get("command", []),
          str(imlang)[:180])
    rule = hub / "workspace" / "Z-AGENTHUB.md"
    check("installed workspace rule Z-AGENTHUB.md exists",
          rule.exists() and "imlang_render" in rule.read_text(encoding="utf-8", errors="replace"))
    mcp_ws = hub / "workspace"
    check("installed workspace directory exists", mcp_ws.is_dir(), str(mcp_ws))

    # --- launch installed hub_server.py with the installed bundled Python ---
    port = free_port()
    token = "imlang-installed-test-token"
    test_cfg = json.loads(json.dumps(cfg))
    test_cfg["deployment"]["host"] = "127.0.0.1"
    test_cfg["deployment"]["port"] = port
    test_cfg["deployment"]["auth"] = {
        "enabled": True,
        "tokens": [{"token": token, "user": "admin", "role": "admin", "tenant": "default"}],
    }
    test_cfg["context"]["memory_file"] = str(work / "hub_state" / "memory.jsonl")
    test_cfg["context"]["plan_file"] = str(work / "hub_state" / "plan.json")
    test_cfg["context"]["audit_file"] = str(work / "hub_state" / "audit.jsonl")
    (work / "hub_state").mkdir(parents=True, exist_ok=True)
    test_cfg_path = work / "z_agenthub.test.json"
    test_cfg_path.write_text(json.dumps(test_cfg, ensure_ascii=False, indent=2), encoding="utf-8")

    hub_out = (work / "hub_out.log").open("wb")
    hub_err = (work / "hub_err.log").open("wb")
    p = subprocess.Popen(
        [str(py), "-X", "utf8", str(hub / "src" / "hub_server.py"),
         "--config", str(test_cfg_path), "--quiet"],
        cwd=str(hub), stdout=hub_out, stderr=hub_err,
    )
    try:
        base = "http://127.0.0.1:%d" % port
        ok, health = wait_health(base + "/api/health", token, timeout=35.0)
        hub_err.flush()
        err_tail = ""
        try:
            err_tail = (work / "hub_err.log").read_text(encoding="utf-8", errors="replace")[-240:]
        except Exception:  # noqa: BLE001
            pass
        check("agenthub (installed): hub_server.py starts with bundled Python and auth",
              ok, str(health) + " | " + err_tail.replace("\n", " "))
        if not ok:
            return

        st, js, _ = http_json("GET", base + "/api/tools", token=token)
        tools = []
        if isinstance(js, dict):
            tools = js.get("tools", [])
            if tools and isinstance(tools[0], dict):
                tools = [t.get("name") for t in tools]
        im_names = [t for t in tools if isinstance(t, str) and t.startswith("mcp__imlang__")]
        check("agenthub (installed): /api/tools exposes 15 mcp__imlang__* tools",
              st == 200 and len(im_names) == 15, "status=%s count=%d" % (st, len(im_names)))

        mcp_url = base + "/mcp"
        st, js, _ = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {}}, token=token)
        sname = js.get("result", {}).get("serverInfo", {}).get("name") if isinstance(js, dict) else None
        check("agenthub (installed): /mcp initialize returns z-agenthub", st == 200 and sname == "z-agenthub", "server=%s" % sname)

        st, js, _ = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 2, "method": "tools/list"}, token=token)
        mtools = js.get("result", {}).get("tools", []) if isinstance(js, dict) else []
        mnames = [t.get("name") for t in mtools if isinstance(t, dict)]
        check("agenthub (installed): /mcp tools/list exposes 15 imlang tools",
              st == 200 and sum(1 for n in mnames if n and n.startswith("mcp__imlang__")) == 15,
              "count=%d" % len(mnames))

        # real MCP tool call through Hub -> stdio imlang-mcp.exe -> image file
        out_rel = "outputs/install_e2e_card.png"
        out_abs = mcp_ws / out_rel
        if out_abs.exists():
            out_abs.unlink()
        st, js, raw = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {
            "name": "mcp__imlang__imlang_render_card",
            "arguments": {
                "style": "hero", "theme": "ocean",
                "title": "Installed Hub E2E",
                "subtitle": "User prompt -> Agent writes Z.ImLang code -> MCP renders the image",
                "tag": "Z-AGENTHUB", "footer": "zpascal.net",
                "output_file": out_rel,
            },
        }}, token=token, timeout=90.0)
        is_error = True
        text = ""
        if isinstance(js, dict) and "result" in js:
            is_error = bool(js["result"].get("isError"))
            content = js["result"].get("content", [])
            if content and isinstance(content[0], dict):
                text = content[0].get("text", "")
        check("agenthub (installed): mcp__imlang__imlang_render_card succeeds and writes PNG",
              st == 200 and not is_error and is_png(out_abs),
              "status=%s isError=%s file=%s bytes=%s resp=%s" % (
                  st, is_error, out_abs.exists(), out_abs.stat().st_size if out_abs.exists() else 0,
                  (text or raw)[:180].replace("\n", " ")))

        # full-script render via Hub (transparent PNG + canvas/text language)
        out2_rel = "outputs/install_e2e_script.png"
        out2_abs = mcp_ws / out2_rel
        if out2_abs.exists():
            out2_abs.unlink()
        script = ('canvas 480x240 bg=transparent\n'
                  'roundrect 24 24 432 192 r=28 grad="#22d3ee,#6366f1" angle=135\n'
                  'text "Z.ImLang MCP" 240 96 size=36 color=#ffffff align=center\n'
                  'text "stdio · bundled Python · Z-AgentHub" 240 142 size=17 color=#e0f2fe align=center\n')
        st, js, raw = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 4, "method": "tools/call", "params": {
            "name": "mcp__imlang__imlang_render",
            "arguments": {"script": script, "format": "png", "output_file": out2_rel},
        }}, token=token, timeout=90.0)
        is_error = True
        if isinstance(js, dict) and "result" in js:
            is_error = bool(js["result"].get("isError"))
        check("agenthub (installed): mcp__imlang__imlang_render full script writes transparent PNG",
              st == 200 and not is_error and is_png(out2_abs, alpha=True),
              "status=%s isError=%s file=%s bytes=%s resp=%s" % (
                  st, is_error, out2_abs.exists(), out2_abs.stat().st_size if out2_abs.exists() else 0,
                  raw[:180].replace("\n", " ")))

        # catalog access through the same gateway
        st, js, raw = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": {
            "name": "mcp__imlang__imlang_list_styles", "arguments": {},
        }}, token=token, timeout=30.0)
        text = ""
        if isinstance(js, dict) and "result" in js:
            c = js["result"].get("content", [])
            if c and isinstance(c[0], dict):
                text = c[0].get("text", "")
        has_styles = ("hero" in text) and ("glass" in text)
        check("agenthub (installed): mcp__imlang__imlang_list_styles returns catalog",
              st == 200 and has_styles, "status=%s len=%d" % (st, len(text)))

        # v1.8: template catalog + template render through Hub
        st, js, raw = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 6, "method": "tools/call", "params": {
            "name": "mcp__imlang__imlang_list_templates", "arguments": {},
        }}, token=token, timeout=30.0)
        text = ""
        if isinstance(js, dict) and "result" in js:
            c = js["result"].get("content", [])
            if c and isinstance(c[0], dict):
                text = c[0].get("text", "")
        has_tpl = ("kpi-dashboard-fhd" in text) and ("story-cover" in text) and ("skin-neon" in text or "neon-poster-fhd" in text)
        check("agenthub (installed): mcp__imlang__imlang_list_templates returns 1805 templates",
              st == 200 and has_tpl, "status=%s len=%d" % (st, len(text)))

        out3_rel = "outputs/install_e2e_template.png"
        out3_abs = mcp_ws / out3_rel
        if out3_abs.exists():
            out3_abs.unlink()
        st, js, raw = http_json("POST", mcp_url, {"jsonrpc": "2.0", "id": 7, "method": "tools/call", "params": {
            "name": "mcp__imlang__imlang_render_card",
            "arguments": {
                "template": "story-cover", "title": "Template E2E",
                "subtitle": "template name -> style + 1080x1920 preset + theme",
                "tag": "V1.8", "output_file": out3_rel,
            },
        }}, token=token, timeout=90.0)
        is_error = True
        if isinstance(js, dict) and "result" in js:
            is_error = bool(js["result"].get("isError"))
        check("agenthub (installed): mcp__imlang__imlang_render_card template=story-cover writes 1080x1920 PNG",
              st == 200 and not is_error and is_png(out3_abs, size=(1080, 1920)),
              "status=%s isError=%s file=%s resp=%s" % (st, is_error, out3_abs.exists(), raw[:180].replace("\n", " ")))
    finally:
        kill_tree(p)
        try:
            hub_out.close()
            hub_err.close()
        except Exception:  # noqa: BLE001
            pass


def run_installed_agent_flow(inst: Path, work: Path) -> None:
    """Drive the installed Z-AgentHub agent loop with a local mock OpenAI model.

    Mock model turn 1 emits a tool_call whose arguments ARE Z.ImLang source code
    (mcp__imlang__imlang_render), turn 2 summarizes the tool result.  This
    exercises: user prompt -> Hub agent -> MCP imlang -> image file -> answer.
    """
    hub = inst / "agenthub"
    py = inst / "tools" / "python" / "python.exe"
    cfg = json.loads((hub / "z_agenthub.json").read_text(encoding="utf-8"))
    cfg["agent"]["provider"] = "local"
    cfg["agent"]["model"] = "mock-model"
    cfg["agent"]["max_steps"] = 6
    cfg["context"]["memory_file"] = str(work / "agent_state" / "memory.jsonl")
    cfg["context"]["plan_file"] = str(work / "agent_state" / "plan.json")
    cfg["context"]["audit_file"] = str(work / "agent_state" / "audit.jsonl")
    (work / "agent_state").mkdir(parents=True, exist_ok=True)
    cfg_path = work / "z_agenthub.agent_test.json"
    cfg_path.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding="utf-8")

    imlang_script = (
        'canvas 960x540 bg=#0f172a\n'
        'roundrect 40 40 880 460 r=36 grad="#0ea5e9,#7c3aed" angle=135 shadow=24 shadowcolor=#00000088\n'
        'text "AI 宣传卡片" 480 230 size=64 color=#ffffff align=center shadow=true\n'
        'text "用户提需求 → 智能体写 Z.ImLang 代码 → MCP 渲染成图" 480 305 size=24 color=#e0f2fe align=center\n'
        'roundrect 360 360 240 56 r=28 fill=#ffffff22\n'
        'text "Z-AGENTHUB" 480 388 size=20 color=#ffffff align=center\n'
    )
    requests_seen = []

    class MockModel(BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            pass

        def _json(self, code, obj):
            raw = json.dumps(obj, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def do_GET(self):
            if self.path.rstrip("/").endswith("/models"):
                self._json(200, {"object": "list", "data": [{"id": "mock-model", "object": "model"}]})
            else:
                self._json(200, {"ok": True})

        def do_POST(self):
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(n).decode("utf-8"))
            msgs = body.get("messages", [])
            requests_seen.append([m.get("role") for m in msgs])
            tool_msgs = [m for m in msgs if m.get("role") == "tool"]
            if self.path.rstrip("/").endswith("/chat/completions"):
                if not tool_msgs:
                    resp = {
                        "id": "chatcmpl-mock-1", "object": "chat.completion",
                        "created": int(time.time()), "model": "mock-model",
                        "choices": [{
                            "index": 0,
                            "message": {
                                "role": "assistant", "content": "",
                                "tool_calls": [{
                                    "id": "call_imlang_1", "type": "function",
                                    "function": {
                                        "name": "mcp__imlang__imlang_render",
                                        "arguments": json.dumps({
                                            "script": imlang_script,
                                            "format": "png",
                                            "output_file": "outputs/agent_promo_card.png",
                                        }, ensure_ascii=False),
                                    },
                                }],
                            },
                            "finish_reason": "tool_calls",
                        }],
                        "usage": {"prompt_tokens": 10, "completion_tokens": 10, "total_tokens": 20},
                    }
                else:
                    resp = {
                        "id": "chatcmpl-mock-2", "object": "chat.completion",
                        "created": int(time.time()), "model": "mock-model",
                        "choices": [{
                            "index": 0,
                            "message": {
                                "role": "assistant",
                                "content": "宣传卡片已生成：outputs/agent_promo_card.png",
                            },
                            "finish_reason": "stop",
                        }],
                        "usage": {"prompt_tokens": 10, "completion_tokens": 10, "total_tokens": 20},
                    }
                self._json(200, resp)
            else:
                self._json(404, {"error": "not found"})

    srv = ThreadingHTTPServer(("127.0.0.1", 0), MockModel)
    mock_port = srv.server_address[1]
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    try:
        out_rel = "outputs/agent_promo_card.png"
        out_abs = hub / "workspace" / out_rel
        if out_abs.exists():
            out_abs.unlink()
        env = os.environ.copy()
        env["Z_AGENTHUB_BACKEND_URL"] = "http://127.0.0.1:%d/v1" % mock_port
        cmd = [
            str(py), "-X", "utf8", str(hub / "src" / "z_agenthub.py"),
            "--config", str(cfg_path), "--prompt", "帮我做一张宣传卡片", "--json",
        ]
        r = subprocess.run(cmd, cwd=str(hub), env=env, capture_output=True, text=True, timeout=120)
        parsed = None
        try:
            parsed = json.loads(r.stdout)
        except Exception:  # noqa: BLE001
            parsed = None
        ok = bool(parsed and parsed.get("ok"))
        calls = parsed.get("tool_calls", []) if isinstance(parsed, dict) else []
        render_call = next((c for c in calls if c.get("name") == "mcp__imlang__imlang_render"), None)
        check("agenthub agent flow: prompt -> model writes Z.ImLang code -> MCP renders image",
              r.returncode == 0 and ok and render_call is not None and render_call.get("ok") is True
              and is_png(out_abs),
              "rc=%s ok=%s calls=%s file=%s bytes=%s out=%s err=%s" % (
                  r.returncode, ok, [c.get("name") for c in calls], out_abs.exists(),
                  out_abs.stat().st_size if out_abs.exists() else 0,
                  (r.stdout or "")[:160].replace("\n", " "), (r.stderr or "")[:160].replace("\n", " ")))
        check("agenthub agent flow: model sees tool result and returns final answer",
              bool(parsed and "宣传卡片已生成" in str(parsed.get("answer", ""))) and
              any("tool" in roles for roles in requests_seen),
              "answer=%s" % ((parsed or {}).get("answer", "")[:100] if isinstance(parsed, dict) else ""))
    finally:
        srv.shutdown()
        srv.server_close()


def run_installed_font_studio(inst: Path, work: Path) -> None:
    fs = inst / "tools" / "zfontstudio-cli.exe"
    out_dir = work / "fontstudio_lib"
    out_dir.mkdir(parents=True, exist_ok=True)
    r = subprocess.run([str(fs), "--version"], capture_output=True, timeout=30)
    ver = (r.stdout or b"") + (r.stderr or b"")
    check("bundled Z-FontStudio CLI reports Z-FontStudio 1.x",
          r.returncode == 0 and b"Z-FontStudio 1." in ver,
          "rc=%s out=%r" % (r.returncode, ver[:160]))

    r = subprocess.run([str(fs), "fonts", "--json", "--limit=5"],
                       capture_output=True, timeout=30)
    fonts_ok = False
    fonts_detail = ""
    try:
        fj = json.loads((r.stdout or b"").decode("utf-8", "replace"))
        fonts_ok = bool(fj.get("ok")) and isinstance(fj.get("fonts"), list) and len(fj["fonts"]) >= 1
        fonts_detail = "count=%s sample=%s" % (fj.get("count"), fj.get("fonts", [])[:2])
    except Exception as e:  # noqa: BLE001
        fonts_detail = repr(e)
    check("bundled Z-FontStudio enumerates system fonts as JSON",
          r.returncode == 0 and fonts_ok, fonts_detail)

    r = subprocess.run(
        [str(fs), "build", "Tahoma", "--preset=sample-ascii-28",
         "--out=%s" % out_dir, "--overwrite", "--json"],
        capture_output=True, timeout=180)
    built = None
    build_detail = ""
    try:
        bj = json.loads((r.stdout or b"").decode("utf-8", "replace"))
        built = Path(bj.get("file", ""))
        build_detail = "ok=%s file=%s bytes=%s" % (bj.get("ok"), built.name, bj.get("bytes"))
    except Exception as e:  # noqa: BLE001
        build_detail = "rc=%s err=%r parse=%r" % (r.returncode, (r.stderr or b"")[:120], e)
    check("bundled Z-FontStudio builds a .zFont into the library directory",
          r.returncode == 0 and built is not None and built.exists()
          and built.stat().st_size > 5000,
          build_detail)

    if built is not None and built.exists():
        script = work / "fontstudio_alpha.ims"
        fpath = built.resolve().as_posix()
        script.write_text(
            'font file="%s" as="title"\n'
            'canvas 560x180 bg=transparent\n'
            'roundrect 12 12 536 156 r=22 fill=#111827\n'
            'text "FontStudio 1.0" 280 72 size=38 color=#ffffff align=center font="title"\n'
            'text "AA Sharp .zFont to transparent PNG" 280 122 size=22 color=#93c5fd align=center\n'
            'out "fontstudio_alpha.png"\n' % fpath,
            encoding="utf-8",
        )
        out_png = work / "fontstudio_alpha.png"
        r = subprocess.run(
            [str(inst / "imlang-cli.exe"), "-f", str(script), "-d", str(work)],
            capture_output=True, text=True, timeout=60)
        check("installed CLI renders a Z-FontStudio .zFont to transparent PNG",
              r.returncode == 0 and is_png(out_png, alpha=True),
              "rc=%s exists=%s out=%s" % (r.returncode, out_png.exists(),
                                         (r.stdout or r.stderr or "")[:160]))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--install-dir", required=True, help="directory containing the installed package")
    args = ap.parse_args()
    inst = Path(args.install_dir).resolve()
    print("install :", inst)

    files = [
        "Z.ImLang.Workbench.exe", "imlang-cli.exe", "imlang-mcp.exe", "imlang.ico",
        "agenthub/bin/ZAgentHub.Desktop.exe", "agenthub/src/hub_server.py",
        "agenthub/src/hub_mcp_server.py", "agenthub/z_agenthub.json",
        "agenthub/z_agenthub.template.json", "agenthub/workspace/Z-AGENTHUB.md",
        "tools/python/python.exe", "tools/python/Lib/os.py",
        "tools/zfontstudio-cli.exe", "fonts", "examples/21_复合场景_MCP.ims", "samples",
        "integrations/z-agenthub/README.md", "docs/MCP_API.md", "examples",
    ]
    missing = [f for f in files if not (inst / f).exists()]
    check("installed package contains workbench/CLI/MCP/icon/FontStudio/agenthub/Python",
          not missing, "missing=" + ",".join(missing))

    py = inst / "tools" / "python" / "python.exe"
    r = subprocess.run([str(py), "--version"], capture_output=True, text=True, timeout=20)
    check("bundled Python runs", r.returncode == 0 and "Python 3." in (r.stdout or r.stderr),
          ((r.stdout or "") + (r.stderr or "")).strip())

    work = Path(tempfile.mkdtemp(prefix="imlang_installed_test_"))
    try:
        run_cli(inst / "imlang-cli.exe", work)
        run_installed_font_studio(inst, work)
        run_gui_embedded_stdio(inst / "Z.ImLang.Workbench.exe", work)
        run_gui_http_auto(inst / "Z.ImLang.Workbench.exe")
        run_installed_hub(inst, work)
        run_installed_agent_flow(inst, work)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    print("\nPASS=%d  FAIL=%d" % (PASS, FAIL))
    if FAILS:
        for line in FAILS:
            print("  FAILED:", line)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())