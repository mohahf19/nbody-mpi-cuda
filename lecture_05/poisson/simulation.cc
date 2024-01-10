/* -------------------------------------------------------------------------- */
#include "simulation.hh"
/* -------------------------------------------------------------------------- */
#include <cmath>
#include <iostream>
/* -------------------------------------------------------------------------- */

void printArray(float *array, int size, int tag)
{
    std::cout << "tag: " << tag << " ";
    for (int i = 0; i < size; i++)
    {
        std::cout << array[i] << " ";
    }
    std::cout << std::endl;
}
/* -------------------------------------------------------------------------- */
Simulation::Simulation(int m, int m_start, int m_length, int n, int n_iter, int prank, int psize, bool async_mode)
    : m_global_m(m), m_global_n(n), m_n_iter(n_iter), m_h_m(1. / m),
      m_h_n(1. / n), m_grids(m_length, n), m_f(m_length, n), prank(prank), psize(psize),
      async_mode(async_mode), m_dumper(new DumperASCII(m_grids.old())),
      m_start(m_start), m_length(m_length)
{
}

/* -------------------------------------------------------------------------- */
void Simulation::set_initial_conditions()
{
    int startingIndex, endingIndex;
    startingIndex = m_start - (m_start != 0);
    for (int i = startingIndex; i < startingIndex + m_length; i++)
    {
        for (int j = 0; j < m_global_n; j++)
        {
            m_f(shift(i), j) = -2. * 100. * M_PI * M_PI * std::sin(10. * M_PI * i * m_h_m) *
                               std::sin(10. * M_PI * j * m_h_n);
        }
    }
}

/* -------------------------------------------------------------------------- */

std::tuple<float, int> Simulation::compute()
{
    if (async_mode)
    {
        return compute_async();
    }
    else
    {
        return compute_sync();
    }
}

/* -------------------------------------------------------------------------- */
std::tuple<float, int> Simulation::compute_sync()
{
    int s = 0;
    float l2 = 0;
    do
    {

        // exchange ghost rows
        Grid &uo = m_grids.old();

        int prev_rank = (prank == 0) ? MPI_PROC_NULL : prank - 1;
        int next_rank = (prank == psize - 1) ? MPI_PROC_NULL : prank + 1;

        if (next_rank != MPI_PROC_NULL)
        {
            int rowEnd = m_length - 1;
            // send the last row to the next rank, get the first row from the next rank and store it in the ghost row
            MPI_Sendrecv(&uo(rowEnd - 1, 0), m_global_n, MPI_FLOAT, next_rank, 0, &uo(rowEnd, 0), m_global_n, MPI_FLOAT, next_rank, MPI_ANY_TAG, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        }

        if (prev_rank != MPI_PROC_NULL)
        {
            int rowStart = 1;
            // send the first row to the previous rank, get the last row from the previous rank and store it in the ghost row
            MPI_Sendrecv(&uo(rowStart, 0), m_global_n, MPI_FLOAT, prev_rank, 0, &uo(rowStart - 1, 0), m_global_n, MPI_FLOAT, prev_rank, MPI_ANY_TAG, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        }
        l2 = compute_step_all();
        m_grids.swap();

        ++s;
    } while (s < m_n_iter);
    // m_dumper->dump(s);

    return std::make_tuple(l2, s);
}
/* -------------------------------------------------------------------------- */
std::tuple<float, int> Simulation::compute_async()
{
    int s = 0;
    float l2 = 0;
    do
    {
        // do async calls

        // Grid &u = m_grids.current();
        Grid &uo = m_grids.old();

        int prev_rank = (prank == 0) ? MPI_PROC_NULL : prank - 1;
        int next_rank = (prank == psize - 1) ? MPI_PROC_NULL : prank + 1;
        MPI_Request sendRequests[2] = {MPI_REQUEST_NULL, MPI_REQUEST_NULL};
        MPI_Request recvRequests[2] = {MPI_REQUEST_NULL, MPI_REQUEST_NULL};

        if (next_rank != MPI_PROC_NULL)
        {
            int rowEnd = m_length - 1;
            // send the last row to the next rank, get the first row from the next rank and store it in the ghost row
            MPI_Isend(&uo(rowEnd - 1, 0), m_global_n, MPI_FLOAT, next_rank, 0, MPI_COMM_WORLD, &sendRequests[0]);
            MPI_Irecv(&uo(rowEnd, 0), m_global_n, MPI_FLOAT, next_rank, MPI_ANY_TAG, MPI_COMM_WORLD, &recvRequests[0]);
        }

        if (prev_rank != MPI_PROC_NULL)
        {
            int rowStart = 1;
            // send the first row to the previous rank, get the last row from the previous rank and store it in the ghost row
            MPI_Isend(&uo(rowStart, 0), m_global_n, MPI_FLOAT, prev_rank, 0, MPI_COMM_WORLD, &sendRequests[1]);
            MPI_Irecv(&uo(rowStart - 1, 0), m_global_n, MPI_FLOAT, prev_rank, MPI_ANY_TAG, MPI_COMM_WORLD, &recvRequests[1]);
        }

        l2 = compute_step_nonghost();
        MPI_Waitall(2, recvRequests, MPI_STATUSES_IGNORE); // now the correct uo are in the ghost row
        l2 += compute_step_ghost();
        MPI_Waitall(2, sendRequests, MPI_STATUSES_IGNORE);

        m_grids.swap();

        ++s;
    } while (s < m_n_iter);
    // m_dumper->dump(s);

    return std::make_tuple(l2, s);
}

/* -------------------------------------------------------------------------- */
float Simulation::compute_step_nonghost()
{
    // Compute the new grid for all rows that don't depend on ghost rows
    float l2 = 0.;

    Grid &u = m_grids.current();
    Grid &uo = m_grids.old();

    for (int i = 1 + (prank > 0); i < m_length - 1 - (prank < psize - 1); i++)
    {
        for (int j = 1; j < m_global_n - 1; j++)
        {
            // computation of the new step
            u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) +
                              uo(i, j + 1) - m_f(i, j) * m_h_m * m_h_n);

            // L2 norm
            l2 += (uo(i, j) - u(i, j)) * (uo(i, j) - u(i, j));
        }
    }

    return l2;
}
/* -------------------------------------------------------------------------- */
float Simulation::compute_step_ghost()
{
    float l2 = 0.;
    int i;

    Grid &u = m_grids.current();
    Grid &uo = m_grids.old();

    // compute the new step for the first row
    if (prank > 0)
    {
        i = 1;
        for (int j = 1; j < m_global_n - 1; j++)
        {
            // computation of the new step
            u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) +
                              uo(i, j + 1) - m_f(i, j) * m_h_m * m_h_n);

            // L2 norm
            l2 += (uo(i, j) - u(i, j)) * (uo(i, j) - u(i, j));
        }
    }

    // compute the new step for the last row
    if (prank < psize - 1)
    {

        i = m_length - 2;
        for (int j = 1; j < m_global_n - 1; j++)
        {
            // computation of the new step
            u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) +
                              uo(i, j + 1) - m_f(i, j) * m_h_m * m_h_n);

            // L2 norm
            l2 += (uo(i, j) - u(i, j)) * (uo(i, j) - u(i, j));
        }
    }

    return l2;
}
/* -------------------------------------------------------------------------- */
float Simulation::compute_step_all()
{
    float l2 = 0.;

    Grid &u = m_grids.current();
    Grid &uo = m_grids.old();

    for (int i = 1; i < m_length - 1; i++)
    {
        for (int j = 1; j < m_global_n - 1; j++)
        {
            // computation of the new step
            u(i, j) = 0.25 * (uo(i - 1, j) + uo(i + 1, j) + uo(i, j - 1) +
                              uo(i, j + 1) - m_f(i, j) * m_h_m * m_h_n);

            // L2 norm
            l2 += (uo(i, j) - u(i, j)) * (uo(i, j) - u(i, j));
        }
    }

    return l2;
}
/* -------------------------------------------------------------------------- */
int Simulation::shift(int i)
{
    // i is expected to be the index of the row in the global grid
    // we need to shift it to the index of the row in the local grid
    // We also need to remember that the local grid contains ghost rows
    // each segment contains 2 ghost rows, except the first and last segment
    // which contain only one ghost row

    return i - m_start + (m_start != 0);
}
