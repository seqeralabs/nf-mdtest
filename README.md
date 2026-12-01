# nf-mdtest

**nf-mdtest** is a Nextflow pipeline for benchmarking filesystem **metadata**
performance with [mdtest](https://github.com/hpc/ior) (the metadata benchmark
from the IOR suite). It exists to compare Fusion's two metadata frontends
(`fusefs` and `entryfs`) under realistic, concurrent metadata workloads, and to
track metadata performance over time.

It complements Fusion's per-operation microbenchmarks: those isolate the cost
of a single operation on one thread, while nf-mdtest drives real workloads at
scale, with concurrency from MPI ranks.

## How it works

Each file under `assets/` is an mdtest **workload**: a set of mdtest flags
(comment lines starting with `#` are ignored). The `MDTEST` process runs each
workload against a base directory and captures mdtest's summary table. Files are
always created 0-byte (`-w 0`), so the benchmark measures the metadata plane,
not data transfer, which is identical across frontends.

## Usage

### Plain filesystem (no Fusion)

By default Wave builds the mdtest image from `modules/mdtest/Dockerfile`. For a
local run without Wave, build the image once and use `-profile local`:

```bash
docker build -t nf-mdtest:latest modules/mdtest      # once

nextflow run . -profile local \
  --basedir /tmp \
  --job_files 'assets/*.mdtest' \
  --ranks 4
```

### Fusion A/B

Run the same workload against each frontend over an object-store work
directory, then diff the two result sets. The `fusion` profile enables Fusion
and Wave and flips `FUSION_FRONTEND` through `containerOptions` (an `env {}`
block is applied too late for Fusion to see it), and fails the task if the arm
that mounted is not the arm requested.

```bash
nextflow run . -profile fusion -work-dir s3://<bucket>/scratch \
  --frontend fusefs  --basedir /fusion/s3/<bucket>/scratch \
  --job_files 'assets/*.mdtest' --ranks 4 --outdir results/fusefs

nextflow run . -profile fusion -work-dir s3://<bucket>/scratch \
  --frontend entryfs --basedir /fusion/s3/<bucket>/scratch \
  --job_files 'assets/*.mdtest' --ranks 4 --outdir results/entryfs
```

## Parameters

| Parameter          | Description                                                                                                  | Default        |
| ------------------ | ------------------------------------------------------------------------------------------------------------ | -------------- |
| `job_files`        | Glob of mdtest workload files; relative paths fall back to the pipeline, so `assets/*.mdtest` works anywhere | required       |
| `basedir`          | Directory to run mdtest in (the Fusion mount, or `/tmp`)                                                     | task `workDir` |
| `ranks`            | MPI ranks (`mpirun -np`); the concurrency dimension                                                          | `1`            |
| `iterations`       | mdtest iterations (`-i`); reports min/mean/max/stddev                                                        | `3`            |
| `frontend`         | `fusefs` or `entryfs` (fusion profile only)                                                                  | `fusefs`       |
| `pprof`            | Fusion profiles to record, passed as `FUSION_PPROF` (fusion profile only)                                    | unset          |
| `outdir`           | Where to publish result tables; on cloud runs set a persistent location such as `s3://my-bucket/results`     | `results`      |
| `publish_dir_mode` | How result tables are published (Nextflow `publishDir` mode)                                                 | `copy`         |

## Workloads

| Asset                    | What it stresses                                            |
| ------------------------ | ---------------------------------------------------------- |
| `flat-files.mdtest`      | Wide single dir of 0-byte files: readdir hydration, lookup |
| `flat-dirs.mdtest`       | Wide single dir of subdirs: mkdir/rmdir/getattr            |
| `deep-tree.mdtest`       | Deep narrow tree: dentry tree and per-level hydration      |
| `unique-per-rank.mdtest` | Private dir per rank: parallel scaling without contention  |

## Notes

- **Discard the first iteration.** mdtest does not warm up; with a cold mount
  the first of `-i` iterations pays one-time hydration. Read the mean of the
  later iterations, or raise `-i`.
- **Single session per run.** Keep each run to one mount over one work dir:
  `fusefs` probes ancestor-derived metadata locations where `entryfs` does not,
  so a cross-prefix setup would confound the comparison.
- mdtest has no JSON output; results are the raw summary tables. A parser to
  turn them into a single comparison table is a follow-up.
- The tool image is built from `modules/mdtest/Dockerfile` and pushed to
  `public.cr.seqera.io/fusion/nf-mdtest` by `.github/workflows/release.yml` (the
  same pattern as `seqeralabs/fusion-xfstests`), so the IOR-from-source build
  runs once in CI rather than per run. On a Fusion compute environment Wave
  injects the Fusion layer additively on top of it. `-profile local` uses a
  locally built `nf-mdtest:latest` instead, for offline runs.
