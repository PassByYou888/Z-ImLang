# Z.ImLang API 参考（v1.0.0）

六个基础库单元位于 `src/`，门面单元为 `src/Z.ImLang.pas`。在工程 `OtherUnitFiles` 中加入 `src`（以及 Z 渲染闭包 `src`、`dep`）即可 `uses Z.ImLang;`。

## 1. 门面函数（Z.ImLang.pas）

- `function ZImLangVersion: string;` 返回版本字符串，例如 `1.0.0`。
- `function ImRunText(const Src: string; const OutputDir: string = ''): TImRunResult;` 执行一段脚本文本；`OutputDir` 为空时使用当前目录。返回 `TImRunResult`，含 `Ok`、`Outputs`、`Diags`、`StmtCount`。
- `function ImRunScriptFile(const FileName: string; const OutputDir: string = ''): TImRunResult;` 读取并执行脚本文件。
- `function ImLanguageReference: string;` 返回多行语言参考文本（由结构化的单元信息生成）。
- `function ImCheatSheet: string;` 返回速查文本。
- `function ImStyleListText(const Sep: string = ', '): string;` 返回全部样式名。
- `function ImPaletteListText(const Sep: string = ', '): string;` 返回全部调色板名。
- `const ImPaletteNames: string;` 逗号分隔的调色板名常量（不是数组；需要拆分时用 `ImSplit(ImPaletteNames, ',')`）。

调用示例（节选自 `_342_ImLangAPI`）：

```pascal
uses Z.ImLang;

var
  R: TImRunResult;
  Src: string;
begin
  Src :=
    'canvas 1200x630 bg=#0f172a' + LineEnding +
    'text "Hello from Pascal" 80 120 size=72 color=#ffffff' + LineEnding +
    'save "api_script.png"';
  R := ImRunText(Src, 'imlang_out\api');
  if R.Ok then
    WriteLn('outputs=', Length(R.Outputs));
end;
```

## 2. 底层接口

### Z.ImLang.Types.pas

基础类型：颜色 `TImRGBA`、点与矩形、字符串数组、`TImDiag`（`Line`、`Col`、`Msg`、`Fatal`）、`TImDiags`、`TImRunOptions`（`OutputFile`、`OutputDir`、`Width`、`Height`、`Theme`、`Quiet`）、`TImRunResult`。

### Z.ImLang.Syntax.pas

词法与语法解析：`TImStmt`（`Kw`、`KwRaw`、`Args`、`Line`、`Col`）、`TImArgs`（`Items`、`PosList`）以及参数读取辅助 `ImArg`、`ImArgInt`、`ImArgFloat`、`ImArgBool`、`ImArgAt`、`ImArgHas`、`ImSplit`、`ImSplitAny`、`ImTrim`、`ImParseScript`。

### Z.ImLang.Surface.pas

绘制表面 `TImSurface`：`Clear`、`Rect`、`RoundRect`、`RoundRectEx`、`Ellipse`、`StrokeEllipse`、`Line`、`PolyLine`、`Polygon`、`Star`、`DrawImage`、`DrawText`、`Paragraph`、`Pill`、`Vignette`、`Noise`、`Blur`、`Stripes`、`Grid`、`Dots`、`Rings`、`Fade`、`SaveToFile` 等；颜色解析 `ParseColor` / `ImParseColor`。

### Z.ImLang.Catalog.pas

卡片模板与调色板注册表：`ImCardStyleCount`、`ImCardStyleName`、`ImStyleExists`、`ImCanonStyle`、`ImPaletteOf`、`ImDrawCardWithPalette`、`ImCardFieldsInit`。

### Z.ImLang.Engine.pas

解释器：`TImRunOptions`、`ImDefaultOptions`、`ImRunScript`、`ImRunFile`、`ImRunFileSimple`；单条语句执行由内部解释器完成，外部一般通过门面或这些函数调用。

## 3. 典型集成方式

1. **脚本驱动**：把 `.ims` 脚本交给 `ImRunScriptFile`，读取 `R.Ok`、`R.Outputs` 与 `R.Diags`。
2. **文本驱动**：在软件里拼接语句字符串交给 `ImRunText`，适合模板填空、批量换文案。
3. **模板驱动**：直接用 `ImPaletteOf` + `ImDrawCardWithPalette` 绘制单张卡片，或调用 `TImSurface` 原语完全自绘。
4. **嵌入图形界面**：参考 `_338_ImLangStudio`、`_339_ImLangPack`、`_340_ImLangFusion` 的窗体实现，把字段编辑、样式选择与预览图绑定到门面调用。