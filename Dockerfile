# ── Base: NVIDIA HPC SDK with CUDA 12.3 on Ubuntu 22.04 ─────────────
FROM nvcr.io/nvidia/nvhpc:24.1-devel-cuda12.3-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive

# ── System dependencies ─────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    cmake \
    ninja-build \
    curl \
    ca-certificates \
    git \
    python3 \
    libfftw3-dev \
    libopenblas-dev \
    liblapack-dev \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# ── Download QE 7.5 ────────────────────────────────────────────────
WORKDIR /build
RUN curl -L \
    https://gitlab.com/QEF/q-e/-/archive/qe-7.5/q-e-qe-7.5.tar.gz \
    | tar -xz

# ── CMake Configure ─────────────────────────────────────────────────
#    NVFORTRAN_CUDA_CC and NVFORTRAN_CUDA_VERSION are the newer
#    QE 7.4+ cmake variables replacing CMAKE_CUDA_ARCHITECTURES.
RUN cmake -S q-e-qe-7.5 -B q-e-build \
    -G Ninja \
    -DCMAKE_Fortran_COMPILER=nvfortran \
    -DCMAKE_C_COMPILER=nvc \
    -DQE_ENABLE_CUDA=ON \
    -DQE_ENABLE_OPENACC=ON \
    -DQE_ENABLE_MPI=OFF \
    -DQE_ENABLE_OPENMP=ON \
    -DNVFORTRAN_CUDA_CC=75 \
    -DNVFORTRAN_CUDA_VERSION=12.3 \
    -DCMAKE_BUILD_TYPE=Release \
    -DQE_FFTW_VENDOR=FFTW3 \
    -DQE_ENABLE_SCALAPACK=OFF \
    -DQE_ENABLE_ELPA=OFF \
    -DQE_ENABLE_LIBXC=OFF \
    -DQE_ENABLE_HDF5=OFF \
    -DQE_ENABLE_FOX=ON \
    -DQE_WANNIER90_INTERNAL=ON \
    -DQE_MBD_INTERNAL=ON \
    -DQE_DEVICEXLIB_INTERNAL=ON

# ── Compile ─────────────────────────────────────────────────────────
RUN cmake --build q-e-build --target pw.x -j"$(nproc)"

# ── Install ─────────────────────────────────────────────────────────
RUN cp q-e-build/bin/pw.x /usr/local/bin/

# ── Cleanup build directory ─────────────────────────────────────────
RUN rm -rf /build

# ── Environment ─────────────────────────────────────────────────────
ENV OMP_NUM_THREADS=4
ENV PATH="/usr/local/bin:${PATH}"

# ── Working directories ────────────────────────────────────────────
RUN mkdir -p /workspace \
    && chmod 777 /workspace

WORKDIR /workspace

CMD ["bash"]
