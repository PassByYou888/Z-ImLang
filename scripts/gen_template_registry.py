#!/usr/bin/env python3
"""Generate Z.ImLang.Catalog.Registry.inc (curated + generated template presets).

Curated templates live in Z.ImLang.Catalog.Registry.Curated.inc.
Styles are parsed from Z.ImLang.Catalog.pas (single source of truth).
Every style gets aspect presets (classic / 1080 / 720 / square / story,
skipping the aspect that equals the style's own default size), themed from
the style category.  Output template names are prefixed with ``tpl-`` so
they never collide with the curated catalog.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
CATALOG = SRC / "Z.ImLang.Catalog.pas"
REGISTRY = SRC / "Z.ImLang.Catalog.Registry.inc"
CURATED = SRC / "Z.ImLang.Catalog.Registry.Curated.inc"
INDUSTRY = SRC / "Z.ImLang.Catalog.Registry.Industry.inc"

LABELS = {
    "hero": "渐变主标题封面", "blog": "博客头图", "minimal": "极简留白卡片",
    "quote": "名言引语卡", "stat": "大数字统计卡", "magazine": "杂志编辑排版",
    "product": "产品展示卡", "event": "活动海报", "social": "社交短句卡",
    "profile": "人物介绍卡", "terminal": "终端命令行", "code": "代码片段卡",
    "newsletter": "邮件通讯", "changelog": "版本更新日志", "checklist": "待办清单",
    "podcast": "播客封面", "promo": "促销活动卡", "pricing": "价目方案卡",
    "steps": "步骤流程卡", "note": "便签笔记", "tweet": "社交动态卡",
    "art": "抽象艺术封面", "split": "左图右文分栏", "emblem": "徽章标识卡",
    "video": "视频缩略图", "launch": "新品发布主视觉", "glass": "磨砂玻璃卡",
    "banner": "横幅横幅卡", "end": "致谢结束页", "editorial": "纸媒社论版",
    "manifesto": "宣言大字报", "spotlight": "聚光灯焦点页", "type-wall": "巨型字墙",
    "metric": "指标数字卡", "agenda": "目录议程卡", "testimonial": "客户证言卡",
    "coupon": "优惠券卡", "announce": "公告通知卡", "gradient-quote": "渐变金句卡",
    "mono": "黑白粗野卡", "sticker": "贴纸标签卡", "summary": "总结复盘卡",
    "timeline": "时间线路线卡", "photo-hero": "全幅摄影主视觉",
    "photo-center": "居中摄影封面", "photo-top": "上图下文摄影卡",
    "photo-left": "左图右文摄影卡", "photo-right": "右图左文摄影卡",
    "photo-story": "竖版摄影故事", "photo-card": "摄影卡片", "photo-frame": "拍立得相框",
    "photo-tint": "双色调摄影卡", "photo-band": "斜切色带摄影卡",
    "photo-split": "双图对开画册", "photo-trio": "三联摄影画廊",
    "photo-poster": "电影感摄影海报", "photo-overlay": "双层照片叠影",
    "photo-badge": "头像徽章摄影卡", "photo-banner": "摄影横幅条",
    "stack": "双层叠图卡", "layers": "双重曝光叠层", "duo": "双图并列卡",
    "pop": "拍立得弹出叠图", "window": "画中画窗口", "mirror": "镜像反射卡",
    "cutout": "剪影拼贴卡", "prism": "棱镜分光叠图", "collage": "多图拼贴画",
    "filmstrip": "胶片条叠图", "data-dashboard": "数据看板", "data-ranking": "排行榜",
    "data-compare": "双方案对比表", "data-matrix": "功能规格矩阵",
    "data-metrics": "四宫格指标卡", "data-progress": "目标进度条",
    "data-timeline": "里程碑时间线", "data-report": "数据报告", "data-scoreboard": "比分战绩板",
    "data-pricing": "三档价目卡", "hd-keynote": "主题演讲封面",
    "hd-gallery": "三图画廊", "hd-split": "左图右文高清展示", "hd-product": "产品主视觉",
    "hd-event": "活动主视觉海报", "hd-quote": "电影感金句", "hd-feature": "三栏特性卡",
    "hd-cta": "行动号召结束页", "wide-slide": "演示幻灯片", "wide-showcase": "右图左文展示",
    "wide-stats": "三指标概览", "wide-agenda": "议程目录", "wide-compare": "前后对比双图",
    "wide-quote": "左图右引语", "wide-team": "人物介绍", "wide-poster": "促销海报",
    "story-cover": "竖屏封面", "story-quote": "竖屏金句", "story-steps": "竖屏步骤卡",
    "story-stats": "竖屏数据卡", "story-product": "竖屏带货卡",
    "story-profile": "竖屏人物卡", "story-countdown": "竖屏倒计时预告",
    "story-gallery": "竖屏双图叠放", "skin-neon": "霓虹灯管海报",
    "skin-glass": "磨砂玻璃海报", "skin-paper": "剪纸便签海报",
    "skin-brutal": "粗野主义海报", "skin-mesh": "流体渐变海报",
    "skin-cinema": "电影宽幅海报",
}

# Theme rotation by category. v1.12 mixes the new HD (hdr/imax/quantum/titan/chrome/
# cinematic/prestige...) and ordinary report/office (agentblue/report/brief/memo/
# digest/ledger/sage/oat...) palettes into every category so both HD and standard
# templates get many distinct finishes.
THEMES = {
    "text": ["cobalt", "paperink", "nordic", "candy", "sunset",
             "agentblue", "memo", "brief", "report", "canvas",
             "snow", "linen", "oat", "meadow", "fresh"],
    "photo": ["ocean", "cobalt", "graphite", "paperink", "blush",
              "cinematic", "gold", "polar", "agentamber", "sage",
              "clay", "cloud", "linen", "imax", "prestige", "prism"],
    "layer": ["cyber", "vapor", "midnightblue", "festival", "aurora",
              "hologram", "neonwave", "prism", "hyper", "ultraviolet",
              "spectrum", "noir", "stealth", "infrared", "magma", "abyss"],
    "data": ["graphite", "cobalt", "teal", "nordic", "electric",
             "report", "agentblue", "digest", "ledger", "tealbright",
             "brief", "hdr", "quantum", "thunder", "skyline", "deepblue"],
    "hd": ["dark", "cobalt", "graphite", "cyber", "sunset",
           "hdr", "imax", "quantum", "titan", "chrome", "cinematic",
           "prestige", "skyline", "vortex", "abyss", "polar", "thunder"],
    "wide": ["nordic", "ocean", "teal", "cobalt", "sunset",
             "report", "brief", "harbor", "agentmint", "slateblue",
             "deepblue", "cloud", "sunbeam", "chrome", "luminous", "amberlight"],
    "story": ["sunset", "festival", "blush", "candy", "aurora",
              "neonwave", "magenta", "rose", "grape", "luminous",
              "vortex", "infrared", "rosewood", "sunbeam"],
    "skin": ["cyber", "aurora", "vapor", "hologram", "midnightblue",
             "spectrum", "noir", "stealth", "prism", "reactor",
             "ultraviolet", "hyper", "infrared", "magma", "abyss", "hdr"],
}

ASPECTS = [
    ("classic", "经典版", 0, 0, 0),
    ("1080", "1080P 横屏", 1920, 1080, 1),
    ("720", "720P 横屏", 1280, 720, 2),
    ("square", "1080 方图", 1080, 1080, 3),
    ("story", "1080P 竖屏", 1080, 1920, 4),
]

# v1.12 expansion: HD and ordinary presets each get multiple theme finishes.
# (suffix, scene prefix, W, H, base theme offset, how many theme variants)
BASE_EXTRA_VARIANTS = {
    "classic": 2,
    "square": 2,
    "720": 1,
    "1080": 1,
    "story": 1,
}
HD_ASPECTS = [
    ("720", "720P 横屏", 1280, 720, 2),
    ("1080", "1080P 横屏", 1920, 1080, 1),
    ("2k", "2K QHD 横屏", 2560, 1440, 3),
    ("4k", "4K UHD 横屏", 3840, 2160, 4),
]
THEME_LABELS = {
    "cobalt": "钴蓝", "paperink": "纸墨", "nordic": "北欧", "candy": "糖果",
    "sunset": "日落", "ocean": "海洋", "graphite": "石墨", "blush": "腮红",
    "cyber": "赛博", "vapor": "蒸汽波", "midnightblue": "午夜蓝",
    "festival": "节日", "aurora": "极光", "teal": "潮青",
    "electric": "电光", "dark": "暗夜", "hologram": "全息",
    "gold": "流金", "rosewood": "红木",
    "hdr": "HDR", "imax": "IMAX", "quantum": "量子", "titan": "钛金",
    "chrome": "铬银", "cinematic": "电影", "prestige": "尊爵",
    "neonwave": "霓虹波", "prism": "棱镜", "hyper": "超频",
    "ultraviolet": "紫外", "spectrum": "光谱", "noir": "黑曜", "stealth": "隐身",
    "reactor": "反应堆", "magenta": "洋红", "rose": "玫瑰", "grape": "葡萄",
    "luminous": "夜光", "infrared": "红外", "skyline": "天际", "vortex": "旋涡",
    "deepblue": "深蓝", "thunder": "雷暴", "magma": "熔岩", "abyss": "深渊",
    "polar": "极地",
    "agentblue": "智能蓝", "agentmint": "智能薄荷", "agentamber": "智能琥珀",
    "report": "报告白", "brief": "简报蓝", "memo": "备忘米", "ledger": "账本灰",
    "digest": "摘要蓝", "canvas": "画布白", "sage": "鼠尾草", "clay": "陶土",
    "snow": "雪白", "linen": "亚麻", "oat": "燕麦", "meadow": "草甸",
    "fresh": "清新", "cloud": "云灰", "sunbeam": "日光", "amberlight": "暖琥珀",
    "harbor": "港湾蓝", "slateblue": "石板蓝", "tealbright": "亮青",
    "medcare": "医疗蓝绿", "campus": "校园蓝", "estate": "奢宅金棕", "builder": "工程橙黄",
    "factory": "工业钢蓝", "auto": "汽车红黑", "foodwarm": "餐饮暖橙", "hotel": "酒店香槟",
    "travel": "文旅青绿", "shop": "电商红", "financegreen": "金融稳健绿", "legalnavy": "律政藏蓝",
    "govred": "政务红", "agrigreen": "农业绿金", "logistics": "物流橙蓝", "ainex": "智能紫青",
    "energygreen": "能源绿", "chemical": "化工青橙", "fashion": "时尚黑白粉", "beautyrose": "美妆玫瑰金",
    "media": "影视黑金", "sport": "体育活力青", "pet": "宠物奶油黄", "nonprofit": "公益绿蓝",
}


def parse_styles() -> list[dict]:
    text = CATALOG.read_text(encoding="utf-8")
    out: list[dict] = []
    pat = re.compile(
        r"\(Name: '([^']+)'; Alias: '([^']*)'; Category: '([^']+)'; Fields: '([^']*)'"
        r"(?:; DefW: (\d+); DefH: (\d+); Scene: '([^']*)')?\)"
    )
    for m in pat.finditer(text):
        name, alias, cat, fields, dw, dh, scene = m.groups()
        out.append({
            "name": name, "alias": alias, "category": cat, "fields": fields,
            "defw": int(dw) if dw else 0, "defh": int(dh) if dh else 0,
            "scene": scene or "",
        })
    if len(out) < 100:
        raise SystemExit(f"expected 109 styles, parsed {len(out)}")
    missing = [s["name"] for s in out if s["name"] not in LABELS]
    if missing:
        raise SystemExit("missing labels for styles: " + ", ".join(missing))
    return out


def parse_curated() -> list[str]:
    pattern = re.compile(
        r"\(Name: '[^']+'; Style: '[^']+'; Scene: '(?:[^']|'')+'; Theme: '[^']+'; "
        r"W: \d+; H: \d+(?:; Industry: '[^']+')?\)"
    )
    base_text = CURATED.read_text(encoding="utf-8")
    base_recs = pattern.findall(base_text)
    if len(base_recs) != 61:
        raise SystemExit(f"expected 61 curated templates, got {len(base_recs)}")
    out: list[str] = []
    for rec in base_recs:
        if "; Industry:" not in rec:
            rec = rec[:-1] + "; Industry: 'general')"
        out.append(rec)
    ind_text = INDUSTRY.read_text(encoding="utf-8")
    ind_recs = pattern.findall(ind_text)
    if len(ind_recs) != 420:
        raise SystemExit(f"expected 420 industry templates, got {len(ind_recs)}")
    for rec in ind_recs:
        if "; Industry:" not in rec:
            rec = rec[:-1] + "; Industry: 'general')"
        out.append(rec)
    return out


def esc(s: str) -> str:
    return s.replace("'", "''")


def main() -> int:
    styles = parse_styles()
    curated = parse_curated()
    curated_names = set(re.findall(r"Name: '([^']+)'", "\n".join(curated)))

    generated: list[str] = []
    names: set[str] = set()
    output_keys: set[tuple[str, int, int, str]] = set()
    theme_offsets: dict[tuple[str, int, int], set[str]] = {}
    theme_cursor: dict[str, int] = {}

    def pick_theme(category: str, style: str, w: int, h: int, themes: list[str]) -> str | None:
        key = (style, w, h)
        used = theme_offsets.setdefault(key, set())
        cur = theme_cursor.get(category, 0)
        for _ in range(len(themes)):
            t = themes[cur % len(themes)]
            cur += 1
            if t not in used:
                used.add(t)
                theme_cursor[category] = cur
                return t
        theme_cursor[category] = cur
        return None

    def add_template(style: str, suffix: str, label: str, scene: str,
                     w: int, h: int, theme: str, force_theme_suffix: bool = False) -> None:
        key = (style, w, h, theme)
        if key in output_keys:
            return
        if force_theme_suffix:
            name = f"tpl-{style}-{suffix}-{theme}"
        else:
            name = f"tpl-{style}-{suffix}"
        if name in curated_names or name in names:
            name = f"tpl-{style}-{suffix}-{theme}"
        if name in curated_names or name in names:
            raise SystemExit("duplicate template name: " + name)
        output_keys.add(key)
        names.add(name)
        generated.append(
            f"    (Name: '{name}'; Style: '{style}'; Scene: '{esc(scene)}'; "
            f"Theme: '{theme}'; W: {w}; H: {h}; Industry: 'general')"
        )

    for idx, st in enumerate(styles):
        cat = st["category"]
        label = LABELS[st["name"]]
        dw = st["defw"] or 1200
        dh = st["defh"] or 630
        themes = THEMES[cat]

        # ---- v1.11 base presets (names kept stable) ----
        base_specs = [
            ("classic", "经典版", dw, dh, 0),
            ("1080", "1080P 横屏", 1920, 1080, 1),
            ("720", "720P 横屏", 1280, 720, 2),
            ("square", "1080 方图", 1080, 1080, 3),
            ("story", "1080P 竖屏", 1080, 1920, 4),
        ]
        base_present: set[str] = set()
        for suffix, prefix, w, h, tidx in base_specs:
            if suffix == "classic":
                w, h = dw, dh
            elif suffix == "1080" and dw == 1920 and dh == 1080:
                continue
            elif suffix == "720" and dw == 1280 and dh == 720:
                continue
            elif suffix == "story" and dw == 1080 and dh == 1920:
                continue
            theme = pick_theme(cat, st["name"], w, h, themes)
            if theme is None:
                continue
            if suffix == "classic":
                scene = f"经典版 {w}x{h} · {label}"
            else:
                scene = f"{prefix} · {label}"
            add_template(st["name"], suffix, label, scene, w, h, theme)
            base_present.add(suffix)

        # ---- ordinary variants: extra theme finishes for classic + square ----
        for suffix, prefix, base_tidx in (
            ("classic", "经典版", 0),
            ("square", "1080 方图", 3),
        ):
            w, h = (dw, dh) if suffix == "classic" else (1080, 1080)
            want = BASE_EXTRA_VARIANTS[suffix]
            for k in range(want):
                theme = pick_theme(cat, st["name"], w, h, themes)
                if theme is None:
                    break
                tlabel = THEME_LABELS.get(theme, theme)
                if suffix == "classic":
                    scene = f"经典版 {w}x{h} · {label} · {tlabel}主题"
                else:
                    scene = f"{prefix} · {label} · {tlabel}主题"
                add_template(st["name"], suffix, label, scene, w, h, theme,
                             force_theme_suffix=True)

        # ---- HD variants: 720 / 1080 / 2K / 4K, two theme finishes each ----
        for suffix, prefix, w, h, tidx in HD_ASPECTS:
            need_variants = 2
            if suffix in ("720", "1080"):
                # The base preset (no theme suffix) already covers one variant.
                if suffix in base_present:
                    need_variants = 1
            for k in range(need_variants):
                theme = pick_theme(cat, st["name"], w, h, themes)
                if theme is None:
                    break
                tlabel = THEME_LABELS.get(theme, theme)
                scene = f"{prefix} · {label} · {tlabel}主题"
                add_template(st["name"], suffix, label, scene, w, h, theme,
                             force_theme_suffix=True)

        # ---- story extra theme finish ----
        story_need = 1 if "story" in base_present else 2
        for k in range(story_need):
            theme = pick_theme(cat, st["name"], 1080, 1920, themes)
            if theme is None:
                break
            tlabel = THEME_LABELS.get(theme, theme)
            scene = f"1080P 竖屏 · {label} · {tlabel}主题"
            add_template(st["name"], "story", label, scene, 1080, 1920, theme,
                         force_theme_suffix=True)

    total = len(curated) + len(generated)
    header = f"""{{ Z.ImLang.Catalog.Registry.inc — generated by scripts/gen_template_registry.py; do not edit by hand. }}
{{ {len(curated)} curated templates (Z.ImLang.Catalog.Registry.Curated.inc) + {len(generated)} generated style presets = {total}. }}
type
  TImTemplateRec = record
    Name: string;
    Style: string;
    Scene: string;
    Theme: string;
    W, H: Integer;
    Industry: string;
  end;

const
  TemplateCount = {total};
  Templates: array[0..TemplateCount - 1] of TImTemplateRec = (
    {{ ---- curated scene templates ({len(curated)} = 61 classic + 420 industry) ---- }}
"""
    body = "\n".join(
        "    " + rec + "," if i < len(curated) - 1 else "    " + rec + ","
        for i, rec in enumerate(curated)
    )
    gen = "\n".join(
        rec + ("," if i < len(generated) - 1 else "")
        for i, rec in enumerate(generated)
    )
    array_txt = header + body + f"\n    {{ ---- generated style presets ({len(generated)}) ---- }}\n" + gen + "\n  );\n"

    old = REGISTRY.read_text(encoding="utf-8")
    # keep everything after the array terminator
    marker = "\n  );\n"
    end = old.index(marker, old.index("Templates: array")) + len(marker)
    tail = old[end:]
    REGISTRY.write_text(array_txt + tail, encoding="utf-8")
    print(f"wrote {REGISTRY}: curated={len(curated)} generated={len(generated)} total={total}")
    return 0


if __name__ == "__main__":
    sys.exit(main())