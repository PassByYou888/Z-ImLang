# Z-ImLang 平台、编译器与兼容性统一规范

> 适用项目：`Z-ImLang`（GitHub：`PassByYou888/Z-ImLang`）
> 规范版本：Z 系 GitHub 开源项目《平台与编译器兼容性统一规范》v1.0（2026-12-21）
> 整理基线：`main` 分支 `v1.1.0` 版本

## 1. 规范摘要

- 项目定位：Object Pascal 图片生成语言基础库 + Lazarus/FPC 演示套件
- 实现语言：Object Pascal（FPC 3.2.2 / Lazarus 4.8 编译）
- 已验证平台与编译器：见第 3 节（只列仓库有记录者）。
- 源码设计或可移植目标：见第 4 节。
- 明确不支持或未实测：见第 4 节。
- 统一结论：Windows x64 上 Lazarus 4.8 / FPC 3.2.2 7/7 演示编译通过并逐一运行验证（v1.1.0 新增 `_343_ImLangWorkbench` 与 9 格式导出/透明能力）；Linux x86_64（Ubuntu 22.04）上 FPC 3.2.2 编译并运行验证 3 个控制台演示与 Z.ImLang 基础库（L1），3 个 LCL 图形界面演示未在 Linux 编译（未装 LCL）；macOS 与 Delphi 未验证。

## 2. 兼容性分级图例

- L1 运行级验证：已在目标 OS/CPU 上编译并实际运行测试、演示或自测通过。
- L2 编译级验证：已在目标 OS/CPU 上编译链接通过，但未运行或仅少量运行。
- L3 源码可用、未记录实测：源码或构建脚本面向该目标，但仓库内没有可核实的构建/运行记录；对外不宣称已支持。
- L4 明确不支持/不适用：编译期拒绝、文档明确不支持或不在项目职责范围。

## 3. 已验证环境

- Windows x64：Lazarus 4.8 / FPC 3.2.2，7/7 演示在仓库内相对路径下编译通过。
- 运行验证：`_337_ImLangCLI` 实测 `--version`、`--cheatsheet`、`--ref`、`-f` 运行五个示例脚本并出图；`_341_ImLangBatch` 实测输出 15 个卡包与联系表；`_342_ImLangAPI` 实测调用门面出图；`_338_ImLangStudio`、`_339_ImLangPack`、`_340_ImLangFusion` 三个 LCL 图形界面实测启动、交互与截图。
- v1.1.0 运行验证：`_343_ImLangWorkbench`（LCL 标准控件，窗体 `_343_ImLangWorkbenchForm.lfm`）启动、点击 14 个内置案例、实时预览与文档切换实测并截图；`_337_ImLangCLI` 实测 `export`/`exportall` 写出 9 种格式，PNG/WebP/BMP32/GIF/TGA 保留 alpha，JPG/PNG24/BMP24 按 matte 合成；GIF 252 色与透明索引经 System.Drawing 逐像素解码复核；`card bg=transparent` 透明卡片实测；安装包经 Inno Setup 6 打包并静默安装启动验证。`n- 输出验证（v1.0.0 基线）：29 套样式全部渲染并做视觉复检；多图融合 grid / row / column / hero / mosaic / overlay 六种布局实跑；hero 布局按 16:9 单元计算，右侧单列不裁切。
- 渲染方式：全部演示走纯软件光栅即可出图，不依赖 GPU。
- Linux x86_64（Ubuntu 22.04，FPC 3.2.2 x86_64）：L1 运行级验证。`_337_ImLangCLI`、`_341_ImLangBatch`、`_342_ImLangAPI` 三个控制台演示用 `fpc` 从命令行源码目录直接编译并运行；5 个示例脚本全部 `ok=TRUE` 并正确出图（`card_pack` 4 图、`fusion_lab` 4 图、`canvas_shapes` 1 图、`variables` 1 图、`hello_card` 1 图）；`_341` 输出 15 张卡 + 1800x980 联系表；`_342` 输出门面 API 示例图。输出图片经 `file` 校验为正确 PNG（1200x630 RGBA / 1200x400 RGBA）。
- Linux 注意：控制台 `.lpr` 的 `uses` 首项已按 `{$IFDEF UNIX}cthreads,{$ENDIF}` 引入线程单元，否则 FPC 程序运行期报 232 错误；不要混用 Windows 下的 `.ppu`，切换平台后请清空编译输出目录重编。`Z.ImLang.Engine` 的输出路径拼接已统一用 `PathDelim`，Linux 下脚本中的相对输出名与 `save` 路径均按 `/` 正确解析。
- Linux 未覆盖：三个 LCL 图形界面演示依赖 LCL 与 Windows GDI 文字宿主，未在 Linux 编译运行；Linux 下中文文字渲染未验证（内置字体为拉丁字形）。

## 4. 源码设计目标、未验证平台与不支持项

源码设计或可移植目标：

- `Z.ImLang.*` 七个基础库单元只依赖 Z 渲染栈与 FPC RTL，不直接调用 Windows 专用 API；`Z.ImLang.Export` 的 PNG/WebP/JPG/BMP 走现有光栅保存接口，GIF/TGA 编码器为纯 Pascal 位/字节操作。控制台演示（CLI / Batch / API）为纯 Pascal，可在具备 Z 渲染闭包的目标上移植。新增导出单元在 Linux 上未重新实测（L3）。
- 三个图形界面演示使用 LCL 与 Windows GDI 文字宿主（`demos/lazarus/Common/ZUIDemo.*`），仅面向 Windows LCL。

未验证或明确不支持：

- Linux GUI 演示：3 个 LCL 图形界面演示未在 Linux 编译（未装 LCL，且文字宿主依赖 GDI），不宣称支持。
- macOS、FreeBSD、ARM64 等其他平台：未验证，未在仓库内记录编译或运行结果，不宣称支持。
- Delphi：未验证（本轮仅按 Lazarus 4.8 / FPC 3.2.2 验证）。
- 中文文字渲染依赖宿主 GDI 文字光栅；纯控制台模式内置字体为拉丁字形，中文文案请使用图形界面演示或自行注入文字渲染器。

## 5. 编译器、语言模式与构建链

- 编译器：FPC 3.2.2（Lazarus 4.8 调用），`-MObjFPC -Scghi -O2`。
- 依赖包：LCL + LazOpenGLContext（图形界面演示）；控制台演示只依赖 RTL。
- 构建入口：`lazbuild demos\lazarus\<demo>\<demo>.lpi`，单元搜索路径为相对路径 `..\Common;..\..\..\src;..\..\..\dep`。
- Linux 命令行构建（无 Lazarus 时）：在仓库根目录执行
  `fpc -MObjFPC -Scghi -O2 -Fu$PWD/src -Fu$PWD/dep -Fi$PWD/src -Fi$PWD/dep -FU/tmp/imlang_out -o/tmp/imlang_cli demos/lazarus/_337_ImLangCLI/_337_ImLangCLI.lpr`
  （`_341_ImLangBatch.lpr`、`_342_ImLangAPI.lpr` 同理）；FPC 的 `-Fu/-Fi` 需传绝对路径，每次换平台/换编译器请先清空 `-FU` 输出目录。
- 构建产物：`demos/lazarus/Binary/`（可执行文件）与 `demos/lazarus/Temp/`（中间文件），均由 `.gitignore` 忽略，不入库。

## 6. 变更记录

- 2026-12-26：首发 v1.0.0。Windows x64 Lazarus 4.8 / FPC 3.2.2 六个演示编译与运行验证；Linux、macOS、Delphi 标记未验证。
- 2026-12-26：v1.1.0。新增 `Z.ImLang.Export`（9 格式导出、GIF/TGA 纯 Pascal 编码、matte 合成）、`export`/`exportall` 语句与 `bg=transparent` 透明卡片；新增 `_343_ImLangWorkbench` 人类工作台（内嵌 9 篇教程 + 14 案例 + 完整参考）、程序化图标与 Inno Setup 6 安装程序；Windows x64 7/7 演示编译运行，Workbench 交互截图与安装包静默安装启动验证通过；Linux 新导出单元未实测。`n- 2026-12-26：补丁版。Linux x86_64（Ubuntu 22.04，FPC 3.2.2）验证 3 个控制台演示与基础库：为 Unix 控制台程序补 `cthreads`，修复 `Z.ImLang.Engine` 在 Unix 下的输出路径分隔符，`_341`/`_342` 改 `PathDelim` 拼接；Windows 侧重编 3 个控制台演示并回归 5 个示例脚本通过。Linux LCL GUI、macOS、Delphi 仍未验证。