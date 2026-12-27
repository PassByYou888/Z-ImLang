# Z.ImLang Studio 1.5 — UI 设计系统（DESIGN）

> 对应产品定义：[`UI_PRODUCT_DESIGN.md`](UI_PRODUCT_DESIGN.md)  
> 适用范围：`demos/lazarus/_343_ImLangWorkbench`（Z.ImLang 人类工作台）  
> UI 路线：**渲染引擎路线 B（Z.DrawEngine + Z.DrawEngine.UI.* 自绘）**，宿主为 `TDrawEngine_OpenGL`，中文由 `ZUIDemo.GDIText` 的 GDI 渲染器绘制。

## 1. 设计关键词与参考

- 关键词：**专业创意工作台、深色降噪、清晰分区、画布优先、即时反馈、可学习**。
- 参考：VS Code / JetBrains（命令栏 + 活动栏 + 编辑器 + 状态栏）、Figma / Affinity / DaVinci Resolve（画布、标尺、网格、检查器）、Linear / Raycast（克制的深色表面、强调色只用于当前动作）。

## 2. 设计 Tokens

### 2.1 色彩（深色主题）

| Token | Hex | 用途 |
|---|---|---|
| `bg.canvas` | `#080B11` | 应用最底层 / 画布工作区底 |
| `bg.panel` | `#0E131C` | 左库面板、右检查器、底部状态栏 |
| `bg.raised` | `#121924` | 顶栏、编辑器/预览卡片表面 |
| `bg.inset` | `#0A0F17` | 编辑器背景、输入框、画布槽 |
| `bg.hover` | `#172131` | 悬停态填充 |
| `bg.active` | `#1B2840` | 选中行 / 激活工具 |
| `stroke.hairline` | `#1B2435` | 1px 分隔线 |
| `stroke.default` | `#243149` | 卡片、输入框边框 |
| `stroke.strong` | `#33456A` | 悬停/强调边框 |
| `text.primary` | `#E8EDF7` | 主文字 |
| `text.secondary` | `#A9B4CA` | 次文字、说明 |
| `text.muted` | `#68758E` | 占位、禁用、分隔标签 |

**语义色与画布 Token**

| Token | Hex | 用途 |
|---|---|---|
| `accent` | `#5B8CFF` | 主操作、选中描边、品牌蓝 |
| `accent.hover` | `#77A0FF` | 主按钮悬停 |
| `accent.soft` | `#5B8CFF` 18% | 选中背景、提示底 |
| `accent.violet` | `#8B6CFF` | 品牌渐变副色 |
| `success` | `#3DDC97` | 渲染成功、导出成功 |
| `warning` | `#FFB547` | 诊断警告、非透明提示 |
| `danger` | `#FF607F` | 错误、诊断 fatal |
| `checker.a` | `#1A202C` | 透明棋盘格 A |
| `checker.b` | `#222A3A` | 透明棋盘格 B |
| `grid.minor` | `#FFFFFF` 8% | 次网格线 |
| `grid.major` | `#FFFFFF` 18% | 主网格线 |
| `ruler.bg` | `#0D121B` | 标尺底 |
| `ruler.ink` | `#77859F` | 标尺刻度文字 |
| `ruler.tick` | `#58657D` | 标尺刻度线 |

### 2.2 品牌渐变

- `brand.gradient`: `#5B8CFF → #8B6CFF`，仅用于应用图标（绘制为圆角方块 + 斜向白线条/菱形）与主按钮强调线，不大面积铺满。

### 2.3 排版

- 中文 UI 字体：系统默认 `Microsoft YaHei UI`（由 `TGDITextRenderer` 的 `DefaultUIFont` 解析，GDI 字形清晰、支持中文）。
- 代码字体：`Consolas`（独立 `TGDITextRenderer`），行高 21px、字号 14px；中文走系统字体链接回退。
- 字号阶梯：
  - 品牌字：18px SemiBold（自绘模拟，用主色/亮色区分）
  - 区块标题：15px（加 1px 字距感用大写标签）
  - 正文/控件：13px
  - 次级辅助/状态：12px
  - 代码：14px，行号 12px
  - 徽标/角标：10–11px
- 行高：正文 1.45；代码固定 21px；学习正文固定 20px。

### 2.4 间距、圆角、描边

- 4px 基准网格：4 / 8 / 12 / 16 / 20 / 24 / 28。
- 圆角：面板 0（贴边）或 12px（卡片/浮层）；按钮/输入 8px；徽标/胶囊 999px；颜色 swatch 6px；缩略图 8px。
- 描边：常态 1px；焦点/选中 1.5–2px 强调色；不使用重阴影，浮层仅 1px 高亮描边 + 半透明黑遮罩。

### 2.5 图标

- 使用统一的 **16×16 线性图标**（自绘：小图标路径用 `FillBox`/`FillEllipse`/线框组合；活动栏/工具栏/按钮内用文字符号作辅助）。
- 每个活动栏按钮 = 图标 + 2 字标签（如“案例”），不依赖彩色 emoji；颜色只用 `text.secondary` / 选中时 `accent` + 左侧 2px 指示条。
- 品牌图标：28×28 圆角方块渐变 + 白色“◇/层叠卡片”图形。

### 2.6 动效

- 实时预览采用 420ms 防抖；渲染不阻塞界面（同步渲染但通常在 20–150ms，配“渲染中…”状态点）。
- 悬停/按下用即时颜色变化，不做长过渡；toast 停留 2.8 秒后淡出（由 tick 驱动透明度）。
- 光标闪烁 500ms 周期（由 `DoTick` 驱动）。

## 3. 布局结构（设计基准 1600×1000，最小 1180×720）

```
┌──────────────────────────────────────────────────────────────────────────────┐ 64px 顶栏
│ 品牌 | 文档标题● | 打开 保存 |      [渲染 Ctrl+Enter] [实时] [格式▾][导出]  [帮助] │
├────┬──────────────────┬─────────────────────────────┬───────────────────────┤
│ 活 │ 库面板 268px     │ 编辑器 42% | 预览画布 58%    │ 检查器 308px          │
│ 动 │（案例/学习/风格/ │ 标签栏                        │ 导出                  │
│ 栏 │  关于）          │ 行号 │ 代码（着色）           │  格式 3×3 矩阵        │
│ 56 ├──────────────────┤      │                      │  质量 ─────●─ 92     │
│ px │ 列表可滚动        │ 诊断条（0 错误 / N 条）       │  底色 [色块][hex][色板▾]│
│    │                  │─────────────────────────────│  Alpha 说明            │
│    │                  │ 预览工具条：缩放 - 100% + 适应 │  [导出当前格式] [导出全部]│
│    │                  │ ┌标尺──────────────────────┐ │ 视图                  │
│    │                  │ │  棋盘格 + 网格 + 图片     │ │  [标尺][网格][棋盘格]   │
│    │                  │ │                          │ │  缩放 50/100/200/适应   │
│    │                  │ └──────────────────────────┘ │ 文档                  │
│    │                  │ 覆盖徽标：512×512 · Alpha    │  尺寸/格式/上次导出     │
├────┴──────────────────┴─────────────────────────────┴───────────────────────┤ 28px 状态栏
│ ● 渲染成功 · 12 ms · 512×512      0 错误   x 256 y 142   100%   Z.DrawEngine  │
└──────────────────────────────────────────────────────────────────────────────┘
```

- 顶栏：56px 高（不含系统标题栏），品牌区约 160px；中间文档名 + 已保存/未保存状态；操作按钮右对齐；主按钮“渲染”使用强调色，其余为幽灵/普通按钮。
- 活动栏：56px 宽；选中项左侧 3px 强调条 + `bg.active` 圆角背景。
- 库面板：268px，可折叠（点击顶栏面板按钮或活动栏当前项再次点击）；内部内容随活动项切换。
- 中央工作区：编辑器与预览按 42%/58% 横向分割，中间 1px 分隔线；`< 1280px` 时编辑器 46%/预览 54%。
- 检查器：308px；`< 1360px` 时缩至 276px；内容超出时纵向滚动。
- 状态栏：28px，紧贴底部。

## 4. 关键组件规范

### 4.1 按钮

- 主按钮：`accent` 填充 + 白字，hover `accent.hover`，press 压暗 8%，圆角 8px，高 34px，左右内边距 14px；带快捷键时右侧显示小号键帽（如 `Ctrl+↵`）。
- 次按钮：`bg.raised` + `stroke.default` + 主文字；hover 变 `bg.hover` 且描边 `stroke.strong`。
- 幽灵按钮：无底无边，hover `bg.hover`；工具条的图标按钮采用幽灵态。
- 切换按钮（Toggle/Chip）：未选 `bg.inset` + 次文字；选中 `accent.soft` 底 + `accent` 描边 + 亮字。高 28px，圆角 7px。
- 禁用：40% 透明度，无 hover。

### 4.2 格式矩阵（9 格式）

- 3×3 卡片，每格高 52px，显示缩写 + 中文特性两行：
  - PNG / `RGBA 透明`
  - PNG24 / `RGB 无透明`
  - WebP / `无损透明`
  - WebP-L / `有损透明`
  - JPG / `无透明`
  - BMP32 / `32 位透明`
  - BMP24 / `24 位无透明`
  - GIF / `1 位透明`
  - TGA / `32 位游戏`
- 选中格：`accent.soft` 底 + 2px `accent` 描边 + 右上角对勾圆点。
- 选择格式后，下方 Alpha 提示与质量控件联动：JPG/PNG24/BMP24 显示“将按底色合成”；WebP-L/JPG 显示质量滑杆（1–100，步进 1，显示当前数值，右侧提示）。

### 4.3 颜色选择器（重点修复）

- 检查器底色行：`[色块 26×26] #FFFFFF [取色按钮]`。色块点击或“取色”按钮打开模态颜色选择器；hex 文本只读展示并可在选择器内编辑。
- 选择器面板 520×420 居中，包含：
  1. **SV 方框** 280×180：X=饱和度 0–100%，Y=明度 100–0%；当前 Hue 下的实时渐变；圆形/方框指示器。
  2. **Hue 条** 280×14：0–360° 连续色相；拖动或点击设 Hue；指示器在条上。
  3. **Alpha 条** 280×14：棋盘格底 + 从透明到当前的渐变；拖动设 Alpha 0–255；右侧显示百分比。
  4. **新/旧颜色对比**：左上角双色块（旧色 | 新色）。
  5. **Hex 输入框**：`#RRGGBB` 或 `#RRGGBBAA`，输入合法后即时更新 HSV/指示器；输入非法时红框提示。
  6. **预设色板** 2 行 × 10 个 24×24 色块：`#FFFFFF` `#0F172A` `#1F2937` `#5B8CFF` `#8B6CFF` `#22D3EE` `#10B981` `#F59E0B` `#EF4444` `#EC4899`，以及浅色阶 `#F8FAFC` `#E2E8F0` `#CBD5E1` `#94A3B8` `#64748B` `#475569` `#334155` `#1E293B` `#0B1220` `#000000`。
  7. **RGB/RGBA 读数** + `取消` / `应用底色` 按钮；应用后写回检查器 swatch；导出时作为 `ImRGBA` matte 传入 `ImExportRaster`。
- 颜色数学：H 0–360，S/V 0–1；`HSVToRGB` 标准分段公式；RGB→HSV 用于 hex 输入后反推指示器位置；拖动任意控件即时重绘。

### 4.4 预览画布、标尺与网格

- 画布视口：预览工具条下方区域，含 26px 顶部标尺和 26px 左侧标尺；左上角交汇处 26×26 写缩放百分比。
- 坐标变换：`screen = origin + doc * zoom`；`origin` 为文档 (0,0) 在视口中的像素位置；默认 `zoom = fit`（`min((viewW-64)/docW, (viewH-64)/docH)`，上限 100%，下限 10%）；用户可以 `-`/`+` 步进（25/50/75/100/125/150/200/300/400%）或“适应窗口”；Ctrl+滚轮以鼠标位置为锚点缩放；空格+左键拖动或中键拖动平移；普通滚轮平移 Y。
- 标尺：
  - 水平标尺底部对齐文档上边；刻度按当前 zoom 自适应：候选步长 `[1,2,5,10,20,25,50,100,200,250,500,1000]`，取第一个满足 `step*zoom >= 56px` 的主刻度；每主刻度画长 8px tick + 数字（文档像素），并在主刻度间四等分画次刻度（4px）。
  - 垂直标尺同理，在文档左边；数字旋转绘制成本低？用水平小号数字靠右对齐即可，保证可读。
  - 标尺上另外用强调色小三角标出鼠标当前位置，便于对齐。
- 网格：覆盖在图片之上、棋盘格之下；主网格每 100 文档像素（或自适应步长），次网格每 10 或 20 像素；`step*zoom >= 8px` 才显示次网格避免糊成一片；主网格透明度 20%，次网格 8%；网格仅在文档矩形内部绘制。
- 棋盘格：文档矩形内部，未显示 Alpha 时也作为透明背景；格子 10px，`checker.a/checker.b` 交替；图片叠加在棋盘格之上；文档矩形外投 1px `stroke.hairline` 边框 + 轻微投影（向右下画 2 层低透明度黑块）。
- 预览工具条：`−  100%  +`、`适应`、`标尺`、`网格`、`棋盘` 切换、`100%` 快捷。
- 画布左上角徽标：`512 × 512 · Alpha` 或 `1200 × 630 · RGB`；缩放时实时更新。

### 4.5 代码编辑器

- 背景 `bg.inset`，左侧 52px 行号槽（右对齐行号、`text.muted`，当前行号 `accent`）。
- 当前行整行高亮 `#FFFFFF` 5%；选择区 `accent` 32%；光标 2px `accent` 闪烁。
- 语法着色（简单词法，逐行）：
  - 注释 `# ...`：`#5F718C` 斜体感（颜色降维）
  - 关键字（canvas, rect, roundrect, rrect, panel, ellipse, circle, line, polyline, polygon, star, image, photo, text, para, paragraph, block, pill, badge, chip, vignette, noise, blur, stripes, grid, dots, rings, fade, card, poster, pack, item, endpack, fuse, collage, combine, save, export, exportall, out, include, let, var, set, theme, echo, end, stop）：`#7AA2FF`
  - 字符串 `"..."`：`#A5E075`
  - 颜色字面量 `#rgb/#rrggbb/#rrggbbaa`：`#F6C177`（并绘制 10×10 小色块前缀？不必，颜色文本即可）
  - 数字/尺寸 `1200x630` / `size=64`：`#E5C07B`
  - 参数键名（`key=`）：`#C792EA`
  - 普通文本：`#D6DEEB`
- 交互：点击放置光标；Shift+方向/Home/End 选择；Ctrl+A/C/V/X/Z/Y；Tab 插入 2 空格；Enter 继承上一行前导空格（`item` 下一行 2 空格）；Backspace/Delete；上下左右、Home/End、PageUp/PageDown；鼠标拖动选择；滚轮滚动；光标超出视口自动滚动；输入法通过 host 的 IME 定位（自定义 `CaretClientRect` 回传？本版用原生 `DoTextInput` 接收 UTF8，IME 候选位置使用宿主对根视图的默认位置，可接受；字符输入在 Windows 下通过 `FormUTF8KeyPress` 到达）。
- 诊断条：编辑器底部高 28px，常态显示“✓ 0 错误 · 0 警告”；有诊断时黄色/红色，点击展开 6 行诊断浮层。

### 4.6 左侧面板

- 案例：顶部搜索框（可输入过滤）+ 分类 chips（全部/卡片/透明/融合/批量/导出/进阶）；每项 = 序号 + 标题 + 分类徽标 + 一句说明；当前项高亮；点击载入并渲染。
- 学习：左侧库面板内显示课程列表（10 项）或阅读模式（顶部返回按钮 + 标题 + 正文）；正文按 13px、行高 20px 排版，支持滚动；代码样式行缩进保留。底部有“在编辑器中试试”按钮：若有示例相关可用示例则载入。
- 风格：109 样式真实缩略图 2 列网格（8 类筛选）（每格 118×70），选中强调描边；顶部/底部 64 个色板色条（每色板画 4 个色点），点击色板只改默认主题色；点击样式卡片打开插入对话框（输入标题/副标题/输出名，默认值已填）→ 插入到编辑器光标处并渲染；没有对话框也可以直接插入默认模板；为降低复杂度：点击样式即插入带占位标题的 `card style=<name> theme=<当前色板> title="你的标题" subtitle="副标题" author="Z.Studio" footer="zpascal.net" w=1200 h=630 out="card.png"` 到脚本末尾并设 dirty + 渲染，toast 提示“已插入 hero 样式，可直接改标题”。
- 关于：版本、开源地址、项目主页、快捷键摘要、语言参考按钮。

### 4.7 状态栏与 Toast

- 状态栏左：状态圆点（success/warning/danger/muted）+ 状态文案；中：诊断数；靠右：光标坐标、缩放百分比、后端标识 `Z.DrawEngine · GL/Soft`。
- Toast：顶部居中，圆角 10px，深色底 + 左侧状态色条；2.8 秒后淡出；同时最多 2 条堆叠。

## 5. 快捷键

| 快捷键 | 动作 |
|---|---|
| Ctrl+Enter / F5 | 立即渲染当前脚本 |
| Ctrl+S | 保存脚本（首次为另存） |
| Ctrl+O | 打开 `.ims` |
| Ctrl+E | 导出当前格式 |
| Ctrl+Shift+E | 导出全部 9 格式 |
| F1 | 打开/关闭操作指南与快捷键 |
| Esc | 关闭弹层/下拉 |
| Ctrl+0 | 适应窗口 |
| Ctrl+ + / Ctrl+ - | 放大/缩小画布 |
| Ctrl+G | 切换网格 |
| Ctrl+R | 切换标尺 |
| Tab | 编辑器内插入 2 空格 |
| Ctrl+Z / Ctrl+Y | 撤销/重做 |
| Ctrl+A/C/V/X | 全选/复制/粘贴/剪切 |

## 6. 实现架构与组件映射

- 宿主：`_343_ImLangWorkbenchForm = class(TZUIDemoForm)`（继承自 `ZUIDemo.Host`），`.lfm` 声明根窗体与 `GLView: TDrawEngine_OpenGL`（Align=alClient）；表单内不使用任何 LCL 可视控件（除 GL 宿主与原生文件对话框），符合 KB 08 路线 B 与 `.lfm + .pas` 规则。
- 自绘根视图：`TImLangStudioView = class(TUIView)`，全屏锚定，接管全部绘制、命中测试、鼠标/键盘/文本输入与模态弹层。
- 文本：全局 `UITextRenderer` = 宿主 GDI 渲染器（中文 UI）；编辑代码用额外 `TGDITextRenderer.Create('Consolas')`。
- 服务层：直接调用 `ImRunScript`（`Z.ImLang` / `Z.ImLang.Engine`）渲染到临时目录；调用 `ImExportRaster` / `ImExportAll` 导出；`ImLanguageReference` 提供完整参考。
- 数据：复用 `ImLangWorkbenchData.pas` 的 14 个示例与 9 篇教程；样式/色板从 `Z.ImLang.Catalog` 读取（`ImCardStyleCount/Name`、`ImPaletteNames`、`ImPaletteOf`）。
- 风格缩略图：构建前用 CLI 将 29 个样式预渲染为 `data/thumbs/style_<index>_<name>.png`（真实模板输出），运行时 `TMRaster.LoadFromFile` 缓存；缺失时回退为文字卡片，不影响使用。
- 弹层：颜色选择器、操作指南、诊断浮层、插入样式均实现为根视图内的覆盖层，统一 `Esc`/遮罩关闭；文件对话框使用 LCL `TOpenDialog` / `TSaveDialog`。
- CLI 自测钩子（沿用宿主）：`--shot <png>` 离屏软件渲染截图、`--size 1600x1000`、`--soft`；额外支持 `--ui-state=default|styles|color|learn|help|100|alpha|fusion|about|diags|ref|examples|nogrid` 与 `--script "down x,y; up x,y; ..."` 用于批量截图验收、视觉回归与交互验证。
- 窗口：默认 1600×1000，最小 1180×720；整体布局随宽度调整（检查器 308→276，编辑器比例 42→46%）。

## 7. 文案规范

- 中文优先，短句直给；“渲染”“导出”“底色”“标尺”“网格”“棋盘格”“适应窗口”等术语全文统一。
- 错误文案包含“发生了什么 + 去哪里看”：例如“渲染失败：没有生成图片，查看下方诊断”。
- 不出现内部盘符路径；路径展示只显示文件名或相对路径。
- 按钮用动词：`渲染`、`导出`、`应用底色`、`取消`、`适应`、`插入样式`。

## 8. 为什么使用 `.lfm` + 完全不使用 LCL 可视控件

- 本产品明确属于 KB 08 的“专业创意工具”场景：画布需要标尺、网格、棋盘格、缩放平移与颜色选择器，LCL 原生控件无法直接提供这些质感，硬拼会回到 v1.1 的默认控件观感。
- 按最新红线，仍保留 `.lfm` 声明根窗体与 `TDrawEngine_OpenGL` 画布宿主（`_343_ImLangWorkbenchForm.lfm`），实际全部界面由 `Z.DrawEngine.UI.*` / `TDrawEngine` 自绘；不存在运行期 `TButton.Create` 拼页。
- 文件对话框属于系统交互，不属于页面布局，运行时创建是合理例外。

## 9. 评审记录

- **视觉自检清单**：深色底统一？无默认白控件？顶栏/左栏/中央/右栏/底栏边界清楚？选中态与 hover 可辨？无截断重叠？标尺数字清晰？网格不压过图片？棋盘格可见？颜色选择器真实可用？中文无豆腐块？
- **初版 → 修订**：见 WorkLog 中每轮截图检查记录（发现截断/对比度/间距问题当轮修正）。
- **门禁结论**：设计文档先于代码完成；产品与实现双轨通过后进入编码。

## 10. v1.4.0 状态栏 MCP 胶囊

- 位置：底部状态栏左侧消息区之后、中部缩放与坐标区之前，`RStatusMcp = UIRectWH(296, RY0(RStatus)+3, 160, ST_STATUS_H-6)`；左侧消息裁剪宽度收到 258px，坐标区居中于 `RW/2-150`（宽 300），避免窄窗口重叠。
- 状态色：启用 `#22C55E` 绿色系描边/圆点，文字 `MCP · 已开启`；未启用/启动失败用中性灰或错误色，文字 `MCP · 已关闭` / `MCP · 离线`；hover 加亮，点击触发 `TNotifyEvent McpToggle`。
- 反馈：启停或失败通过 `ShowToast` 在预览区顶部提示 URL / 错误，2–3 秒自动消失；不弹模态框打断创作。
## 11. v1.5.0 UI 设计增量
- 顶栏新增：布局切换、弹出预览、字体弹窗，活动栏扩展为 5 项（案例/教程/风格/效果/关于）。
- 样式面板：分类筛选条 + 缩略图列表 + 点击打开样式表单模态框（字段表单、Tab/方向键切换、Ctrl+V 粘贴、回车插入）。
- 效果面板：`WB_EFFECT_*` 10 个片段列表，点击插入脚本并触发实时渲染。
- 字体模态框：系统字体列表（自动定位到微软雅黑）、字符集 chips、构建按钮、等宽日志区。
- 分栏拖拽：`drSplitEditor / drSplitInspector / drSplitStack` 命中测试，调整 EditorRatio / InspW / StackRatio 并标记 FNeedFit。
- 独立预览：`TPreviewWatchForm`（LCL TForm + TImage + 350ms TTimer，watch 文件 mtime/size 变化自动重载，标题显示尺寸，Esc 关闭）；入口参数 `--preview-window --watch=<file>`。
- 弹窗与配色沿用 Studio 1.5 设计 token；所有新增状态在 `--ui-state` 自测中可复现。

## 12. v1.6.0 UI 设计增量
- 色板区由单页 15 项改为 2 行 × 5 共 10 项/页，头部显示 `色板 PALETTE · 46  n/5` 与 `‹` / `›` 翻页按钮，支持完整 46 套主题。
- 字体弹窗（v1.6.0 历史实现，v1.7.0 已升级为双页字库/生成界面）：调用外部字体 CLI（当时为 Z-FontBuilder 的 `zfontbuilder-cli.exe`，现为 Z-FontStudio）。
- 示例与教程更新：内嵌 21 个示例（新增 `21_复合场景_MCP.ims`）与 10 篇教程（新增 `10_复合场景与HUD.txt`）。

## 13. v1.7.0 UI 设计增量：Z-FontStudio 字库双页与工程字体打包
- **字体弹窗双页**：顶栏「字体」打开模态弹窗，左右两页标签：
  - 「字库」页：左侧 `.zFont` 列表（扫描用户字库 `data\fonts` 与内置字库 `fonts\`、`data\fonts\`、开发树 `demos\fonts\`），右侧显示选中字体的元数据、别名按钮 `title / body / mono / studio` 与「应用到脚本」操作；应用时写入或替换脚本中的 `font file="..." as="..."` 并刷新预览。
  - 「生成字体」页：左侧 Windows 系统字体列表（调用 `zfontstudio-cli.exe fonts --json --limit=400`，异步排空管道避免输出超过 4KB 死锁），右侧显示 6 个预设卡片（可见名称与参数）与「用 Z-FontStudio 生成并入库」按钮；构建成功后自动刷新字库列表并更新状态色（成功绿色、失败红色）。
- **字库目录与写探测**：`StudioFontLibraryDir` 优先 `FDataDir\fonts`（开发期 `...\_343_ImLangWorkbench\data\fonts`；安装版 `ExeDir\data\fonts`），写探测使用 `FileCreate`，不可写回退 `%LOCALAPPDATA%\Z.ImLang\fonts`。
- **外部 CLI 定位**：`StudioFindFontStudioCLI` 依次查找 `ExeDir\tools\zfontstudio-cli.exe`、`ExeDir\z-fontstudio\...`、`ExeDir\zfontstudio-cli.exe`、开发相对路径 `..\..\..\..\Z-FontStudio\...`、环境变量 `Z_FONTSTUDIO_CLI`。
- **工程字体打包与保存反馈**：`DoSaveFile` 调用 `ImPackageProjectFonts`，保存 Toast 显示「已保存工程 xxx.ims · 字体随工程：复制 N / 复用 N / 缺失 N」，缺失时明确报告；编辑器中的字体行同步为相对路径。
- **命令行 `--open FILE.ims`**：启动直接打开指定工程，复用 `OpenProject`；标题栏与页脚版本标签改为动态读取 `ImLangVersion`（`STUDIO 1.7` / `v1.7.0`），不再写死版本号。
- **无头 QA 钩子**：`--ui-state` 新增 `fontgen`（打开字体弹窗生成页）、`fontapply`（应用当前选中字库字体）、`fontbuildfast`（用 `sample-ascii-28` 调用 FontStudio 真实生成）、`save`（保存当前工程并打包字体）；状态改在 `DoTick` 中执行并支持 `;` 排队，避免在绘制过程中触发渲染/保存。
