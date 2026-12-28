program test_automatch;
{$MODE DELPHI}{$H+}
{$CODEPAGE UTF8}
uses
  SysUtils, Classes, Z.ImLang, Z.ImLang.Catalog, Z.ImLang.Engine, Z.ImLang.AutoMatch, Z.ImLang.Industries;
var
  Failures: Integer = 0;
  Root, GalleryDir: string;

procedure Check(const Name: string; Cond: Boolean; const Detail: string = '');
begin
  if Cond then WriteLn('PASS  ', Name)
  else
    begin
      Inc(Failures);
      WriteLn('FAIL  ', Name);
      if Detail <> '' then WriteLn('      ', Detail);
    end;
end;

function HasText(const S, Sub: string): Boolean;
begin
  Result := Pos(LowerCase(Sub), LowerCase(S)) > 0;
end;

procedure MakeImage(const Sub, OutDir, FileName: string);
var
  R: TImRunResult;
  Src: string;
begin
  Src :=
    'canvas 640x360 bg=#16324f' + #10 +
    'rect 0 0 640 360 color=#2a6ea8' + #10 +
    'text "' + Sub + '" 40 160 size=48 color=#ffffff' + #10 +
    'save "' + FileName + '"';
  R := ImRunText(Src, OutDir);
  if not R.Ok then
    begin
      Inc(Failures);
      WriteLn('FAIL  make image ', FileName);
    end;
end;

procedure CheckIndustry(const LabelName, Text, Intent, ExpectPrefix: string);
var
  Res: TImAutoResult;
  Ok: Boolean;
begin
  Ok := ImAutoAnalyze('', Text, Intent, 3, Res);
  Check(LabelName, Ok and Res.Ok and (Length(Res.Candidates) > 0) and
    (Pos(ExpectPrefix, Res.Candidates[0].Template) = 1) and (Res.IndustryLine <> ''),
    Res.Error + ' got=' + Res.Candidates[0].Template + ' industry=' + Res.IndustryLine +
    ' reason=' + Res.Candidates[0].Reason);
end;

procedure CheckOne(const LabelName, Text, Intent, Expect: string);
var
  Res: TImAutoResult;
  Ok: Boolean;
begin
  Ok := ImAutoAnalyze('', Text, Intent, 3, Res);
  Check(LabelName, Ok and Res.Ok and (Length(Res.Candidates) > 0) and
    (Res.Candidates[0].Template = Expect),
    Res.Error + ' got=' + Res.Candidates[0].Template);
  Check(LabelName + ' has reason', (Length(Res.Candidates) > 0) and
    (Trim(Res.Candidates[0].Reason) <> ''));
end;

var
  Res: TImAutoResult;
  Ok: Boolean;
  S, StyleName, KpiText, PricingText: string;
begin
  Root := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP'));
  if Root = '' then Root := IncludeTrailingPathDelimiter('.');
  Root := Root + 'imlang110_automatch_test' + PathDelim;
  ForceDirectories(Root);

  Check('catalog: 2225 templates (481 curated = 61 classic + 420 industry, + 1744 presets)', ImTemplateCount = 2225, IntToStr(ImTemplateCount));
  Check('catalog: 70 industries', ImIndustryCount = 70, IntToStr(ImIndustryCount));
  S := ImTemplateName(481);
  Check('catalog: generated preset tpl-hero-classic resolves to hero',
    (S = 'tpl-hero-classic') and ImResolveTemplate(S, StyleName) and (StyleName = 'hero'), S + ' -> ' + StyleName);

  KpiText :=
    '标题: 2026 Q4 经营指标' + #10 +
    '- 营收: 1280万' + #10 +
    '- 活跃用户: 42万' + #10 +
    '- 留存率: 68%' + #10 +
    '- 交付项目: 36' + #10 +
    '- 客户满意度: 96%';

  CheckOne('analyze: KPI intent -> kpi-dashboard-fhd', KpiText,
    '季度数据看板 汇报 KPI 1080', 'kpi-dashboard-fhd');

  PricingText :=
    '套餐方案' + #10 +
    '- 基础版: 99元/月' + #10 +
    '- 专业版: 299元/月' + #10 +
    '- 企业版: 999元/月';
  CheckOne('analyze: pricing text -> pricing-fhd', PricingText,
    '价格套餐 报价 pricing', 'pricing-fhd');

  CheckOne('analyze: portrait cover -> story-cover-1080', '标题: 新品发布' + #10 + '副标题: 轻薄与性能兼得',
    '小红书封面 竖屏 story 手机', 'story-cover-1080');

  { v1.13.0 industry keyword detection from content (no explicit industry intent) }
  CheckIndustry('industry: healthcare content -> ind-healthcare-*',
    '标题: 市中心医院门诊排班通知' + #10 + '正文: 门诊、住院与体检安排，请患者提前预约，医保窗口正常办理。',
    '', 'ind-healthcare-');
  CheckIndustry('industry: manufacturing content -> ind-manufacturing-*',
    '标题: 一车间生产良率周报' + #10 + '- 产线良率: 98.2%' + #10 + '- 设备停机: 4.5 小时' + #10 +
    '- 批次质检: 126 批' + #10 + '- 生产产能: 8,400 件',
    '周报 1080P', 'ind-manufacturing-');
  CheckIndustry('industry: restaurant content -> ind-restaurant-*',
    '标题: 秋季新菜菜单' + #10 + '副标题: 火锅与烧烤双拼' + #10 + '- 招牌菜品: 鲜切牛肉' + #10 +
    '- 外卖上线，后厨现做',
    '', 'ind-restaurant-');
  CheckIndustry('industry: ecommerce content -> ind-ecommerce-*',
    '标题: 店铺大促战报' + #10 + '- 订单量: 12,860' + #10 + '- 销量: 18,420 件' + #10 +
    '- 转化率: 6.8%' + #10 + '- 客单价: 129 元' + #10 + '- 库存周转: 4.2 天',
    '数据看板', 'ind-ecommerce-');
  CheckIndustry('industry: AI english keywords -> ind-ai-*',
    'LLM Agent inference benchmark' + #10 + '- GPU token throughput: 1280' + #10 +
    '- prompt evaluation: 92%',
    '', 'ind-ai-');
  CheckIndustry('industry: agriculture content -> ind-agriculture-*',
    '标题: 水稻种植丰收记录' + #10 + '- 农田亩产: 680 公斤' + #10 + '- 灌溉与施肥完成' + #10 +
    '- 病虫害监测正常',
    '', 'ind-agriculture-');
  CheckIndustry('industry: logistics content -> ind-logistics-*',
    '标题: 仓储物流日报' + #10 + '- 发货订单: 3,280 单' + #10 + '- 签收率: 99.1%' + #10 +
    '- 仓库库存: 12,400 件' + #10 + '- 干线运输准时率: 96%',
    '日报', 'ind-logistics-');

  Ok := ImAutoAnalyze('', KpiText, '季度数据看板 KPI 1080', 5, Res);
  Check('analyze: TopN=5 returns 5 candidates', Ok and (Length(Res.Candidates) = 5),
    IntToStr(Length(Res.Candidates)));

  Ok := ImAutoRun('', KpiText, '季度数据看板 汇报 KPI 1080', '', Root, 'kpi_test', 3, True, Res);
  Check('run: KPI selected + rendered', Ok and Res.Ok and Res.RenderOk and
    (Res.Selected.Template = 'kpi-dashboard-fhd') and FileExists(Root + 'kpi_test.png'),
    Res.Error + ' ' + Res.Selected.Template + ' render=' + BoolToStr(Res.RenderOk, True));
  S := Res.Script;
  Check('run: script carries template and auto size', HasText(S, 'template=kpi-dashboard-fhd') and
    HasText(S, 'w=1920') and HasText(S, 'h=1080'));

  { image folder scenario }
  GalleryDir := Root + 'gallery' + PathDelim;
  ForceDirectories(GalleryDir);
  MakeImage('COVER', GalleryDir, 'cover_hero.png');
  MakeImage('GALLERY 2', GalleryDir, 'gallery_02.png');
  MakeImage('PHOTO 3', GalleryDir, 'photo_03.png');
  with TStringList.Create do
  try
    Text := '标题: 产品图集' + #10 + '副标题: 现场与细节' + #10 + '- 轻量设计' + #10 + '- 高效交付';
    SaveToFile(GalleryDir + 'brief.md');
  finally
    Free;
  end;

  Ok := ImAutoRun(GalleryDir, '', '多图画廊 拼图 1080', '', Root + 'out_gallery', 'gallery_test',
    3, True, Res);
  Check('run: gallery folder selects gallery-1080', Ok and Res.Ok and Res.RenderOk and
    (Res.Selected.Template = 'gallery-1080'),
    Res.Error + ' got=' + Res.Selected.Template);
  Check('run: gallery copies assets', DirectoryExists(Root + 'out_gallery' + PathDelim + 'gallery_test.assets'),
    'assets dir missing');
  Check('run: gallery script uses relative assets', HasText(Res.Script, 'gallery_test.assets/') and
    (Pos(ExtractFileDrive(Root), Res.Script) = 0));
  Check('run: gallery renders PNG', FileExists(Root + 'out_gallery' + PathDelim + 'gallery_test.png'));

  WriteLn('SUCCESS=', Failures = 0, ' failures=', Failures);
  if Failures > 0 then Halt(1);
end.