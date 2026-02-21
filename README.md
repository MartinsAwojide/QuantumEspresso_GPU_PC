# Quantum ESPRESSO 7.5 — GPU-Accelerated Docker Build

Containerised build of [Quantum ESPRESSO](https://www.quantum-espresso.org/) 7.5 with CUDA GPU acceleration, targeting NVIDIA Turing-architecture GPUs (RTX 2050 / compute capability 75).

## Prerequisites

- NVIDIA GPU with driver installed (`nvidia-smi` should work on the host)
- Docker with [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)

```bash
# Verify GPU access from Docker
docker run --rm --gpus all nvidia/cuda:12.3.0-base-ubuntu22.04 nvidia-smi
```

## Project Structure

```
.
├── Dockerfile
├── README.md
└── example
    ├── C.pz-van_ak.UPF        # Carbon pseudopotential
    ├── graphene.scf.in         # SCF calculation input
    ├── graphene.nscf.in        # Non-SCF calculation input
    └── graphene.band.in        # Band structure input
```

## Build

First build takes ~8 minutes (compile step). Subsequent builds use Docker layer caching.

```bash
docker build -t qe75-gpu .
```

## Run

Mount the `example/` directory as the workspace and launch:

```bash
docker run --gpus all --rm -it \
    --name qe75 \
    -v $(pwd)/example:/workspace \
    -e OMP_NUM_THREADS=4 \
    qe75-gpu
```

Inside the container:

```bash
pw.x -input graphene.scf.in | tee graphene.scf.out
```

## Workflow

QE band structure calculations follow a three-step pipeline:

1. **SCF** — self-consistent field calculation to obtain ground-state charge density
2. **NSCF** — non-self-consistent calculation on a denser k-point path
3. **Band** — band structure extraction

```bash
pw.x -input graphene.scf.in  | tee graphene.scf.out
pw.x -input graphene.nscf.in | tee graphene.nscf.out
pw.x -input graphene.band.in | tee graphene.band.out
```

## Monitoring GPU Usage

In a separate terminal on the host:

```bash
watch -n 0.5 nvidia-smi
```

## Build Details

| Component | Value |
|---|---|
| Quantum ESPRESSO | 7.5 |
| Base image | `nvcr.io/nvidia/nvhpc:24.1-devel-cuda12.3-ubuntu22.04` |
| Compilers | nvfortran + nvc (NVIDIA HPC SDK 24.1) |
| GPU arch | cc75 (Turing — RTX 2050) |
| Parallelism | OpenMP + OpenACC (MPI disabled) |
| Built targets | `pw.x` |

### Adding More Executables

To build additional QE programs (e.g. `ph.x`, `pp.x`), edit the Dockerfile compile and install steps:

```dockerfile
RUN cmake --build q-e-build --target pw.x ph.x pp.x -j"$(nproc)"
RUN cp q-e-build/bin/pw.x q-e-build/bin/ph.x q-e-build/bin/pp.x /usr/local/bin/
```

### Adapting for Other GPUs

Change `NVFORTRAN_CUDA_CC` to match your card:

| GPU | Compute Capability |
|---|---|
| RTX 2050 / 20-series | 75 |
| RTX 3060 / 30-series | 86 |
| RTX 4070 / 40-series | 89 |

```dockerfile
-DNVFORTRAN_CUDA_CC=86 \
```
