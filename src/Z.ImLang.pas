unit Z.ImLang;

{
  Z.ImLang - public facade of the Z image generation language ("imlang").

  One unit to `uses` for applications that only need to run scripts or print
  the language reference:

      uses Z.ImLang;
      R := ImRunText('card style=hero title="Hello" out="hello.png"');

  Everything below is a thin wrapper over Z.ImLang.Types / Syntax / Surface /
  Catalog / Engine.  The reference text (ImLanguageReference) is generated from
  the same tables the renderer uses, so the docs cannot drift from the styles.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Engine;

const
  ZImLangFileExt = '.ims';

function ZImLangVersion: string;

{ Run a script held in a string.  Empty OutputDir means "current directory". }
function ImRunText(const Src: string; const OutputDir: string = ''): TImRunResult;
{ Run a script file; relative paths resolve against the script folder. }
function ImRunScriptFile(const FileName: string): TImRunResult;

{ Plain text reference: every statement, parameter, style and palette. }
function ImLanguageReference: string;
{ Short one-screen cheat sheet. }
function ImCheatSheet: string;
{ Comma separated lists for menus / pickers. }
function ImStyleListText(const Sep: string = ', '): string;
function ImPaletteListText(const Sep: string = ', '): string;

implementation

function ZImLangVersion: string;
begin
  Result := ImLangVersion;
end;

function ImRunText(const Src: string; const OutputDir: string): TImRunResult;
var
  Opt: TImRunOptions;
begin
  Opt := ImDefaultOptions;
  Opt.OutputDir := OutputDir;
  Result := ImRunScript(Src, Opt);
end;

function ImRunScriptFile(const FileName: string): TImRunResult;
var
  Opt: TImRunOptions;
begin
  Opt := ImDefaultOptions;
  Opt.OutputDir := ExtractFileDir(ExpandFileName(FileName));
  Result := ImRunFile(FileName, Opt);
end;

function ImStyleListText(const Sep: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to ImCardStyleCount - 1 do
    begin
      if I > 0 then
          Result := Result + Sep;
      Result := Result + ImCardStyleName(I);
    end;
end;

function ImPaletteListText(const Sep: string): string;
var
  I: Integer;
  N: TImStringArray;
begin
  Result := '';
  N := ImSplit(ImPaletteNames, ',');
  for I := 0 to High(N) do
    begin
      if I > 0 then
          Result := Result + Sep;
      Result := Result + ImTrim(N[I]);
    end;
end;

function ImCheatSheet: string;
begin
  Result :=
    'Z.ImLang ' + ImLangVersion + ' cheat sheet' + #10 +
    '-------------------------------------------' + #10 +
    'card style=hero title="Hello" subtitle="..." tag="NEW" body="- a\n- b"' + #10 +
    '     author="Z-Studio" date="2026-12-26" footer="zpascal.net"' + #10 +
    '     number="42" quote="..." image="cover.png" image2="layer.png" avatar="me.png"' + #10 +
    '     theme=ocean w=1200 h=630 out="hero.png"' + #10 +
    'card template=kpi-dashboard-fhd title="季度经营数据看板" body="- 月活 128.4K\n- 付费转化 6.8%" out="kpi.png"' + #10 +
    '# -> ' + IntToStr(ImCardStyleCount) + ' built-in styles, ' + IntToStr(ImTemplateCount) + ' scene templates (template=NAME; see --list-templates / imlang_list_templates)' + #10 +
    '# -> styles: ' + ImStyleListText(', ') + #10 +
    '# -> palettes: ' + ImPaletteListText(', ') + #10 + #10 +
    'pack dir=cards theme=dark w=1200 h=630' + #10 +
    '  item style=blog title="One" subtitle="..."' + #10 +
    '  item style=minimal title="Two"' + #10 +
    'endpack' + #10 + #10 +
    'fuse images="a.png,b.png,c.png" out="grid.png" layout=grid cols=3 gap=16' + #10 +
    'fuse images="base.png,logo.png" out="mix.png" layout=overlay mix=0.5 blend=overlay' + #10 + #10 +
    'canvas 1200x630 bg=#0f172a grad=#1e3a8a,#0f172a angle=135' + #10 +
    'let title = "My Card"' + #10 +
    'roundrect 60 80 600 240 r=28 grad=#0ea5e9,#7c3aed angle=135 shadow=18' + #10 +
    'ellipse 900 200 90 90 fill=#f59e0b  circle 300 500 40 fill=#fff' + #10 +
    'text "$title" 100 120 size=56 color=#fff shadow=true align=0' + #10 +
    'para "wrapped paragraph text" 100 220 w=500 size=24 color=#e2e8f0' + #10 +
    'pill "BADGE" 100 360 size=22 fill=#22c55e textcolor=#052e16' + #10 +
    'line 0 500 1200 500 color=#ffffff lw=2 opacity=0.3' + #10 +
    'polygon pts="100,520 200,520 150,600" fill=#f472b6' + #10 +
    'star 300 300 40 18 n=5 color=#fde047' + #10 +
    'image photo.jpg 640 80 480 300 fit=cover radius=24 shadow=14' + #10 +
    '# photo filters: brightness= contrast= saturation= hue= blur= sharpen= pixelate=' + #10 +
    '#                invert=true sepia= duotone=true duodark= duolight= vignette= grain=' + #10 +
    '# 16 blend modes on image: normal multiply screen overlay softlight hardlight' + #10 +
    '#   plus add darken lighten difference exclusion colorburn colordodge' + #10 +
    '#   hue saturation color luminosity' + #10 +
    'font dir="fonts"   # candidate directory of .zFont files built by Z-FontStudio' + #10 +
    'font name="Microsoft YaHei" as="body"   # select candidate by family / alias' + #10 +
    'text "STROKE" 600 260 size=96 align=center stroke=4 strokecolor=#0ea5e9 glow=10 glowcolor=#38bdf8 shadow=true font="body"' + #10 +
    '# text fx: stroke strokecolor glow glowcolor shadow shadowdx shadowdy spacing uppercase' + #10 +
    'arrow from="140,470" to="360,300" style=dashed curve=-40 color=#38bdf8 label="link A"' + #10 +
    'callout "说明文字" 120 520 w=420 target="360,300" accent=#38bdf8 bar=5 font="body"' + #10 +
    'hud 700 420 480 260 style=frame title="SYSTEM" subtitle="overlay" scan=true grid=true crosshair=true' + #10 +
    'diagram type=flow x=40 y=40 w=1200 h=760 title="流程"  node a "接单" shape=round  node b "校验" shape=diamond  edge a b label="提交"  enddiagram' + #10 +
    'blueprint x=40 y=40 w=1400 h=860 grid=true  room x=60 y=60 w=600 h=420 label="客厅" area="38.8 m²"  wall x1=60 y1=60 x2=1120 y2=60  door x=150 y=480 w=90 dir=h  endblueprint' + #10 +
    'kline x=40 y=40 w=1200 h=700 data="2025-11-03,42.1,43.8,41.6,43.5,1280000;..." ma="5,10,20" volume=true' + #10 +
    'chart type=bar x=40 y=40 w=1200 h=700 labels="Q1,Q2,Q3" series="营收:120,165,198|利润:24,38,52"' + #10 +
    'vignette 0.4   noise 6   stripes 0 520 1200 100 gap=28 thick=8 angle=-30' + #10 +
    'dots 0 0 400 200 gap=28 radius=3  rings 600 300 60 40 4  grid 0 0 800 600 step=40' + #10 +
    'blur 8   fade 0 500 1200 130 color=#000 opacity=0.6' + #10 +
    'save out.png   echo "done"   include other.ims   theme ocean' + #10 +
    'stop';
end;

function ImLanguageReference: string;
var
  Sb: TStringBuilder;
  I: Integer;
  N: TImStringArray;
begin
  Sb := TStringBuilder.Create;
  try
    Sb.AppendLine('Z.ImLang ' + ImLangVersion + ' - Image Generation Language Reference');
    Sb.AppendLine('===================================================================');
    Sb.AppendLine('');
    Sb.AppendLine('SYNTAX');
    Sb.AppendLine('  One statement per line (or separated by ;).  # and // start comments.');
    Sb.AppendLine('  Arguments are positional or key=value.  Strings may be quoted with " ... ",');
    Sb.AppendLine('  '' ... '' or the full-width quotes, and support \n \t \\ escapes.');
    Sb.AppendLine('  Variables: let name = "value"  |  var / set update it.');
    Sb.AppendLine('  Interpolation inside any string: $name, ${name}, ${name|default}, $(name), $$ = $.');
    Sb.AppendLine('  Relative file paths resolve against OutputDir (the script folder for files).');
    Sb.AppendLine('  Colors accept #rgb #rrggbb #rrggbbaa and names (white, black, slate, ocean ...).');
    Sb.AppendLine('');
    Sb.AppendLine('DOCUMENT AND OUTPUT');
    Sb.AppendLine('  canvas WxH [bg=color] [grad=c1,c2] [angle=deg] [theme=name] [vignette=f] [noise=n] [grid=g]');
    Sb.AppendLine('      Create (or reset) the drawing surface.  Commands below draw on it in order.');
    Sb.AppendLine('      With theme= and no bg/grad the canvas starts with that palette gradient.');
    Sb.AppendLine('  out FILE          |  save [FILE]     Write the canvas to a PNG file.');
    Sb.AppendLine('  theme NAME        Set the default palette for card/item/fuse.');
    Sb.AppendLine('  echo TEXT         Print a message.');
    Sb.AppendLine('  include FILE      Inline another script (up to 8 levels).');
    Sb.AppendLine('  end | stop        Stop executing the script.');
    Sb.AppendLine('');
    Sb.AppendLine('SHAPES (canvas)');
    Sb.AppendLine('  rect|box X Y W H [fill=] [grad=c1,c2] [angle=] [opacity=] [stroke=] [strokew=]');
    Sb.AppendLine('      [shadow=] [shadowcolor=] [shadowdx=] [shadowdy=] [rotate=]');
    Sb.AppendLine('  roundrect|rrect|panel ... r=R (same args as rect, rounded corners)');
    Sb.AppendLine('  ellipse CX CY RX RY [fill=] [grad=] [stroke=] [opacity=] [shadow=]');
    Sb.AppendLine('  circle CX CY R ...');
    Sb.AppendLine('  line X1 Y1 X2 Y2 [color=] [lw=2] [opacity=] [round=true]');
    Sb.AppendLine('  polyline|polygon pts="x,y x,y ..." [fill=] [grad=] [stroke=] [lw=] [opacity=]');
    Sb.AppendLine('  star CX CY R1 [r2=] [n=5] [rot=0] [color=] [opacity=]');
    Sb.AppendLine('');
    Sb.AppendLine('PICTURES');
    Sb.AppendLine('  image|photo|img FILE X Y W H [fit=cover|contain|stretch] [radius=] [circle=true]');
    Sb.AppendLine('      [opacity=] [blend=normal|multiply|screen|overlay|softlight|hardlight|add|');
    Sb.AppendLine('       darken|lighten|difference|exclusion|colorburn|colordodge|hue|saturation|color|luminosity]');
    Sb.AppendLine('      [gray=true] [tint=color] [focus=x,y]');
    Sb.AppendLine('      FX: [brightness=] [contrast=] [saturation=] [hue=] [invert=true] [sepia=]');
    Sb.AppendLine('          [duotone=true] [duodark=] [duolight=] [vignette=] [grain=]');
    Sb.AppendLine('          [blur=] [sharpen=] [pixelate=] [flip=h|v|both]');
    Sb.AppendLine('  font dir="fonts"   Register candidate folder(s) containing Z-FontStudio .zFont files.');
    Sb.AppendLine('      Multiple folders may be joined with ";" or "|"; relative paths resolve against');
    Sb.AppendLine('      output dir, script dir, exe dir and output_dir/fonts.');
    Sb.AppendLine('  font name="Tahoma" [as="body"]   Find candidate family/filename/alias, load and activate.');
    Sb.AppendLine('      Z-FontStudio naming Family_Size[(FLAGS)].zFont is matched by family key');
    Sb.AppendLine('      (e.g. Tahoma, Courier_New, Microsoft_YaHei).  The alias can be reused by');
    Sb.AppendLine('      text/para/pill/arrow/callout/hud/card with font="body".');
    Sb.AppendLine('  font file="fonts/Tahoma_32(ASCII).zFont" [as="body"]   Load one .zFont directly.');
    Sb.AppendLine('  font list          Print the resolved candidate folders.');
    Sb.AppendLine('      Fonts are produced by the independent Z-FontStudio (zfontstudio-cli.exe build <family> --preset=<id> --out=<dir>);');
    Sb.AppendLine('      --size=... --out=fonts [--aa=1 --sample --core=1]); Z.ImLang only loads .zFont at run time.');
    Sb.AppendLine('      Per-statement font="name|alias" switches fonts without changing the active font;');
    Sb.AppendLine('      card/fuse/canvas also accept font= and fall back to the active font.');
    Sb.AppendLine('  fuse|collage|combine images="a,b,c" [out=] [w=1200] [h=630]');
    Sb.AppendLine('      [layout=grid|row|column|hero|mosaic|overlay] [cols=] [gap=] [pad=] [radius=]');
    Sb.AppendLine('      [fit=cover] [bg=] [theme=] [opacity=] [mix=0.5] [blend=overlay]');
    Sb.AppendLine('      grid/row/column tile every picture; hero = one large + side thumbs;');
    Sb.AppendLine('      mosaic = mixed sizes; overlay = stack pictures blended on top of each other;');
    Sb.AppendLine('      a single picture makes a rounded photo frame.');
    Sb.AppendLine('');
    Sb.AppendLine('TEXT AND DECORATION');
    Sb.AppendLine('  text "..." X Y [size=48] [color=] [align=0|1|2] [opacity=] [shadow=true] [font=]');
    Sb.AppendLine('      [shadowopacity=] [shadowdx=] [shadowdy=] [maxw=] [minsize=]');
    Sb.AppendLine('      [stroke=] [strokecolor=] [glow=] [glowcolor=] [spacing=] [uppercase=true]');
    Sb.AppendLine('  para|paragraph|block "..." X Y [w=] [size=] [lh=1.5] [color=] [align=] [opacity=] [shadow=] [maxh=] [font=]');
    Sb.AppendLine('      supports the same stroke/glow/spacing/uppercase text FX as text.');
    Sb.AppendLine('  pill|badge|chip "..." X Y [size=] [fill=] [textcolor=] [align=0|1|2]');
    Sb.AppendLine('      [pad=|padx=|pady=] [radius=] [w=] [h=] [stroke=] [strokew=] [font=]');
    Sb.AppendLine('  vignette [strength]     noise [amount] [seed=]     blur [sigma]');
    Sb.AppendLine('  stripes X Y W H [gap=] [thick=] [angle=] [color=] [opacity=]');
    Sb.AppendLine('  grid X Y W H [step=] [color=] [lw=] [opacity=]');
    Sb.AppendLine('  dots X Y W H [gap=] [radius=] [color=] [opacity=]');
    Sb.AppendLine('  rings CX CY [r0=] [rstep=] [count=] [color=] [lw=] [opacity=]');
    Sb.AppendLine('  fade X Y W H [color=] [opacity=]');
    Sb.AppendLine('');
    Sb.AppendLine('CONNECTORS, CALLOUTS AND HUD (composite scene primitives)');
    Sb.AppendLine('  arrow|connector from="x1,y1" to="x2,y2" [style=solid|dashed|dotted]');
    Sb.AppendLine('      [lw=3] [color=] [opacity=] [curve=0] [head=] [double=true]');
    Sb.AppendLine('      [label="text"] [labelbg=] [labeltext=] [size=20] [font=]');
    Sb.AppendLine('      Also accepts x1= y1= x2= y2=; curve is a quadratic bend in pixels.');
    Sb.AppendLine('  callout|bubble "text" X Y [w=] [h=] [target="tx,ty"] [fill=] [accent=] [border=]');
    Sb.AppendLine('      [textcolor=] [size=22] [pad=16] [radius=14] [shadow=14] [bar=4]');
    Sb.AppendLine('      [leaderw=2.5] [leaderstyle=solid|dashed] [font=]');
    Sb.AppendLine('      Draws a near-opaque/matte-free text card with an automatic leader arrow to target.');
    Sb.AppendLine('  hud|overlay X Y W H [style=frame|panel|scan|reticle|crosshair] [color=] [accent=]');
    Sb.AppendLine('      [fill=] [opacity=] [thick=4] [corner=26] [radius=10] [scan=true] [grid=true]');
    Sb.AppendLine('      [gridstep=32] [crosshair=true] [targetr=] [title=] [subtitle=] [text=]');
    Sb.AppendLine('      [titlesize=] [subsize=] [titlecolor=] [subcolor=] [pad=16] [font=]');
    Sb.AppendLine('      HUD overlays brackets, reticle, scanlines, grid and labels over images.');
    Sb.AppendLine('');
    Sb.AppendLine('GRAPH, BLUEPRINT, KLINE AND CHART PRIMITIVES (v1.14)');
    Sb.AppendLine('  diagram [type=flow|flowchart|structure|architecture|logic|business|economic|org|tree]');
    Sb.AppendLine('      [kind=] [layout=LR|RL|TB|BT] [x=36 y=36 w=1328 h=828] [theme=] [title=] [subtitle=]');
    Sb.AppendLine('      [grid=true] [pad=] [columns=] [gapx=] [gapy=] [nodew=] [nodeh=] [font=]');
    Sb.AppendLine('    node ID "label" [shape=box|round|pill|diamond|hex|cylinder|ellipse|circle|parallelogram|document|terminator]');
    Sb.AppendLine('         [accent=] [fill=] [textcolor=] [tag="..."] [lane="lane name"] [level=N] [x=] [y=] [w=] [h=] [font=]');
    Sb.AppendLine('    edge FROM TO [label="..."] [style=solid|dashed|dotted|curve] [route=straight|ortho]');
    Sb.AppendLine('         [color=] [lw=] [arrow=end|both|none] [double=true] [font=]');
    Sb.AppendLine('    lane "name" [height=] [color=]');
    Sb.AppendLine('  enddiagram');
    Sb.AppendLine('      Auto layered layout with DFS back-edge-safe ranking: cycles and feedback edges are routed');
    Sb.AppendLine('      around the side. LR switches to TB when columns overflow. Lanes become swimlane rows.');
    Sb.AppendLine('');
    Sb.AppendLine('  blueprint [x=36 y=36 w=1528 h=928] [theme=paper] [title=] [subtitle=] [grid=true]');
    Sb.AppendLine('      [gridstep=32] [scale=80] [pad=] [bg=] [wallcolor=] [roomcolor=] [gridcolor=] [font=]');
    Sb.AppendLine('    room x= y= w= h= [label=] [area=] [color=] [sub=]');
    Sb.AppendLine('    wall x1= y1= x2= y2= [thick=] [color=]');
    Sb.AppendLine('    door x= y= [w=] [dir=h|v] [thick=] [swing=90] [color=]');
    Sb.AppendLine('    window x= y= [w=] [dir=h|v] [thick=] [color=]');
    Sb.AppendLine('    dim|dimension x1= y1= x2= y2= [offset=-26] [label=]');
    Sb.AppendLine('    text "..." x= y= [size=] [color=]    note "..." x= y= [size=] [color=]');
    Sb.AppendLine('  endblueprint');
    Sb.AppendLine('      Relative coordinates; m²/㎡ in room labels automatically becomes 平米 for font fallback.');
    Sb.AppendLine('');
    Sb.AppendLine('  kline x= y= w= h= [theme=dark|paper] [title=] [subtitle=]');
    Sb.AppendLine('      data="date,open,high,low,close[,volume];..." | datafile="prices.csv"');
    Sb.AppendLine('      [ma=5,10,20] [volume=true] [up=#ef4444] [down=#22c55e] [labelsize=13]');
    Sb.AppendLine('      Candles + wicks + volume bars + moving averages + price/date axes + last price tag.');
    Sb.AppendLine('');
    Sb.AppendLine('  chart|linechart|barchart|piechart|areachart|radarchart [type=line|area|bar|stacked|hbar|pie|donut|radar|scatter]');
    Sb.AppendLine('      x= y= w= h= [theme=dark|paper] [title=] [subtitle=] [labels="A,B,C"]');
    Sb.AppendLine('      data="10,20,30" | series="Series A:10,20,30|Series B:5,8,12"');
    Sb.AppendLine('      [colors=#38bdf8,#a78bfa,#34d399] [font=]');
    Sb.AppendLine('      Scatter points are separated by ";" inside each series value list.');
    Sb.AppendLine('');
    Sb.AppendLine('  Multiline continuation: indented following lines beginning with key=value are joined.');
    Sb.AppendLine('');
    Sb.AppendLine('STYLED CARDS  (also `poster`)');
    Sb.AppendLine('  card style=NAME | template=NAME [title=] [subtitle=] [body=] [tag=] [author=] [date=] [footer=]');
    Sb.AppendLine('       [number=] [quote=] [image=] [image2=] [avatar=] [theme=] [w=1200] [h=630] [out=] [font=]');
    Sb.AppendLine('       [bg=] [accent=] [accent2=]');
    Sb.AppendLine('       style= selects one of ' + IntToStr(ImCardStyleCount) + ' visual styles; template= selects one of ' + IntToStr(ImTemplateCount));
    Sb.AppendLine('       scene presets that bundle style + default width/height + recommended palette.');
    Sb.AppendLine('       Categories: text, photo, layer, data, hd (1920x1080), wide (1280x720),');
    Sb.AppendLine('       story (1080x1920 portrait), skin (decorative poster skins).');
    Sb.AppendLine('       body lines starting with "- " or a bullet are drawn as a bullet list.');
    Sb.AppendLine('       Default output: card_<style-or-template>.png (or OutputFile / "out=").');
    Sb.AppendLine('');
    Sb.AppendLine('  Built-in styles (' + IntToStr(ImCardStyleCount) + '):');
    for I := 0 to ImCardStyleCount - 1 do
        Sb.AppendLine('    ' + Format('%.2d', [I]) + '  ' + ImCardStyleName(I));
    Sb.AppendLine('');
    Sb.AppendLine('  Scene templates (' + IntToStr(ImTemplateCount) + '): template=NAME sets style, default size and theme.');
    for I := 0 to ImTemplateCount - 1 do
        Sb.AppendLine('    ' + Format('%.2d', [I]) + '  ' + ImTemplateName(I) + '  (' + ImTemplateScene(I) + ', ' +
          IntToStr(ImTemplateWidth(I)) + 'x' + IntToStr(ImTemplateHeight(I)) + ', style=' + ImTemplateStyle(I) +
          ', theme=' + ImTemplateTheme(I) + ')');
    Sb.AppendLine('  CLI: --list-templates prints templates; MCP: imlang_list_templates / imlang_render_card template=');
    Sb.AppendLine('');
    Sb.AppendLine('CARD PACKS');
    Sb.AppendLine('  pack [dir=cards] [theme=] [author=] [prefix=] [tag=] [w=] [h=] [font=]');
    Sb.AppendLine('    item style=hero title="..." [subtitle=] [body=] [tag=] [author=] [date=]');
    Sb.AppendLine('         [footer=] [number=] [quote=] [image=] [avatar=] [theme=] [out=]');
    Sb.AppendLine('    item style=blog title="..."');
    Sb.AppendLine('  endpack');
    Sb.AppendLine('      Each item becomes <dir>/<prefix><NN>_<slug>.png.  Items inherit theme,');
    Sb.AppendLine('      author, tag and size from the pack.');
    Sb.AppendLine('');
    Sb.AppendLine('  style NAME        Print the canonical style or template name and exit.');
    Sb.AppendLine('');
    N := ImSplit(ImPaletteNames, ',');
    Sb.AppendLine('PALETTES (' + IntToStr(Length(N)) + ')');
    for I := 0 to High(N) do
        Sb.Append('  ' + ImTrim(N[I]));
    Sb.AppendLine('');
    Sb.AppendLine('');
    Sb.AppendLine('DIAGNOSTICS');
    Sb.AppendLine('  Unknown commands, missing images and unknown styles are reported with line:col.');
    Sb.AppendLine('  A script succeeds when it has no fatal diagnostic and produced at least one file.');
    Result := Sb.ToString;
  finally
    Sb.Free;
  end;
end;

end.
