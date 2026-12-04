# Architecture & Project Decisions

| Date | Decision | Reason | Alternatives Considered |
|---|---|---|---|
| 2026-12-04 | **7-day full-time timeline** | Hard semester deadline supersedes the guide's 2–3 week schedule; prioritize MVP and model training early. | 3-week schedule (not feasible) |
| 2026-12-04 | **PostgreSQL 16 + SQLModel (`animals`, `measurements`)** | Matches production path better than SQLite; `SQLModel.metadata.create_all` keeps Phase 0 fast (Alembic deferred to Phase 1). | SQLite (single-file, harder to migrate to Phase 1 server), raw SQLAlchemy |
| 2026-12-04 | **Versioned API under `/api/v1`** (`/health`, `/predict`, `/animals`) | Clean contract for Flutter client and future non-breaking v2 updates. | Unversioned `/predict` & `/history` |
| 2026-12-04 | **No authentication in Phase 0 MVP** | Keeps university demo focused on DIP/ML pipeline and app flow; auth added in Phase 1. | Firebase/Supabase Auth immediately |
| 2026-12-04 | **YOLOv8-seg over CAFE-Net** | Simple setup (`ultralytics`), fast inference, produces both mask and bbox; switch to CAFE-Net only if IoU lags significantly and buffer remains. | CAFE-Net (higher setup risk, no public code confirmed) |
| 2026-12-04 | **YOLOv8-pose selected** | Fine-tuned on dataset's 9 cattle landmarks; same `ultralytics` stack as YOLOv8-seg; avoids MMPose dependency conflicts. | MMPose ResNet-50 (AnimalPose, 20 keypoints, not fine-tuned) |
| 2026-12-04 | **Depth Pro cut for 1-day sprint (future work)** | Timeline compressed from 7 days to 1 day; Depth Pro (~950M params, ~2.5 h Kaggle GPU batch, ~2.6 s/image) is #1 on the cut list so 2D pipeline (78 features) ships reliably today. | Full 3D point cloud pipeline (deferred to Phase 1/future work) |
| 2026-12-04 | **Paper 2 excluded** | Scope strictly follows Paper 1 (`Smart Agricultural Technology`, 2025) plus guide adaptations. | Multi-paper fusion |
| 2026-12-04 | **Kaggle Notebooks for training/preprocessing** | ~48 GB dataset already hosted there + free T4 GPU; never download full dataset locally. | Local GPU (not available), Colab (session/storage friction for 48 GB) |
| 2026-12-04 | **Stub `/api/v1/predict` first** | Lets Flutter app development proceed in parallel while Kaggle models train; swap real pipeline behind same schema. | Wait for trained models before API/app |
| 2026-12-04 | **Persistent Docker volume for uploads** | Uploaded photos survive container rebuilds without committing user images to Git. | Ephemeral container filesystem, S3/cloud storage (deferred) |
| 2026-12-04 | **LASSO (`LassoCV`) as main regression model** | Handles collinear geometric features cleanly and was Paper 1's best model; compared against Heart Girth baseline, OLS, Random Forest. | ANN, Stepwise regression, XGBoost |
| 2026-12-04 | **Flutter + FastAPI + Python backend** | Cross-platform mobile UI (`CattleWeight`, `com.talal.cattleweight`) + single Python process serving PyTorch/OpenCV/scikit-learn with Swagger docs. | Flask, Node.js gateway + Python service, on-device TFLite |
| 2026-12-04 | **Never commit secrets, datasets, or weights** | Security and repo hygiene; `.gitignore` excludes `.env`, `data/`, `uploads/`, `*.pt`, `*.pkl`, `*.npy`. | Git LFS (unnecessary for weights managed separately) |
