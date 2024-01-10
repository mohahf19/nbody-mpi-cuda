module load intel
export KMP_AFFINITY=compact
export granularity=fine
export OMP_NUM_THREADS=8
srun -n 1 -N 1 --cpus-per-task=$OMP_NUM_THREADS ./jacobi-naive 1000