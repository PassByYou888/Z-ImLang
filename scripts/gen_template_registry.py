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

# Theme rotation by category; aspect order: classic(0), 1080(1), 720(2), square(3), story(4)
THEMES = {
    "text": ["cobalt", "paperink", "nordic", "candy", "sunset"],
    "photo": ["ocean", "cobalt", "graphite", "paperink", "blush"],
    "layer": ["cyber", "vapor", "midnightblue", "festival", "aurora"],
    "data": ["graphite", "cobalt", "teal", "nordic", "electric"],
    "hd": ["dark", "cobalt", "graphite", "cyber", "sunset"],
    "wide": ["nordic", "ocean", "teal", "cobalt", "sunset"],
    "story": ["sunset", "festival", "blush", "candy", "aurora"],
    "skin": ["cyber", "aurora", "vapor", "hologram", "midnightblue"],
}

ASPECTS = [
    ("classic", "经典版", 0, 0, 0),
    ("1080", "1080P 横屏", 1920, 1080, 1),
    ("720", "720P 横屏", 1280, 720, 2),
    ("square", "1080 方图", 1080, 1080, 3),
    ("story", "1080P 竖屏", 1080, 1920, 4),
]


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
    text = CURATED.read_text(encoding="utf-8")
    recs = re.findall(
        r"\(Name: '[^']+'; Style: '[^']+'; Scene: '[^']+'; Theme: '[^']+'; W: \d+; H: \d+\)",
        text,
    )
    if len(recs) != 61:
        raise SystemExit(f"expected 61 curated templates, got {len(recs)}")
    return recs


def esc(s: str) -> str:
    return s.replace("'", "''")


def main() -> int:
    styles = parse_styles()
    curated = parse_curated()
    curated_names = set(re.findall(r"Name: '([^']+)'", "\n".join(curated)))

    generated: list[str] = []
    names: set[str] = set()
    for idx, st in enumerate(styles):
        cat = st["category"]
        label = LABELS[st["name"]]
        dw = st["defw"] or 1200
        dh = st["defh"] or 630
        for suffix, prefix, w, h, tidx in ASPECTS:
            if suffix == "classic":
                w, h = dw, dh
            # skip an aspect that duplicates the style's own default dimensions
            if suffix == "1080" and dw == 1920 and dh == 1080:
                continue
            if suffix == "720" and dw == 1280 and dh == 720:
                continue
            if suffix == "story" and dw == 1080 and dh == 1920:
                continue
            name = f"tpl-{st['name']}-{suffix}"
            if name in curated_names or name in names:
                raise SystemExit("duplicate template name: " + name)
            names.add(name)
            themes = THEMES[cat]
            theme = themes[(idx + tidx) % len(themes)]
            if suffix == "classic":
                scene = f"经典版 {w}x{h} · {label}"
            else:
                scene = f"{prefix} · {label}"
            generated.append(
                f"    (Name: '{name}'; Style: '{st['name']}'; Scene: '{esc(scene)}'; "
                f"Theme: '{theme}'; W: {w}; H: {h})"
            )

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
  end;

const
  TemplateCount = {total};
  Templates: array[0..TemplateCount - 1] of TImTemplateRec = (
    {{ ---- curated scene templates ({len(curated)}) ---- }}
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