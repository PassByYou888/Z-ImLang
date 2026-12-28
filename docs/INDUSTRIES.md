# Z.ImLang 行业模板与关键词库

> 自动生成于 `scripts/industry_pack.py`；每个行业含 6 个预置模板：1080P 专业报告、720P 汇报幻灯片、1080 方形社媒图、1080P 竖屏故事、2K QHD 主视觉、经典横幅海报。

当前行业数：**70**；行业模板：**420**；行业关键词：**1155** 个（中英文别名）。

## 如何使用

- 直接给 `--auto` 的数据目录、文本文件或 `--auto-text` 文本内容：自动匹配会扫描文件名、标题、正文、表格与指标中的行业关键词，优先推荐对应行业模板。
- `--intent` 里写“医疗健康 数据看板”“制造业 周报”“电商 大促战报”等也能命中。
- CLI：`--list-industries` 查看行业关键词库；MCP：`imlang_list_industries` 返回结构化行业列表。

## 行业目录

- **医疗健康**（`healthcare`）：版式族 `data`；推荐主题 medcare（医疗蓝绿）、teal（teal）、nordic（nordic）；关键词示例：医院、医疗、医生、护士、门诊、住院 等；模板前缀 `ind-healthcare-*`。
- **教育培训**（`education`）：版式族 `service`；推荐主题 campus（校园蓝）、cobalt（cobalt）、sunbeam（sunbeam）；关键词示例：学校、教育、培训、课程、学生、老师 等；模板前缀 `ind-education-*`。
- **高校科研**（`university`）：版式族 `data`；推荐主题 campus（校园蓝）、blueprint（blueprint）、nordic（nordic）；关键词示例：大学、学院、科研、实验室、论文、课题 等；模板前缀 `ind-university-*`。
- **房产楼盘**（`realestate`）：版式族 `photo`；推荐主题 estate（奢宅金棕）、gold（gold）、sand（sand）；关键词示例：楼盘、房产、地产、房价、户型、售楼 等；模板前缀 `ind-realestate-*`。
- **建筑工程**（`construction`）：版式族 `service`；推荐主题 builder（工程橙黄）、steel（steel）、graphite（graphite）；关键词示例：施工、建筑、工程、工地、项目经理、监理 等；模板前缀 `ind-construction-*`。
- **制造业**（`manufacturing`）：版式族 `data`；推荐主题 factory（工业钢蓝）、steel（steel）、electric（electric）；关键词示例：工厂、制造、产线、生产、产能、设备 等；模板前缀 `ind-manufacturing-*`。
- **汽车汽修**（`automotive`）：版式族 `photo`；推荐主题 auto（汽车红黑）、graphite（graphite）、crimson（crimson）；关键词示例：汽车、车辆、车型、试驾、新势力、4S 等；模板前缀 `ind-automotive-*`。
- **餐饮美食**（`restaurant`）：版式族 `food`；推荐主题 foodwarm（餐饮暖橙）、sunset（sunset）、terracotta（terracotta）；关键词示例：餐厅、餐饮、美食、菜品、菜单、外卖 等；模板前缀 `ind-restaurant-*`。
- **酒店民宿**（`hotel`）：版式族 `lifestyle`；推荐主题 hotel（酒店香槟）、mocha（mocha）、gold（gold）；关键词示例：酒店、民宿、客房、入住、退房、房型 等；模板前缀 `ind-hotel-*`。
- **旅游文旅**（`travel`）：版式族 `lifestyle`；推荐主题 travel（文旅青绿）、ocean（ocean）、dawn（dawn）；关键词示例：旅游、旅行、景点、攻略、线路、门票 等；模板前缀 `ind-travel-*`。
- **电商零售**（`ecommerce`）：版式族 `data`；推荐主题 shop（电商红）、coral（coral）、festival（festival）；关键词示例：电商、商品、店铺、订单、销量、转化 等；模板前缀 `ind-ecommerce-*`。
- **直播短视频**（`livestream`）：版式族 `data`；推荐主题 shop（电商红）、magenta（magenta）、neonwave（neonwave）；关键词示例：直播、主播、开播、粉丝、在线人数、打赏 等；模板前缀 `ind-livestream-*`。
- **银行金融**（`finance`）：版式族 `finance`；推荐主题 financegreen（金融稳健绿）、cobalt（cobalt）、ledger（ledger）；关键词示例：银行、贷款、存款、理财、基金、净值 等；模板前缀 `ind-finance-*`。
- **保险**（`insurance`）：版式族 `finance`；推荐主题 financegreen（金融稳健绿）、nordic（nordic）、prestige（prestige）；关键词示例：保险、保单、保费、保额、理赔、核保 等；模板前缀 `ind-insurance-*`。
- **证券投资**（`securities`）：版式族 `finance`；推荐主题 financegreen（金融稳健绿）、graphite（graphite）、crimson（crimson）；关键词示例：股票、证券、A股、港股、美股、涨跌 等；模板前缀 `ind-securities-*`。
- **法律法务**（`legal`）：版式族 `service`；推荐主题 legalnavy（律政藏蓝）、prestige（prestige）、paperink（paperink）；关键词示例：律师、律所、法律、合同、诉讼、仲裁 等；模板前缀 `ind-legal-*`。
- **政务公共服务**（`government`）：版式族 `gov`；推荐主题 govred（政务红）、report（report）、sunbeam（sunbeam）；关键词示例：政务、政府、街道、社区、办事指南、审批 等；模板前缀 `ind-government-*`。
- **农业种植**（`agriculture`）：版式族 `agri`；推荐主题 agrigreen（农业绿金）、meadow（meadow）、forest（forest）；关键词示例：农业、种植、农田、作物、产量、亩产 等；模板前缀 `ind-agriculture-*`。
- **畜牧养殖**（`aquaculture`）：版式族 `agri`；推荐主题 agrigreen（农业绿金）、teal（teal）、safari（safari）；关键词示例：养殖、畜牧、生猪、奶牛、蛋鸡、水产 等；模板前缀 `ind-aquaculture-*`。
- **物流仓储**（`logistics`）：版式族 `data`；推荐主题 logistics（物流橙蓝）、graphite（graphite）、harbor（harbor）；关键词示例：物流、仓储、仓库、库存、发货、配送 等；模板前缀 `ind-logistics-*`。
- **软件IT**（`software`）：版式族 `tech`；推荐主题 electric（electric）、agentblue（agentblue）、midnightblue（midnightblue）；关键词示例：软件、IT、缺陷、bug、运维、SaaS 等；模板前缀 `ind-software-*`。
- **人工智能**（`ai`）：版式族 `tech`；推荐主题 ainex（智能紫青）、cyber（cyber）、hdr（hdr）；关键词示例：人工智能、AI、大模型、LLM、智能体、Agent 等；模板前缀 `ind-ai-*`。
- **数据分析**（`data`）：版式族 `data`；推荐主题 cobalt（cobalt）、report（report）、quantum（quantum）；关键词示例：报表、指标、同比、环比、图表、看板 等；模板前缀 `ind-data-*`。
- **电力能源**（`energy`）：版式族 `data`；推荐主题 energygreen（能源绿）、solar（solar）、steel（steel）；关键词示例：电力、电网、发电、光伏、风电、储能 等；模板前缀 `ind-energy-*`。
- **新能源**（`renewable`）：版式族 `data`；推荐主题 energygreen（能源绿）、aurora（aurora）、solar（solar）；关键词示例：新能源、光伏、风电、氢能、储能、锂电 等；模板前缀 `ind-renewable-*`。
- **环保水务**（`environment`）：版式族 `data`；推荐主题 energygreen（能源绿）、agentmint（agentmint）、teal（teal）；关键词示例：环保、环境、污水、废气、排放、碳排 等；模板前缀 `ind-environment-*`。
- **化工新材料**（`chemical`）：版式族 `data`；推荐主题 chemical（化工青橙）、steel（steel）、hdr（hdr）；关键词示例：化工、化学、材料、新材料、反应、纯度 等；模板前缀 `ind-chemical-*`。
- **纺织服装**（`textile`）：版式族 `fashion`；推荐主题 fashion（时尚黑白粉）、candy（candy）、blush（blush）；关键词示例：纺织、服装、面料、成衣、款式、尺码 等；模板前缀 `ind-textile-*`。
- **美妆护肤**（`beauty`）：版式族 `beauty`；推荐主题 beautyrose（美妆玫瑰金）、rose（rose）、candy（candy）；关键词示例：美妆、护肤、化妆品、口红、粉底、精华 等；模板前缀 `ind-beauty-*`。
- **医美健康**（`medicalbeauty`）：版式族 `beauty`；推荐主题 beautyrose（美妆玫瑰金）、blush（blush）、prestige（prestige）；关键词示例：医美、整形、注射、光电、皮肤管理、抗衰 等；模板前缀 `ind-medicalbeauty-*`。
- **传媒影视**（`media`）：版式族 `media`；推荐主题 media（影视黑金）、noir（noir）、cinematic（cinematic）；关键词示例：影视、电影、电视剧、综艺、票房、收视 等；模板前缀 `ind-media-*`。
- **音乐演出**（`music`）：版式族 `creative`；推荐主题 media（影视黑金）、neonwave（neonwave）、ultraviolet（ultraviolet）；关键词示例：音乐、歌手、专辑、单曲、演唱会、巡演 等；模板前缀 `ind-music-*`。
- **体育健身**（`sports`）：版式族 `sport`；推荐主题 sport（体育活力青）、electric（electric）、sunset（sunset）；关键词示例：体育、健身、运动、训练、比赛、赛程 等；模板前缀 `ind-sports-*`。
- **游戏电竞**（`esports`）：版式族 `sport`；推荐主题 sport（体育活力青）、arcade（arcade）、neonwave（neonwave）；关键词示例：游戏、电竞、战队、英雄、赛季、排位 等；模板前缀 `ind-esports-*`。
- **营销广告**（`marketing`）：版式族 `data`；推荐主题 shop（电商红）、coral（coral）、electric（electric）；关键词示例：营销、广告、曝光、点击、CTR、转化率 等；模板前缀 `ind-marketing-*`。
- **咨询管理**（`consulting`）：版式族 `service`；推荐主题 nordic（nordic）、slateblue（slateblue）、prestige（prestige）；关键词示例：咨询、顾问、战略、调研、访谈、交付 等；模板前缀 `ind-consulting-*`。
- **人力招聘**（`hr`）：版式族 `service`；推荐主题 campus（校园蓝）、agentblue（agentblue）、oat（oat）；关键词示例：招聘、人力、HR、岗位、职位、简历 等；模板前缀 `ind-hr-*`。
- **财务会计**（`financeops`）：版式族 `finance`；推荐主题 ledger（ledger）、financegreen（金融稳健绿）、paperink（paperink）；关键词示例：财务、会计、记账、凭证、税务、发票 等；模板前缀 `ind-financeops-*`。
- **家居家装**（`home`）：版式族 `lifestyle`；推荐主题 sand（sand）、linen（linen）、terracotta（terracotta）；关键词示例：家居、装修、家具、收纳、软装、硬装 等；模板前缀 `ind-home-*`。
- **母婴亲子**（`motherbaby`）：版式族 `lifestyle`；推荐主题 beautyrose（美妆玫瑰金）、candy（candy）、sunbeam（sunbeam）；关键词示例：母婴、宝宝、婴儿、孕期、育儿、奶粉 等；模板前缀 `ind-motherbaby-*`。
- **宠物**（`pets`）：版式族 `lifestyle`；推荐主题 pet（宠物奶油黄）、foodwarm（餐饮暖橙）、sunbeam（sunbeam）；关键词示例：宠物、猫咪、狗狗、铲屎官、猫粮、狗粮 等；模板前缀 `ind-pets-*`。
- **婚纱摄影**（`wedding`）：版式族 `photo`；推荐主题 beautyrose（美妆玫瑰金）、blush（blush）、gold（gold）；关键词示例：婚纱、婚礼、旅拍、写真、摄影、化妆 等；模板前缀 `ind-wedding-*`。
- **社团校园活动**（`campusclub`）：版式族 `event`；推荐主题 campus（校园蓝）、festival（festival）、candy（candy）；关键词示例：社团、学生会、校园活动、招新、晚会、讲座 等；模板前缀 `ind-campusclub-*`。
- **公益慈善**（`volunteer`）：版式族 `nonprofit`；推荐主题 nonprofit（公益绿蓝）、fresh（fresh）、sky（sky）；关键词示例：公益、慈善、志愿、捐赠、募捐、救助 等；模板前缀 `ind-volunteer-*`。
- **安全应急**（`security`）：版式族 `gov`；推荐主题 builder（工程橙黄）、graphite（graphite）、thunder（thunder）；关键词示例：安全生产、消防、应急、隐患、演练、事故 等；模板前缀 `ind-security-*`。
- **通信运营商**（`telecom`）：版式族 `tech`；推荐主题 electric（electric）、deepblue（deepblue）、sky（sky）；关键词示例：通信、运营商、5G、宽带、流量、基站 等；模板前缀 `ind-telecom-*`。
- **民航交通**（`aviation`）：版式族 `tech`；推荐主题 sky（sky）、deepblue（deepblue）、polar（polar）；关键词示例：航班、机场、航空、登机、起降、准点率 等；模板前缀 `ind-aviation-*`。
- **矿业冶金**（`mining`）：版式族 `data`；推荐主题 steel（steel）、builder（工程橙黄）、estate（奢宅金棕）；关键词示例：矿业、矿山、矿产、煤炭、钢铁、冶炼 等；模板前缀 `ind-mining-*`。
- **石油燃气**（`oilgas`）：版式族 `data`；推荐主题 logistics（物流橙蓝）、graphite（graphite）、magma（magma）；关键词示例：石油、汽油、柴油、天然气、油田、炼油 等；模板前缀 `ind-oilgas-*`。
- **茶酒饮品**（`tea`）：版式族 `food`；推荐主题 agrigreen（农业绿金）、foodwarm（餐饮暖橙）、mocha（mocha）；关键词示例：茶叶、茶饮、茶文化、茶道、咖啡、白酒 等；模板前缀 `ind-tea-*`。
- **食品加工**（`food`）：版式族 `food`；推荐主题 foodwarm（餐饮暖橙）、terracotta（terracotta）、sunbeam（sunbeam）；关键词示例：食品、零食、烘焙、预制菜、罐头、配料表 等；模板前缀 `ind-food-*`。
- **珠宝奢侈品**（`luxury`）：版式族 `lifestyle`；推荐主题 prestige（prestige）、gold（gold）、noir（noir）；关键词示例：珠宝、钻石、黄金、翡翠、腕表、奢侈品 等；模板前缀 `ind-luxury-*`。
- **设计创意**（`design`）：版式族 `creative`；推荐主题 fashion（时尚黑白粉）、grape（grape）、canvas（canvas）；关键词示例：灵感、作品集、配色、排版、插画、Logo 等；模板前缀 `ind-design-*`。
- **新闻媒体**（`news`）：版式族 `editorial`；推荐主题 media（影视黑金）、paperink（paperink）、noir（noir）；关键词示例：新闻、快讯、头条、记者、报道、时评 等；模板前缀 `ind-news-*`。
- **摄影器材**（`photography`）：版式族 `photo`；推荐主题 estate（奢宅金棕）、polar（polar）、cinematic（cinematic）；关键词示例：相机、镜头、拍摄、光圈、快门、ISO 等；模板前缀 `ind-photography-*`。
- **交通出行**（`transport`）：版式族 `data`；推荐主题 logistics（物流橙蓝）、cobalt（cobalt）、graphite（graphite）；关键词示例：交通、地铁、公交、打车、网约车、拥堵 等；模板前缀 `ind-transport-*`。
- **智慧城市**（`smartcity`）：版式族 `tech`；推荐主题 electric（electric）、deepblue（deepblue）、ainex（智能紫青）；关键词示例：智慧城市、物联网、IoT、传感器、数字化、一网统管 等；模板前缀 `ind-smartcity-*`。
- **机器人与智能制造**（`robotics`）：版式族 `tech`；推荐主题 factory（工业钢蓝）、electric（electric）、steel（steel）；关键词示例：机器人、机械臂、自动化、PLC、AGV、视觉检测 等；模板前缀 `ind-robotics-*`。
- **个人成长**（`growth`）：版式族 `lifestyle`；推荐主题 campus（校园蓝）、sage（sage）、canvas（canvas）；关键词示例：个人成长、自律、习惯、读书笔记、复盘、目标管理 等；模板前缀 `ind-growth-*`。
- **生活方式**（`daily`）：版式族 `lifestyle`；推荐主题 linen（linen）、sunbeam（sunbeam）、canvas（canvas）；关键词示例：vlog、手账、打卡、周末、旅行日记、好物 等；模板前缀 `ind-daily-*`。
- **节日节庆**（`festival`）：版式族 `event`；推荐主题 govred（政务红）、festival（festival）、gold（gold）；关键词示例：春节、元宵、清明、端午、中秋、国庆 等；模板前缀 `ind-festival-*`。
- **会展活动**（`expo`）：版式族 `event`；推荐主题 campus（校园蓝）、cobalt（cobalt）、festival（festival）；关键词示例：展会、峰会、论坛、发布会、会展、签到 等；模板前缀 `ind-expo-*`。
- **物业管理**（`property`）：版式族 `service`；推荐主题 estate（奢宅金棕）、agentmint（agentmint）、linen（linen）；关键词示例：物业、业主、小区、物业费、业委会、维修 等；模板前缀 `ind-property-*`。
- **投资融资**（`investment`）：版式族 `finance`；推荐主题 financegreen（金融稳健绿）、prestige（prestige）、cobalt（cobalt）；关键词示例：招商、投资、融资、商业计划、估值、路演 等；模板前缀 `ind-investment-*`。
- **创业团队**（`startup`）：版式族 `tech`；推荐主题 electric（electric）、ainex（智能紫青）、coral（coral）；关键词示例：创业、联合创始人、MVP、startup、founder、mvp 等；模板前缀 `ind-startup-*`。
- **客服售后**（`support`）：版式族 `service`；推荐主题 agentblue（agentblue）、agentmint（agentmint）、paperink（paperink）；关键词示例：客服、售后、工单、投诉、满意度、响应时长 等；模板前缀 `ind-support-*`。
- **供应链采购**（`supplychain`）：版式族 `data`；推荐主题 logistics（物流橙蓝）、ledger（ledger）、steel（steel）；关键词示例：供应链、采购、供应商、询价、比价、交期 等；模板前缀 `ind-supplychain-*`。
- **标准化认证**（`certification`）：版式族 `service`；推荐主题 legalnavy（律政藏蓝）、report（report）、sage（sage）；关键词示例：ISO、认证、审核、贯标、内审、外审 等；模板前缀 `ind-certification-*`。
- **职业规划**（`career`）：版式族 `service`；推荐主题 campus（校园蓝）、agentblue（agentblue）、paperink（paperink）；关键词示例：职业规划、岗位职责、技能、证书、薪资、行业 等；模板前缀 `ind-career-*`。
- **数码评测**（`gadget`）：版式族 `tech`；推荐主题 electric（electric）、hdr（hdr）、graphite（graphite）；关键词示例：数码、智能手机、电脑、处理器、续航、跑分 等；模板前缀 `ind-gadget-*`。

## 行业主题色板（v1.13.0 新增 24 套）

- `medcare`（医疗蓝绿）：适用行业示例 医疗健康。
- `campus`（校园蓝）：适用行业示例 教育培训、高校科研、人力招聘、社团校园活动、个人成长、会展活动、职业规划。
- `estate`（奢宅金棕）：适用行业示例 房产楼盘、矿业冶金、摄影器材、物业管理。
- `builder`（工程橙黄）：适用行业示例 建筑工程、安全应急、矿业冶金。
- `factory`（工业钢蓝）：适用行业示例 制造业、机器人与智能制造。
- `auto`（汽车红黑）：适用行业示例 汽车汽修。
- `foodwarm`（餐饮暖橙）：适用行业示例 餐饮美食、宠物、茶酒饮品、食品加工。
- `hotel`（酒店香槟）：适用行业示例 酒店民宿。
- `travel`（文旅青绿）：适用行业示例 旅游文旅。
- `shop`（电商红）：适用行业示例 电商零售、直播短视频、营销广告。
- `financegreen`（金融稳健绿）：适用行业示例 银行金融、保险、证券投资、财务会计、投资融资。
- `legalnavy`（律政藏蓝）：适用行业示例 法律法务、标准化认证。
- `govred`（政务红）：适用行业示例 政务公共服务、节日节庆。
- `agrigreen`（农业绿金）：适用行业示例 农业种植、畜牧养殖、茶酒饮品。
- `logistics`（物流橙蓝）：适用行业示例 物流仓储、石油燃气、交通出行、供应链采购。
- `ainex`（智能紫青）：适用行业示例 人工智能、智慧城市、创业团队。
- `energygreen`（能源绿）：适用行业示例 电力能源、新能源、环保水务。
- `chemical`（化工青橙）：适用行业示例 化工新材料。
- `fashion`（时尚黑白粉）：适用行业示例 纺织服装、设计创意。
- `beautyrose`（美妆玫瑰金）：适用行业示例 美妆护肤、医美健康、母婴亲子、婚纱摄影。
- `media`（影视黑金）：适用行业示例 传媒影视、音乐演出、新闻媒体。
- `sport`（体育活力青）：适用行业示例 体育健身、游戏电竞。
- `pet`（宠物奶油黄）：适用行业示例 宠物。
- `nonprofit`（公益绿蓝）：适用行业示例 公益慈善。
