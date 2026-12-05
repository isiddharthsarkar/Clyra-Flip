# Clyra-Flip CI/CD Workflow Structure Diagram

Below is the visual flow of the **matrix-based split pipeline** (16 job definitions → 150 parallel runs).

```mermaid
graph TD
    %% Styling
    classDef setup fill:#e1f5e1,stroke:#2e7d32,stroke-width:2px
    classDef division fill:#fff3e0,stroke:#f57c00,stroke-width:2px
    classDef matrix fill:#e3f2fd,stroke:#1565c0,stroke-width:1px
    classDef verify fill:#fce4ec,stroke:#c2185b,stroke-width:2px
    classDef package fill:#f3e5f5,stroke:#7b1fa2,stroke-width:2px
    classDef release fill:#ffebee,stroke:#b71c1c,stroke-width:3px

    %% Section 1: Setup
    setup["setup-environment<br/>Env + Clang + Deps<br/>(1 run)"]
    class setup setup

    %% Section 2: RUAN Division
    ruan_def["ruan-defconfig<br/>gki_defconfig + olddefconfig<br/>(1 run)"]
    class ruan_def division

    ruan_sub["ruan-subdir-build<br/>matrix: 64 kernel subsystem dirs<br/>(64 runs)"]
    class ruan_sub matrix

    ruan_link["ruan-image-link<br/>Link all objects into Image<br/>(1 run)"]
    class ruan_link matrix

    ruan_mod["ruan-modules<br/>matrix: core, net, drivers, all<br/>(4 runs)"]
    class ruan_mod matrix

    ruan_dtbs["ruan-dtbs<br/>matrix: qcom, other<br/>(2 runs)"]
    class ruan_dtbs matrix

    %% Section 3: DIZI Division
    dizi_def["dizi-defconfig<br/>gki_defconfig + olddefconfig<br/>(1 run)"]
    class dizi_def division

    dizi_sub["dizi-subdir-build<br/>matrix: 64 kernel subsystem dirs<br/>(64 runs)"]
    class dizi_sub matrix

    dizi_link["dizi-image-link<br/>Link all objects into Image<br/>(1 run)"]
    class dizi_link matrix

    dizi_mod["dizi-modules<br/>matrix: core, net, drivers, all<br/>(4 runs)"]
    class dizi_mod matrix

    dizi_dtbs["dizi-dtbs<br/>matrix: qcom, other<br/>(2 runs)"]
    class dizi_dtbs matrix

    %% Section 4: Verify
    ruan_verify["verify-ruan<br/>Check Image + .ko + .dtb<br/>(1 run)"]
    class ruan_verify verify

    dizi_verify["verify-dizi<br/>Check Image + .ko + .dtb<br/>(1 run)"]
    class dizi_verify verify

    %% Section 5: Package
    ruan_pkg["package-ruan<br/>Create flashable zip<br/>(1 run)"]
    class ruan_pkg package

    dizi_pkg["package-dizi<br/>Create flashable zip<br/>(1 run)"]
    class dizi_pkg package

    %% Section 6: Head Executive
    head["head-executive<br/>Universal Zip + Release v1.0.0<br/>(1 run)"]
    class head release

    %% Connections: Setup -> Defconfigs
    setup --> ruan_def
    setup --> dizi_def

    %% RUAN Division flow
    ruan_def --> ruan_sub
    ruan_sub --> ruan_link
    ruan_def --> ruan_mod
    ruan_def --> ruan_dtbs
    ruan_link --> ruan_verify
    ruan_mod --> ruan_verify
    ruan_dtbs --> ruan_verify
    ruan_verify --> ruan_pkg

    %% DIZI Division flow
    dizi_def --> dizi_sub
    dizi_sub --> dizi_link
    dizi_def --> dizi_mod
    dizi_def --> dizi_dtbs
    dizi_link --> dizi_verify
    dizi_mod --> dizi_verify
    dizi_dtbs --> dizi_verify
    dizi_verify --> dizi_pkg

    %% Packages -> Head Executive
    ruan_pkg --> head
    dizi_pkg --> head

    %% Legend
    subgraph Legend
        setup_l["🟢 Setup"]
        div_l["🟠 Division (per device)"]
        mat_l["🔵 Matrix (parallel runs)"]
        ver_l["🟣 Verify"]
        pkg_l["🟪 Package"]
        rel_l["🔴 Release"]
    end
```

## Job Summary

| Job Definition | Matrix | Total Runs | Purpose |
|---|---|---|---|
| `setup-environment` | — | 1 | Install deps, setup clang toolchain |
| `ruan-defconfig` | — | 1 | Generate RUAN kernel config |
| `ruan-subdir-build` | 64 subdirectories | 64 | Build individual kernel subsystems |
| `ruan-image-link` | — | 1 | Link all objects into final Image |
| `ruan-modules` | 4 categories | 4 | Build kernel modules (.ko) |
| `ruan-dtbs` | 2 types | 2 | Build device tree binaries |
| `dizi-defconfig` | — | 1 | Generate DIZI kernel config |
| `dizi-subdir-build` | 64 subdirectories | 64 | Build individual kernel subsystems |
| `dizi-image-link` | — | 1 | Link all objects into final Image |
| `dizi-modules` | 4 categories | 4 | Build kernel modules (.ko) |
| `dizi-dtbs` | 2 types | 2 | Build device tree binaries |
| `verify-ruan` | — | 1 | Verify RUAN outputs |
| `verify-dizi` | — | 1 | Verify DIZI outputs |
| `package-ruan` | — | 1 | Create RUAN flashable zip |
| `package-dizi` | — | 1 | Create DIZI flashable zip |
| `head-executive` | — | 1 | Universal zip & publish Release v1.0.0 |
| **Total** | | **150** | |

## Key Features

- **File size: 70 KB** — well under GitHub's 500 KB workflow limit
- **150 parallel runs** across 16 job definitions via `strategy.matrix`
- **Fail-fast: false** — one subdirectory build failure doesn't stop others
- **All RUAN and DIZI subdirectory builds run simultaneously** — no single job overload
- **Android 17 only, 6.6.192 kernel, ruan/dizi only**
- **No LineageOS or third-party references**