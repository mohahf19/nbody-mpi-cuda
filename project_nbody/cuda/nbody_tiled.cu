#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <stdarg.h>
#include <stddef.h>
#include <iostream>

#include "parameters.h"
#include "nbody_bruteforce_tiled.h"
#include "reader.h"
#include <sys/time.h>
#include <cuda_runtime.h>

void print_parameters()
{
    printf("====================================================\n");
    printf("N-Body 3D simulation code for MATH-454 course EPFL  \n");
    printf("Parameters for the Barnes-Hut algorithm:\n");
    printf("\n");
    printf("Gravitational constant : %f\n", GRAV_CONSTANT);
    printf("Theta                  : %f\n", THETA);
    printf("Time step              : %f\n", TIMESTEP);
    printf("Space multiplicator    : %f\n", SIZEOFSPACE);
    printf("Number of iterations   : %d\n", NBRITERATIONS);
    printf("\n");
    printf("These parameters can be modified in \"parameters.h\"\n");
    printf("\n");
    printf("(c) 2020, Vincent Keller (Vincent.Keller@epfl.ch)\n");
    printf("====================================================\n");
    printf("\n");
}

double second()
{
    struct timeval tp;
    struct timezone tzp;
    gettimeofday(&tp, &tzp);
    return ((double)tp.tv_sec + (double)tp.tv_usec * 1.e-6);
}

/*
Implementation of a 3D N-Body code in C
Input files are in XYZ
It is possible to download the Gadget2 test cases to test your code

Code largely inspired by http://www-inf.telecom-sudparis.eu/COURS/CSC5001/new_site/Supports/Projet/NBody/sujet.php

*/
int main(int argc, char **argv)
{

    particle_t *array;
    int nbr_iterations;
    int nbr_particles;
    double t1, t2;

    nbr_iterations = NBRITERATIONS;

    // print_parameters();

    dim3 blockSize{32, 1, 1};
    if (argc < 3)
    {
        fprintf(stderr, "Usage: %s [martix-market-filename] <threads-per-block>\n", argv[0]);
        exit(1);
    }
    else
    {
        // printf("Read data from file \n");
        nbr_particles = get_nbr_particles(argv[1]);
        array = read_test_case(argv[1]);
        // printf("Number of particles : %d\n", nbr_particles);
        blockSize.x = atoi(argv[2]);
    }

    // By default, we use device 0,
    int dev_id = 0;

    cudaDeviceProp device_prop;
    cudaGetDevice(&dev_id);
    cudaGetDeviceProperties(&device_prop, dev_id);
    if (device_prop.computeMode == cudaComputeModeProhibited)
    {
        std::cerr << "Error: device is running in <Compute Mode Prohibited>, no "
                     "threads can use ::cudaSetDevice()"
                  << std::endl;
        return -1;
    }

    auto error = cudaGetLastError();
    if (error != cudaSuccess)
    {
        std::cout << "cudaGetDeviceProperties returned error code " << error
                  << ", line(" << __LINE__ << ")" << std::endl;
        return error;
    }
    // else
    // {
    //     std::cout << "GPU Device " << dev_id << ": \"" << device_prop.name
    //               << "\" with compute capability " << device_prop.major << "."
    //               << device_prop.minor << std::endl;
    //     std::cout << "Available shared memory per block: " << device_prop.sharedMemPerBlock / 1024.0 << " KB" << std::endl;
    // }

    // printf("CUDABRUTE FORCE simulation starting \n");
    t1 = second();
    nbodybruteforce(array, nbr_particles, nbr_iterations, blockSize);
    t2 = second();
    // printf("N-Body brute force for %d particles : %f [s] \n", nbr_iterations, (t2 - t1));
    free(array);

    // print: number of particles, number of iterations, number of threads per block, time
    printf("%d %d %d %f\n", nbr_particles, nbr_iterations, blockSize.x, (t2 - t1));
    return 0;
}
