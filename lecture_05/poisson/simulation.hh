#ifndef SIMULATION_HH
#define SIMULATION_HH

/* -------------------------------------------------------------------------- */
#include "double_buffer.hh"
#include "dumpers.hh"
#include "grid.hh"
/* -------------------------------------------------------------------------- */
#include <tuple>
/* -------------------------------------------------------------------------- */
#include <mpi.h>
/* -------------------------------------------------------------------------- */
class Simulation
{
public:
    Simulation(int m, int m_start, int m_length, int n, int n_iter, int prank, int psize, bool async_mode);

    /// set the initial conditions, Dirichlet and source term
    virtual void set_initial_conditions();

    /// perform the simulation
    std::tuple<float, int> compute();

    Grid m_f;

protected:
    /// compute one step and return an error
    virtual float compute_step_all();
    virtual float compute_step_ghost();
    virtual float compute_step_nonghost();

    // shift the width indices
    virtual int shift(int i);

private:
    /// Global problem size
    int m_global_m, m_global_n;

    /// Parallelized Row indices (m_length is the number of rows)
    int m_start, m_length;
    bool async_mode;

    std::tuple<float, int> compute_sync();
    std::tuple<float, int> compute_async();

    // MPI rank and size
    int prank, psize;

    /// Number of iterations
    int m_n_iter;

    /// grid spacing
    float m_h_m;
    float m_h_n;

    /// Grids storage
    DoubleBuffer m_grids;

    /// source term

    /// Dumper to use for outputs
    std::unique_ptr<Dumper> m_dumper;
};

#endif /* SIMULATION_HH */
