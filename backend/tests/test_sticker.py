"""Synthetic shape tests for DIP sticker detection and scale calculation."""

from __future__ import annotations

import cv2
import numpy as np
import pytest

from cattle_weight.pipeline.sticker import compute_target_radius_px, detect_sticker


def test_compute_target_radius_matches_guide_example() -> None:
    target_r = compute_target_radius_px(user_sticker_cm=6.0, training_sticker_cm=4.4)
    assert target_r == pytest.approx(136.3636, rel=1e-3)
    assert (target_r / 30.0) == pytest.approx(4.5454, rel=1e-3)


def test_detect_sticker_on_synthetic_circle_and_noise() -> None:
    img = np.zeros((300, 400, 3), dtype=np.uint8)
    # Bright orange sticker in BGR: (B=0, G=140, R=255)
    cv2.circle(img, center=(210, 140), radius=30, color=(0, 140, 255), thickness=-1)
    # Small stray noise speck (should be removed by morphological open / min_area_px)
    cv2.rectangle(img, (20, 20), (23, 23), (0, 140, 255), thickness=-1)
    # Non-circular distracting bar (high aspect ratio, low circularity)
    cv2.rectangle(img, (30, 220), (180, 232), (0, 140, 255), thickness=-1)

    res = detect_sticker(img, user_sticker_cm=6.0, training_sticker_cm=4.4)
    assert res.found is True
    assert res.method == "contour"
    assert res.radius_px == pytest.approx(30.0, abs=1.5)
    assert res.circularity > 0.85
    assert res.scale_factor == pytest.approx(136.3636 / res.radius_px, rel=1e-2)


def test_detect_sticker_hough_fallback_on_grayscale_circle() -> None:
    img = np.full((240, 240, 3), 40, dtype=np.uint8)
    # Neutral white circle (low HSV saturation so HSV mask misses it, Hough catches it)
    cv2.circle(img, center=(120, 120), radius=28, color=(230, 230, 230), thickness=-1)

    res = detect_sticker(img, user_sticker_cm=4.4, training_sticker_cm=4.4)
    assert res.found is True
    assert res.method == "hough"
    assert res.radius_px == pytest.approx(28.0, abs=2.5)


def test_detect_sticker_returns_not_found_on_blank_image() -> None:
    blank = np.zeros((160, 160, 3), dtype=np.uint8)
    res = detect_sticker(blank)
    assert res.found is False
    assert res.scale_factor == 0.0


def test_detect_sticker_maps_radius_back_from_high_res_image() -> None:
    high_res = np.zeros((2400, 3200, 3), dtype=np.uint8)
    cv2.circle(high_res, center=(1600, 1200), radius=120, color=(0, 140, 255), thickness=-1)

    res = detect_sticker(high_res, user_sticker_cm=4.4, training_sticker_cm=4.4)
    assert res.found is True
    assert res.radius_px == pytest.approx(120.0, abs=4.0)
    assert res.center_xy is not None
    assert res.center_xy[0] == pytest.approx(1600.0, abs=6.0)


def test_detect_sticker_ignores_background_speck_when_region_mask_provided() -> None:
    img = np.zeros((360, 480, 3), dtype=np.uint8)
    # Perfect tiny yellow circle outside cow in background (r=7)
    cv2.circle(img, center=(40, 40), radius=7, color=(40, 220, 240), thickness=-1)
    # Cow mask + real yellow sticker on cow flank (r=24) with sunlit white glare spot inside
    cow_mask = np.zeros((360, 480), dtype=np.uint8)
    cv2.rectangle(cow_mask, (100, 80), (420, 290), 255, thickness=-1)
    cv2.circle(img, center=(250, 180), radius=24, color=(80, 220, 235), thickness=-1)
    cv2.circle(img, center=(246, 176), radius=8, color=(245, 248, 250), thickness=-1)

    res = detect_sticker(img, region_mask=cow_mask, user_sticker_cm=4.4, training_sticker_cm=4.4)
    assert res.found is True
    assert res.radius_px == pytest.approx(24.0, abs=2.5)


def test_detect_sticker_finds_pale_glared_sticker_on_tan_cow_via_tophat() -> None:
    img = np.zeros((360, 480, 3), dtype=np.uint8)
    cow_mask = np.zeros((360, 480), dtype=np.uint8)
    # Warm tan/brown cow hide (BGR 110, 140, 175 -> HSV H~15, S~95)
    cv2.rectangle(img, (80, 70), (410, 300), (110, 140, 175), thickness=-1)
    cv2.rectangle(cow_mask, (80, 70), (410, 300), 255, thickness=-1)
    # Pale washed-out sunlit yellow-white sticker (low HSV saturation S<18, bright V=242)
    cv2.circle(img, center=(240, 160), radius=22, color=(215, 240, 242), thickness=-1)

    res = detect_sticker(img, region_mask=cow_mask, user_sticker_cm=4.4, training_sticker_cm=4.4)
    assert res.found is True
    assert res.radius_px == pytest.approx(22.0, abs=2.5)


def test_detect_sticker_yellow_circle_with_red_sniper_crosshair() -> None:
    img = np.zeros((400, 560, 3), dtype=np.uint8)
    cow_mask = np.zeros((400, 560), dtype=np.uint8)
    # Brown cow body + bright shoulder glare spot that must NOT distract from yellow+crosshair disc
    cv2.rectangle(img, (70, 60), (490, 340), (70, 105, 145), thickness=-1)
    cv2.rectangle(cow_mask, (70, 60), (490, 340), 255, thickness=-1)
    cv2.circle(img, center=(150, 120), radius=34, color=(190, 200, 210), thickness=-1)

    # Yellow circular sticker (cx=300, cy=180, r=28) cut into 4 wedges by a red sniper + crosshair
    cx, cy, r = 300, 180, 28
    cv2.circle(img, center=(cx, cy), radius=r, color=(35, 225, 245), thickness=-1)
    cv2.line(img, (cx - r - 6, cy), (cx + r + 6, cy), color=(25, 25, 230), thickness=7)
    cv2.line(img, (cx, cy - r - 6), (cx, cy + r + 6), color=(25, 25, 230), thickness=7)

    res = detect_sticker(img, region_mask=cow_mask, user_sticker_cm=5.0, training_sticker_cm=4.4)
    assert res.found is True
    assert res.center_xy is not None
    assert res.center_xy[0] == pytest.approx(float(cx), abs=2.0)
    assert res.center_xy[1] == pytest.approx(float(cy), abs=2.0)
    assert res.radius_px == pytest.approx(float(r), abs=2.5)


def test_detect_sticker_dark_yellow_10cm_with_red_crosshair_in_shade() -> None:
    img = np.zeros((480, 640, 3), dtype=np.uint8)
    cow_mask = np.zeros((480, 640), dtype=np.uint8)
    # Brown hide (HSV H~13) with a pale glare patch as a distractor
    cv2.rectangle(img, (60, 60), (580, 400), (40, 80, 130), thickness=-1)
    cv2.rectangle(cow_mask, (60, 60), (580, 400), 255, thickness=-1)
    cv2.circle(img, center=(140, 120), radius=30, color=(200, 210, 220), thickness=-1)

    # Large shaded dark-yellow sticker (H~23, V~92: too dark for pale-yellow range) + red crosshair
    cx, cy, r = 360, 230, 45
    cv2.circle(img, center=(cx, cy), radius=r, color=(0, 70, 92), thickness=-1)
    cv2.line(img, (cx - r - 8, cy), (cx + r + 8, cy), color=(20, 20, 210), thickness=9)
    cv2.line(img, (cx, cy - r - 8), (cx, cy + r + 8), color=(20, 20, 210), thickness=9)

    res = detect_sticker(img, region_mask=cow_mask, user_sticker_cm=10.0, training_sticker_cm=4.4)
    assert res.found is True
    assert res.center_xy is not None
    assert res.center_xy[0] == pytest.approx(float(cx), abs=3.0)
    assert res.center_xy[1] == pytest.approx(float(cy), abs=3.0)
    assert res.radius_px == pytest.approx(float(r), abs=3.5)


def test_detect_sticker_vivid_yellow_does_not_bleed_into_flash_lit_fur() -> None:
    # Simulates indoor flash bounce off a large 20 cm yellow sticker onto cream/spotted fur below.
    hsv_canvas = np.zeros((480, 640, 3), dtype=np.uint8)
    cow_mask = np.zeros((480, 640), dtype=np.uint8)
    cv2.rectangle(cow_mask, (60, 50), (580, 410), 255, thickness=-1)
    # Neutral white/speckled hide (H=20, S=14, V=190)
    hsv_canvas[50:410, 60:580] = (20, 14, 190)
    # Warm yellow flash bounce halo below sticker (H=22, S=64, V=115: passes S>=28, fails S>=80)
    cv2.ellipse(hsv_canvas, (320, 248), (68, 46), 0, 0, 360, (22, 64, 115), thickness=-1)
    # Actual vivid 20 cm yellow circular sticker (cx=320, cy=195, r=46 -> H=27, S=195, V=252)
    cx, cy, r = 320, 195, 46
    cv2.circle(hsv_canvas, (cx, cy), r, (27, 195, 252), thickness=-1)
    bgr = cv2.cvtColor(hsv_canvas, cv2.COLOR_HSV2BGR)

    res = detect_sticker(bgr, region_mask=cow_mask, user_sticker_cm=20.0, training_sticker_cm=4.4)
    assert res.found is True
    assert res.center_xy is not None
    assert res.center_xy[0] == pytest.approx(float(cx), abs=2.0)
    assert res.center_xy[1] == pytest.approx(float(cy), abs=2.0)
    assert res.radius_px == pytest.approx(float(r), abs=2.0)
    assert res.circularity > 0.94

