#!/usr/bin/env python3
"""Generate the v1.13.0 industry pack for Z.ImLang.

Outputs:
  src/Z.ImLang.Industries.Data.inc            -- industry keyword records (Pascal)
  src/Z.ImLang.Catalog.Registry.Industry.inc  -- 70 x 6 curated industry templates
  docs/INDUSTRIES.md                          -- human-readable industry directory

Run from the repository root:
  python scripts/industry_pack.py
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
DOCS = ROOT / "docs"

NEW_THEMES = {
    "medcare": "医疗蓝绿", "campus": "校园蓝", "estate": "奢宅金棕", "builder": "工程橙黄",
    "factory": "工业钢蓝", "auto": "汽车红黑", "foodwarm": "餐饮暖橙", "hotel": "酒店香槟",
    "travel": "文旅青绿", "shop": "电商红", "financegreen": "金融稳健绿", "legalnavy": "律政藏蓝",
    "govred": "政务红", "agrigreen": "农业绿金", "logistics": "物流橙蓝", "ainex": "智能紫青",
    "energygreen": "能源绿", "chemical": "化工青橙", "fashion": "时尚黑白粉", "beautyrose": "美妆玫瑰金",
    "media": "影视黑金", "sport": "体育活力青", "pet": "宠物奶油黄", "nonprofit": "公益绿蓝",
}

# All industries share six content-safe layouts (title + bullets + metrics):
# data-dashboard / wide-slide / hd-feature / story-steps / data-report / checklist.
# Visual variety comes from the industry themes + scene copy; no image-placeholder
# hero layouts are forced on text-only industry data.
SAFE_STYLES = [
    "data-dashboard", "wide-slide", "hd-feature",
    "story-steps", "data-report", "checklist",
]
KIND_KEYS = [
    "data", "photo", "editorial", "tech", "lifestyle", "service", "finance",
    "gov", "food", "event", "creative", "fashion", "beauty", "media",
    "sport", "nonprofit", "agri",
]
KIND_STYLES = {k: list(SAFE_STYLES) for k in KIND_KEYS}

VARIANTS = [
    ("report", "1080P 专业报告/数据看板", 1920, 1080),
    ("slide", "720P 汇报幻灯片", 1280, 720),
    ("square", "1080 方形社媒图", 1080, 1080),
    ("story", "1080P 竖屏故事图", 1080, 1920),
    ("2k", "2K QHD 高清主视觉", 2560, 1440),
    ("poster", "经典横幅海报", 1200, 630),
]

# code, 中文名, 版式族, 关键词（竖线分隔）, 推荐主题（3 套）
INDUSTRIES = [
    ("healthcare", "医疗健康", "data", "医院|医疗|医生|护士|门诊|住院|病历|体检|临床|药房|处方|医保|health|hospital|clinic|medical|doctor|patient|diagnosis|pharma|nursing", ["medcare", "teal", "nordic"]),
    ("education", "教育培训", "service", "学校|教育|培训|课程|学生|老师|教师|招生|考试|成绩|作业|开学|辅导|考研|留学|school|education|course|student|teacher|exam|tutoring|training|campus", ["campus", "cobalt", "sunbeam"]),
    ("university", "高校科研", "data", "大学|学院|科研|实验室|论文|课题|学科|毕业|专业|研究生|博士|教授|research|university|lab|paper|thesis|faculty", ["campus", "blueprint", "nordic"]),
    ("realestate", "房产楼盘", "photo", "楼盘|房产|地产|房价|户型|售楼|置业|物业|小区|住宅|别墅|商铺|写字楼|租售|property|real estate|apartment|housing|rent", ["estate", "gold", "sand"]),
    ("construction", "建筑工程", "service", "施工|建筑|工程|工地|项目经理|监理|造价|进度|工期|验收|图纸|土建|construction|engineering|site|contractor|blueprint", ["builder", "steel", "graphite"]),
    ("manufacturing", "制造业", "data", "工厂|制造|产线|生产|产能|设备|良率|批次|质检|工艺|车间|工单|停机|精益|manufacturing|factory|production|oee|lean|qa", ["factory", "steel", "electric"]),
    ("automotive", "汽车汽修", "photo", "汽车|车辆|车型|试驾|新势力|4S|汽修|保养|里程|油耗|充电|电池|车机|二手车|automotive|car|vehicle|ev|garage|dealer", ["auto", "graphite", "crimson"]),
    ("restaurant", "餐饮美食", "food", "餐厅|餐饮|美食|菜品|菜单|外卖|火锅|烧烤|咖啡|奶茶|烘焙|后厨|厨师|出餐|restaurant|food|menu|recipe|cafe|kitchen|delivery", ["foodwarm", "sunset", "terracotta"]),
    ("hotel", "酒店民宿", "lifestyle", "酒店|民宿|客房|入住|退房|房型|前台|礼宾|温泉|度假|预订|hotel|hostel|inn|resort|checkin|guest", ["hotel", "mocha", "gold"]),
    ("travel", "旅游文旅", "lifestyle", "旅游|旅行|景点|攻略|线路|门票|导游|自由行|跟团|亲子游|打卡|文旅|travel|trip|tour|sightseeing|itinerary|attraction", ["travel", "ocean", "dawn"]),
    ("ecommerce", "电商零售", "data", "电商|商品|店铺|订单|销量|转化|客单|SKU|库存|退货|好评|直播带货|促销|上新|ecommerce|e-commerce|sku|order|catalog|retail|shop", ["shop", "coral", "festival"]),
    ("livestream", "直播短视频", "data", "直播|主播|开播|粉丝|在线人数|打赏|连麦|带货|直播间|场观|停留|转化|live stream|streamer|short video|douyin|views", ["shop", "magenta", "neonwave"]),
    ("finance", "银行金融", "finance", "银行|贷款|存款|理财|基金|净值|年化|利率|信用卡|支行|息差|不良率|风控|finance|bank|loan|fund|wealth|interest|credit", ["financegreen", "cobalt", "ledger"]),
    ("insurance", "保险", "finance", "保险|保单|保费|保额|理赔|核保|续保|代理人|投保人|重疾|车险|寿险|insurance|policy|claim|premium|underwriting", ["financegreen", "nordic", "prestige"]),
    ("securities", "证券投资", "finance", "股票|证券|A股|港股|美股|涨跌|收益|回撤|分红|市值|市盈率|持仓|investing|stock|equity|portfolio|earnings|dividend", ["financegreen", "graphite", "crimson"]),
    ("legal", "法律法务", "service", "律师|律所|法律|合同|诉讼|仲裁|判决|条款|合规|知识产权|专利|商标|法律顾问|law|legal|contract|lawsuit|court|patent|compliance", ["legalnavy", "prestige", "paperink"]),
    ("government", "政务公共服务", "gov", "政务|政府|街道|社区|办事指南|审批|便民|窗口|公告|政策|补贴|政务公开|市民|government|public service|policy|citizen|municipal", ["govred", "report", "sunbeam"]),
    ("agriculture", "农业种植", "agri", "农业|种植|农田|作物|产量|亩产|施肥|灌溉|病虫害|温控|大棚|合作社|丰收|agriculture|farm|crop|yield|soil|greenhouse", ["agrigreen", "meadow", "forest"]),
    ("aquaculture", "畜牧养殖", "agri", "养殖|畜牧|生猪|奶牛|蛋鸡|水产|饲料|疫病|繁殖|存栏|出栏|渔业|livestock|poultry|aquaculture|breeding|feed|fishery", ["agrigreen", "teal", "safari"]),
    ("logistics", "物流仓储", "data", "物流|仓储|仓库|库存|发货|配送|快递|干线|运输|运单|签收|分拣|wms|logistics|warehouse|shipping|delivery|freight|inventory", ["logistics", "graphite", "harbor"]),
    ("software", "软件IT", "tech", "软件|IT|系统|开发|版本|需求|缺陷|bug|发布|运维|接口|测试|SaaS|software|release|devops|api|sprint", ["electric", "agentblue", "midnightblue"]),
    ("ai", "人工智能", "tech", "人工智能|AI|大模型|LLM|智能体|Agent|模型|推理|训练|提示词|RAG|向量|GPU|token|machine learning|deep learning|inference|prompt", ["ainex", "cyber", "hdr"]),
    ("data", "数据分析", "data", "数据|报表|指标|统计|分析|同比|环比|增长|图表|看板|数据仓库|ETL|analytics|dashboard|kpi|metric|bi|etl", ["cobalt", "report", "quantum"]),
    ("energy", "电力能源", "data", "电力|电网|发电|光伏|风电|储能|用电|负荷|电费|双碳|装机|千瓦时|power|grid|solar|wind|energy|storage|kwh", ["energygreen", "solar", "steel"]),
    ("renewable", "新能源", "data", "新能源|光伏|风电|氢能|储能|锂电|充电桩|碳中和|绿电|renewable|photovoltaic|hydrogen|battery|charging|carbon", ["energygreen", "aurora", "solar"]),
    ("environment", "环保水务", "data", "环保|环境|污水|废气|排放|碳排|监测|治理|PM2.5|水质|垃圾|回收|environment|emission|water|recycling|pollution|esg", ["energygreen", "agentmint", "teal"]),
    ("chemical", "化工新材料", "data", "化工|化学|材料|新材料|反应|纯度|配方|涂料|塑料|橡胶|助剂|分子|chem|material|polymer|coating|resin|formula", ["chemical", "steel", "hdr"]),
    ("textile", "纺织服装", "fashion", "纺织|服装|面料|成衣|款式|尺码|走秀|穿搭|服装厂|织造|印染|fashion|apparel|textile|garment|outfit|runway", ["fashion", "candy", "blush"]),
    ("beauty", "美妆护肤", "beauty", "美妆|护肤|化妆品|口红|粉底|精华|面膜|成分|肤质|彩妆|香水|美容|beauty|skincare|makeup|cosmetic|serum|fragrance", ["beautyrose", "rose", "candy"]),
    ("medicalbeauty", "医美健康", "beauty", "医美|整形|注射|光电|皮肤管理|抗衰|瘦脸|隆鼻|美容院|疗程|术后|恢复|aesthetic|cosmetic surgery|skin care", ["beautyrose", "blush", "prestige"]),
    ("media", "传媒影视", "media", "影视|电影|电视剧|综艺|票房|收视|拍摄|导演|演员|剪辑|片单|预告|film|movie|box office|cinema|tv series", ["media", "noir", "cinematic"]),
    ("music", "音乐演出", "creative", "音乐|歌手|专辑|单曲|演唱会|巡演|歌单|乐迷|乐队|音乐节|词曲|song|album|concert|music|band|tour", ["media", "neonwave", "ultraviolet"]),
    ("sports", "体育健身", "sport", "体育|健身|运动|训练|比赛|赛程|队员|教练|马拉松|球赛|赛事|体能|sports|fitness|workout|match|athlete|marathon", ["sport", "electric", "sunset"]),
    ("esports", "游戏电竞", "sport", "游戏|电竞|战队|英雄|赛季|排位|胜率|KDA|开黑|手游|端游|game|esports|team|season|rank|hero", ["sport", "arcade", "neonwave"]),
    ("marketing", "营销广告", "data", "营销|广告|品牌|推广|曝光|点击|CTR|转化率|投放|ROI|私域|传播|公关|marketing|advertising|campaign|brand|conversion", ["shop", "coral", "electric"]),
    ("consulting", "咨询管理", "service", "咨询|顾问|管理|战略|方案|调研|访谈|项目|交付|洞察|转型|组织|consulting|strategy|advisory|survey|transformation", ["nordic", "slateblue", "prestige"]),
    ("hr", "人力招聘", "service", "招聘|人力|HR|岗位|职位|简历|面试|入职|薪酬|绩效|组织架构|员工|求职|recruit|hiring|resume|job|interview|talent", ["campus", "agentblue", "oat"]),
    ("financeops", "财务会计", "finance", "财务|会计|记账|凭证|税务|发票|报销|预算|成本|利润|营收|audit|accounting|bookkeeping|tax|budget|invoice|profit", ["ledger", "financegreen", "paperink"]),
    ("home", "家居家装", "lifestyle", "家居|装修|家具|收纳|软装|硬装|客厅|卧室|全屋定制|家电|建材|窗帘|home|interior|furniture|renovation|decor", ["sand", "linen", "terracotta"]),
    ("motherbaby", "母婴亲子", "lifestyle", "母婴|宝宝|婴儿|孕期|育儿|奶粉|辅食|早教|亲子|儿童|纸尿裤|童装|baby|parenting|pregnancy|kids|toddler", ["beautyrose", "candy", "sunbeam"]),
    ("pets", "宠物", "lifestyle", "宠物|猫咪|狗狗|铲屎官|猫粮|狗粮|宠物医院|驱虫|疫苗|萌宠|pet|cat|dog|vet|pet food|kitten|puppy", ["pet", "foodwarm", "sunbeam"]),
    ("wedding", "婚纱摄影", "photo", "婚纱|婚礼|旅拍|写真|摄影|化妆|新娘|新郎|婚庆|请柬|相册|跟拍|wedding|bridal|photography|portrait|engagement", ["beautyrose", "blush", "gold"]),
    ("campusclub", "社团校园活动", "event", "社团|学生会|校园活动|招新|晚会|讲座|社团招新|志愿者|班级|毕业季|校庆|club|student union|event|activity", ["campus", "festival", "candy"]),
    ("volunteer", "公益慈善", "nonprofit", "公益|慈善|志愿|捐赠|募捐|救助|帮扶|爱心|基金会|义卖|ngo|charity|volunteer|donation|foundation|welfare", ["nonprofit", "fresh", "sky"]),
    ("security", "安全应急", "gov", "安全生产|消防|应急|风险|隐患|演练|事故|防护|安全培训|检查|预案|safety|emergency|fire|risk|drill", ["builder", "graphite", "thunder"]),
    ("telecom", "通信运营商", "tech", "通信|运营商|5G|宽带|流量|基站|信号|套餐|话费|网络覆盖|光纤|telecom|5g|broadband|signal|carrier|fiber", ["electric", "deepblue", "sky"]),
    ("aviation", "民航交通", "tech", "航班|机场|航空|登机|起降|准点率|航线|旅客|行李|飞行|airline|flight|airport|boarding|runway", ["sky", "deepblue", "polar"]),
    ("mining", "矿业冶金", "data", "矿业|矿山|矿产|煤炭|钢铁|冶炼|矿石|精矿|品位|采掘|冶金|mining|steel|ore|metals|smelter|coal", ["steel", "builder", "estate"]),
    ("oilgas", "石油燃气", "data", "石油|汽油|柴油|天然气|油田|炼油|加油站|管道|炼化|油价|oil|gas|petroleum|refinery|pipeline|fuel", ["logistics", "graphite", "magma"]),
    ("tea", "茶酒饮品", "food", "茶叶|茶饮|茶文化|茶道|咖啡|白酒|啤酒|红酒|饮品|品鉴|酒庄|tea|coffee|wine|beer|drink|brewery", ["agrigreen", "foodwarm", "mocha"]),
    ("food", "食品加工", "food", "食品|零食|烘焙|预制菜|罐头|配料表|保质期|风味|口感|食品加工|snack|bakery|ingredient|packaging", ["foodwarm", "terracotta", "sunbeam"]),
    ("luxury", "珠宝奢侈品", "lifestyle", "珠宝|钻石|黄金|翡翠|腕表|奢侈品|箱包|收藏|宝石|限量|jewelry|diamond|watch|luxury|gold|gem", ["prestige", "gold", "noir"]),
    ("design", "设计创意", "creative", "设计|创意|灵感|作品集|配色|字体|排版|插画|Logo|UI|UX|视觉|design|creative|portfolio|typography|illustration|branding", ["fashion", "grape", "canvas"]),
    ("news", "新闻媒体", "editorial", "新闻|快讯|头条|记者|报道|时评|专栏|周刊|日报|独家|press|news|journalism|headline|editorial", ["media", "paperink", "noir"]),
    ("photography", "摄影器材", "photo", "相机|镜头|拍摄|光圈|快门|ISO|焦段|样片|器材|摄影|photograph|camera|lens|aperture|shutter|gear", ["estate", "polar", "cinematic"]),
    ("transport", "交通出行", "data", "交通|地铁|公交|打车|网约车|拥堵|通勤|高铁|火车|车次|站台|出行|transit|subway|bus|taxi|commute|rail", ["logistics", "cobalt", "graphite"]),
    ("smartcity", "智慧城市", "tech", "智慧城市|物联网|IoT|传感器|数字化|一网统管|城市大脑|数据中台|指挥中心|数字孪生|smart city|sensor|digital twin|city brain", ["electric", "deepblue", "ainex"]),
    ("robotics", "机器人与智能制造", "tech", "机器人|机械臂|自动化|PLC|AGV|视觉检测|伺服|焊接|装配|robot|robotics|automation|plc|agv|arm", ["factory", "electric", "steel"]),
    ("growth", "个人成长", "lifestyle", "个人成长|自律|习惯|读书笔记|复盘|目标管理|时间管理|思维模型|效率|成长|self improvement|habit|productivity|reading|journal", ["campus", "sage", "canvas"]),
    ("daily", "生活方式", "lifestyle", "生活|日常|vlog|手账|打卡|周末|旅行日记|好物|分享|经验|life|daily|handbook|checklist", ["linen", "sunbeam", "canvas"]),
    ("festival", "节日节庆", "event", "春节|元宵|清明|端午|中秋|国庆|元旦|圣诞节|情人节|母亲节|父亲节|教师节|节日|节气|festival|holiday|spring festival|mid-autumn|christmas", ["govred", "festival", "gold"]),
    ("expo", "会展活动", "event", "展会|峰会|论坛|发布会|会展|签到|议程|展位|嘉宾|大会|expo|summit|forum|conference|launch|agenda", ["campus", "cobalt", "festival"]),
    ("property", "物业管理", "service", "物业|业主|小区|物业费|业委会|维修|安保|保洁|缴费|社区通知|property management|owners|hoa|community", ["estate", "agentmint", "linen"]),
    ("investment", "投资融资", "finance", "招商|投资|融资|商业计划|估值|路演|股权|VC|PE|pitch|venture|fundraising|valuation", ["financegreen", "prestige", "cobalt"]),
    ("startup", "创业团队", "tech", "创业|联合创始人|MVP|增长|产品|市场|startup|founder|mvp|growth|team", ["electric", "ainex", "coral"]),
    ("support", "客服售后", "service", "客服|售后|工单|投诉|满意度|响应时长|解决率|退款|support|customer service|sla|ticket|after-sales", ["agentblue", "agentmint", "paperink"]),
    ("supplychain", "供应链采购", "data", "供应链|采购|供应商|询价|比价|交期|到货|验收|库存周转|supply chain|procurement|supplier|rfq|lead time", ["logistics", "ledger", "steel"]),
    ("certification", "标准化认证", "service", "ISO|认证|审核|体系|标准|贯标|内审|外审|证书|certification|iso|quality|audit", ["legalnavy", "report", "sage"]),
    ("career", "职业规划", "service", "职业规划|岗位职责|技能|证书|薪资|行业|转型|求职|面试|offer|career|salary|skills|job", ["campus", "agentblue", "paperink"]),
    ("gadget", "数码评测", "tech", "数码|智能手机|电脑|处理器|续航|跑分|参数|评测|开箱|对比|gadget|smartphone|laptop|review|benchmark|specs", ["electric", "hdr", "graphite"]),
]


# v1.13.0: remove over-generic words that appear in everyday copy and would
# wrongly hijack unrelated content (e.g. "发布" matching software).
GENERIC_KEYWORDS = {
    "发布", "系统", "开发", "版本", "需求", "接口", "测试", "管理", "方案",
    "项目", "产品", "市场", "设计", "创意", "字体", "生活", "日常", "分享",
    "经验", "数据", "分析", "统计", "效率", "进度", "对比", "专业", "标准",
    "体系", "增长", "风险", "检查", "恢复", "品牌", "推广", "传播", "参数",
}


def clean_keywords(raw: str) -> str:
    seen = set()
    out = []
    for kw in raw.split("|"):
        kw = kw.strip()
        if not kw or kw in GENERIC_KEYWORDS or kw in seen:
            continue
        seen.add(kw)
        out.append(kw)
    return "|".join(out)


INDUSTRIES = [
    (code, name, kind, clean_keywords(keywords), themes)
    for code, name, kind, keywords, themes in INDUSTRIES
]


def esc(s: str) -> str:
    return s.replace("'", "''")


def write_industry_data() -> None:
    lines = [
        "{ Z.ImLang.Industries.Data.inc — generated by scripts/industry_pack.py; do not edit by hand. }",
        f"{{ {len(INDUSTRIES)} industry verticals with Chinese + English keyword aliases. }}",
        "  ImIndustryData: array[0..ImIndustryCountConst - 1] of TImIndustryRec = (",
    ]
    for i, (code, name, kind, keywords, themes) in enumerate(INDUSTRIES):
        comma = "," if i < len(INDUSTRIES) - 1 else ""
        lines.append(f"    (Code: '{esc(code)}'; Name: '{esc(name)}'; Keywords: '{esc(keywords)}'){comma}")
    lines.append("  );")
    inc = SRC / "Z.ImLang.Industries.Data.inc"
    inc.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {inc}: {len(INDUSTRIES)} industries")


def write_industry_templates() -> None:
    records: list[str] = []
    names: set[str] = set()
    for code, name, kind, keywords, themes in INDUSTRIES:
        styles = KIND_STYLES[kind]
        kw_brief = "/".join(keywords.split("|")[:4])
        for idx, (suffix, label, w, h) in enumerate(VARIANTS):
            style = styles[idx % len(styles)]
            theme = themes[idx % len(themes)]
            tname = f"ind-{code}-{suffix}"
            if tname in names:
                raise SystemExit("duplicate industry template name: " + tname)
            names.add(tname)
            scene = f"行业·{name} {label} · 关键词：{kw_brief}"
            records.append(
                f"    (Name: '{esc(tname)}'; Style: '{esc(style)}'; Scene: '{esc(scene)}'; "
                f"Theme: '{esc(theme)}'; W: {w}; H: {h}; Industry: '{esc(code)}')"
            )
    out = SRC / "Z.ImLang.Catalog.Registry.Industry.inc"
    header = (
        "{ Z.ImLang.Catalog.Registry.Industry.inc — generated by scripts/industry_pack.py; do not edit by hand. }\n"
        f"{{ {len(INDUSTRIES)} industries x {len(VARIANTS)} templates = {len(records)} industry templates. }}\n"
    )
    out.write_text(header + ",\n".join(records) + "\n", encoding="utf-8")
    print(f"wrote {out}: {len(records)} templates")


def write_docs() -> None:
    lines = [
        "# Z.ImLang 行业模板与关键词库",
        "",
        "> 自动生成于 `scripts/industry_pack.py`；每个行业含 6 个预置模板：1080P 专业报告、720P 汇报幻灯片、1080 方形社媒图、1080P 竖屏故事、2K QHD 主视觉、经典横幅海报。",
        "",
        f"当前行业数：**{len(INDUSTRIES)}**；行业模板：**{len(INDUSTRIES) * len(VARIANTS)}**；行业关键词：**{sum(len(k.split('|')) for _, _, _, k, _ in INDUSTRIES)}** 个（中英文别名）。",
        "",
        "## 如何使用",
        "",
        "- 直接给 `--auto` 的数据目录、文本文件或 `--auto-text` 文本内容：自动匹配会扫描文件名、标题、正文、表格与指标中的行业关键词，优先推荐对应行业模板。",
        "- `--intent` 里写“医疗健康 数据看板”“制造业 周报”“电商 大促战报”等也能命中。",
        "- CLI：`--list-industries` 查看行业关键词库；MCP：`imlang_list_industries` 返回结构化行业列表。",
        "",
        "## 行业目录",
        "",
    ]
    theme_labels = dict(NEW_THEMES)
    for code, name, kind, keywords, themes in INDUSTRIES:
        kws = "、".join(keywords.split("|")[:6])
        ts = "、".join(f"{t}（{theme_labels.get(t, t)}）" for t in themes)
        lines.append(f"- **{name}**（`{code}`）：版式族 `{kind}`；推荐主题 {ts}；关键词示例：{kws} 等；模板前缀 `ind-{code}-*`。")
    lines += [
        "",
        "## 行业主题色板（v1.13.0 新增 24 套）",
        "",
    ]
    use_map: dict[str, list[str]] = {}
    for code, name, kind, keywords, themes in INDUSTRIES:
        for t in themes:
            if t in NEW_THEMES:
                use_map.setdefault(t, []).append(name)
    for t, label in NEW_THEMES.items():
        lines.append(f"- `{t}`（{label}）：适用行业示例 {'、'.join(use_map.get(t, []))}。")
    lines.append("")
    (DOCS / "INDUSTRIES.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {DOCS / 'INDUSTRIES.md'}")


def main() -> int:
    codes = [x[0] for x in INDUSTRIES]
    if len(codes) != len(set(codes)):
        raise SystemExit("duplicate industry code")
    for code, name, kind, keywords, themes in INDUSTRIES:
        if kind not in KIND_STYLES:
            raise SystemExit(f"unknown kind {kind} for {code}")
        if len(themes) != 3:
            raise SystemExit(f"expected 3 themes for {code}")
    write_industry_data()
    write_industry_templates()
    write_docs()
    print(f"industries={len(INDUSTRIES)} templates={len(INDUSTRIES) * len(VARIANTS)} themes_new={len(NEW_THEMES)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())