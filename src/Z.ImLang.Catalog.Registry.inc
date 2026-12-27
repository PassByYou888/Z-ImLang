{ Z.ImLang.Catalog.Registry.inc — v1.8 template presets, resolvers and tailored sample fields. }
type
  TImTemplateRec = record
    Name: string;
    Style: string;
    Scene: string;
    Theme: string;
    W, H: Integer;
  end;

const
  TemplateCount = 61;
  Templates: array[0..TemplateCount - 1] of TImTemplateRec = (
    { ---- data & report (13) ---- }
    (Name: 'kpi-dashboard-fhd'; Style: 'data-dashboard'; Scene: '1080P KPI 看板 · 4 指标 + 条形图'; Theme: 'cobalt'; W: 1920; H: 1080),
    (Name: 'kpi-dashboard-720'; Style: 'wide-stats'; Scene: '720P 三指标概览'; Theme: 'teal'; W: 1280; H: 720),
    (Name: 'weekly-report-fhd'; Style: 'data-report'; Scene: '1080P 周报/季报 · 大数字 + 柱状图'; Theme: 'graphite'; W: 1920; H: 1080),
    (Name: 'weekly-report-720'; Style: 'data-report'; Scene: '720P 周报/季报'; Theme: 'graphite'; W: 1280; H: 720),
    (Name: 'leaderboard-fhd'; Style: 'data-ranking'; Scene: '1080P 排行榜/龙虎榜'; Theme: 'festival'; W: 1920; H: 1080),
    (Name: 'leaderboard-720'; Style: 'data-ranking'; Scene: '720P 排行榜'; Theme: 'festival'; W: 1280; H: 720),
    (Name: 'compare-fhd'; Style: 'data-compare'; Scene: '1080P 双方案对比表'; Theme: 'nordic'; W: 1920; H: 1080),
    (Name: 'feature-matrix-fhd'; Style: 'data-matrix'; Scene: '1080P 功能/规格矩阵'; Theme: 'blueprint'; W: 1920; H: 1080),
    (Name: 'metrics-fhd'; Style: 'data-metrics'; Scene: '1080P 四宫格指标卡'; Theme: 'electric'; W: 1920; H: 1080),
    (Name: 'progress-fhd'; Style: 'data-progress'; Scene: '1080P 目标进度条'; Theme: 'teal'; W: 1920; H: 1080),
    (Name: 'roadmap-fhd'; Style: 'data-timeline'; Scene: '1080P 里程碑时间线'; Theme: 'cobalt'; W: 1920; H: 1080),
    (Name: 'scoreboard-fhd'; Style: 'data-scoreboard'; Scene: '1080P 比分/战绩板'; Theme: 'festival'; W: 1920; H: 1080),
    (Name: 'pricing-fhd'; Style: 'data-pricing'; Scene: '1080P 三档价目卡'; Theme: 'gold'; W: 1920; H: 1080),
    { ---- Full HD showcase (16) ---- }
    (Name: 'keynote-1080'; Style: 'hd-keynote'; Scene: '1080P 主题演讲封面'; Theme: 'dark'; W: 1920; H: 1080),
    (Name: 'keynote-light-1080'; Style: 'hd-keynote'; Scene: '1080P 浅色发布会封面'; Theme: 'porcelain'; W: 1920; H: 1080),
    (Name: 'gallery-1080'; Style: 'hd-gallery'; Scene: '1080P 三图画廊'; Theme: 'graphite'; W: 1920; H: 1080),
    (Name: 'split-1080'; Style: 'hd-split'; Scene: '1080P 左图右文展示'; Theme: 'ocean'; W: 1920; H: 1080),
    (Name: 'product-1080'; Style: 'hd-product'; Scene: '1080P 产品主视觉'; Theme: 'cobalt'; W: 1920; H: 1080),
    (Name: 'product-lux-1080'; Style: 'hd-product'; Scene: '1080P 金色质感产品页'; Theme: 'gold'; W: 1920; H: 1080),
    (Name: 'event-1080'; Style: 'hd-event'; Scene: '1080P 活动主视觉海报'; Theme: 'festival'; W: 1920; H: 1080),
    (Name: 'event-tech-1080'; Style: 'hd-event'; Scene: '1080P 科技发布会海报'; Theme: 'cyber'; W: 1920; H: 1080),
    (Name: 'quote-1080'; Style: 'hd-quote'; Scene: '1080P 电影感金句'; Theme: 'mono'; W: 1920; H: 1080),
    (Name: 'feature-1080'; Style: 'hd-feature'; Scene: '1080P 三栏特性'; Theme: 'nordic'; W: 1920; H: 1080),
    (Name: 'feature-dark-1080'; Style: 'hd-feature'; Scene: '1080P 深色三栏特性'; Theme: 'vapor'; W: 1920; H: 1080),
    (Name: 'cta-1080'; Style: 'hd-cta'; Scene: '1080P 结束页/行动号召'; Theme: 'aurora'; W: 1920; H: 1080),
    (Name: 'story-cover-1080'; Style: 'story-cover'; Scene: '竖屏 1080x1920 封面'; Theme: 'sunset'; W: 1080; H: 1920),
    (Name: 'social-square-1080'; Style: 'hd-keynote'; Scene: '1080x1080 社交方图'; Theme: 'candy'; W: 1080; H: 1080),
    (Name: 'social-square-dark'; Style: 'hd-feature'; Scene: '1080x1080 深色三栏方图'; Theme: 'cyber'; W: 1080; H: 1080),
    (Name: 'og-cover-1200'; Style: 'hd-split'; Scene: '1200x630 博客/公众号封面'; Theme: 'ocean'; W: 1200; H: 630),
    { ---- 720P deck (10) ---- }
    (Name: 'slide-720'; Style: 'wide-slide'; Scene: '720P 演示幻灯片'; Theme: 'nordic'; W: 1280; H: 720),
    (Name: 'slide-dark-720'; Style: 'wide-slide'; Scene: '720P 深色演示页'; Theme: 'dark'; W: 1280; H: 720),
    (Name: 'showcase-720'; Style: 'wide-showcase'; Scene: '720P 右图左文展示'; Theme: 'ocean'; W: 1280; H: 720),
    (Name: 'stats-720'; Style: 'wide-stats'; Scene: '720P 三指标概览'; Theme: 'teal'; W: 1280; H: 720),
    (Name: 'agenda-720'; Style: 'wide-agenda'; Scene: '720P 议程/目录'; Theme: 'paperink'; W: 1280; H: 720),
    (Name: 'compare-720'; Style: 'wide-compare'; Scene: '720P 前后对比双图'; Theme: 'graphite'; W: 1280; H: 720),
    (Name: 'quote-720'; Style: 'wide-quote'; Scene: '720P 左图右引语'; Theme: 'sand'; W: 1280; H: 720),
    (Name: 'team-720'; Style: 'wide-team'; Scene: '720P 人物介绍'; Theme: 'cobalt'; W: 1280; H: 720),
    (Name: 'promo-720'; Style: 'wide-poster'; Scene: '720P 促销海报'; Theme: 'festival'; W: 1280; H: 720),
    (Name: 'cta-720'; Style: 'wide-slide'; Scene: '720P 结尾/致谢页'; Theme: 'aurora'; W: 1280; H: 720),
    { ---- vertical story (10) ---- }
    (Name: 'story-cover'; Style: 'story-cover'; Scene: '竖屏封面 · 大图标题'; Theme: 'sunset'; W: 1080; H: 1920),
    (Name: 'story-quote'; Style: 'story-quote'; Scene: '竖屏金句 · 居中大字'; Theme: 'nebula'; W: 1080; H: 1920),
    (Name: 'story-steps'; Style: 'story-steps'; Scene: '竖屏步骤卡'; Theme: 'ocean'; W: 1080; H: 1920),
    (Name: 'story-stats'; Style: 'story-stats'; Scene: '竖屏数据卡'; Theme: 'electric'; W: 1080; H: 1920),
    (Name: 'story-product'; Style: 'story-product'; Scene: '竖屏带货卡'; Theme: 'blush'; W: 1080; H: 1920),
    (Name: 'story-profile'; Style: 'story-profile'; Scene: '竖屏人物卡'; Theme: 'nordic'; W: 1080; H: 1920),
    (Name: 'story-countdown'; Style: 'story-countdown'; Scene: '竖屏倒计时预告'; Theme: 'festival'; W: 1080; H: 1920),
    (Name: 'story-gallery'; Style: 'story-gallery'; Scene: '竖屏双图叠放'; Theme: 'mono'; W: 1080; H: 1920),
    (Name: 'story-cover-light'; Style: 'story-cover'; Scene: '竖屏浅色封面'; Theme: 'ivory'; W: 1080; H: 1920),
    (Name: 'story-quote-dark'; Style: 'story-quote'; Scene: '竖屏深色金句'; Theme: 'obsidian'; W: 1080; H: 1920),
    { ---- compact low-res (6) ---- }
    (Name: 'compact-og'; Style: 'wide-slide'; Scene: '640x360 低清 OG 封面'; Theme: 'dark'; W: 640; H: 360),
    (Name: 'compact-slide'; Style: 'wide-showcase'; Scene: '640x360 低清演示页'; Theme: 'nordic'; W: 640; H: 360),
    (Name: 'compact-square'; Style: 'hd-keynote'; Scene: '640x640 低清方图'; Theme: 'candy'; W: 640; H: 640),
    (Name: 'compact-card'; Style: 'data-dashboard'; Scene: '800x450 低清数据卡'; Theme: 'graphite'; W: 800; H: 450),
    (Name: 'compact-story'; Style: 'story-cover'; Scene: '720x1280 低清竖屏封面'; Theme: 'sunset'; W: 720; H: 1280),
    (Name: 'compact-quote'; Style: 'wide-quote'; Scene: '640x360 低清引语卡'; Theme: 'sand'; W: 640; H: 360),
    { ---- skin posters (6) ---- }
    (Name: 'neon-poster-fhd'; Style: 'skin-neon'; Scene: '1080P 霓虹灯管海报'; Theme: 'cyber'; W: 1920; H: 1080),
    (Name: 'glass-poster-fhd'; Style: 'skin-glass'; Scene: '1080P 磨砂玻璃海报'; Theme: 'ocean'; W: 1920; H: 1080),
    (Name: 'paper-note-fhd'; Style: 'skin-paper'; Scene: '1080P 剪纸便签海报'; Theme: 'sand'; W: 1920; H: 1080),
    (Name: 'brutal-poster-fhd'; Style: 'skin-brutal'; Scene: '1080P 粗野主义海报'; Theme: 'mono'; W: 1920; H: 1080),
    (Name: 'mesh-cover-fhd'; Style: 'skin-mesh'; Scene: '1080P 流体渐变封面'; Theme: 'aurora'; W: 1920; H: 1080),
    (Name: 'cinema-cover-fhd'; Style: 'skin-cinema'; Scene: '1080P 电影宽幅封面'; Theme: 'mono'; W: 1920; H: 1080)
  );

function TemplateNorm(const Name: string): string;
begin
  Result := LowerCase(ImTrim(Name));
  Result := StringReplace(Result, '_', '-', [rfReplaceAll]);
  Result := StringReplace(Result, ' ', '-', [rfReplaceAll]);
end;

function StyleIndexOf(const Canon: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Styles) do
      if Styles[I].Name = Canon then
          Exit(I);
end;

function ImTemplateCount: Integer;
begin
  Result := TemplateCount;
end;

function ImTemplateName(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].Name else Result := '';
end;

function ImTemplateStyle(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].Style else Result := '';
end;

function ImTemplateScene(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].Scene else Result := '';
end;

function ImTemplateTheme(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].Theme else Result := '';
end;

function ImTemplateWidth(Idx: Integer): Integer;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].W else Result := 0;
end;

function ImTemplateHeight(Idx: Integer): Integer;
begin
  if (Idx >= 0) and (Idx < TemplateCount) then Result := Templates[Idx].H else Result := 0;
end;

function ImTemplateFields(Idx: Integer): string;
begin
  Result := ImCardStyleFields(StyleIndexOf(ImTemplateStyle(Idx)));
end;

function ImResolveTemplate(const Name: string; out Style: string): Boolean;
var
  N: string;
  I: Integer;
begin
  N := TemplateNorm(Name);
  Style := '';
  Result := False;
  if N = '' then Exit;
  for I := 0 to TemplateCount - 1 do
      if TemplateNorm(Templates[I].Name) = N then
        begin
          Style := Templates[I].Style;
          Exit(True);
        end;
end;

function ImResolveCardStyle(const Name: string; out Style: string): Boolean;
begin
  Style := ImCanonStyle(Name);
  if Style <> '' then
      Exit(True);
  Result := ImResolveTemplate(Name, Style);
end;

function ImResolveCardKind(const Name: string; out Style: string;
  out DefW, DefH: Integer; out DefTheme: string): Boolean;
var
  N: string;
  I, K: Integer;
begin
  Style := '';
  DefW := 0;
  DefH := 0;
  DefTheme := '';
  N := TemplateNorm(Name);
  if N <> '' then
    for I := 0 to TemplateCount - 1 do
      if TemplateNorm(Templates[I].Name) = N then
        begin
          { A template name wins over a same-named style (e.g. story-cover):
            it carries the recommended theme and preset size. }
          Style := Templates[I].Style;
          DefW := Templates[I].W;
          DefH := Templates[I].H;
          DefTheme := Templates[I].Theme;
          Exit(True);
        end;
  { exact style or alias }
  Style := ImCanonStyle(Name);
  if Style <> '' then
    begin
      K := StyleIndexOf(Style);
      if K >= 0 then
        begin
          DefW := Styles[K].DefW;
          DefH := Styles[K].DefH;
        end;
      Exit(True);
    end;
  Result := False;
end;

function ImStyleSampleField(const Style, Field, DataDir: string): string;
var
  F, L, D, Prefix: string;
begin
  F := LowerCase(Trim(Field));
  L := LowerCase(Trim(Style));
  D := StringReplace(DataDir, '\', '/', [rfReplaceAll]);
  if (D <> '') and (D[Length(D)] <> '/') then D := D + '/';

  { legacy defaults }
  if F = 'title' then Result := '在这里写标题'
  else if F = 'subtitle' then Result := '副标题 · 一句话说明'
  else if F = 'body' then Result := '第一行要点：文字与图形自由组合\n第二行要点：支持列表与自动换行'
  else if F = 'tag' then Result := 'Z.ImLang'
  else if F = 'author' then Result := 'Z-Studio'
  else if F = 'date' then Result := '2026-12-28'
  else if F = 'footer' then Result := 'zpascal.net'
  else if F = 'number' then Result := '69'
  else if F = 'quote' then Result := '用文字生成图片，让设计像写代码一样自由。'
  else if F = 'image' then Result := D + 'samples/photo1.jpg'
  else if F = 'image2' then Result := D + 'samples/photo2.jpg'
  else if F = 'avatar' then Result := D + 'samples/photo3.jpg'
  else if F = 'theme' then Result := 'ocean'
  else if F = 'out' then Result := Style + '_card.png'
  else Result := '';

  if L = '' then Exit;

  Prefix := '';
  if ImStartsWith(L, 'data-') then Prefix := 'data'
  else if ImStartsWith(L, 'hd-') then Prefix := 'hd'
  else if ImStartsWith(L, 'wide-') then Prefix := 'wide'
  else if ImStartsWith(L, 'story-') then Prefix := 'story'
  else if ImStartsWith(L, 'skin-') then Prefix := 'skin';

  if Prefix <> '' then
    begin
      if F = 'out' then
          Result := StringReplace(L, '-', '_', [rfReplaceAll]) + '_card.png';
      if Prefix = 'data' then
        begin
          Result := Result;
          if F = 'title' then Result := '季度经营数据看板'
          else if F = 'subtitle' then Result := '核心指标与趋势一览'
          else if F = 'tag' then Result := 'DATA REPORT'
          else if F = 'number' then Result := '1,280'
          else if F = 'author' then Result := 'Data Team'
          else if F = 'footer' then Result := 'Z.ImLang → zpascal.net'
          else if F = 'date' then Result := '2026-12-28';
        end
      else if Prefix = 'hd' then
        begin
          if F = 'title' then Result := '年度产品发布会'
          else if F = 'subtitle' then Result := 'Design · Build · Launch'
          else if F = 'tag' then Result := 'KEYNOTE 2026'
          else if F = 'number' then Result := '01'
          else if F = 'author' then Result := 'Z-Studio'
          else if F = 'footer' then Result := 'zpascal.net'
          else if F = 'quote' then Result := '真正好的设计，让复杂的事情看起来理所当然。'
          else if F = 'date' then Result := '2026.12.28';
        end
      else if Prefix = 'wide' then
        begin
          if F = 'title' then Result := '项目进展汇报'
          else if F = 'subtitle' then Result := '本周进展与下一步计划'
          else if F = 'tag' then Result := 'WEEKLY DECK'
          else if F = 'number' then Result := '01 / 08'
          else if F = 'author' then Result := 'Z-Studio Team'
          else if F = 'footer' then Result := 'Z.ImLang 720P Deck'
          else if F = 'quote' then Result := '把复杂留给自己，把简单交给用户。'
          else if F = 'date' then Result := '2026-12-28';
        end
      else if Prefix = 'story' then
        begin
          if F = 'title' then Result := '新品上线预告'
          else if F = 'subtitle' then Result := '12 月 28 日 · 敬请期待'
          else if F = 'tag' then Result := 'NEW DROP'
          else if F = 'number' then Result := '03'
          else if F = 'author' then Result := 'Z-Studio'
          else if F = 'footer' then Result := '向上滑动了解更多'
          else if F = 'quote' then Result := '你不需要很厉害才能开始，但你需要开始才会很厉害。'
          else if F = 'date' then Result := '2026.12.28';
        end
      else if Prefix = 'skin' then
        begin
          if F = 'title' then Result := '创意视觉海报'
          else if F = 'subtitle' then Result := '让每一张图都像一件作品'
          else if F = 'tag' then Result := 'VISUAL SKIN'
          else if F = 'number' then Result := '2026'
          else if F = 'author' then Result := 'Z.ImLang Studio'
          else if F = 'footer' then Result := 'zpascal.net'
          else if F = 'date' then Result := '2026.12.28';
        end;

      if F = 'body' then
        begin
          if L = 'data-dashboard' then
              Result := '月活用户|128.4K|+18.2%\n付费转化|6.8%|+1.4%\nARPU|¥86|+9.5%\n留存率|72%|+5.1%\nWeb 端|86\niOS 端|64\nAndroid 端|72\n桌面端|48'
          else if L = 'data-ranking' then
              Result := '星河引擎|98\n极光工作台|86\n云端笔记|74\n灵感画布|61\n代码工坊|53\n数据魔方|42'
          else if L = 'data-compare' then
              Result := '价格|¥199/月|¥299/月\n响应速度|120 ms|85 ms\n并发上限|1,000|10,000\n私有部署|可选|完整支持\n技术支持|工作日|7×24 小时'
          else if L = 'data-matrix' then
              Result := '功能|基础版|专业版|旗舰版\n无限画布|✓|✓|✓\n团队协作|—|✓|✓\n私有部署|—|—|✓\n专属客服|—|✓|✓\nAPI 配额|10K|100K|无限'
          else if L = 'data-metrics' then
              Result := '日活跃用户|86.2K|+12.4%\n平均响应|128 ms|-8.0%\n服务可用率|99.98%|+0.2%\n客户满意度|4.9/5|+0.3'
          else if L = 'data-progress' then
              Result := '需求评审|100%\n核心开发|86%\n联调测试|64%\n文档整理|45%\n发布准备|28%'
          else if L = 'data-timeline' then
              Result := '2026-Q1|立项与原型|完成需求评审与技术选型\n2026-Q2|核心版本|发布 1.0 并开放内测\n2026-Q3|生态扩展|插件市场与多语言支持\n2026-Q4|商业化|企业版发布与私有部署'
          else if L = 'data-report' then
              Result := 'Q1|42\nQ2|58\nQ3|71\nQ4|86\nQ5|94'
          else if L = 'data-scoreboard' then
              Result := '星河战队|3\n极光战队|2'
          else if L = 'data-pricing' then
              Result := '基础版|¥99|适合个人创作者\n专业版|¥299|适合成长型团队\n旗舰版|¥899|面向企业私有部署'
          else if L = 'hd-split' then
              Result := '全新渲染管线：速度提升 3 倍\n统一设计语言，跨平台一致体验\n插件化架构，按需扩展\n持续更新与社区支持'
          else if L = 'hd-product' then
              Result := '旗舰级材料与工艺\n全场景智能适配\n开箱即用，零学习成本\n两年质保与无忧售后'
          else if L = 'hd-feature' then
              Result := '01|极速生成|单张渲染不到一秒\n02|模板丰富|109 套样式随取随用\n03|跨平台字体|FontStudio 字体即存即用'
          else if L = 'wide-slide' then
              Result := '本季度目标与关键结果\n已完成 3 个核心里程碑\n下一步：生态与插件市场\n需要协调的资源与支持'
          else if L = 'wide-showcase' then
              Result := '高清大图渲染\n布局自由切换\n模板与主题持续扩充'
          else if L = 'wide-stats' then
              Result := '活跃用户|128K|+18%\n付费客户|2,400|+22%\n月收入|¥860K|+15%'
          else if L = 'wide-agenda' then
              Result := '开场与目标回顾\n核心数据与洞察\n方案设计与演示\n风险与资源协调\n下一步行动计划'
          else if L = 'wide-team' then
              Result := '10 年图形与编译器经验\n主导多个开源项目\n喜欢把复杂系统做简单'
          else if L = 'story-steps' then
              Result := '1|选择模板|从模板库挑选合适的版式\n2|替换内容|填写标题、文字与图片\n3|保存工程|字体自动随工程打包\n4|一键导出|生成 PNG 或 SVG'
          else if L = 'story-stats' then
              Result := '累计生成|128 万|+42%\n覆盖平台|6 个|+2\n用户评分|4.9|★★★★★'
          else if L = 'story-product' then
              Result := '1080x1920 竖屏原生排版\n一键切换主题与字体\n适合社媒、海报与电商详情'
          else if L = 'story-profile' then
              Result := '专注图形渲染与开发工具，喜欢用开源方式解决真实问题。'
          else if L = 'skin-neon' then
              Result := '双层霓虹发光边框\n高对比深色视觉\n适合科技与游戏主题'
          else if L = 'skin-glass' then
              Result := '磨砂玻璃质感面板\n支持任意背景图\n柔和光影与层次'
          else if L = 'skin-paper' then
              Result := '多层纸张叠放\n和纸胶带点缀\n手账与笔记氛围'
          else if L = 'skin-brutal' then
              Result := '粗野主义色块\n超大字重对比\n瑞士风格网格'
          else if L = 'skin-mesh' then
              Result := '流体渐变背景\n柔和光斑叠加\n适用封面与主视觉'
          else if L = 'skin-cinema' then
              Result := '电影宽幅上下黑边\n胶片感字幕排版\n适合剧照与台词卡';
        end;
    end;
end;