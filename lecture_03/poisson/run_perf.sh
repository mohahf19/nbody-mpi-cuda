#!/bin/bash -l
#SBATCH --reservation=Course-math-454-week
#SBATCH --account=math-454

perf stat -e L1-dcache-loads,L1-dcache-load-misses ./poisson_ij
perf stat -e L1-dcache-loads,L1-dcache-load-misses ./poisson_ji