#include "nbody_bruteforce.h"

#include <math.h>
#include <cuda_runtime.h>

__global__ void hello(double *dummy_arr)
{
    dummy_arr[threadIdx.x] = threadIdx.x;
}
__global__ void compute_brute_force_kernel(particle_t *oldParticles, particle_t *newParticles, int nbr_particles, double step)
{
    int threadID = threadIdx.x + blockDim.x * blockIdx.x;
    if (threadID >= 0 && threadID < nbr_particles)
    {
        particle_t *p1 = &newParticles[threadID];
        p1->fx = 0.;
        p1->fy = 0.;
        p1->fz = 0.;

        for (int otherParticleID = 0; otherParticleID < nbr_particles; otherParticleID++)
        {
            if (otherParticleID != threadID)
            {
                particle_t *p2 = &oldParticles[otherParticleID];
                double x_sep = p2->x - p1->x;
                double y_sep = p2->y - p1->y;
                double z_sep = p2->z - p1->z;
                double dist_sq = max((x_sep * x_sep) + (y_sep * y_sep) + (z_sep * z_sep), 0.01);
                double grav_base = GRAV_CONSTANT * (p1->m) * (p2->m) / dist_sq / sqrt(dist_sq);
                p1->fx += grav_base * x_sep;
                p1->fy += grav_base * y_sep;
                p1->fz += grav_base * z_sep;
            }
        }
        double a_x, a_y, a_z;
        a_x = p1->fx / p1->m;
        a_y = p1->fy / p1->m;
        a_z = p1->fz / p1->m;
        p1->vx += a_x * step;
        p1->vy += a_y * step;
        p1->vz += a_z * step;
        p1->x += p1->vx * step;
        p1->y += p1->vy * step;
        p1->z += p1->vz * step;
    }
}

void dummy_call()
{
    const int N = 5;

    double *dummy_arr;
    cudaMallocManaged(&dummy_arr, N * sizeof(double));

    hello<<<1, N>>>(dummy_arr);
    cudaDeviceSynchronize();

    for (int i = 0; i < N; ++i)
        printf("%f\n", dummy_arr[i]);

    cudaFree(dummy_arr);
}

/*
Implementation of a simple N-Body code in brute force.
The parallelization target is CUDA
Input format is
*/
void nbodybruteforce(particle_t *array, int nbr_particles, int nbr_iterations, dim3 blockSize)
{
    particle_t *oldParticles;
    particle_t *newParticles;

    cudaMallocManaged(&oldParticles, nbr_particles * sizeof(particle_t));
    cudaMallocManaged(&newParticles, nbr_particles * sizeof(particle_t));

    for (int i = 0; i < nbr_particles; i++)
    {
        oldParticles[i] = array[i];
        newParticles[i] = array[i];
    }
    int gridSizeX = (nbr_particles / blockSize.x) + (nbr_particles % blockSize.x != 0);
    dim3 gridSize(gridSizeX, 1, 1);

    int i, n;
    double step = 1.;
    for (n = 0; n < nbr_iterations; n++)
    {
        compute_brute_force_kernel<<<gridSize, blockSize>>>(oldParticles, newParticles, nbr_particles, step);

        cudaDeviceSynchronize();
        for (i = 0; i < nbr_particles; i++)
        {
            oldParticles[i] = newParticles[i];
        }
    }

    for (int i = 0; i < nbr_particles; i++)
        array[i] = newParticles[i];
    cudaFree(oldParticles);
}

/*
Compute force (brute force method) of particle p2 on particle p1
Update particle p1
*/

void compute_brute_force(particle_t *p1, particle_t *array, int nbr_particles, double step)
{
    double x_sep, y_sep, z_sep, dist_sq, grav_base;
    double F_x = 0.;
    double F_y = 0.;
    double F_z = 0.;
    double a_x = 0.;
    double a_y = 0.;
    double a_z = 0.;
    particle_t tmp;

    for (int i = 0; i < nbr_particles; i++)
    {
        tmp = array[i];
        if (tmp.ID != p1->ID)
        {
            x_sep = tmp.x - p1->x;
            y_sep = tmp.y - p1->y;
            z_sep = tmp.z - p1->z;
            dist_sq = max((x_sep * x_sep) + (y_sep * y_sep) + (z_sep * z_sep), 0.01);
            grav_base = GRAV_CONSTANT * (p1->m) * (tmp.m) / dist_sq / sqrt(dist_sq);
            F_x += grav_base * x_sep;
            F_y += grav_base * y_sep;
            F_z += grav_base * z_sep;
        }
    }

    // F = m a
    // a = F/m
    // V = a step
    // pos = V * step
    a_x = F_x / p1->m;
    a_y = F_y / p1->m;
    a_z = F_z / p1->m;
    p1->vx += a_x * step;
    p1->vy += a_y * step;
    p1->vz += a_z * step;
}

void update_positions(particle_t *array, int nbr_particles, double step)
{
    for (int i = 0; i < nbr_particles; i++)
    {
        particle_t *p1 = &array[i];
        p1->x += p1->vx * step;
        p1->y += p1->vy * step;
        p1->z += p1->vz * step;
    }
}
