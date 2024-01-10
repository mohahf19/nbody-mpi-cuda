/* -------------------------------------------------------------------------- */
#include "simulation.hh"
#include "grid.hh"
/* -------------------------------------------------------------------------- */
#include <iostream>
#include <exception>
/* -------------------------------------------------------------------------- */

/* -------------------------------------------------------------------------- */
__global__ void compute_step_one_thread_per_row(
    Grid uo, Grid u, Grid f, float h)
{

    // TODO: implement here the 'per row' version.
    int i = threadIdx.x + blockDim.x * blockIdx.x;
    if (i > 0 && i < u.m() - 1)
    {
        for (int j = 1; j < u.n() - 1; j++)
        {
            u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) + uo(i, j + 1) - h * f(i, j));
        }
    }
}

/* -------------------------------------------------------------------------- */
__global__ void compute_step_one_thread_per_entry(
    Grid uo, Grid u, Grid f, float h)
{

    // TODO: implement here the 'per entry' version.
    int i, j;
    i = threadIdx.x + blockDim.x * blockIdx.x;
    j = threadIdx.y + blockDim.y * blockIdx.y;
    if (i > 0 && i < u.m() - 1 && j > 0 && j < u.n() - 1)
    {
        u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) + uo(i, j + 1) - h * f(i, j));
    }
}

/* -------------------------------------------------------------------------- */
void Simulation::compute_step(const dim3 block_size)
{
    Grid &u = m_grids.current();
    Grid &uo = m_grids.old();

    int m = u.m();
    int n = u.n();

    int grid_size_x, grid_size_y;
    grid_size_x = m / block_size.x + (m % block_size.x != 0);
#if defined(PER_ROW)
    grid_size_y = 1;
#else
    grid_size_y = n / block_size.y + (n % block_size.y != 0);
#endif

    dim3 grid_size(grid_size_x, grid_size_y, 1);

    static bool first{true};
    if (first)
    {
        std::cout << "Block size:    " << block_size.x << ":" << block_size.y << "\n"
                  << "Grid_size:     " << grid_size.x << ":" << grid_size.y << std::endl;
        first = false;
    }

#if defined(PER_ROW)
    compute_step_one_thread_per_row<<<grid_size, block_size>>>(uo, u, m_f, m_h_m * m_h_n);
#else
    compute_step_one_thread_per_entry<<<grid_size, block_size>>>(uo, u, m_f, m_h_m * m_h_n);
#endif
    cudaDeviceSynchronize();

    auto error = cudaGetLastError();
    if (error != cudaSuccess)
    {
        throw std::runtime_error("Error Launching Kernel: " + std::string(cudaGetErrorName(error)) + " - " + std::string(cudaGetErrorString(error)));
    }
}
