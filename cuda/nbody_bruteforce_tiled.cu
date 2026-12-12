#include "nbody_bruteforce.h"

#include <math.h>
#include <cuda_runtime.h>

#define CUDA_CHECK(ans)                       \
    {                                         \
        gpuAssert((ans), __FILE__, __LINE__); \
    }
inline void gpuAssert(cudaError_t code, const char *file, int line, bool abort = true)
{
    if (code != cudaSuccess)
    {
        fprintf(stderr, "GPUassert: %s %s %d\n", cudaGetErrorString(code), file, line);
        if (abort)
            exit(code);
    }
}

/// @brief Updates and computes the acceleration of body_i due to the gravitational force exerted by body_j
/// @param body_i
/// @param body_j
/// @param acc_i
/// @return the acceleration of body_i
__device__ float3 body_body_interaction(float4 body_i, float4 body_j, float3 acc_i)
{
    float3 dist;
    dist.x = body_j.x - body_i.x;
    dist.y = body_j.y - body_i.y;
    dist.z = body_j.z - body_i.z;

    float distSquare = dist.x * dist.x + dist.y * dist.y + dist.z * dist.z + (0.001 * 0.001);

    float distSixth = distSquare * distSquare * distSquare;
    float invDistCube = 1.0f / sqrtf(distSixth);

    float s = body_j.w * invDistCube * GRAV_CONSTANT;

    acc_i.x += dist.x * s;
    acc_i.y += dist.y * s;
    acc_i.z += dist.z * s;

    return acc_i;
}

/// @brief Computes the acceleration of a particle due to the gravitational force exerted by all other particles in the current tile
/// @param myPosition
/// @param accel
/// @return the acceleration of the particle
__device__ float3 tile_calculation(float4 myPosition, float3 accel, int nbr_particles)
{
    extern __shared__ float4 sharedPosition[];
    for (int i = 0; i < blockDim.x; i++)
    {
        accel = body_body_interaction(myPosition, sharedPosition[i], accel);
    }
    return accel;
}

__global__ void compute_accelerations_tiled(float4 *particlePositions, float3 *particleAccelerations, int nbr_particles)
{
    // the id of the particle we are computing the acceleration for
    int threadID = threadIdx.x + blockDim.x * blockIdx.x;

    float3 myAcceleration = {0., 0., 0.};
    extern __shared__ float4 sharedPosition[];

    int num_tiles = (nbr_particles / blockDim.x) + (nbr_particles % blockDim.x != 0);
    for (int tile = 0; tile < num_tiles; tile++)
    {
        // the index of the other particle we are responsible for
        int tileIndex = tile * blockDim.x + threadIdx.x;

        // if (tileIndex < nbr_particles)
        // {
        sharedPosition[threadIdx.x] = particlePositions[tileIndex];
        // }

        __syncthreads();

        if (threadID < nbr_particles)
        {
            float4 myPosition = particlePositions[threadID];
            myAcceleration = tile_calculation(myPosition, myAcceleration, nbr_particles);
        }
        __syncthreads();
    }

    particleAccelerations[threadID] = myAcceleration;
}

/// @brief Moves a particle according to its new velocity
/// @param particles
/// @param accelerations
/// @param nbr_particles
/// @param step
/// @return void
__global__ void update_particles(particle_t *particles, float4 *positions, float3 *accelerations, int nbr_particles, double step)
{
    int threadID = threadIdx.x + blockDim.x * blockIdx.x;
    // there is a problem here
    if (threadID >= 0 && threadID < nbr_particles)
    {
        float3 acceleration = accelerations[threadID];
        particles[threadID].vx += acceleration.x * step;
        particles[threadID].vy += acceleration.y * step;
        particles[threadID].vz += acceleration.z * step;
        particles[threadID].x += particles[threadID].vx * step;
        particles[threadID].y += particles[threadID].vy * step;
        particles[threadID].z += particles[threadID].vz * step;
        // update positions
        positions[threadID].x = particles[threadID].x;
        positions[threadID].y = particles[threadID].y;
        positions[threadID].z = particles[threadID].z;
    }
}

/*
Implementation of a simple N-Body code in brute force.
The parallelization target is CUDA
Input format is
*/
void nbodybruteforce(particle_t *array, int nbr_particles, int nbr_iterations, dim3 blockSize)
{
    float4 *particlePositions;
    float3 *particleAccelerations;
    particle_t *cudaParticles;

    cudaMallocManaged(&cudaParticles, nbr_particles * sizeof(particle_t));
    cudaMallocManaged(&particlePositions, nbr_particles * sizeof(float4));
    cudaMallocManaged(&particleAccelerations, nbr_particles * sizeof(float3));

    for (int i = 0; i < nbr_particles; i++)
    {
        particlePositions[i] = {(float)array[i].x, (float)array[i].y, (float)array[i].z, (float)array[i].m};
        particleAccelerations[i] = {0., 0., 0.};
        cudaParticles[i] = array[i];
    }

    int gridSizeX = (nbr_particles / blockSize.x) + (nbr_particles % blockSize.x != 0);
    dim3 gridSize(gridSizeX, 1, 1);

    int n;
    double step = 1.;

    // Node: we do not need to call cudaDeviceSynchronize() after each kernel call
    // since the kernels are executed sequentially if they are on the same stream
    int sharedMemorySize = blockSize.x * sizeof(float4);
    for (n = 0; n < nbr_iterations; n++)
    {
        compute_accelerations_tiled<<<gridSize, blockSize, sharedMemorySize>>>(particlePositions, particleAccelerations, nbr_particles);

        // move particles
        update_particles<<<gridSize, blockSize>>>(cudaParticles, particlePositions, particleAccelerations, nbr_particles, step);
    }
    CUDA_CHECK(cudaDeviceSynchronize());

    for (int i = 0; i < nbr_particles; i++)
    {
        array[i] = cudaParticles[i];
    }

    // for (int i = 0; i < min(10, nbr_particles); i++)
    // {
    //     printf("Particle %d: x: %f, y: %f, z: %f\n", i, array[i].x, array[i].y, array[i].z);
    // }
    CUDA_CHECK(cudaFree(particlePositions));
    CUDA_CHECK(cudaFree(particleAccelerations));
    CUDA_CHECK(cudaFree(cudaParticles));
}