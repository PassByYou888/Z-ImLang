# Z-ImLang 演示套件

本目录收录 7 个 Lazarus 4.8 / FPC 3.2.2 演示，以及示例脚本、截图与宿主公共单元。

## 目录结构

- `lazarus/_337_ImLangCLI`：命令行解释器（控制台）。
- `lazarus/_338_ImLangStudio`：卡片工作室（LCL 图形界面）。
- `lazarus/_339_ImLangPack`：卡包工厂（LCL 图形界面）。
- `lazarus/_340_ImLangFusion`：多图融合实验室（LCL 图形界面）。
- `lazarus/_341_ImLangBatch`：批量卡包生产线（控制台）。
- `lazarus/_342_ImLangAPI`：门面 API 调用示例（控制台）。
- `lazarus/_343_ImLangWorkbench`：人类图片生成语言工作台（LCL 图形界面，代码编辑 + 学习文档 + 实时预览 + 案例库 + 多格式导出）。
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
```

### _338_ImLangStudio

左侧编辑标题、副标题、正文、标签、作者、页脚、数字与引用等字段；右侧上方是 29 套样式与 15 套色板列表，下方是实时预览图；按钮 `RENDER` 渲染当前卡片，`STYLE`、`THEME` 同步选中项到字段，`PACK` 直接把当前配置导出为卡包。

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

- 左侧「代码编辑 / 学习文档」：输入脚本，或阅读内嵌的 9 篇教程与完整语言参考。
- 中间「实时预览 / 诊断与日志」：修改代码后 650ms 防抖自动预览，F5 立即渲染，透明区域显示在深色背景上。
- 右侧「案例库 / 学习目录」：点击 14 个内置案例即可载入并渲染；点击学习目录切换左侧文档。
- 顶部工具栏：「渲染 F5」「导出...」「导出全格式」「打开...」「保存...」「实时预览」以及导出格式（9 种）、质量、底色 matte 设置。
- 点击路径：启动程序 → 右侧点「透明游戏按钮」→ 中间即时预览 → 顶部选 `webp` 点「导出...」保存透明素材；或点「导出全格式」一次写出 9 个文件。
- 数据来源：`data/examples/*.ims` 与 `data/docs/*.txt`，通过 `tools/build_workbench_data.ps1` 生成 `ImLangWorkbenchData.pas` 打包进可执行文件。

## 示例脚本

- `examples/hello_card.ims`：最小可用卡片。
- `examples/card_pack.ims`：一个 `pack` 生成 4 张不同样式卡片。
- `examples/fusion_lab.ims`：先生成 3 张源卡，再用 `fuse layout=hero` 融合。
- `examples/canvas_shapes.ims`：画布、渐变面板、斜纹、文字、标签、星形、圆环、暗角与噪点综合示例。
- `examples/variables.ims` 与 `examples/parts/badge.ims`：变量、插值默认值、`include` 片段示例。

## 截图

- `screenshots/_338_ImLangStudio_1.jpg`、`_2.jpg`、`_3.jpg`
- `screenshots/_339_ImLangPack_1.jpg`、`_2.jpg`、`_3.jpg`
- `screenshots/_340_ImLangFusion_1.jpg`、`_2.jpg`、`_3.jpg`
- `screenshots/_343_ImLangWorkbench_1.png`、`_343_ImLangWorkbench_1.jpg`
- `screenshots/hello_card.png`、`canvas_shapes.png`、`variables.png`
- `screenshots/fusion_lab_hero.png`、`batch_contact_sheet.png`

## 平台说明

六个演示均已在 Windows x64、Lazarus 4.8 / FPC 3.2.2 上编译并运行验证；Linux x86_64（Ubuntu 22.04，FPC 3.2.2）已验证 `_337_ImLangCLI`、`_341_ImLangBatch`、`_342_ImLangAPI` 三个控制台演示的编译与运行出图，三个 LCL 图形界面演示仅支持 Windows。详见根目录 [`PLATFORM_COMPATIBILITY.md`](../PLATFORM_COMPATIBILITY.md)。