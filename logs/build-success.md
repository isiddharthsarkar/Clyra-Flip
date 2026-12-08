# Successful Builds

Log of successful GitHub Actions runs for the Clyra-Flip kernel workflow
(`.github/workflows/build-kernel.yml`).

> Format: oldest first (new entries appended at the bottom).

---

## Run 47521833350 - 2026-12-05 (39m 16s)

- Commit: `37868fddf`
- Branch: `arena/9efedea3-clyra-flip`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47521833350

---

## Run 47622298664 - 2026-12-06 (23m 27s)

- Commit: `1a25a913e`
- Branch: `main`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47622298664

---

## Run 47871626512 - 2026-12-07 (24m 5s)

- Commit: `f3decb553`
- Branch: `main`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47871626512
- Pipeline: Per-Device (7 jobs) — setup, ruan-build, dizi-build, package-ruan, package-dizi, release-ruan, release-dizi
- Release: assets uploaded to `v1.0.1` (both RUAN and DIZI zips)
- Note: release tag detection used `-q` which the CI gh version rejected, so v1.0.1 was updated instead of creating v1.0.2. Fixed in `08f697196` (now uses `gh api`).

---

See [build-failed.md](build-failed.md) for failure logs and root causes.

---

## Run 47987860374 - 2026-12-08 05:12 UTC (success)

- Commit: `febecd2eb8342f445244b4d663d02b2b89215feb`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47987860374

### Jobs

```
JOBS
✓ Setup: Environment & Dependencies in 1m3s (ID 147212604089)
✓ Build: Unified kernel + modules + DTBs in 32m18s (ID 147213054479)
✓ Package: Universal flashable zip in 1m30s (ID 147226524799)
✓ Release: Universal Kernel Zip in 39s (ID 147227202742)

ARTIFACTS
unified-build-out-47987860374
build-log-47987860374
clyra-flip-kernel-universal-zip-47987860374

For more information about a job, try: gh run view --job=<job-id>
View this run on GitHub: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/47987860374
```

---

## Run 48031229109 - 2026-12-08 10:12 UTC (success)

- Commit: `58c73b3ef80a6d7cccab635b8a26c35e541fe23f`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/48031229109

### Jobs

```
JOBS
✓ Setup: Environment & Dependencies in 55s (ID 147356468119)
✓ Build: Unified kernel + modules + DTBs in 31m28s (ID 147357018597)
✓ Package: Universal flashable zip in 1m22s (ID 147375396437)
✓ Release: Universal Kernel Zip in 39s (ID 147376240576)

ARTIFACTS
build-log-48031229109
clyra-flip-kernel-universal-zip-48031229109
unified-build-out-48031229109

For more information about a job, try: gh run view --job=<job-id>
View this run on GitHub: https://github.com/isiddharthsarkar/Clyra-Flip/actions/runs/48031229109
```
