# N-body simulation with MPI and CUDA

Parallel N-body gravity simulation in C: a Barnes-Hut version with MPI, and a brute-force version on the GPU with CUDA.

This was my final project for EPFL's Parallel and High-Performance Computing course (MATH-454), January 2024. The full write-up is in [report.pdf](report.pdf).

## What's here

- **MPI Barnes-Hut (`mpi/`):** each process builds the octree and computes the forces on its own slice of the particles, then all processes share the new positions. Force computation is about 80% of the serial run time, so that is the part that runs in parallel.
- **CUDA brute force (`cuda/`):** two kernels with one thread per particle. The naive kernel reads every particle from global memory. The tiled kernel loads blocks of particles into shared memory first, so each particle is read from global memory once per block instead of once per thread.
- **Serial baseline (`original/`):** the course's starter code, used as the reference.

## Results

All CPU runs were on EPFL's Helvetios cluster (2 × 18-core Skylake per node), and the GPU runs were on a Tesla V100.

- **MPI strong scaling:** speedup follows Amdahl's law up to 32 processes. Beyond one node (more than 36 processes), communication between nodes takes over and the speedup drops.
- **MPI weak scaling:** tested up to 256 processes and 5.6 million particles. Efficiency falls because every process still builds the whole octree.
- **CUDA:** with 1M particles and 32 or more threads per block, the tiled kernel is about 3 times faster than the naive one (16.4 s against 52.4 s with 1024 threads per block).

![MPI strong scaling against Amdahl's law](plots/mpi_strong_scaling_speedup_barnes.png)

![Naive and tiled CUDA kernels](plots/cuda_both_time_speedup.png)

## Run it

Generate test inputs with `generate_examples.py`, then build and run each version with its `Makefile`. The `.job` files are the Slurm scripts used on the cluster. See [COURSE_HOWTO.md](COURSE_HOWTO.md) for the course's build and run notes.

The plots are made by `plots/mpi.ipynb` and `plots/cuda.ipynb` from the timings in `mpi/results/` and `cuda/results/`.

## Credit

The serial starter code, the input reader and the example inputs come from the course (© 2020, Vincent Keller and EPFL SCITAS). The MPI and CUDA versions, the experiments and the report are mine.
