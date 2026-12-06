# Sample Cattle Test Images (`sample_images/`)

Any `.jpg`, `.jpeg`, or `.png` placed in this folder automatically appears in the **1-Click Sample Cow Strip** inside the `CattleWeight` app!

- **Dataset Test Images (`{id}_s_{weight}_{sex}.jpg`):** Automatically parse the ground-truth `weight` (kg) and suggest `4.4 cm` sticker diameter!
- **Download 5 Unseen B3 Dataset Cows (~1.8 MB) via Kaggle API:**
  ```powershell
  $env:KAGGLE_USERNAME = "your_kaggle_username"
  $env:KAGGLE_KEY = "your_kaggle_api_key"
  .\backend\.venv\Scripts\python.exe scripts\download_sample_cows.py
  ```
  *(Or download `/kaggle/working/sample_test_images/` from `07-demo-test` on Kaggle and drop those `.jpg` files here!)*
