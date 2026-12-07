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
