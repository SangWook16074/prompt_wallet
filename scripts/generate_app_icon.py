#!/usr/bin/env python3
"""Prompt Wallet 앱 아이콘 생성기.

컨셉: 카드지갑.
- 배경: 딥 블랙 (#0A0A0A)
- 뒤 카드: Electric Blue (#3B82F6) — 프로젝트 펑키 팔레트의 시그니처
- 앞 카드: 화이트 (#F5F5F5), 내부에 텍스트 라인 3줄 (프롬프트)

iOS 앱 아이콘 사이즈 전부 + Android mipmap 5단계 + adaptive icon foreground/background
까지 한번에 출력한다.

실행:
  python3 scripts/generate_app_icon.py
"""

from __future__ import annotations

import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

BG = (10, 10, 10, 255)
CARD_BACK = (59, 130, 246, 255)   # Electric Blue
CARD_FRONT = (245, 245, 245, 255)
LINE_DARK = (10, 10, 10, 255)


def rounded_rect_mask(size, radius):
    w, h = size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle((0, 0, w, h), radius=radius, fill=255)
    return mask


def make_card(w, h, radius, fill, rotation=0):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w, h), radius=radius, fill=fill)
    if rotation:
        img = img.rotate(rotation, resample=Image.BICUBIC, expand=True)
    return img


def draw_master(size=1024):
    img = Image.new("RGBA", (size, size), BG)

    # ── 카드 치수
    card_w = int(size * 0.66)
    card_h = int(card_w * 0.62)   # 카드 비율
    radius = int(card_w * 0.13)

    # ── 뒤 카드 (Electric Blue) — 좌상단 방향으로 살짝 회전
    back = make_card(card_w, card_h, radius, CARD_BACK, rotation=-8)

    # 부드러운 그림자 (블랙 위에서도 깊이감 살짝)
    shadow_back = Image.new("RGBA", back.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_back)
    sd.bitmap((0, 0), back.split()[-1], fill=(0, 0, 0, 130))
    shadow_back = shadow_back.filter(ImageFilter.GaussianBlur(radius=int(size * 0.012)))

    bx = (size - back.width) // 2 - int(size * 0.05)
    by = (size - back.height) // 2 - int(size * 0.07)
    img.alpha_composite(shadow_back, (bx + int(size * 0.01), by + int(size * 0.018)))
    img.alpha_composite(back, (bx, by))

    # ── 앞 카드 (White) — 우하단 방향으로 살짝 회전
    front = make_card(card_w, card_h, radius, CARD_FRONT, rotation=6)

    shadow_front = Image.new("RGBA", front.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_front)
    sd.bitmap((0, 0), front.split()[-1], fill=(0, 0, 0, 160))
    shadow_front = shadow_front.filter(ImageFilter.GaussianBlur(radius=int(size * 0.018)))

    fx = (size - front.width) // 2 + int(size * 0.045)
    fy = (size - front.height) // 2 + int(size * 0.055)
    img.alpha_composite(shadow_front, (fx + int(size * 0.012), fy + int(size * 0.022)))
    img.alpha_composite(front, (fx, fy))

    # ── 앞 카드 위에 텍스트 라인 그리기 (프롬프트 = 텍스트)
    overlay = Image.new("RGBA", front.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    pad_x = int(card_w * 0.15)
    pad_y = int(card_h * 0.27)
    line_h = int(card_h * 0.058)
    line_gap = int(card_h * 0.135)
    line_radius = line_h // 2
    line_widths = [int(card_w * 0.7), int(card_w * 0.55), int(card_w * 0.40)]
    for i, lw in enumerate(line_widths):
        y0 = pad_y + i * (line_h + line_gap)
        od.rounded_rectangle(
            (pad_x, y0, pad_x + lw, y0 + line_h),
            radius=line_radius,
            fill=LINE_DARK,
        )
    overlay = overlay.rotate(6, resample=Image.BICUBIC, expand=False)
    img.alpha_composite(overlay, (fx, fy))

    return img


def draw_master_no_bg(size=1024):
    """Android adaptive icon foreground: 배경 없이 카드만."""
    img = draw_master(size)
    # 배경 픽셀(완전 동일한 BG) 제거 → 투명
    px = img.load()
    bg_rgb = BG[:3]
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            # 정확히 BG 색이면 투명. (그림자 영역은 약간 다른 색이므로 살아남음)
            if (r, g, b) == bg_rgb and a == 255:
                px[x, y] = (0, 0, 0, 0)
    return img


# ── iOS 사이즈 ────────────────────────────────────────────────
IOS_SIZES = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

# Android mipmap (legacy launcher)
ANDROID_LEGACY = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

# Android adaptive icon (foreground/background). foreground는 108dp 영역 중 안전영역 66dp.
# 정사각 PNG로 추출. (Android는 자동으로 마스크 처리)
ANDROID_ADAPTIVE_FG = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}


def main():
    master = draw_master(1024)
    fg_master = draw_master_no_bg(1024)

    # iOS
    ios_dir = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    for name, sz in IOS_SIZES.items():
        out = master.resize((sz, sz), Image.LANCZOS).convert("RGB")
        out.save(os.path.join(ios_dir, name), "PNG")
        print(f"[iOS]  {name} {sz}x{sz}")

    # Android legacy (square icon)
    android_res = os.path.join(ROOT, "android", "app", "src", "main", "res")
    for folder, sz in ANDROID_LEGACY.items():
        out = master.resize((sz, sz), Image.LANCZOS).convert("RGBA")
        os.makedirs(os.path.join(android_res, folder), exist_ok=True)
        out.save(os.path.join(android_res, folder, "ic_launcher.png"), "PNG")
        print(f"[A leg] {folder}/ic_launcher.png {sz}x{sz}")

    # Android adaptive foreground (canvas 108dp 영역 안에 카드만 배치, 투명 BG)
    # foreground는 가운데 ~66dp가 안전영역이라 카드를 66/108 = 0.61 비율로 인셋
    for folder, sz in ANDROID_ADAPTIVE_FG.items():
        # 카드만 있는 fg_master를 0.65 비율로 줄여 캔버스 가운데에 배치
        scale = 0.72
        inner = int(sz * scale)
        fg_resized = fg_master.resize((inner, inner), Image.LANCZOS)
        canvas = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        offset = (sz - inner) // 2
        canvas.alpha_composite(fg_resized, (offset, offset))
        canvas.save(
            os.path.join(android_res, folder, "ic_launcher_foreground.png"), "PNG"
        )
        print(f"[A fg ] {folder}/ic_launcher_foreground.png {sz}x{sz}")

    # Adaptive icon XML + background color
    mipmap_anydpi = os.path.join(android_res, "mipmap-anydpi-v26")
    os.makedirs(mipmap_anydpi, exist_ok=True)
    with open(os.path.join(mipmap_anydpi, "ic_launcher.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            '</adaptive-icon>\n'
        )
    values_dir = os.path.join(android_res, "values")
    os.makedirs(values_dir, exist_ok=True)
    colors_path = os.path.join(values_dir, "ic_launcher_background.xml")
    with open(colors_path, "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<resources>\n'
            '    <color name="ic_launcher_background">#0A0A0A</color>\n'
            '</resources>\n'
        )
    print("[A xml] mipmap-anydpi-v26/ic_launcher.xml + values/ic_launcher_background.xml")

    # Bonus: 1024 마스터 PNG도 저장 (디자인 검토용)
    preview_dir = os.path.join(ROOT, "docs")
    os.makedirs(preview_dir, exist_ok=True)
    master.save(os.path.join(preview_dir, "app_icon_preview.png"), "PNG")
    print(f"[prev] docs/app_icon_preview.png")


if __name__ == "__main__":
    main()
