#!/bin/bash -l
#SBATCH --reservation=Course-math-454-week
#SBATCH --account=math-454
#SBATCH --cpus-per-task=20

export OMP_NUM_THREADS=${SLURM_CPUS_PER_TASK}

./poisson
