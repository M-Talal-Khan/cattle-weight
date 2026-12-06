# KiloMoo — Smart Photo Cattle Scale (Flutter Web & Android)

Cross-platform Flutter client (`KiloMoo`, Android package `com.talal.cattleweight`) for contactless cattle weight estimation from a single side-view photograph.

---

## 1. Design Philosophy

- **Everyday Clarity First, Research Depth on Demand:** Main screens (**Home**, **My Herd**, **Weigh Cattle**, **Sticker Guide**, **Settings**) use clear, everyday language anyone on a farm or livestock market can understand immediately—keeping deep computer-vision equations and pipeline benchmarks neatly organized inside the **About** page.
- **Tonal Surface Depth (Zero AI Wireframe Outlines):** Cards (`BentoTile`, `HigStatCard`, `HigSection`) rely on pure surface elevation and soft natural shadows rather than boxy 1px wireframe outlines or glowing top borders.
- **Dual Refined Themes:**
  - **Clean Light (Default):** Crisp alabaster canvas (`#F4F6FA`) with pure `#FFFFFF` floating cards, soft elevation shadows, and royal blue (`#2563EB`) primary actions.
  - **Warm Charcoal Dark:** Velvety carbon-charcoal surfaces (`#141518` canvas, `#1F2228` cards, `#191B1F` recessed wells, `#4F8EF7` studio blue) with soft neutral particle links and zero cold neon glare.
- **Custom KiloMoo Identity:** Transparent RGBA brand mark ([`assets/brand/kilomoo_logo.png`](assets/brand/kilomoo_logo.png)), Web favicon/PWA icons, and Android launcher icons.

---

## 2. Key Features

1. **Real Bull Before/After Hero Slider ([`lib/widgets/cow_scan_slider.dart`](lib/widgets/cow_scan_slider.dart)):** Interactive draggable split comparing an original Zebu bull photograph with the actual body outline and round sticker lock produced by our trained pipeline.
2. **Famous Livestock Weight Units (`WeightUnit` in [`lib/models/prediction.dart`](lib/models/prediction.dart)):**
   - Dataset and backend store weights in **`kg`**, while the app automatically converts and displays predictions, herd averages, timelines, and scale logs in:
     - **Kilograms (`kg`)**
     - **Pounds (`lb`)** — `1 kg = 2.2046 lb`
     - **Maunds / Mann (`Maund`)** — `1 Maund = 40 kg`
     - **Stones (`st`)** — `1 st = 6.3503 kg`
     - **Quintals (`q`)** — `1 q = 100 kg`
3. **Filterable, Bounded Photo Queue ([`lib/screens/capture_screen.dart`](lib/screens/capture_screen.dart)):**
   - Upload 10+ cattle photos at once into a bounded (`450px` max-height) scrollable **Photo Queue** with instant filter pills: **`All`**, **`Needs Check`**, **`Working`**, and **`Done`**.
   - **Change Sticker Size Without Re-Uploading:** Switch any uploaded photo between `4.4 cm`, `20.0 cm`, or custom `cm` in memory (`updateQueueItemStickerCm`).
   - **One-by-One Background Processing:** Runs weight calculations sequentially in the background so CPU inference never times out.
4. **Left-Sidebar Sign Out & Collapsible Navigation ([`lib/main.dart`](lib/main.dart)):** Direct **Sign Out** button on the left desktop rail (`256px ↔ 76px`) and adaptive mobile bottom tab bar (`< 860px`).
5. **8-Section Interactive About Monograph ([`lib/screens/about_screen.dart`](lib/screens/about_screen.dart)):** Centered sticky top section ribbon, `20.0 cm` vs `4.4 cm` scale-error simulator, interactive 6-stage pipeline inspector, benchmark explorer, **Muhammad Talal Khan** developer authorship, and `CC BY 4.0` **Acme AI Ltd.** dataset credits.

---

## 3. How to Run on Web (Laptop)

```powershell
# 1. Start Backend + Web App automatically
.\scripts\start_demo.ps1

# Or run Flutter Web directly against a running backend on http://localhost:8000:
cd app
flutter pub get
flutter run -d chrome
```

---

## 4. How to Run & Launch the Mobile App (Android Phone or Emulator)

### Option A — Run on a Real Android Phone (USB + Same Wi-Fi)
1. **Keep the FastAPI backend running on your laptop** (it already listens on `0.0.0.0:8000` so devices on your Wi-Fi can reach it):
   ```powershell
   .\scripts\start_demo.ps1 -BackendOnly
   ```
   Note the **`Android Wi-Fi URL: http://<YOUR-LAPTOP-IP>:8000`** printed in the terminal (or run `ipconfig` and copy your `IPv4 Address`, e.g., `http://192.168.1.15:8000`).
2. **Enable USB Debugging on your Android phone:**
   - Open **Settings → About Phone** and tap **Build Number** 7 times.
   - Go to **Settings → System → Developer Options** and turn on **USB Debugging**.
   - Plug your phone into your laptop via USB and tap **Allow** on the prompt.
3. **Verify Flutter sees your phone and launch KiloMoo:**
   ```powershell
   cd app
   flutter devices
   flutter run -d <your-device-id>
   ```
4. **Point the phone app to your laptop backend:**
   - On the **Sign In** screen, tap **`Server: ...`** at the bottom (or open **Settings** inside the app), enter `http://<YOUR-LAPTOP-IP>:8000`, and tap **Test**.
   - Allow Windows Firewall if prompted so port `8000` is reachable over private Wi-Fi.

### Option B — Build a Standalone Installable Android APK
```powershell
cd app
flutter build apk --release
```
Copy `app\build\app\outputs\flutter-apk\app-release.apk` to your Android phone and tap to install **KiloMoo** directly on your home screen!

### Option C — Run on Android Studio Emulator
1. Open **Android Studio → Device Manager** and start any Pixel / Android virtual device.
2. Notice `AppState.defaultServerUrl()` automatically uses **`http://10.0.2.2:8000`** on Android, which maps directly from the Android Emulator to your laptop’s `localhost:8000` with zero configuration!
3. Run:
   ```powershell
   cd app
   flutter run
   ```

---

## 5. Verification

```powershell
cd app
flutter analyze
flutter test
flutter build web
```
