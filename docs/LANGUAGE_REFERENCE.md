# Z.ImLang 语言参考（v1.13.0）

Z.ImLang 是一种面向程序制图的文本语言：一行一条语句，直接用简单字符串描述画布、图形、图片、卡片、卡包与多图融合。本页是语言手册；也可以运行 `_337_ImLangCLI.exe --ref` 或 `--cheatsheet` 查看内置版本。v1.2.0 起同一套语法可通过原生 MCP 服务调用（`imlang_render` 接受完整脚本，`imlang_render_card` / `imlang_render_pack` / `imlang_fuse_images` 接受结构化字段；详见 [`MCP_API.md`](MCP_API.md)）。

## 1. 语法约定

- 每行一条语句，也可以用分号 `;` 分隔多条语句。
- `#` 与 `//` 开始单行注释。
- 参数可以是位置参数，也可以是 `key=value` 形式，顺序不限。
- 字符串可以用双引号 `"..."`、单引号 `'...'` 或全角引号包裹；支持 `\n`、`\t`、`\\` 转义。含逗号、空格或中文的字符串建议加引号。
- 颜色接受 `#rgb`、`#rrggbb`、`#rrggbbaa` 与颜色名（white、black、slate、ocean 等）。
- 相对文件路径相对于输出目录（`-d` 指定）解析；脚本本身的相对路径相对于脚本所在目录解析。

## 2. 变量与插值

```text
let product = "Z.ImLang"
let version = "1.0"
let title = "$product $version"
text "$title" 80 90 size=64 color=#ffffff
```

- `let name = "value"` 定义变量；`var` 与 `set` 更新变量。
- 任意字符串内支持 `$name`、`${name}`、`$(name)` 插值；`$$` 表示字面量 `$`。
- `${name|default}` 在变量缺失时使用默认文本。
- 注意：紧邻逗号等字符的变量建议写成 `${name}` 形式，例如 `grad="${accent},#7c3aed"`。

## 3. 文档与输出

- `canvas WxH [bg=color] [grad=c1,c2] [angle=deg] [vignette=f] [noise=n] [grid=g]`：创建或重置画布；画布尺寸也可写 `w=` `h=`。`bg=transparent`（别名 `none` / `alpha` / `clear`）得到透明背景。
- `out FILE`：设置默认输出文件；`save [FILE] [format=] [quality=] [matte=]`：把当前画布写文件，扩展名或 `format=` 决定格式。
- `export FILE [format=png|png24|webp|webplossy|jpg|bmp|bmp24|gif|tga] [quality=92] [matte=#ffffff]`：导出单个文件；`format` 可省略，按扩展名推断。
- `exportall BASE [quality=92] [matte=#ffffff]`：一次写出 9 种格式（`BASE.png`、`BASE.24.png`、`BASE.webp`、`BASE.lossy.webp`、`BASE.jpg`、`BASE.bmp`、`BASE.24.bmp`、`BASE.gif`、`BASE.tga`）。
- 透明能力：PNG、WebP（无损/有损）、BMP 32 位、GIF（alpha<128 视为透明）、TGA 32 位保留 alpha；JPG、PNG24、BMP24 无 alpha，按 `matte` 底色合成（默认白色）。
- `theme NAME`：设置 `card` / `item` / `fuse` 的默认调色板。
- `echo TEXT`：打印文本（`-q` 静默模式下不输出）。
- `include FILE`：内联另一个脚本片段，最多嵌套 8 层。
- `end` 或 `stop`：停止执行后续语句。

## 4. 图形原语

- `rect|box X Y W H [fill=] [grad="c1,c2"] [angle=] [opacity=] [stroke=] [strokew=] [shadow=] [shadowcolor=] [shadowdx=] [shadowdy=] [rotate=]`
- `roundrect|rrect|panel ... r=R`：参数同 `rect`，带圆角；`grad` 含逗号时请整体加引号。
- `ellipse CX CY RX RY [fill=] [grad=] [stroke=] [opacity=] [shadow=]`
- `circle CX CY R ...`
- `line X1 Y1 X2 Y2 [color=] [lw=2] [opacity=] [round=true]`
- `polyline|polygon pts="x,y x,y ..." [fill=] [grad=] [stroke=] [lw=] [opacity=]`
- `star CX CY R1 [r2=] [n=5] [rot=0] [color=] [opacity=]`

## 5. 图片与合成

```text
image|photo|img FILE X Y W H [fit=cover|contain|stretch] [radius=] [circle=true]
      [opacity=] [blend=normal|multiply|screen|overlay|softlight|plus|darken|lighten|difference]
      [gray=true] [tint=color] [focus=x,y]
```

- `fit=cover` 等比铺满并裁剪，`contain` 完整显示，`stretch` 拉伸。
- `blend` 支持 8 种混合模式；`gray=true` 灰度；`tint` 着色；`focus=x,y` 指定裁剪焦点。

## 6. 文字与装饰

- `text "..." X Y [size=48] [color=] [align=0|1|2] [opacity=] [shadow=true] [shadowopacity=] [shadowdx=] [shadowdy=] [maxw=] [minsize=]`
- `para|paragraph|block "..." X Y [w=] [size=] [lh=1.5] [color=] [align=] [opacity=] [shadow=] [maxh=]`：自动换行段落；`lh` 为行高倍数。
- `pill|badge|chip "..." X Y [size=] [fill=] [textcolor=] [align=0|1|2]`：圆角标签。
- `vignette [strength]`：暗角；`noise [amount] [seed=]`：噪点；`blur [sigma]`：模糊。
- `stripes X Y W H [gap=] [thick=] [angle=] [color=] [opacity=]`：斜纹。
- `grid X Y W H [step=] [color=] [lw=] [opacity=]`：网格。
- `dots X Y W H [gap=] [radius=] [color=] [opacity=]`：点阵。
- `rings CX CY [r0=] [rstep=] [count=] [color=] [lw=] [opacity=]`：同心圆环。
- `fade X Y W H [color=] [opacity=]`：渐隐遮罩。

完整画布示例见 [`demos/examples/canvas_shapes.ims`](../demos/examples/canvas_shapes.ims)。

## 7. 卡片与卡包

```text
card style=hero title="..." subtitle="..." body="..." tag="..." author="..."
     date="..." footer="..." number="..." quote="..." image="cover.png"
     avatar="me.png" theme=ocean w=1200 h=630 out="hero.png" [bg=] [accent=] [accent2=]
```

- `bg=transparent` 生成透明背景卡片（调色板驱动的版式保留透明背景与前景）；输出扩展名决定格式，例如 `out="card.webp"`。
- `card`（别名 `poster`）根据 `style` 选择版式，把字段填入模板并输出；默认输出 `card_<style>.png`。
- `body` 中以 `- ` 或圆点开头的行会绘制成项目符号列表。
- 109 套样式（v1.5 + v1.8 扩充，分 `text` / `photo` / `layer` / `data` / `hd` / `wide` / `story` / `skin`）：经典 29 套为 `hero`、`blog`、`minimal`、`quote`、`stat`、`magazine`、`product`、`event`、`social`、`profile`、`terminal`、`code`、`newsletter`、`changelog`、`checklist`、`podcast`、`promo`、`pricing`、`steps`、`note`、`tweet`、`art`、`split`、`emblem`、`video`、`launch`、`glass`、`banner`、`end`；新增 40 套及分类见 §10.5。
- 136 套调色板：v1.13 新增 24 套行业主题（医疗、金融、教育、制造、农业、餐饮、物流、零售、政务、法律、能源、汽车等）；在原有 64 套基础上，v1.12 新增 24 套高清/高级主题（`hdr`、`imax`、`quantum`、`titan`、`chrome`、`infrared`、`ultraviolet`、`prism`、`skyline`、`reactor`、`hyper`、`vortex`、`luminous`、`cinematic`、`noir`、`prestige`、`stealth`、`spectrum`、`neonwave`、`deepblue`、`thunder`、`magma`、`abyss`、`polar`）与 24 套普清/办公报告主题（`agentblue`、`agentmint`、`agentamber`、`report`、`brief`、`memo`、`ledger`、`digest`、`canvas`、`snow`、`linen`、`oat`、`sage`、`clay`、`slateblue`、`tealbright`、`amberlight`、`rose`、`grape`、`fresh`、`meadow`、`harbor`、`cloud`、`sunbeam`）；完整清单以 `--list-palettes` 为准。原 64 套包含：`matcha`、`terracotta`、`cobalt`、`burgundy`、`seafoam`、`mustard`、`lilac`、`mocha`、`emerald`、`tangerine`、`pearl`、`graphite`、`electric`、`festival`、`vapor`、`paperink`、`nordic`、`blush` 及早期 46 套。原 46 套：`dark`、`ocean`、`sunset`、`forest`、`candy`、`mono`、`gold`、`cyber`、`pastel`、`crimson`、`mint`、`ink`、`sand`、`lavender`、`plum`，以及 `aurora`、`synthwave`、`ember`、`glacier`、`volcano`、`midnightblue`、`coral`、`sky`、`lime`、`peach`、`nebula`、`coffee`、`steel`、`toxic`、`hologram`、`solar`、`ice`、`magenta`、`teal`、`indigo`、`rosewood`、`bamboo`、`safari`、`porcelain`、`blueprint`、`arcade`、`dusk`、`dawn`、`ivory`、`obsidian`、`neonlime`；完整列表见 `--list-palettes`。

卡包：

```text
pack [dir=cards] [theme=] [author=] [prefix=] [tag=] [w=] [h=]
  item style=hero title="..." subtitle="..." tag="..." footer="..."
  item style=stat title="..." number="42" subtitle="..."
endpack
```

每个 `item` 输出为 `<dir>/<prefix><NN>_<slug>.png`，并继承卡包的 `theme`、`author`、`tag` 与尺寸。

## 8. 多图融合

```text
fuse|collage|combine images="a.png,b.png,c.png" out="fused.png" [w=1200] [h=630]
     [layout=grid|row|column|hero|mosaic|overlay] [cols=] [gap=] [pad=] [radius=]
     [fit=cover] [bg=] [theme=] [opacity=] [mix=0.5] [blend=overlay]
```

- `grid`：网格平铺，`cols` 可指定列数，默认按图片数量自动选择 1–4 列。
- `row`：横向并排；`column`：纵向堆叠。
- `hero`：第一张大图 + 其余图片做侧栏缩略图；侧栏单列按 16:9 单元计算，避免裁切。
- `mosaic`：混合尺寸排布。
- `overlay`：全部图片叠放混合，`mix` 控制上层不透明度，`blend` 选择混合模式。
- 仅一张图片时输出带圆角的相框。
- 图片路径可以是相对输出目录的文件名，所以可以先在同一脚本里渲染卡片再 `fuse`。

完整示例见 [`demos/examples/fusion_lab.ims`](../demos/examples/fusion_lab.ims)。

## 9. 诊断与退出

- 未知命令、缺失图片、未知样式都会带行列号报告（`line:col`）。
- 脚本没有致命诊断且至少产出一个文件时记为成功（CLI 返回 `ok=TRUE`）。
- `--ref` 输出完整语言参考，`--cheatsheet` 输出速查，`--list-styles` / `--list-palettes` 列出注册表。
## 10. v1.5.0 增量：滤镜、文字特效、字库与 69 套样式

### 10.1 图片滤镜与 16 种混合模式
`image` 行在 `fit/radius/opacity/blend` 之外新增滤镜参数：
`brightness=`（亮度倍率，默认 1）、`contrast=`（对比度倍率，默认 1）、`saturation=`（饱和度倍率，默认 1）、`hue=`（色相旋转角度）、`invert=true`、`sepia=0..1`、`duotone=true duodark=#.. duolight=#..`、`vignette=0..1`、`grain=0..64`、`blur=`、`sharpen=`、`pixelate=`（块大小）、`flipx=true`、`flipy=true`。
`blend=` 支持 16 种混合：normal、multiply、screen、overlay、softlight、hardlight、add/plus、darken、lighten、difference、exclusion、colorburn、colordodge、hue、saturation、color、luminosity。多张图片按语句顺序叠放即可实现图片叠图片。

### 10.2 文字特效
`text` / `para` 支持：`stroke=` 或 `strokewidth=`（16 方向描边宽度）+ `strokecolor=`；`glow=` / `glowwidth=` + `glowcolor=`（双层光晕）；`shadow=true shadowdx= shadowdy= shadowcolor= shadowopacity=`；`spacing=`（字距）；`uppercase=true`。示例见 `data/examples/15_文字特效.ims`。

### 10.3 系统字体字库 `.zFont`
`font file="path/to/font.zFont"` 在脚本开头加载自定义字库，之后所有 `text/para/card` 都使用该字库光栅化。
`v1.6 起字体构建外置为独立字体项目；v1.7.0 起统一由 **Z-FontStudio** 的 `zfontstudio-cli.exe` 生成（安装版位于 `tools\zfontstudio-cli.exe`），ImLang 运行时只读取 `.zFont` 并光栅化；详见 §11 与 §12。示例见 Workbench 内嵌 `20_系统字库.zFont.ims` 与 `demos/fonts/*.zFont`。

### 10.4 图片二次构图 `image2`
`card` 新增 `image2="..."` 字段，用于在模板的固定图片框内叠加第二张图（配合主题、透明度由模板控制）；样式表单弹窗会自动生成可编辑的 `card` 语句。

### 10.5 69 套样式
内置卡片样式从 29 套扩展到 69 套，分三类：`text`（纯文字）、`photo`（文字叠图片）、`layer`（图片叠图片）。`--list-styles` 可查看全部，`ImCardStyleCat / ImCardStyleDesc / ImCardStyleFields` 可查询分类、描述与可填字段。

## 11. v1.6.0 增量：候选字体目录、46 主题、复合场景原语

### 11.1 字体系统（外部字体工具 + 候选字体目录；v1.7.0 起为 Z-FontStudio）
```text
font dir="fonts"                       登记候选字体目录（可多次；目录内放 .zFont）
font dir="fonts;../shared-fonts"          一次登记多个目录（; 或 | 分隔）
font list                              列出当前候选目录
font name="Tahoma" as="title"          按字体族名/文件名/stem 在候选目录查找并注册为别名
font family="Courier New" as="mono"    与 name= 等价
font file="path/x.zFont" as="body"     直接加载指定 .zFont 并注册为别名
```
- 候选目录自动包含：`Opt.FontDir`（CLI `--font-dir`/`--fonts`，MCP `font_dir`）、`Opt.FontFile`、输出目录下 `fonts/`、脚本基准目录 `fonts/` 与 `data/fonts/`、可执行文件旁 `fonts/` 与 `data/fonts/`。
- 匹配规则：按候选文件名、stem、归一化名称以及 `.zFont` 内保存的字体族名打分（例如 `Tahoma_32(ASCII).zFont` 可被 `font name="Tahoma"` 找到）。
- 多字体混排：`text`、`para`、`pill`、`card`、`pack` 均支持 `font="别名"`；`card`/`pack` 在语句级应用字体；`pill` 支持 `pad/padx/pady/radius/w/h/stroke/strokew`。
- `.zFont` 由外部 `zfontstudio-cli.exe build <族名> --preset=<预设> --out=<目录> --overwrite --json` 生成；ImLang 不再内置 `_345_ImLangFontBuilder`。

### 11.2 复合场景原语
```text
arrow|connector from="x1,y1" to="x2,y2" [style=solid|dashed|dotted] [lw=2] [color=]
    [opacity=] [curve=0] [head=10] [double=true] [label="..."] [labelbg=] [labeltext=] [size=] [font=]
callout|bubble "文本" X Y [w=] [h=] [target="tx,ty"] [fill=] [accent=] [border=]
    [textcolor=] [size=] [pad=] [radius=] [shadow=] [bar=] [leaderw=] [leaderstyle=] [font=]
hud|overlay X Y W H [style=frame|panel|scan|reticle|crosshair] [color=] [accent=] [fill=]
    [opacity=] [thick=] [corner=] [radius=] [scan=true] [grid=true] [gridstep=] [crosshair=true]
    [targetr=] [title=] [subtitle=] [text=] [titlesize=] [subsize=] [titlecolor=] [subcolor=] [pad=] [font=]
```
- `arrow`：`curve` 为二次贝塞尔控制点偏移；`double=true` 双端箭头；`label` 绘制带底胶囊。
- `callout`：按矩形边到 `target` 自动裁剪引线并绘制箭头；正文卡片带左侧色条。
- `hud`：四角括号、面板、扫描线、网格、准星与标题/副标题/正文，用于游戏 HUD、数据标注、监控画面。
- `canvas theme=`：无 `bg/grad` 时直接用主题调色板渐变起底。

### 11.3 配色主题 15 → 46
新增 31 套：`aurora`、`synthwave`、`ember`、`glacier`、`volcano`、`midnightblue`、`coral`、`sky`、`lime`、`peach`、`nebula`、`coffee`、`steel`、`toxic`、`hologram`、`solar`、`ice`、`magenta`、`teal`、`indigo`、`rosewood`、`bamboo`、`safari`、`porcelain`、`blueprint`、`arcade`、`dusk`、`dawn`、`ivory`、`obsidian`、`neonlime`。

## 12. v1.7.0 增量：Z-FontStudio 集成与工程字体打包

### 12.1 生成与入库
- 字体生成由独立开源项目 **Z-FontStudio** 提供：`zfontstudio-cli.exe fonts --json --limit=N` 枚举系统字体；`zfontstudio-cli.exe build "<族名>" --preset=<预设> --out=<目录> --overwrite --json` 生成 `.zFont`。
- Studio 字体弹窗「生成字体」页内置 6 个预设：`core-sharp-36`、`core-sharp-28`、`core-bold-48`、`core-italic-32`、`sample-ascii-28`、`classic-gbk-32`；字库目录优先 `data\fonts`（安装版 `<安装目录>\data\fonts`，不可写回退 `%LOCALAPPDATA%\Z.ImLang\fonts`），内置扫描 `fonts\`、`data\fonts\` 与开发树 `demos\fonts\`。
- Studio「字库」页支持把选中 `.zFont` 以别名 `title` / `body` / `mono` / `studio` 应用到脚本；安装版调用 `tools\zfontstudio-cli.exe`，开发版也可用环境变量 `Z_FONTSTUDIO_CLI`。

### 12.2 工程字体随存打包
- 脚本中 `font file="..."` 引用的字体在保存工程时由 `Z.ImLang.ProjectFonts.pas` 处理：复制到工程旁 `<工程名>.fonts/`，并把指令改写为相对路径（如 `font file="demo.fonts/Arial_28(ASCII).zFont" as="title"`）。
- 文件名采用 ASCII 安全 stem：非 ASCII 码元转 `U<hex4>`；同内容字体自动复用不重复复制；文件名相同但内容不同时追加 `_2`、`_3`；源文件缺失时保留原行并在保存报告中计数。
- 工程目录（`.ims` 文件 + `<工程名>.fonts/`）拷贝到其他电脑/平台后，CLI 与 MCP 均可独立渲染出图。

## 13. v1.8.0 增量：场景模板库与高清/数据/竖屏/皮肤样式

### 13.1 模板语法
```text
card template=kpi-dashboard-fhd title="季度经营数据看板" subtitle="核心指标与趋势一览" body="- 月活 128.4K\n- 付费转化 6.8%" out="kpi.png"
```
- `template=NAME` 一次设定基样式、默认宽高与推荐色板；显式 `w=` / `h=` / `theme=` 可覆盖。
- `--list-templates`（CLI）或 `imlang_list_templates`（MCP）列出 2225 个模板的名称、宽高、主题、基样式、场景与行业归属；`--list-industries`（CLI）或 `imlang_list_industries`（MCP）列出 70 个行业与关键词。
- 模板名与样式重名时（如 `story-cover`），优先按模板解析以套用推荐主题。
- 61 个精选模板覆盖：数据/报告 13 个、高清/方图/OG 16 个、720P 演示 10 个、竖屏 10 个、低清 compact 6 个、皮肤海报 6 个；v1.11.0 追加 521 个全尺寸样式预设（`tpl-<style>-classic|1080|720|square|story`，自动跳过与样式默认尺寸重复的档位）；v1.12.0 进一步扩充为 1744 个生成预设（普通多主题、720P/1080P 多主题、2K QHD 2560×1440、4K UHD 3840×2160、竖屏多主题），合计 1805 个；v1.13.0 再新增 420 个行业模板（70 行业 × 6 版式），合计 2225 个。

### 13.2 40 套新样式
- `data`（默认 1600×900）：`data-dashboard`、`data-ranking`、`data-compare`、`data-matrix`、`data-metrics`、`data-progress`、`data-timeline`、`data-report`、`data-scoreboard`、`data-pricing`。
- `hd`（默认 1920×1080）：`hd-keynote`、`hd-gallery`、`hd-split`、`hd-product`、`hd-event`、`hd-quote`、`hd-feature`、`hd-cta`。
- `wide`（默认 1280×720）：`wide-slide`、`wide-showcase`、`wide-stats`、`wide-agenda`、`wide-compare`、`wide-quote`、`wide-team`、`wide-poster`。
- `story`（默认 1080×1920）：`story-cover`、`story-quote`、`story-steps`、`story-stats`、`story-product`、`story-profile`、`story-countdown`、`story-gallery`。
- `skin`（默认 1600×900）：`skin-neon`、`skin-glass`、`skin-paper`、`skin-brutal`、`skin-mesh`、`skin-cinema`。

### 13.3 新色板（+18）
`matcha`、`terracotta`、`cobalt`、`burgundy`、`seafoam`、`mustard`、`lilac`、`mocha`、`emerald`、`tangerine`、`pearl`、`graphite`、`electric`、`festival`、`vapor`、`paperink`、`nordic`、`blush`（共 64 套）。

## 14. v1.9.0 增量：zSD 扩散生图与 LLM 编排（相生相融）

### sd_image / ai_image

```
sd_image "a red apple on a wooden table, product photo" out="apple.png" model=sd-turbo width=512 height=512 steps=1 seed=42
sd_image "futuristic city skyline at dusk" out="city.png" model=sd-turbo width=512 height=512 steps=1 fit=cover opacity=0.55
```

- 调用 zSD Studio 本地异步 HTTP API（`Z_SD_API_URL`，默认 `http://127.0.0.1:8795`）；参数：`prompt`/`text`、`out`/`file`、`model`、`width`、`height`、`steps`、`cfg`/`cfg_scale`、`seed`、`timeout`、`negative`/`negative_prompt`、`endpoint`、`token`。
- `draw=true`（默认）：自动建 画布（若尚无画布）并把结果按 `x/y/w/h` 绘制，支持 `radius`、`circle`、`opacity`、`blend`、`fit=cover|contain|stretch`、`gray`、`filter`；已有画布保持原尺寸，不覆盖其他内容。
- `draw=false`：不绘制，只把文件加入输出，并把绝对路径写入变量 `$sd_file`（可用 `var=` 改名）。

### llm / ai_text 与 llm_script / ai_script

```
llm "用一句话介绍 Z.ImLang" out="intro.txt"
llm_script "做一张科技产品海报：主标题 Z.ImLang 1.9，副标题 集成 zSD 与 LLM，输出 poster.png" out="poster.ims" w=1200 h=630
```

- `llm`/`ai_text`：调用 OpenAI 兼容 `/chat/completions`，结果默认写入 `$ai`，可用 `out=` 写文件、`emit=true` 加入输出；参数 `prompt`/`text`、`endpoint`、`model`、`key`、`system`、`maxtokens`。
- `llm_script`/`ai_script`：让 LLM 输出 ImLang 脚本，默认写 `ai_script.ims` 并立即执行（`run=false` 只输出脚本文件）；参数 `prompt`/`request`、`endpoint`、`model`、`key`、`template`、`theme`、`w`、`h`、`maxtokens`、`out`。系统提示内置语法、109 样式、136 色板、2225 模板（含 70 行业）与 `sd_image` 说明。

## 15. v1.10.0 增量：自动匹配模式（数据 → 模板 → 脚本）

自动匹配不是新的脚本关键字，而是「数据 → 模板 → 脚本」的前置生成链路：`Z.ImLang.AutoMatch` 分析用户给的数据并选模板、填槽，输出可直接运行的 `.ims` 脚本。

- 数据源：目录、单文件或内联文本；支持图片与 Markdown/TXT/CSV/TSV/JSON/日志/配置等文本。
- 模板打分：先按 70 行业关键词识别行业并累计独立行业加分，再对全部 2225 个模板按数据特征（指标、表格、列表、图片数量、头像）、意图关键词（看板/周报/产品/海报/画廊/报价/竖屏/1080/2K/4K 等）与画幅打分，返回 Top N 候选与中文理由；仅在行业评分 `Score >= 20` 且非 `data` 时优先行业模板。
- 生成脚本示例：

```
# Z.ImLang AutoMatch script
# template=kpi-dashboard-fhd style=data-dashboard score=125
# 文本 122 字符 · 图片 0 张 · 指标 5 项 · 表格 0 行
card template=kpi-dashboard-fhd theme="cobalt" title="2026 Q4 经营指标" body="营收|1280万|—\n活跃用户|42万|—\n留存率|68%|—" number="1280万" w=1920 h=1080 out="auto_kpi.png"
```

- 有图片时，选中的图片复制到 `<脚本名>.assets/`（封面/主图优先，头像/图标降权），脚本使用相对路径：`card template=gallery-1080 image="auto_match.assets/img1_cover.png" ...`，整个目录可直接搬移或发给别人运行。
- 入口：CLI `--auto` / `--auto-text` / `--intent` / `--top` / `--name` / `--no-render`；MCP `imlang_auto_compose`；Studio 顶栏「自动匹配」弹窗。

## 16. v1.11.0 增量：模板库扩充到 582 个

- 模板注册表拆分为 `Z.ImLang.Catalog.Registry.Curated.inc`（61 个精选模板）与生成结果 `Z.ImLang.Catalog.Registry.inc`（582 条）；`--list-templates` 与 `imlang_list_templates` 返回全部 582 个，例如 `tpl-hero-classic`（hero，cobalt，1200×630）、`tpl-photo-left-1080`、`tpl-story-cover-classic`。
- `scripts/gen_template_registry.py` 解析 `Z.ImLang.Catalog.pas` 的全部 109 套样式、分类、默认尺寸与中文标签，按 `classic / 1080 / 720 / square / story` 生成预设，自动跳过与样式默认尺寸重复的档位，并按分类轮换色板；新增或修改样式后可重复运行重建注册表。
- `Z.ImLang.AutoMatch`：为人物/团队/简历、价格/促销、金句/引语、清单/步骤/时间线、代码/终端、公告/更新、摄影图文、叠图/拼贴等补充通用关键词命中；候选按基样式去重，避免同一样式的多个尺寸占满 Top N。
- 样式/模板渲染修复：`ImgFx` 使用正确基值（亮度和对比度以 1 为基准），摄影类模板不再被压成灰阶；`StyleHero` 标签胶囊 `out` 参数不再互相覆盖，长标题自动避让右上角数字；`collage` 标题区与图片区不再重叠。
## 17. v1.12.0 增量：1805 模板与 112 主题

- 模板注册表由 582 扩至 1805 个：保留 61 个精选模板，`scripts/gen_template_registry.py` 为 109 套样式生成 1744 个预设；每套样式包含普通多主题（classic / square，3 主题）、720P/1080P（各 2 主题）、2K QHD（2 主题）、4K UHD（2 主题）与竖屏 story（2 主题）。
- 模板命名：旧预设名 `tpl-<style>-classic|1080|720|square|story` 保持向后兼容；额外主题变体命名为 `tpl-<style>-<aspect>-<theme>`（例如 `tpl-hero-classic-agentblue`、`tpl-hero-2k-linen`、`tpl-hero-4k-meadow`）。
- 主题库扩充到 112 套：新增 24 套高清/高级主题与 24 套普清/办公报告主题（完整名单见 §11 色板列表或 `--list-palettes`）；生成器按分类主题游标轮换，模板覆盖全部 48 个新主题。
- 用法示例：`card template=tpl-hero-4k-meadow title="4K 产品发布" subtitle="超清横版海报" out="poster_4k.png"`。

## 18. v1.13.0 增量：70 行业与 420 行业模板

- 新增 70 个行业关键词库（`Z.ImLang.Industries.pas` + 生成的 `Z.ImLang.Industries.Data.inc`），每个行业提供中文名、中英文关键词别名与 3 套推荐主题。
- 每个行业生成 6 个内容安全版式模板：`ind-<code>-report`、`ind-<code>-slide`、`ind-<code>-square`、`ind-<code>-story`、`ind-<code>-2k`、`ind-<code>-poster`，共 420 个；模板注册表合计 2225 个（61 精选 + 420 行业 + 1744 全尺寸样式预设）。
- 行业主题新增 24 套，内置调色板总数达到 136 套。
- 自动匹配新增行业识别：输入文本、数据或文件名命中行业关键词后，推荐结果给出行业行（例如 `行业 医疗健康 62 医院/医疗/门诊/住院`），并在满足阈值时优先行业模板；跨行业的 `data` 类不抢行业分。
- 示例：

```text
card template=ind-healthcare-report theme="medcare" title="市中心医院智慧门诊周报" body="门诊量|12860|—
住院人数|1240|—
体检完成|3680|—
平均候诊|18|—" number="12860" w=1920 h=1080 out="healthcare.png"
```

- CLI `--list-industries` 查看 70 行业；MCP `imlang_list_industries` 返回 `{ok,industries:[{code,name,keywords[]}],count:70}`；`imlang_auto_compose` 返回新增 `industry_line` 与 `industries[]`。

## 19. v1.14.0 增量：图表语言（diagram / blueprint / kline / chart）

### 19.1 `diagram ... enddiagram`（流程图 / 结构图 / 架构图 / 逻辑流 / 业务流 / 经济循环 / 组织树 / 泳道图）

```text
diagram [type=flow|flowchart|structure|architecture|logic|business|economic|org|tree]
    [kind=] [layout=LR|RL|TB|BT] [x=36 y=36 w=1328 h=828] [theme=dark|paper]
    [title="..."] [subtitle="..."] [grid=true] [pad=] [gapx=] [gapy=] [nodew=] [nodeh=] [font=]
  node ID "label" [shape=box|round|pill|diamond|hex|cylinder|ellipse|circle|parallelogram|document|subroutine|terminator]
      [fill=] [accent=] [textcolor=] [tag="副文本"] [lane="泳道名"] [level=N] [x=] [y=] [w=] [h=] [font=]
  edge FROM TO [label="..."] [style=solid|dashed|dotted|curve] [route=straight|ortho]
      [color=] [lw=] [arrow=end|both|none] [double=true] [font=]
  lane "泳道名" [height=] [color=]
enddiagram
```

- 小例：

```text
canvas w=1400 h=820 bg=#0b1220
diagram type=flow layout=TB x=30 y=30 w=1340 h=760 theme=dark title="订单履约流程" grid=true
  node start "下单" shape=pill lane="用户"
  node check "库存校验" shape=diamond lane="系统"
  node pay "支付" shape=round lane="系统"
  node ship "发货" shape=round lane="仓库"
  node end "完成" shape=pill lane="用户"
  edge start check label="提交"
  edge check pay label="通过"
  edge pay ship
  edge ship end
  edge check start label="重试" style=dashed
enddiagram
save out="flow.png"
```

- 自动分层布局：DFS 三色标记识别回边，回边不参与前向分层；若目标层级不高于源层级，则从左右侧边通道折线绕行并放置标签，避免穿过中间节点。LR 列数超过画布时自动切 TB。
- 泳道：`lane` 或节点 `lane=` 建立泳道行，节点按层级列 + 泳道行定位；泳道背景与标题同步内容区偏移。
- 节点与边可单独指定 `font=`（候选字体名或别名）。

### 19.2 `blueprint ... endblueprint`（建筑平面图）

```text
blueprint [x=36 y=36 w=1528 h=928] [theme=paper] [title=] [subtitle=] [grid=true] [gridstep=32]
    [scale=80] [pad=] [bg=] [wallcolor=] [roomcolor=] [gridcolor=] [font=]
  room x= y= w= h= [label=] [area=] [color=] [sub=]
  wall x1= y1= x2= y2= [thick=] [color=]
  door x= y= [w=] [dir=h|v] [thick=] [swing=90] [color=]
  window x= y= [w=] [dir=h|v] [thick=] [color=]
  dim|dimension x1= y1= x2= y2= [offset=-26] [label=]
  text "文字" x= y= [size=] [color=]
  note "备注" x= y= [size=] [color=]
endblueprint
```

- 坐标为相对内容区坐标；房间 `label` / `sub` 中的 `m²`、`㎡` 自动回退为「平米」，避免字体缺字。
- 门由 16 段四分之一圆弧折线 + 门扇线绘制；窗为墙体双线开口；`dim` 自动生成尺寸界线、箭头与标注文本；右下角绘制比例尺。

### 19.3 `kline`（股票 K 线图）

```text
kline x=40 y=40 w=1240 h=720 [theme=dark|paper] [title=] [subtitle=]
    data="date,open,high,low,close[,volume];..." | datafile="prices.csv"
    [ma=5,10,20] [volume=true] [up=#ef4444] [down=#22c55e] [labelsize=13]
```

- `data` 记录以 `;` 分隔，字段以 `,` 分隔；支持续行（如 `data=` 单独一行，后续缩进行以 `key=value` 出现）。
- 输出蜡烛、上下影线、成交量柱、MA5/10/20 均线、价格轴（5 档）、日期轴（自动抽稀）、最新价标签；红涨绿跌。

### 19.4 `chart`（统计图）

```text
chart|linechart|barchart|piechart|areachart|radarchart
    [type=line|area|bar|stacked|hbar|pie|donut|radar|scatter]
    x= y= w= h= [theme=dark|paper] [title=] [subtitle=]
    [labels="A,B,C"] [data="10,20,30" | series="系列A:10,20,30|系列B:5,8,12"]
    [colors=#38bdf8,#a78bfa,#34d399] [font=]
```

- 支持单系列 `data=` 与多系列 `series=`（系列名与数值用 `:`，系列间用 `|`，数值用 `,`）；散点图每个系列内部用 `;` 分隔 `x,y` 点。
- 折线 / 面积 / 柱状 / 堆叠柱 / 横向条形 / 饼图 / 环形图 / 雷达图 / 散点图共 9 类；未命名单系列自动隐藏图例，饼图图例显示 `值 · 百分比`，环形图中心显示总计。

### 19.5 解析器增强与 MCP

- 语句续行：下一条缩进行以 `key=value` 开头时并入上一条语句。
- `imlang_capabilities.scene_primitives` 新增 `diagram/node/edge/lane/blueprint/room/wall/door/window/kline/chart`；`imlang_render` 工具描述同步说明图表语句。
- 官方示例：`demos/lazarus/_343_ImLangWorkbench/data/examples/26_*.ims` 至 `35_*.ims`；样张见 README 文末 v1.14.0 图库。
