/* -------------------------------------------------------------------------- */
#include "simulation.hh"
/* -------------------------------------------------------------------------- */
#include <chrono>
#include <iostream>
#include <sstream>
#include <tuple>
#include <chrono>
#include <string.h>
/* -------------------------------------------------------------------------- */
#include <mpi.h>
/* -------------------------------------------------------------------------- */

typedef std::chrono::high_resolution_clock clk;
typedef std::chrono::duration<double> second;

static void usage(const std::string &prog_name)
{
    std::cerr << prog_name << " <sync|async> <grid_size> <n_iter>" << std::endl;
    exit(0);
}

int main(int argc, char *argv[])
{
    MPI_Init(&argc, &argv);
    int prank, psize;

    MPI_Comm_rank(MPI_COMM_WORLD, &prank);
    MPI_Comm_size(MPI_COMM_WORLD, &psize);

    if (argc != 4)
        usage(argv[0]);

    std::stringstream arg_1(argv[2]), arg_2(argv[3]);
    int N;
    int n_iter;
    bool async_mode = strcmp(argv[1], "async") == 0;
    arg_1 >> N;
    arg_2 >> n_iter;

    if (arg_1.fail() || arg_1.fail())
        usage(argv[0]);

    // Chop up the rows of the grid
    // rows_per_proc=ceil(N/psize)
    int rows_per_proc = N / psize + (N % psize != 0);
    int start_row = rows_per_proc * prank;
    int row_length = std::min(rows_per_proc, N - rows_per_proc * (psize - 1)) + ((prank == 0 || prank == psize - 1) ? 1 : 2);

    // Initialize the simulation
    Simulation simu(N, start_row, row_length, N, n_iter, prank, psize, async_mode);

    simu.set_initial_conditions();

    float l2;
    int k;

    auto start = clk::now();
    std::tie(l2, k) = simu.compute();
    auto end = clk::now();

    second time = end - start;

    float send_l2 = l2;
    float result_l2;

    MPI_Reduce(&send_l2, &result_l2, 1, MPI_FLOAT, MPI_SUM, 0, MPI_COMM_WORLD);
    if (prank == 0)
    {
        const char *mode = async_mode ? "async" : "sync";
        std::cout << mode << " " << psize << " " << N << " " << k << " " << std::scientific << result_l2 << " " << time.count() << std::endl;
    }
    MPI_Finalize();
    return 0;
}
