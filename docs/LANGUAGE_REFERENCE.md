# Z.ImLang 语言参考（v1.5.0）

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
- 69 套样式（v1.5 扩充，分 `text` / `photo` / `layer` 三类）：经典 29 套为 `hero`、`blog`、`minimal`、`quote`、`stat`、`magazine`、`product`、`event`、`social`、`profile`、`terminal`、`code`、`newsletter`、`changelog`、`checklist`、`podcast`、`promo`、`pricing`、`steps`、`note`、`tweet`、`art`、`split`、`emblem`、`video`、`launch`、`glass`、`banner`、`end`；新增 40 套及分类见 §10.5。
- 15 套调色板：`dark`、`ocean`、`sunset`、`forest`、`candy`、`mono`、`gold`、`cyber`、`pastel`、`crimson`、`mint`、`ink`、`sand`、`lavender`、`plum`。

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
`.zFont` 由 `_345_ImLangFontBuilder.exe --family "微软雅黑" --charset ascii|latin|cjk --out name.zFont` 从 Windows 系统字体提取（也可在 Studio 顶栏「字体」弹窗枚举系统字体、选字符集、点击构建）。示例见 `data/examples/20_系统字库.zFont.ims` 与 `demos/fonts/arial.zFont`。

### 10.4 图片二次构图 `image2`
`card` 新增 `image2="..."` 字段，用于在模板的固定图片框内叠加第二张图（配合主题、透明度由模板控制）；样式表单弹窗会自动生成可编辑的 `card` 语句。

### 10.5 69 套样式
内置卡片样式从 29 套扩展到 69 套，分三类：`text`（纯文字）、`photo`（文字叠图片）、`layer`（图片叠图片）。`--list-styles` 可查看全部，`ImCardStyleCat / ImCardStyleDesc / ImCardStyleFields` 可查询分类、描述与可填字段。
