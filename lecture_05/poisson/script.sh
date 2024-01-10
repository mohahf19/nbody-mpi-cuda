NUM_TASKS=(1 2 4 8 16 32 64)
for NUM_TASK in ${NUM_TASKS[@]}; do
    SQRT_NUM_TASK=$(echo "scale=20; sqrt($NUM_TASK)" | bc)
    SCALING_N=$(printf "%.0f" $(echo "4096 * $SQRT_NUM_TASK" | bc))
    echo "NUM_TASK: ${NUM_TASK}"
    echo "SQRT_NUM_TASK: ${SQRT_NUM_TASK}"
    echo "SCALING_N: ${SCALING_N}"
    echo ""
    if [ $NUM_TASK -gt 36 ]; then
        SCALING_N=$SCALING_N sbatch --qos=parallel -n $NUM_TASK -o "res/poisson_${NUM_TASK}.out" run_varying_size.job
    else
        SCALING_N=$SCALING_N sbatch -n $NUM_TASK -o "res/poisson_${NUM_TASK}.out"  run_varying_size.job
    fi
    echo ""
done