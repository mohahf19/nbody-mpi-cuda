#!/bin/sh
module load intel
export KMP_AFFINITY=compact
export granularity=fine
export OMP_NUM_THREADS=8
srun -n 1 -N 1 --reservation=Course-math-454 -A math-454 --cpus-per-task=$OMP_NUM_THREADS ./stream