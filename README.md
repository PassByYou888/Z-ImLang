# Z-ImLang

> **开发哲学：以人为本，AI 辅助。** 老张的所有项目遵循同一原则：没有 AI，人依然能独立接手并继续开发。拿到仓库源码、文档与标准工程流程即可完全脱离 AI 继续演进；AI 只是加速器，不是接手项目的障碍。

**Z-ImLang 是一个纯 Object Pascal 的图片生成语言（Image Generation Language）**：在命令行或脚本里写一行行简单字符串，就能生成宣传卡片、卡包、海报、信息图和拼贴融合图。它构建在 Z 渲染栈（DrawEngine / MemoryRaster / Agg）之上，把重复的排版、配色、绘制工作封装成一套可编程的文本语言和多模块核心库，并附带面向人类的一体化图形工作台与面向 AI 客户端的原生 MCP 服务。

- 仓库：<https://gitee.com/passbyyou888/Z-ImLang> · <https://github.com/PassByYou888/Z-ImLang>
- 中文主文档：本文件；英文文档：[`README_en.md`](README_en.md)；机器可读摘要：[`llms.txt`](llms.txt)
- 语言参考：[`docs/LANGUAGE_REFERENCE.md`](docs/LANGUAGE_REFERENCE.md)；API 文档：[`docs/API.md`](docs/API.md)
- MCP 接口：[`docs/MCP_API.md`](docs/MCP_API.md)；产品设计与评审记录：[`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md)；Z-AgentHub 接入示例：[`integrations/z-agenthub/`](integrations/z-agenthub/)
- 许可：GPL-3.0-or-later（第三方组件见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) 与 [`LICENSES/`](LICENSES/)）

---

## 这是什么

Z-ImLang 是 Z 图形栈中的"程序制图 / 图片生成语言"分支。它要解决的问题是：宣传卡片、公众号配图、活动海报、产品卡、卡包经常需要大量换文案、换配色、换版式；手工排版慢，通用模板又不够灵活。Z-ImLang 把这些需求抽象成脚本语句：

- **一行语句生成成品卡片**：`card style=hero title="..." subtitle="..." theme=ocean out="hero.png"`
- **109 套内置卡片样式（文字 / 图文 / 叠图 / 数据 / 高清 / 竖屏 / 皮肤）**：经典 29 套 + v1.5 的 40 套 + v1.8 的 40 套（data-* 10、hd-* 8、wide-* 8、story-* 8、skin-* 6）；运行 `--list-styles` 查看完整清单
- **136 套内置调色板**：保留原 64 套，v1.12 新增 24 套高清/高级主题与 24 套普清/办公报告主题，v1.13 再新增 24 套行业主题（医疗、金融、教育、制造、农业、餐饮、物流、零售、政务、法律、能源、汽车等）；运行 `--list-palettes` 查看完整清单
- **2225 个场景模板（61 个精选场景 + 420 个行业模板 + 1744 个全尺寸样式预设）**：覆盖 70 个行业（医疗、金融、教育、制造、农业、餐饮、零售、物流等）以及数据看板、周报、排行榜、演示页、竖屏社媒、方图、OG 封面、皮肤海报等；每套样式自动提供普通多主题（classic / square）、高清多主题（720P / 1080P / 2K QHD 2560×1440 / 4K UHD 3840×2160）与竖屏（story）预设并绑定推荐主题；一行 `card template=ind-healthcare-slide ...` 或 `card template=tpl-hero-classic ...` 自动套用基样式、默认尺寸与推荐主题；运行 `--list-templates` 查看全部 2225 个模板，运行 `--list-industries` 查看 70 个行业及关键词
- **卡包批量生成**：`pack` + 多条 `item` 一次输出整套编号卡片，支持继承主题、作者、标签与尺寸
- **多图融合**：`fuse` 支持 6 种布局（grid / row / column / hero / mosaic / overlay），把多张已有图片或刚生成的卡片拼成一张图；overlay 支持混合模式与不透明度
- **底层图形原语**：canvas、rect / roundrect、ellipse / circle、line、polyline / polygon、star、image / photo、text、para、pill、vignette、noise、blur、stripes、grid、dots、rings、fade
- **图表语言原语（v1.14.0）**：`diagram` 流程图 / 结构图 / 架构图 / 逻辑流 / 业务流 / 经济循环 / 组织树 / 泳道图（12 种节点形状、正交与直连边、实线/虚线/点线、双向箭头、边标签、自动分层与回边绕行）；`blueprint` 建筑平面图（房间、墙体、门弧、窗、尺寸标注、网格与比例尺）；`kline` 股票 K 线图（OHLCV、成交量、MA5/10/20、价格与日期轴）；`chart` 统计图（折线 / 面积 / 柱状 / 堆叠柱 / 条形 / 饼图 / 环形 / 雷达 / 散点），全部支持主题、标题副标题与字体
- **脚本能力**：变量 `let / var / set`、`$name` / `${name|default}` 插值、`include` 复用片段、`theme` 切换默认配色、`echo` 输出、`end` 提前结束
- **图片合成**：`image` 命令支持 cover / contain / stretch、圆角、圆形头像、透明度、灰度、着色、焦点与 16 种混合模式
- **多格式导出**：`export` / `exportall` / `save` 支持 PNG、PNG24、WebP（无损/有损）、JPG、BMP（32/24 位）、GIF、TGA 共 9 种格式，可设置质量与 matte 底色
- **Alpha 透明通道**：`canvas ... bg=transparent` 与带 alpha 的颜色/图片/融合/卡片透明背景，面向游戏 UI、图标与贴纸素材
- **人类工作台（Z.ImLang Studio 1.14.0）**：基于 Z.DrawEngine 纯自绘的深色专业开发环境：案例库（35 个示例，含 10 个 v1.14 图表示例）、11 篇内置教程（含《图表语言》）、样式与模板双页库（109 套样式真实缩略图 + 2225 个模板预设滚动列表，8 类筛选含高清/竖屏全分辨率汇总，点击模板可填写字段后插入 `card template=...` 脚本）、60 关键字语法着色代码编辑器（覆盖 diagram / blueprint / kline / chart 等新语句）、带标尺/网格/透明棋盘格的实时预览、4 种布局与可独立拖出的预览窗、9 格式导出矩阵、质量滑杆与 HSV/Alpha 颜色选择器；集成 **Z-FontStudio** 字体库与一键生成入库，保存工程时自动把字体打包到 `<工程名>.fonts/`，工程跨平台自足；顶栏提供 **自动匹配 / SD 生图 / AI 编排** 弹窗：自动匹配可读取文件夹、单文件或内联文本，分析数据画像与所属行业后从 2225 个模板中给出 Top 3 候选，自动填槽并生成可搬移 `.ims` 脚本与预览图；一份脚本可在工作台、CLI、API 与 MCP 间复用
- **内嵌 MCP 协议（GUI 与 CLI 同体）**：工作台 `Z.ImLang.Workbench.exe` 正常启动时自动开放内置 Streamable HTTP MCP 服务（默认 `127.0.0.1:19892/mcp`，状态栏绿色 `MCP · 已开启` 可点击开关），同一个 exe 也可用 `--mcp`（stdio）或 `--mcp-http` 直接作为 MCP 服务运行；独立命令行服务 `imlang-mcp.exe` 提供 16 个结构化工具（含 `imlang_auto_compose`、`imlang_list_industries`、`imlang_sd_status`、`imlang_sd_generate`、`imlang_ai_compose`）、9 种导出格式与 Alpha 透明
- **随装 Z-AgentHub 智能体闭环**：安装包把 Z-AgentHub 运行时（`agenthub\`）与便携 Python（`tools\python\`）一起打包，安装时自动生成指向 `imlang-mcp.exe --stdio` 的配置；用户在 Z-AgentHub 里提出宣传卡片等需求，智能体编写 Z.ImLang 代码并通过 MCP 渲染出图片，全流程离线可用（模型后端可由用户自选）

---

## Z.ImLang 1.14.0 新特性（图表语言：结构图 / 流程图 / 建筑平面图 / K 线图 / 统计图）

- **`diagram` 关系与流程原语**：`node` 支持 12 种形状（box / round / pill / diamond / hex / cylinder / ellipse / circle / parallelogram / document / subroutine / terminator），`edge` 支持直连 / 正交、solid / dashed / dotted、单双向箭头、边标签与节点/边级字体；`type=flow|flowchart|structure|architecture|logic|business|economic|org|tree` 决定配色与布局风格；自动分层布局采用 DFS 回边安全拓扑，环路与反馈边（如流程图 `fail -> start`、经济循环图）自动从左右侧边通道折线绕行并标注，LR 超宽自动切 TB；`lane` 泳道按行分带。
- **`blueprint` 建筑平面图**：`room` / `wall` / `door` / `window` / `dim` / `dimension` / `text` / `note`，支持网格、墙体厚度、门窗与四分之一圆弧开启线、尺寸标注和比例尺；面积单位 m²/㎡ 自动回退为「平米」避免缺字。
- **`kline` 股票 K 线图**：`data="date,open,high,low,close[,volume];..."` 或 `datafile=`，绘制蜡烛、影线、成交量柱、MA5/10/20 均线、价格轴、日期轴、最新价标签，红涨绿跌，支持 dark / paper 主题。
- **`chart` 统计图表**：`type=line|area|bar|stacked|hbar|pie|donut|radar|scatter` 以及 `linechart` / `barchart` / `piechart` / `areachart` / `radarchart` 简写；多系列 `series="营收:120,165,198|利润:24,38,52"`，支持 labels、自定义颜色、主题、标题副标题；散点图用 `;` 分隔点。
- **解析器增强**：支持缩进续行（下一行以 `key=value` 开头自动并入上一语句，适合 kline 的 `data=`、`ma=` 与长 series）；修复逗号分隔参数在 `ReadBare` 处不前进导致的死循环。
- **Studio 1.14.0 / 示例 / 文档**：Studio 关键字高亮扩至 60 个；案例库 35 个（新增 26–35 图表示例），教程 11 篇（新增 `11_图表语言.txt`）；语言参考新增 §19 图表语法，`--cheatsheet`、`--ref` 与 MCP `imlang_language_reference` 同步。
- **MCP 同步**：`imlang_render` 工具描述补充 diagram / blueprint / kline / chart 与续行；`imlang_capabilities.scene_primitives` 新增 `diagram/node/edge/lane/blueprint/room/wall/door/window/kline/chart`；服务与语言版本 `1.14.0`，工具数保持 16。
- **测试与验证**：8 个 Lazarus 工程重编为 `1.14.0.0 / 1.14.0`；CLI 渲染官方示例 26–35 生成 10 张视觉验收样张（流程图、架构图、泳道图、组织图、经济循环、建筑平面、K 线、基础/高级/堆叠统计图），样张见文末图库；`tests/test_templates.lpr`、`tests/test_automatch.lpr`、`scripts/test-mcp.ps1` 回归通过。
- **发布产物**：`release/Z.ImLang-Workbench-Setup-1.14.0.exe`（44,220,796 字节，SHA-256 `4ED3E187B6FE05E53D0A32AEAC8E5798C1EFA0BE1673D0D0A75618B9FF10E677`；含 Studio 1.14.0、CLI、MCP 16 工具、109 样式缩略图、2225 模板预设、136 主题、70 行业关键词库、35 示例、11 教程与全部图表示例）；安装版端到端测试 `scripts/test-installed-flow.py` 27 项全部通过（PASS=27 FAIL=0）。

## Z.ImLang 1.13.0 新特性（各行各业内置：70 行业 / 420 行业模板 / 2225 模板 / 136 主题）

- **70 个行业关键词库与行业识别**：新增 `Z.ImLang.Industries.pas`，覆盖医疗健康、金融证券、教育、制造、农业、餐饮、零售、物流、政务、法律、房地产、建筑、能源、环保、化工、汽车、航空、旅游、酒店、文化传媒、游戏、电商、SaaS、AI、安防、人力资源、财务、保险、通信、电力、水利、矿业、冶金、纺织、食品、医药、烟草、军工、船舶、铁路、港口、物流仓储、供应链、市场营销、广告、设计、摄影、影视、音乐、出版、科研、检测、气象、海洋、林业、畜牧、渔业、园艺、体育、健身、美容、母婴、养老、宠物、婚庆、会展、招聘、培训、咨询等 70 个行业，每个行业带有中英文关键词别名与 3 套推荐主题。
- **420 个行业模板**：`scripts/industry_pack.py` 为每个行业生成 6 个内容安全版式模板（`ind-<code>-report|slide|square|story|2k|poster`），全部登记进统一模板注册表（2225 个模板 = 61 个精选 + 420 个行业 + 1744 个全尺寸样式预设），模板名称全部唯一。
- **24 套行业主题，主题总数达到 136 套**：按行业配色语义新增医疗、金融、教育、制造、农业、餐饮、物流、零售、政务、法律、能源、汽车等 24 套行业主题，内置调色板由 112 套扩充到 136 套；`--list-palettes` 可查看完整清单。
- **自动匹配增加行业识别**：`Z.ImLang.AutoMatch` 分析输入文本、数据与文件名，先识别行业并把行业加分累计到独立分值；只有行业评分 `Score >= 20` 且不是跨行业通用的 `data` 时才优先命中 `ind-*` 行业模板，单个泛化关键词不会误抢 KPI/看板模板，2K/4K 仍以显式意图为准。`imlang_auto_compose` 新增返回 `industry_line` 与 `industries[]`（code / name / score / matched）。
- **内容安全行业版式**：行业模板统一使用 dashboard / wide-slide / hd-feature / story-steps / data-report / checklist 六类内容安全版式；`data-dashboard`、`data-report`、`hd-feature`、`story-steps` 会按实际行数与指标兜底，纯文本或没有图片的数据也不会出现空白占位图或 `Channel N` 英文占位。
- **CLI / MCP / Studio 同步**：CLI 新增 `--list-industries`；MCP 新增第 16 个工具 `imlang_list_industries`（返回 70 个行业的 `code` / `name` / `keywords`）；Studio 1.13.0 模板页显示 2225 个模板，自动匹配弹窗展示识别到的行业、关键词与行业模板候选，并新增无头状态 `--ui-state=autoindustry`。
- **测试与验证**：`tests/test_templates.lpr`（2225 模板 / 136 色板）、`tests/test_automatch.lpr`（2225 模板 / 70 行业 / 7 个行业自动匹配用例）通过；`scripts/test-mcp.ps1` 49 项、安装版端到端 `scripts/test-installed-flow.py` 27 项全部通过；8 个 Lazarus 工程重编为 `1.13.0.0 / 1.13.0`。
- **发布产物**：`release/Z.ImLang-Workbench-Setup-1.13.0.exe`（44,148,451 字节，SHA-256 `7B2AEF397DE0B089486110F05F4891BC6754D84EEE44595618423893EECF172D`；包含 Studio 1.13.0、CLI、MCP 16 工具、109 张样式缩略图、2225 个模板预设（含 420 个行业模板）、136 套主题、70 行业关键词库及全部示例/文档）。
- **文档**：完整 70 行业与 420 个行业模板清单见 [`docs/INDUSTRIES.md`](docs/INDUSTRIES.md)。

---

## Z.ImLang 1.12.0 新特性（1805 模板 / 112 主题：高清、普清、竖屏全面扩充）

- **模板库从 582 扩容到 1805 个**：保留 61 个精选场景模板，`scripts/gen_template_registry.py` 为全部 109 套样式生成 1744 个全尺寸预设；每套样式覆盖普通多主题（classic / square）、高清多主题（720P / 1080P / 2K QHD 2560×1440 / 4K UHD 3840×2160）与竖屏（story 1080×1920），按分类主题游标轮换保证新老主题均匀落位，模板名称 1805 个全部唯一。
- **色板/主题从 64 扩充到 112 套**：新增 24 套高清/高级主题（`hdr`、`imax`、`quantum`、`titan`、`chrome`、`cinematic`、`neonwave`、`abyss`、`polar` 等）与 24 套普清/办公报告主题（`agentblue`、`agentmint`、`agentamber`、`report`、`brief`、`ledger`、`canvas`、`snow`、`linen`、`meadow` 等）；模板共使用 75 个不同主题，其余可由用户在脚本/Studio 中手动指定。
- **自动匹配升级**：`Z.ImLang.AutoMatch` 在 1805 个模板上评分，新增 2K/4K 意图加分（`2k/1440/qhd/2.5k`、`4k/2160/uhd/超清`），普通 `1080` 意图仍优先 1080P。
- **Studio 1.12.0 高清/竖屏模板筛选**：模板页「高清」筛选包含所有 `hd`/`wide` 类样式与所有 ≥1280×720 的横屏模板（含 2K/4K），「竖屏」包含 `story` 类与所有 `H > W` 模板；新增无头状态 `--ui-state=templatehd`、`--ui-state=templatestory`。
- **测试**：`tests/test_templates.lpr` 19 项、`tests/test_automatch.lpr` 15 项、`scripts/test-mcp.ps1` 46 项全部通过；8 个 Lazarus 工程重编为 `1.12.0.0 / 1.12.0`；`--list-templates` 实测输出 1805 行。
- **发布产物**：`release/Z.ImLang-Workbench-Setup-1.12.0.exe`（44,090,258 字节，SHA-256 `2EC0A869E976F798A51FDE64F9E59514A2D1CB359DE56198F9D01A81508B095B`；包含 Studio 工作台、CLI、MCP、109 样式缩略图、1805 模板预设、112 主题及全部示例/文档）。

## Z.ImLang 1.11.0 新特性（模板库扩充到 582 个：61 个精选场景 + 521 个全尺寸样式预设）

- **模板库从 61 扩充到 582 个**：保留原有 61 个手工策划场景模板（`tpl-*` 之外的数据/高清/竖屏/皮肤场景），并由 `scripts/gen_template_registry.py` 遍历全部 109 套样式，按经典 / 1080P / 720P / 方图 / 竖屏档位生成 521 个全尺寸预设（自动跳过与样式默认尺寸重复的档位），每套预设绑定基样式、默认宽高、推荐主题和中文场景说明；582 个模板名称唯一、覆盖全部 109 套样式与 25 个主题。
- **模板生成器可重复运行**：`src/Z.ImLang.Catalog.Registry.Curated.inc` 保存 61 条精选模板，`scripts/gen_template_registry.py` 从 `src/Z.ImLang.Catalog.pas` 解析样式、分类、默认尺寸与中文标签，按分类轮换色板并输出 `src/Z.ImLang.Catalog.Registry.inc`，后续增删样式可一键重建模板注册表。
- **自动匹配适配大目录**：`Z.ImLang.AutoMatch` 为 582 个模板补充人物/团队/简历、价格/促销、金句/引语、清单/步骤/时间线、代码/终端、公告/更新、摄影图文、叠图/拼贴等通用关键词加分；候选排序加入按基样式去重，Top 3 不再被同一样式的多个尺寸预设占满。
- **Studio 1.11.0 样式与模板双页库**：左侧库面板改为「样式 109 / 模板 582」切换；模板页支持 8 类筛选、滚动浏览全部 582 个预设（显示名称、场景、基样式、尺寸与推荐主题），点击模板打开「模板参数」弹窗，填写字段后一键生成 `card template=...` 并渲染；自动匹配弹窗与状态文案改为动态显示当前模板总数。
- **预设渲染修复与样张验证**：修复 `ImgFx` 滤镜基值错误导致摄影类模板照片被压成灰阶的问题，并修复 `hero` 模板标签胶囊 `out` 参数别名与长标题/右上角数字重叠、`collage` 标题压住图片的版式问题；6 个新模板预设（hero、photo-left、collage-square、data-dashboard、story-cover、skin-cinema）实拍渲染通过。
- **测试与版本**：`tests/test_automatch.lpr` 15 项、`tests/test_templates.lpr` 16 项、`scripts/test-mcp.ps1` 46 项全部通过；8 个 Lazarus 工程重编为 `1.11.0.0 / 1.11.0`，`--list-templates` 实测输出 582 行。
- **发布产物**：`release/Z.ImLang-Workbench-Setup-1.11.0.exe`（44,007,502 字节，SHA-256 `D9CF6976C4CFC8B57536AAA4F62EE9B2ACB8EB32812777F28C985F5218768464`）；安装版端到端测试 `scripts/test-installed-flow.py` 27 项全部通过（含 `imlang_list_templates returns 582 templates`）。

---

## Z.ImLang 1.10.0 新特性（自动匹配模式：数据 → 模板 → 脚本 → 预览）

- **自动匹配核心（`src/Z.ImLang.AutoMatch.pas`）**：输入数据文件夹、单个文件、内联文本、图片、Markdown / TXT / CSV / TSV / JSON，自动递归扫描并分析数据画像（标题、副标题、标签、正文、列表、指标、表格、图片数量与类型），按全部 1805 个模板逐项打分（v1.10 初版为 61 个），返回 Top 3 候选与中文匹配理由。
- **智能填槽与可搬移工程**：根据模板族（`data-*` / `story-*` / `wide-*` / `compact-*` / 皮肤海报 / Full HD 展示）自动拼装 `title / body / number / image / avatar` 等字段；选中的图片按封面优先、头像/图标降权排序后复制到 `<脚本名>.assets/`，脚本内使用相对路径，整个目录可直接拷走运行。
- **CLI 自动匹配**：`imlang-cli --auto <路径> [--auto-text "<文本>"] [--intent "<意图>"] [--top N] [--name <基点名>] [--no-render]`，输出画像摘要、Top 候选清单、选中的模板、生成的 `.ims` 脚本与渲染结果。
- **MCP 第 15 个工具 `imlang_auto_compose`**：支持 `data_path` / `text` / `intent` / `top` / `theme` / `output_file` / `script_file` / `render`，返回 `profile`、`candidates[]`、`selected`、`script_file`、`image_file` 等结构化字段，智能体可直接把收集到的一批资料丢给工具完成组图。
- **Studio 1.10.0「自动匹配」弹窗**：顶栏新增「自动匹配」按钮；可选目录、选文件或粘贴文本，填写意图关键词，一键得到画像摘要、Top 3 候选（含得分、尺寸与中文理由）；点击「插入脚本并渲染」把生成脚本写入编辑器并立即预览。支持 `--ui-state=auto` / `autorun` / `autoinsert` 无头状态用于截图与回归。
- **实测与回归**：`tests/test_automatch.lpr` 15 项、`tests/test_templates.lpr` 16 项、`scripts/test-mcp.ps1` 46 项全部通过（含 `imlang_auto_compose`）；CLI 冒烟覆盖 KPI 看板、产品主视觉、多图画廊、价格套餐、竖屏封面 5 类场景，均自动命中预期模板并生成 `.ims`、`.png` 与 `.assets`；Studio 实机截图见文末。
- **发布产物**：`release/Z.ImLang-Workbench-Setup-1.10.0.exe`（43,972,564 字节，SHA-256 `5A322C628D67F07BB6226FDB6E6E046B2DE704C8C6461009090ECB54A3000057`）；Windows 安装版端到端 `scripts/test-installed-flow.py` 27 项全部通过（含 CLI、GUI、内置 MCP、随装 Z-AgentHub 智能体闭环）。

---

## Z.ImLang 1.9.0 新特性（与 zSD Studio / LLM 相生相融）

- **接入 zSD Studio（stable-diffusion.cpp）**：新增语言语句 `sd_image` / `ai_image`，在本地 HTTP API（默认 `http://127.0.0.1:8795`，`Z_SD_API_URL` 可覆盖）提交扩散生图任务并等待下载；`draw=true`（默认）时把生成图直接铺到当前 ImLang 画布（支持 `x/y/w/h`、`radius`、`circle`、`opacity`、`fit=cover/contain/stretch`、`blend`、`gray`），再叠加 `text` / `hud` / `shape` / `image` 等矢量排版；`draw=false` 时只输出原图并把绝对路径写入 `$sd_file`。
- **接入大语言模型（OpenAI 兼容）**：新增 `llm` / `ai_text`（文本补全写入 `$ai`）与 `llm_script` / `ai_script`（自然语言直接生成并执行 ImLang 脚本）；自动探测 `Z_IMLANG_LLM_URL` 或本机 `1234 / 18080 / 19100 / 8080` 端口的 `/v1/models`，依次尝试 LM Studio、Z-AgentHub 附带推理后端、Relay；系统提示内置 ImLang 语法、109 样式、112 色板、1805 模板与 `sd_image` 用法。
- **CLI 协作入口**：`_337_ImLangCLI --sd-status`、`--llm-status` 查看服务状态；`--ai "<自然语言需求>" [--theme]` 一步完成 LLM 编排 → 写脚本 → 渲染出图（Windows 命令行 UTF-8 参数已修复）。
- **MCP 14 工具**：新增 `imlang_sd_status`（zSD 健康检查）、`imlang_sd_generate`（扩散生图返回文件与耗时）、`imlang_ai_compose`（自然语言 → 脚本 → 可选渲染）；`imlang_capabilities` 增加 `sd_api` / `llm_api` / `ai_chain`；`imlang_render` 脚本可直接使用 `sd_image` / `llm` / `llm_script`，支持“多图 + 文字 + 连接线 + HUD + 混排字体”的智能体组图链路。
- **Studio 1.9.0**：顶栏新增「SD 生图」「AI 编排」按钮；「SD 生图」输入画面描述后插入 `sd_image` 语句并调用 zSD 出图；「AI 编排」把自然语言交给 LLM 生成完整 ImLang 脚本写入编辑器并立即渲染；弹窗实时显示 zSD / LLM 在线状态。
- **安装器与 Z-AgentHub 协作**：安装包继续携带 Z-AgentHub、便携 Python 与 `tools\zfontstudio-cli.exe`（本轮随带 Z-FontStudio 1.1.0 CLI）；`agenthub\workspace\Z-AGENTHUB.md` 更新为 14 工具与 zSD/LLM 协同流程，模板透传 `Z_SD_API_URL` / `Z_IMLANG_LLM_URL` / `Z_IMLANG_LLM_MODEL`。
- **实测**：在一台带 CUDA 的 Windows 机器上用 `zSDStudio.exe --api-only --backend=cuda --workers=1 --api-port 8795`（`ZSDCPP_MODELS` 指向模型库）完成 `sd_image` 出图（sd-turbo 512×512）、扩散背景 + HUD/文字合成（960×540），并通过本机 OpenAI 兼容服务（`qwen3-vl-4b-instruct`）跑通 `--ai` 自然语言编排；`scripts/test-mcp.ps1` 45 项、安装版 `scripts/test-installed-flow.py` 27 项全部通过。
- **版本与安装包**：全部 8 个程序重编为 `1.9.0.0 / 1.9.0`；安装包 `release/Z.ImLang-Workbench-Setup-1.9.0.exe`（43,934,717 B，SHA-256 `1F474B9CFEBBC9CD0087D65729E30DB7DE42AE64F292208EDFD8E140DA53AE4E`）。

---

## Z.ImLang 1.8.0 新特性（模板库大扩充：109 样式 / 64 色板 / 61 场景模板）

- **面向“不会写脚本、主要靠模板”的用户与智能体**：新增 61 个场景模板（`card template=NAME`），每个模板绑定基样式、默认宽高与推荐色板，用户/智能体只要填标题、正文、图片等字段即可出图。
- **新增 40 套样式**：`data-*` 10 套（dashboard / ranking / compare / matrix / metrics / progress / timeline / report / scoreboard / pricing）、`hd-*` 8 套（1920×1080 keynote / gallery / split / product / event / quote / feature / cta）、`wide-*` 8 套（1280×720 slide / showcase / stats / agenda / compare / quote / team / poster）、`story-*` 8 套（1080×1920 竖屏 cover / quote / steps / stats / product / profile / countdown / gallery）、`skin-*` 6 套（neon / glass / paper / brutal / mesh / cinema）。
- **高清/低清/竖屏模板成组提供**：1920×1080（22 个）、1280×720（9 个）、1080×1920（10 个）、1080×1080（2 个）、1200×630（1 个）、800×450/640×360/640×640/720×1280 低清（6 个），覆盖数据周报、排行榜、对比表、功能矩阵、路线图、产品发布、活动主视觉、直播封面、课程/播客、商品卡等日常展示场景。
- **新增 18 套色板（共 64 套）**：matcha、terracotta、cobalt、burgundy、seafoam、mustard、lilac、mocha、emerald、tangerine、pearl、graphite、electric、festival、vapor、paperink、nordic、blush。
- **引擎 / CLI / MCP / Studio 全链路同步**：`card template=` 自动解析尺寸与主题；CLI 新增 `--list-templates`、`--list-styles` 输出分类与默认尺寸；MCP 新增 `imlang_list_templates`（工具数 11），`imlang_capabilities` 带 `templates/template_count/style_count`；Studio 样式库支持 8 个分类筛选、109 张真实缩略图，样式表单默认值与尺寸跟随新样式，示例库增加到 25 个（含 4 个模板示例）。
- **版本与安装包**：全部 8 个程序重编为 `1.8.0.0 / 1.8.0`，安装包继续随带 Z-AgentHub、便携 Python 与 `tools\zfontstudio-cli.exe`；`scripts/test-mcp.ps1` 45 项、模板单元测试 `tests/test_templates.lpr` 15 项、安装版端到端测试 `scripts/test-installed-flow.py` 27 项。

---

## Z.ImLang 1.7.0 新特性（Z-FontStudio 字体体系与工程字体打包）

- **字体体系接入 Z-FontStudio**：ImLang 运行时继续只读取 `.zFont` 并光栅化，字体生成与入库统一交给独立开源项目 [Z-FontStudio](https://github.com/PassByYou888/Z-FontStudio)；安装包随带 `tools\zfontstudio-cli.exe`（1.0.0），开发版通过环境变量 `Z_FONTSTUDIO_CLI` 或相邻 `Z-FontStudio` 仓库相对目录定位。
- **Studio 字体库双页 UI**：顶栏「字体」弹窗左页「字库」列出用户字库（`data\fonts`）与内置字库（`fonts`、`data\fonts`）中的 `.zFont`，显示元数据，支持别名 `title / body / mono / studio` 一键「应用到脚本」；右页「生成字体」枚举 Windows 系统字体，提供 6 个预设（`core-sharp-36` / `core-sharp-28` / `core-bold-48` / `core-italic-32` / `sample-ascii-28` / `classic-gbk-32`），点击「用 Z-FontStudio 生成并入库」调用 `zfontstudio-cli.exe` 生成并自动刷新字库。
- **工程字体随存打包（`Z.ImLang.ProjectFonts.pas`）**：保存工程时把脚本实际引用的字体复制到工程旁 `<工程名>.fonts/`，文件名采用 ASCII 安全 stem（非 ASCII 码元转 `U<hex4>`）；同名不同内容自动追加 `_2`、`_3`，同内容复用不重复复制；脚本中的 `font file=` 改写为相对路径，缺失字体保留原行并在保存结果中报告；生成的工程目录可整体拷贝到任意平台用 CLI / MCP 直接渲染。
- **CLI 与工作台联动**：工作台新增 `--open FILE.ims` 直接打开所需工程；CLI 继续支持 `--font-dir` / `--fonts` 候选目录；MCP `imlang_capabilities.font_system` 与 `font_dir` 描述统一改为 Z-FontStudio `.zFont` 口径。
- **版本与安装包**：全部 8 个演示重编为 `1.7.0.0 / 1.7.0`（v1.8.0 已升到 `1.8.0.0 / 1.8.0`），安装包随带 Z-AgentHub、便携 Python 与 `tools\zfontstudio-cli.exe`；`scripts/test-mcp.ps1` 42 项、工程字体单元测试 17 项、安装版检查 25 项。

---

## Z.ImLang 1.6.1 / 1.6.0 历史特性

- **1.6.1 字体弹窗修复（历史）**：当时 Studio 字体弹窗调用 Z-FontBuilder 1.1.2；中文系统字体名（如「微软雅黑」）改由 ASCII 安全文件名落盘（`U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`），原始字体族名保留在 `FontInfo`；同时修复外部 CLI 的 Windows UTF-8 参数与 MCP stdio 编码。v1.7.0 起字体构建体系已切换为 Z-FontStudio。
- **候选字体目录与多字体混排**：脚本用 `font dir="fonts"` 登记候选目录，目录内放 Z-FontStudio 生成的 `.zFont`，再用 `font name="Tahoma" as="title"` 按字体族/别名查找并激活，或用 `font file="x.zFont" as="body"` 直接加载；`text/para/pill/card/pack` 均支持 `font="别名"` 多字体混排。
- **调色板 15 → 46 套**：新增 aurora、synthwave、ember、glacier、volcano、midnightblue、nebula、coffee、steel、toxic、hologram、solar、blueprint、arcade、dusk、dawn、ivory、obsidian、neonlime 等 31 套主题，`canvas theme=`、卡片/卡包主题均可直接使用。
- **MCP 复合制图原语**：新增 `arrow|connector`（直线/弯曲/虚线/双端箭头/标签胶囊）、`callout|bubble`（带引线箭头的旁注卡片）、`hud|overlay`（四角括号/面板/扫描线/网格/准星/标题与副标题），用于把多张图、旁注文字、连接线、HUD 和多字体串成一张复杂场景；`imlang_capabilities` 新增 `scene_primitives`、`palette_count`、`font_system` 字段，`imlang_render` 新增 `font_dir` / `font_file`，`imlang_render_card` / `imlang_render_pack` 新增 `font`。
- **CLI / Studio / 示例同步**：CLI 新增 `--font-dir <dir>` / `--fonts <dir>`；Workbench 内嵌 21 个示例与 10 篇教程（含「20 系统字库」「21 复合场景_MCP」）；运行 `scripts/test-mcp.ps1` 42 项全部通过。

---

## Z.ImLang 1.5.0 特性回顾

- **样式库扩充到 69 套**：在原有 29 套基础上新增 14 套纯文字版式（editorial / manifesto / spotlight / type-wall / metric / agenda / testimonial / coupon / announce / gradient-quote / mono / sticker / summary / timeline）、16 套图文版式（photo-hero / photo-center / photo-top / photo-left / photo-right / photo-story / photo-card / photo-frame / photo-tint / photo-band / photo-split / photo-trio / photo-poster / photo-overlay / photo-badge / photo-banner）与 10 套叠图版式（stack / layers / duo / pop / window / mirror / cutout / prism / collage / filmstrip）；Studio 支持按 全部 / 文字 / 图文 / 叠图 筛选，点击样式填写字段表单后再生成可编辑脚本。
- **图片滤镜与混合**：`image` 新增 brightness / contrast / saturation / hue / invert / sepia / duotone / vignette / grain / blur / sharpen / pixelate / flip 等 13 类滤镜，混合模式扩充到 16 种（normal / multiply / screen / overlay / softlight / hardlight / add / darken / lighten / difference / exclusion / colorburn / colordodge / hue / saturation / color / luminosity）。
- **文字特效**：`text` / `para` 支持 16 方向描边 `stroke` + `strokecolor`、双层发光 `glow` + `glowcolor`、阴影 `shadow`、字间距 `spacing`、大写 `uppercase`。
- **系统字体 → `.zFont` 字库 → 引擎光栅化**：新增 `_345_ImLangFontBuilder.exe`（v1.5 历史实现；后续外置为独立字体项目，现统一为 Z-FontStudio），脚本用 `font file="x.zFont"` 加载；Studio 顶栏「字体」弹窗已改为调用外部 `zfontstudio-cli.exe`。
- **Z.ImLang Studio 1.5**：新增 4 种布局（标准布局 / 宽预览 / 上下分栏 / 专注预览）、可拖拽分栏线、窗口缩放自适应、独立预览窗口（顶栏「独立预览」，可拖到第二显示器，轮询实时更新、Esc 关闭）；新增「效果」面板一键插入 10 个特效/滤镜脚本；样式表单弹窗可逐字段填写并生成脚本；集成系统字体弹窗；保存/打开、9 格式导出与透明通道流程保留。
- **MCP 同步**：`imlang_render` 直接支持脚本内 `font`、滤镜、文字特效与全部 69 套样式；`imlang_render_card` 新增 `font_file` 与 `image2` 字段。

---
## 快速开始

使用编译好的 CLI（Lazarus / FPC 控制台程序）：

```powershell
REM 一行语句直接生成卡片
_337_ImLangCLI.exe -e "card style=hero theme=ocean title=\"Hello Z.ImLang\" subtitle=\"One line, one card\" out=\"hello.png\""

REM 执行脚本文件，输出到指定目录
_337_ImLangCLI.exe -f demos\examples\hello_card.ims -d out

REM 查看内置速查表、语言参考、样式与色板
_337_ImLangCLI.exe --cheatsheet
_337_ImLangCLI.exe --ref
_337_ImLangCLI.exe --list-styles
_337_ImLangCLI.exe --list-palettes
```

脚本文件示例（[`demos/examples/card_pack.ims`](demos/examples/card_pack.ims)）：

```text
pack dir="pack" theme=dark prefix=pack_ author="Z-Studio" w=1200 h=630
item style=hero title="Card pack" subtitle="Four cards, four styles" tag="PACK" footer="zpascal.net"
item style=blog title="Card pack" subtitle="Generated by a pack block" tag="BLOG" footer="zpascal.net"
item style=stat title="Card pack" number="4" subtitle="cards in this pack" footer="zpascal.net"
item style=quote title="Card pack" subtitle="One recipe, many styles" author="Z-Studio" footer="zpascal.net"
endpack
```

多图融合示例（[`demos/examples/fusion_lab.ims`](demos/examples/fusion_lab.ims)）：

```text
card style=blog title="Fusion source A" out="src_a.png"
card style=terminal title="Fusion source B" out="src_b.png"
card style=stat theme=sunset number="3" out="src_c.png"
fuse images="src_a.png,src_b.png,src_c.png" out="fusion_hero.png" w=1200 h=630 layout=hero gap=16 radius=18
```

---

## 原生 MCP 服务

`imlang-mcp` 把同一套语言引擎直接暴露给支持 MCP（Model Context Protocol）的 AI 客户端，定位是“让 AI 通过结构化工具调用 Z.ImLang 制图”，不依赖 Python/Node/浏览器。

```powershell
REM 方式一：stdio（由 MCP 客户端作为子进程启动）
imlang-mcp.exe --stdio --workspace .\imlang_out

REM 方式二：Streamable HTTP（默认 127.0.0.1:19892/mcp）
imlang-mcp.exe --http 127.0.0.1:19892 --http-path /mcp --token mcp-demo-token --workspace .\imlang_out
```

16 个工具：`imlang_capabilities`、`imlang_render`、`imlang_render_card`、`imlang_render_pack`、`imlang_fuse_images`、`imlang_list_styles`、`imlang_list_templates`、`imlang_list_palettes`、`imlang_list_industries`、`imlang_list_examples`、`imlang_get_example`、`imlang_language_reference`、`imlang_auto_compose`、`imlang_sd_status`、`imlang_sd_generate`、`imlang_ai_compose`；内嵌 7 个可运行示例，协议版本 `2025-06-18`，支持 Bearer token 鉴权与 `/health` 健康检查。

- 完整接口与调用示例：[`docs/MCP_API.md`](docs/MCP_API.md)
- 产品设计、评审与实测证据：[`docs/MCP_PRODUCT_DESIGN.md`](docs/MCP_PRODUCT_DESIGN.md)
- Z-AgentHub 接入配置：[`integrations/z-agenthub/`](integrations/z-agenthub/)
- 端到端测试脚本：[`scripts/test-mcp.ps1`](scripts/test-mcp.ps1)（启动真实 HTTP/stdio 与 Z-AgentHub 进程，Windows 实测 49 项全部通过）

```powershell
powershell -ExecutionPolicy Bypass -File scripts\test-mcp.ps1 -AgentHubDir <Z-AgentHub 路径>
```

---

## 模块矩阵

- `src/Z.ImLang.Types.pas`：颜色、矩形、断点、诊断、选项、结果等基础类型。
- `src/Z.ImLang.Syntax.pas`：词法、语句、参数表（位置参数与 key=value）、引号与转义、变量插值。
- `src/Z.ImLang.Surface.pas`：表面绘制层，封装 Agg / Raster，提供形状、图片、渐变、混合、滤镜、文字与面板绘制原语。
- `src/Z.ImLang.Catalog.pas`：109 套卡片样式模板、2225 个场景模板（61 个精选场景 + 420 个行业模板 + 1744 个全尺寸样式预设，含 2K/4K 高清档位）与 136 套调色板注册表（`Catalog.Data/HD/Wide/Story/Skin/Registry/Industry/ExtraCommon.inc`）。
- `src/Z.ImLang.Industries.pas` / `src/Z.ImLang.Industries.Data.inc`：70 个行业的中英文关键词库、行业识别/评分与行业目录文本（`ImDetectIndustries` / `ImIndustryLine` / `ImIndustryCatalogText`）。
- `src/Z.ImLang.Export.pas`：统一多格式导出层（PNG / PNG24 / WebP 无损与有损 / JPG / BMP32 / BMP24 / GIF / TGA），内置纯 Pascal 的 GIF 与 TGA 编码器，负责透明保留与 matte 合成。
- `src/Z.ImLang.Graphs.pas`：图表渲染与布局单元（v1.14.0），实现 `diagram`（节点/边/泳道/分层与回边绕行）、`blueprint`（房间/墙体/门窗/尺寸）、`kline`（K 线/成交量/均线）与 `chart`（9 种统计图）。
- `src/Z.ImLang.Engine.pas`：解释器，执行 canvas / 图形 / 图片 / 卡片 / 卡包 / 融合 / 图表 / 变量 / include / export / exportall 语句。
- `src/Z.ImLang.pas`：门面单元，提供 `ImRunText`、`ImRunScriptFile`、`ImLanguageReference`、`ImCheatSheet`、`ImStyleListText`、`ImPaletteListText`、`ZImLangVersion`。
- `src/Z.ImLang.ProjectFonts.pas`：工程字体打包单元，解析脚本 `font file=` 指令、安全命名、复制到 `<工程名>.fonts/`、重名去重与相对路径改写（`ImPackageProjectFonts` 等）。
- `src/Z.ImLang.MCP.pas`：原生 MCP 服务单元，`TImMCPCore`（JSON-RPC 分发 + 16 工具 + 7 内嵌示例）与 `TImMCPHttpServer`（跨平台 socket、`/health`、`/mcp`、Bearer 鉴权）。
- 其余 `src/` 与 `dep/`：Z 渲染栈依赖闭包（DrawEngine、MemoryRaster、Agg、基础库等），来自 Z 图形栈既有源码，未改单元名。

---

## 演示套件（Lazarus 4.8 / FPC 3.2.2）

源码在 [`demos/lazarus/`](demos/lazarus/)，共 8 个演示，说明见 [`demos/README.md`](demos/README.md)：

- `_337_ImLangCLI`：命令行解释器，支持 `-e` 内联语句、`-f` 脚本、`-d` 输出目录、`--ref`、`--cheatsheet`、`--list-styles`、`--list-palettes`、`--list-templates`、`--list-industries`，并可直接运行 diagram / blueprint / kline / chart 图表脚本。
- `_338_ImLangStudio`：图形化卡片工作室，左侧字段编辑，右侧样式/色板列表与实时预览（核心库当前已扩至 109 样式 / 136 色板 / 2225 模板 / 70 行业），一键渲染、打包卡包。
- `_339_ImLangPack`：卡包工厂，一次生成 6 张多风格卡片并显示缩略图，可切换色板重建。
- `_340_ImLangFusion`：多图融合实验室，4 张源卡 + 6 种融合布局 + 间距 / 圆角滑块，一键融合。
- `_341_ImLangBatch`：批量卡包生产线，15 个卡包主题批量出图并生成联系表。
- `_342_ImLangAPI`：库 API 调用演示，用 Pascal 代码直接调用门面函数。
- `_343_ImLangWorkbench`：Z.ImLang Studio 1.14.0 人类图片生成语言开发环境（LCL 宿主 + Z.DrawEngine 全自绘 UI）：`.lfm` 仅声明宿主窗体与 OpenGL 视图，全部界面由 `ImLangStudioView` 自绘——活动栏、案例库（35 个示例）、教程目录（11 篇）、样式与模板双页库（109 套样式缩略图 + 2225 个模板预设列表，8 类筛选，支持 70 行业自动匹配）、代码编辑器、标尺/网格/棋盘格预览、检查器与颜色选择器、**Z-FontStudio 字体库/生成双页弹窗**与工程字体随存打包；**内置原生 MCP 服务**（启动自动开放 HTTP 端口、状态栏开关、`--mcp` / `--mcp-http` 独立模式）；支持 `--open FILE.ims`；程序本体嵌入 `imlang.ico` 图标与版本资源。
- `_344_ImLangMCP`：独立原生 MCP 服务命令行程序（`imlang-mcp.exe`，Windows / Linux 双平台），支持 stdio 与 Streamable HTTP、16 个工具、Bearer 鉴权与 `/health`；同样嵌入图标与版本资源。
- 字体生成与入库改由独立开源项目 **Z-FontStudio** 承担（`zfontstudio-cli.exe`），安装版位于 `tools\zfontstudio-cli.exe`；ImLang 不再内置字体构建器，示例 `.zFont` 位于 `demos/fonts/`。

运行截图位于 [`demos/screenshots/`](demos/screenshots/)，v1.14.0 图表样张与 Studio 界面见文末图库 `sample_v114_*.png`、`studio_v114_graphs.png`；MCP 实跑产物见 `mcp_card.png`、`mcp_pack_fusion.png`、`mcp_hub_proxy_card.png`。

---

## 构建

环境：Lazarus 4.8 / FPC 3.2.2（Windows x64 八个演示已验证；Linux x86_64 FPC 3.2.2 已验证 CLI / Batch / API / MCP 与控制台模式基础库；详见 [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md)）。

Windows：

```powershell
lazbuild demos\lazarus\_337_ImLangCLI\_337_ImLangCLI.lpi
lazbuild demos\lazarus\_341_ImLangBatch\_341_ImLangBatch.lpi
lazbuild demos\lazarus\_343_ImLangWorkbench\_343_ImLangWorkbench.lpi
lazbuild demos\lazarus\_344_ImLangMCP\_344_ImLangMCP.lpi
REM 字体生成与入库由独立开源 Z-FontStudio 承担：https://github.com/PassByYou888/Z-FontStudio
```

Linux（命令行只依赖 FPC，不需要 Lazarus IDE）：

```bash
R=$PWD
fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
  -FU/tmp/imlang_out -o/tmp/imlang_cli \
  demos/lazarus/_337_ImLangCLI/_337_ImLangCLI.lpr
fpc -MObjFPC -Scghi -O2 -Fu$R/src -Fu$R/dep -Fi$R/src -Fi$R/dep \
  -FU/tmp/imlang_mcp_out -o/tmp/imlang-mcp \
  demos/lazarus/_344_ImLangMCP/_344_ImLangMCP.lpr
```

Unix 下控制台演示已按 `{$IFDEF UNIX}cthreads,{$ENDIF}` 引入线程单元；`-Fu/-Fi` 需传绝对路径，换平台时请清空 `-FU` 输出目录。`_338`/`_339`/`_340` 三个 LCL 图形界面仍仅支持 Windows。

每个 `.lpi` 的单元搜索路径已写为相对路径（`..\..\..\src`、`..\..\..\dep`、`..\Common`），仓库可整体搬迁后直接编译。可执行文件输出到 `demos/lazarus/Binary/`，中间文件在 `demos/lazarus/Temp/`，两者已被 `.gitignore` 忽略。

Windows 可执行文件图标与版本资源：`assets/imlang.rc` 引用 `assets/imlang.ico` 并声明 1.13.0 资源版本，`tools/build-resource.ps1` 调用 `windres.exe` 生成 `assets/imlang.res`；全部 8 个 `.lpr` 通过 `{$R '..\..\..\assets\imlang.res'}` 把图标与版本信息嵌进 PE 本体，因此 GUI 与 CLI/MCP 控制台程序在资源管理器里都有独立图标（`.lpi` 的 `Icon` 只影响 IDE/窗体，不等同于 exe 图标）。

---

## 人类工作台与安装程序

`_343_ImLangWorkbench` 是 **Z.ImLang Studio 1.13.0**：把图片生成语言从“给 AI 用的脚本工具”扩展为“人类可以直接学习、编辑、预览、导出”的桌面开发环境。界面以 Z.DrawEngine 纯自绘实现深色专业工作流，并保留 `.lfm + .pas` 设计红线的书面例外说明（见 `docs/UI_DESIGN.md`）。

- 最左活动栏（56px）：案例库、教程、卡片风格、关于；库面板（268px）可收起/展开。
- 案例库：25 个可运行案例，按卡片 / 透明 / 融合 / 批量 / 导出 / 进阶筛选与关键词搜索，点击即载入并渲染。
- 教程：10 篇内置语法文档，学习中心弹窗可阅读、滚动并一键载入示例。
- 卡片样式与模板库：109 套内置版式的真实缩略图，可按「全部 / 文字 / 图文 / 叠图 / 数据 / 高清 / 竖屏 / 皮肤」8 类筛选，点击缩略图打开参数表单并插入脚本；顶部「样式 109 / 模板 2225」切换后可在模板页滚动浏览全部 2225 个模板预设（名称、场景、基样式、尺寸、推荐主题、行业归属），点击模板填写字段后生成 `card template=...` 脚本并渲染；自动匹配弹窗能识别行业并优先列出 `ind-*` 行业模板。
- 编辑器：行号、语法着色、选择/复制粘贴、撤销/重做；650ms 防抖实时渲染，F5 / Ctrl+Enter 立即渲染。
- 实时预览：适应窗口 / 50% / 100% / 200% / 滚轮缩放、拖动平移、标尺 (Ctrl+R)、自适应网格 (Ctrl+G)、透明棋盘格；自动识别真实输出是否含 Alpha 并显示 ALPHA 标记；状态栏显示文档像素坐标。
- 检查器（308px）：9 种导出格式矩阵（PNG / PNG24 / WebP / WebP 有损 / JPG / BMP / BMP24 / GIF / TGA）、质量滑杆、底色 Matte 色块 + HSV/色相/Alpha/HEX/预设色板颜色选择器、单格式导出、一次导出全部 9 种格式、视图与画布开关、文档信息。
- 字体库（v1.7.0）：顶栏「字体」弹窗分「字库」与「生成字体」两页。字库页汇总用户字库与内置字库中的 `.zFont`，显示元数据，可把选中字体以别名 `title / body / mono / studio` 应用到脚本；生成字体页枚举系统字体，提供 6 个预设并调用随包 `zfontstudio-cli.exe` 生成入库。保存工程时引用字体会复制到 `<工程名>.fonts/`，重名自动 `_2`，同内容复用，脚本改写为相对路径。
- 自测钩子：`--shot`、`--soft`、`--open FILE.ims`、`--ui-state=...`、`--script "down x,y; up x,y; ..."` 支持直接打开工程、无头截图与真实交互回归（`--ui-state=fontgen|fontapply|fontbuildfast|save|templates|autoindustry` 等）。
- 内置 MCP 服务：正常启动时自动监听 `127.0.0.1:19892/mcp` 与 `/health`（端口被占用时顺延到下一个可用端口），状态栏 `MCP · 已开启` 胶囊可点击开关并弹出提示；启动选项 `--no-mcp` 关闭自动启动、`--mcp-port=19892` 改端口、`--mcp-token=TOKEN` 要求 Bearer 鉴权。
- 同一 exe 的 MCP 控制台模式（不启动 UI，适合 stdio 客户端或被智能体拉起）：
  - `Z.ImLang.Workbench.exe --mcp [--workspace DIR] [--open FILE.ims]`：stdin/stdout 换行 JSON-RPC；
  - `Z.ImLang.Workbench.exe --mcp-http [127.0.0.1:19892] [--token TOKEN] [--run-ms N]`：Streamable HTTP；
  - `Z.ImLang.Workbench.exe --mcp-help` 查看完整参数。

图标由 `tools/make-icon.ps1` 程序化绘制并打包为多尺寸 `assets/imlang.ico`（16/24/32/48/64/128/256），`assets/imlang.rc` + `tools/build-resource.ps1` 生成 `assets/imlang.res` 嵌入 FPC 程序本体。安装程序使用 Inno Setup 6，脚本位于 `installer/imlang.iss`，通过 `installer/build-installer.ps1` 传入 ISCC 路径、可执行文件、Z-AgentHub 目录与便携 Python 目录即可生成 `Z.ImLang-Workbench-Setup-<版本>.exe`。v1.13.0 安装包自带工作台（含内嵌 MCP）、CLI、独立 MCP 服务、字体构建工具 `tools\zfontstudio-cli.exe`（来自独立 Z-FontStudio 项目）、109 张样式缩略图与 2225 个模板预设（含 420 个行业模板）、136 套主题与 70 行业关键词库、字体与照片样本、图标、文档与示例，并随包安装 **Z-AgentHub 运行时（`agenthub\`）** 与 **便携 Python（`tools\python\`）**，安装时自动生成 `agenthub\z_agenthub.json`（把 `imlang` MCP 以 `imlang-mcp.exe --stdio --workspace <安装目录>\agenthub\workspace` 接入 Hub）。

```powershell
powershell -ExecutionPolicy Bypass -File installer\build-installer.ps1 -IsccPath <ISCC.exe> `
  -WorkbenchExe <workbench.exe> -CliExe <cli.exe> -McpExe <imlang-mcp.exe> -FontStudioExe <zfontstudio-cli.exe> `
  -Version 1.13.0 -AgentHubDir <Z-AgentHub checkout> -PythonDir <portable python dir> -OutputDir <out>
```

### 安装版：用智能体一句话生成宣传卡片

1. 安装 `Z.ImLang-Workbench-Setup-1.13.0.exe`（默认安装到当前用户目录，可自行改路径）。
2. 在 Z-AgentHub「设置」里配置一个可用的模型后端（默认使用本机 OpenAI 兼容端点 `http://127.0.0.1:1234/v1`，例如 LM Studio；也可改为其他 provider）。
3. 启动开始菜单里的 **Z-AgentHub 图片助手**（或直接打开工作台，内嵌 MCP 已自动开启）。
4. 对智能体说：“帮我做一张海洋主题的发布公告卡片，标题「Z.ImLang 1.7 发布」，输出 PNG”。
5. 智能体按工作区规则 `agenthub\workspace\Z-AGENTHUB.md` 选择 Z.ImLang 语法并调用 `mcp__imlang__imlang_render_card` / `imlang_render` 等工具；成品保存在 `agenthub\workspace\outputs\`，路径由智能体返回给用户。

安装后的端到端验收脚本（用随包 Python 运行）：
`tools\python\python.exe scripts\test-installed-flow.py --install-dir <安装目录>`（仓库源码里运行；27 项检查，覆盖安装包内 Z-FontStudio 版本/字体列表/生成入库与渲染、工作台 `--mcp` stdio、内置 HTTP、安装版 Z-AgentHub + 便携 Python + stdio MCP 渲染及“提示词 → 智能体写 Z.ImLang 代码 → 出图”闭环）。

---

## Z 系工具体系与仓库互链

- 工具体系底座：Z-AgentHub（含 Z-AgentHub RAG 信息支持子系统）。
- 依赖 Z-AgentHub 的工具：Z-AgentHub RAG、Z-AgentChat、ZSearch Studio、zWiki-LF。
- 层级关系：Z-AgentChat 是最高层应用；其下为中间层 ZSearch Studio；底座为 Z-AgentHub（含 RAG）。
- 检索链路：Z-AgentChat 触发搜索时，把搜索请求转给 ZSearch Studio；ZSearch Studio 按当前环境决定是否检索 zWiki-LF，并同时把查询转给 Z-AgentHub RAG。
- 本仓库定位：本仓库是 Z 系工具体系中的工具之一，不直接参与 Z-AgentChat → ZSearch Studio → zWiki-LF / Z-AgentHub RAG 的检索链。

### 其他 Z 系工具仓库

- Z-Studio Desktop：https://github.com/PassByYou888/Z-Studio
- Z-AgentHub（含 RAG）：https://github.com/PassByYou888/Z-AgentHub
- Z-AgentChat：https://github.com/PassByYou888/Z-AgentChat
- ZSearch Studio：https://github.com/PassByYou888/ZSearch-Studio
- Z-MediaStudio：https://github.com/PassByYou888/Z-MediaStudio
- zCaption Studio（zCaption-LF）：https://github.com/PassByYou888/zCaption-LF
- zWiki-LF：https://github.com/PassByYou888/zWiki-LF
- zFileTunnel-LF：https://github.com/PassByYou888/zFileTunnel-LF
- Z-Snap：https://github.com/PassByYou888/Z-Snap
- zSDCPP-LF（zSDStudio）：https://github.com/PassByYou888/zSDCPP-LF
- zShell（远程执行工作室）：https://github.com/PassByYou888/zShell

## 许可

GPL-3.0-or-later。第三方组件（AggPasMod / Anti-Grain Geometry 2.4、pascal_jls、IJG JPEG、libwebp 派生等）的版权与许可登记在 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)，许可全文在 [`LICENSES/`](LICENSES/)。

---

## Demo 图库

> 以下均为仓库内真实运行结果与工作台截图，点击任意图片可查看原图；完整图库见 [`demos/screenshots/`](demos/screenshots/)，说明见 [`demos/README.md`](demos/README.md)。

### Studio 1.5 工作台

**69 套样式库与分类筛选（全部 / 文字 / 图文 / 叠图）**

![Studio 1.5 69 套样式库与分类筛选](demos/screenshots/studio_v15_styles.png)

**样式参数表单：选择样式后逐项填写，生成可编辑脚本**

![Studio 1.5 样式参数表单](demos/screenshots/studio_v15_styleform.png)

**表单生成并插入脚本后的实时预览**

![Studio 1.5 样式脚本实时预览](demos/screenshots/studio_v15_styleform_insert.png)

**效果与滤镜面板：一键插入文字特效、图片滤镜和混合片段**

![Studio 1.5 效果与滤镜面板](demos/screenshots/studio_v15_effects.png)

**系统字体弹窗：枚举系统字体、提取 `.zFont` 并写入 `font` 指令**

![Studio 1.5 系统字体弹窗](demos/screenshots/studio_v15_font.png)

**上下分栏布局**

![Studio 1.5 上下分栏布局](demos/screenshots/studio_v15_stacked.png)

**专注预览布局**

![Studio 1.5 专注预览布局](demos/screenshots/studio_v15_focus.png)

### v1.5 语言能力出图示例

**Photo Hero：真实照片 + 文字叠加**

![Photo Hero 图文卡片](demos/screenshots/demo_v15_photo_hero.png)

**Editorial：纯文字杂志排版**

![Editorial 文字卡片](demos/screenshots/demo_v15_editorial.png)

**文字特效：描边、光晕、阴影、字距**

![文字特效示例](demos/screenshots/demo_v15_text_effects.png)

**图片滤镜：亮度、对比度、饱和度、暗角、颗粒**

![图片滤镜示例](demos/screenshots/demo_v15_photo_filter.jpg)

**多层图片混合：screen / 透明度 / 模糊**

![多层混合示例](demos/screenshots/demo_v15_multi_layer.png)

**系统字体转 `.zFont` 后的自定义字体渲染**

![自定义字体渲染示例](demos/screenshots/demo_v15_custom_font.png)

### MCP、融合与批量生产线

**MCP 实跑输出：单张产品卡**

![MCP 单卡输出](demos/screenshots/mcp_card.png)

**MCP 实跑输出：卡包融合**

![MCP 卡包融合输出](demos/screenshots/mcp_pack_fusion.png)

**MCP + Z-AgentHub 代理输出**

![MCP AgentHub 输出](demos/screenshots/mcp_hub_proxy_card.png)

**多图融合：hero 布局**

![多图融合 hero 布局](demos/screenshots/fusion_lab_hero.png)

**批量卡包生产线联系表**

![批量卡包联系表](demos/screenshots/batch_contact_sheet.png)

### 更多界面截图

**早期 Studio 2.0 工作台（v1.3）**

![早期 Studio 2.0 工作台](demos/screenshots/_343_ImLangStudio2_1.png)

**早期 Studio 2.0 样式缩略图（v1.3）**

![早期 Studio 2.0 样式缩略图](demos/screenshots/_343_ImLangStudio2_2.png)

**早期 Studio 2.0 透明游戏按钮案例（v1.3）**

![早期 Studio 2.0 透明游戏按钮](demos/screenshots/_343_ImLangStudio2_6_alpha.png)

**旧版卡片工作室 / 卡包工厂 / 融合实验室**

![旧版卡片工作室](demos/screenshots/_338_ImLangStudio_1.jpg)

![旧版卡包工厂](demos/screenshots/_339_ImLangPack_1.jpg)

![旧版融合实验室](demos/screenshots/_340_ImLangFusion_3.jpg)

### v1.6 升级示例（Studio、候选字体与 MCP 复合场景）

**Studio 1.6：46 套色板分页选择器（1/5 页）**

![Studio 1.6 色板分页与实时预览](demos/screenshots/studio_v16_styles.png)

**候选 `.zFont` 字体目录：Tahoma / Segoe UI / Courier New 多字体混排**

![v1.6 候选字体目录输出](demos/screenshots/demo_v16_fonts.png)

**MCP 复合制图：多面板、旁注文字、连接箭头、callout 与 HUD**

![v1.6 MCP 复合场景输出](demos/screenshots/demo_v16_composite_scene.png)

### v1.6.1 修复验证（Studio 中文系统字体名构建）

**Studio 1.6.1：选择系统字体「微软雅黑」，一键构建 40 pt CORE `.zFont` 并应用到实时预览**

![Studio 1.6.1 中文系统字体名构建成功](demos/screenshots/studio_v161_cjk.png)
### v1.8.0 验证（Studio 1.8.0：109 样式 / 64 色板 / 61 场景模板）

**Studio 1.8.0 数据类样式库：Dashboard / 排行榜 / 对比表 / 功能矩阵 / 指标卡 / 进度条 / 时间线 / 报告 / 比分板 / 价目卡**

![Studio 1.8.0 数据类样式库](demos/screenshots/studio_v180_catdata.png)

**Studio 1.8.0 高清类样式库：1920×1080 HD 与 1280×720 Wide 模板缩略图**

![Studio 1.8.0 高清类样式库](demos/screenshots/studio_v180_cathd.png)

**Studio 1.8.0 竖屏类样式库：1080×1920 Story 模板（封面 / 引言 / 步骤 / 数据 / 商品 / 档案 / 倒计时 / 图集）**

![Studio 1.8.0 竖屏类样式库](demos/screenshots/studio_v180_catstory.png)

**Studio 1.8.0 皮肤类样式库：Neon / Glass / Paper / Brutal / Mesh / Cinema**

![Studio 1.8.0 皮肤类样式库](demos/screenshots/studio_v180_catskin.png)

**Studio 1.8.0 模板示例：`card template=kpi-dashboard-fhd` 自动解析 1920×1080 与推荐主题**

![Studio 1.8.0 数据看板模板示例](demos/screenshots/studio_v180_tpl_kpi.png)

**Studio 1.8.0 竖屏模板示例：`card template=story-cover` 自动解析 1080×1920 竖屏尺寸**

![Studio 1.8.0 竖屏模板示例](demos/screenshots/studio_v180_tpl_story.png)

### v1.7.0 升级验证（Z-FontStudio 字体库与工程字体打包）

**Studio 1.7.0 字库页：浏览内置与用户 `.zFont`，查看元数据并一键应用到脚本**

![Studio 1.7.0 字体库页面](demos/screenshots/studio_v170_fontlib.png)

**Studio 1.7.0 生成字体页：系统字体列表 + 6 个 Z-FontStudio 预设，一键生成并入库**

![Studio 1.7.0 字体生成页面](demos/screenshots/studio_v170_fontgen.png)

**Studio 1.7.0 全链路：FontStudio 生成 Arial `.zFont` → 入库 → 应用 → 保存工程自动打包 `fontflow.fonts/` 并显示统计**

![Studio 1.7.0 全链路截图](demos/screenshots/studio_v170_fontflow.png)

### v1.9.0 升级验证（与 zSD Studio / LLM 相生相融）

**Studio 1.9.0：顶栏新增「SD 生图」「AI 编排」，弹窗输入自然语言即可调用 zSD / LLM 生成脚本并渲染**

![Studio 1.9.0 AI 编排弹窗](demos/screenshots/studio_v190_ai.png)

### v1.10.0 升级验证（自动匹配模式：数据 → 模板 → 脚本）

**Studio 1.10.0 自动匹配弹窗：粘贴任务数据与意图关键词，自动分析画像并给出 Top 3 模板候选、得分与中文理由**

![Studio 1.10.0 自动匹配弹窗](demos/screenshots/studio_v110_auto.png)

**Studio 1.10.0 自动匹配结果：一键插入脚本并渲染，自动命中 `kpi-dashboard-fhd`，1920×1080 KPI 看板直接出图**

![Studio 1.10.0 自动匹配结果](demos/screenshots/studio_v110_auto_result.png)

### v1.11.0 升级验证（582 个模板预设与 Studio 模板浏览器）

**Studio 1.11.0 模板页：左侧「样式 109 / 模板 582」切换，支持 8 类筛选并滚动浏览全部预设**

![Studio 1.11.0 模板库](demos/screenshots/studio_v111_templates.png)

**Studio 1.11.0「模板参数」弹窗：点击任意模板自动带出基样式字段、预设尺寸与推荐主题**

![Studio 1.11.0 模板参数弹窗](demos/screenshots/studio_v111_tplform.png)

**模板预设实拍：`tpl-photo-left-1080` 摄影左图右文（真实照片加载修复后）**

![tpl-photo-left-1080 样张](demos/screenshots/sample_v111_photo_left.png)

**模板预设实拍：`tpl-collage-square` 三图拼贴方图**

![tpl-collage-square 样张](demos/screenshots/sample_v111_collage.png)

**模板预设实拍：`tpl-story-cover-classic` 1080×1920 竖屏封面**

![tpl-story-cover-classic 样张](demos/screenshots/sample_v111_story_cover.png)

### v1.12.0 升级验证（1805 模板 / 112 主题：2K·4K 高清与普清多主题）

**Studio 1.12.0 模板页：左侧「样式 109 / 模板 1805」切换，模板总数已扩至 1805**

![Studio 1.12.0 模板库](demos/screenshots/studio_v112_templates.png)

**Studio 1.12.0 高清筛选：汇总所有高清横屏模板（1280×720 / 1080P / 2K QHD / 4K UHD）**

![Studio 1.12.0 高清模板筛选](demos/screenshots/studio_v112_templatehd.png)

**Studio 1.12.0 竖屏筛选：汇总 story 样式与全部 H>W 竖屏模板**

![Studio 1.12.0 竖屏模板筛选](demos/screenshots/studio_v112_templatestory.png)

**2K QHD 数据看板样张：`tpl-data-dashboard-2k-hdr`（HDR 主题，2560×1440）**

![2K HDR 数据看板](demos/screenshots/sample_v112_dashboard_2k_hdr.png)

**2K QHD 摄影左图右文样张：`tpl-photo-left-2k-cloud`（云灰主题，真实照片）**

![2K 云灰摄影卡](demos/screenshots/sample_v112_photo_2k_cloud.png)

**4K UHD 主视觉样张：`tpl-hero-4k-meadow`（Meadow 主题，3840×2160）**

![4K Meadow 主视觉](demos/screenshots/sample_v112_hero_4k_meadow.png)

**2K QHD 霓虹皮肤样张：`tpl-skin-neon-2k-hyper`（Hyper 主题，2560×1440）**

![2K 霓虹皮肤](demos/screenshots/sample_v112_skin_2k_hyper.png)

**普清办公主题样张：`tpl-hero-classic-agentblue`（Agent Blue 主题，1200×630）**

![普清 Agent Blue 主视觉](demos/screenshots/sample_v112_hero_agentblue.png)

### v1.13.0 升级验证（70 行业 / 420 行业模板 / 2225 模板 / 136 主题）

**Studio 1.13.0 模板页：模板总数扩至 2225（含 420 个行业模板）**

![Studio 1.13.0 模板库](demos/screenshots/studio_v113_templates.png)

**Studio 1.13.0 行业自动匹配：输入医院门诊文本，自动识别「医疗健康」并优先推荐 `ind-healthcare-*` 模板**

![Studio 1.13.0 行业自动匹配](demos/screenshots/studio_v113_autoindustry.png)

**医疗健康行业模板：`ind-healthcare-report`（1920×1080，medcare 主题）**

![医疗健康行业样张](demos/screenshots/sample_v113_healthcare.png)

**制造业行业模板：`ind-manufacturing-report`（1920×1080，factory 主题）**

![制造业行业样张](demos/screenshots/sample_v113_manufacturing.png)

**证券行业模板：`ind-securities-report`（1920×1080，fintech 主题）**

![证券行业样张](demos/screenshots/sample_v113_securities.png)

**教育行业模板：`ind-education-report`（1920×1080，edtech 主题）**

![教育行业样张](demos/screenshots/sample_v113_education.png)

**餐饮行业模板：`ind-restaurant-slide`（1280×720，sunset 主题）**

![餐饮行业幻灯片样张](demos/screenshots/sample_v113_restaurant_slide.png)

**农业行业模板：`ind-agriculture-square`（1080×1080，agri 主题）**

![农业行业方形样张](demos/screenshots/sample_v113_agriculture_sq.png)

### v1.14.0 升级验证（图表语言：流程图 / 架构图 / 泳道 / 组织 / 经济循环 / 建筑平面 / K 线 / 统计图）

**Z.ImLang Studio 1.14.0：左侧 35 个示例（含 10 个图表案例）、实时预览与图表语法高亮**

![Z.ImLang Studio 1.14.0 图表工作台](demos/screenshots/studio_v114_graphs.png)

**流程图：`diagram type=flow`（判断菱形、通过与拒绝分支、虚线重试回边绕行）**

![v1.14 流程图](demos/screenshots/sample_v114_flow.png)

**架构图：`diagram type=architecture`（四层平台分层、hex 网关、cylinder 数据库）**

![v1.14 架构图](demos/screenshots/sample_v114_architecture.png)

**泳道图：`diagram type=flow` + `lane`（报销审批跨角色泳道）**

![v1.14 泳道图](demos/screenshots/sample_v114_swimlane.png)

**组织架构图：`diagram type=org`（三级树结构）**

![v1.14 组织架构图](demos/screenshots/sample_v114_org.png)

**经济循环图：`diagram type=economic`（自动 TB 布局，回边通道清晰）**

![v1.14 经济循环图](demos/screenshots/sample_v114_economic.png)

**建筑平面图：`blueprint`（三居室：房间面积、墙体、门窗四分之一弧、尺寸标注）**

![v1.14 建筑平面图](demos/screenshots/sample_v114_blueprint.png)

**股票 K 线图：`kline`（30 个交易日蜡烛、成交量、MA5/10/20、价格与日期轴）**

![v1.14 股票K线图](demos/screenshots/sample_v114_kline.png)

**统计图表基础组合：折线 / 面积 / 分组柱 / 饼图**

![v1.14 统计图表基础组合](demos/screenshots/sample_v114_charts.png)

**统计图表高级组合：横向条形 / 环形 / 雷达 / 散点**

![v1.14 统计图表高级组合](demos/screenshots/sample_v114_charts2.png)

**堆叠柱状图：`chart type=stacked`（多系列堆叠）**

![v1.14 堆叠柱状图](demos/screenshots/sample_v114_stacked.png)
