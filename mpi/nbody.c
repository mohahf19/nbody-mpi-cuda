#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <stdarg.h>
#include <stddef.h>
#include "parameters.h"
#include "nbody_mpi_barneshut.h"
#include "reader.h"
#include "mpi.h"
#include "utils.h"
#include <sys/time.h>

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

    // MPI Initialization
    int rank, size;
    MPI_Init(&argc, &argv);
    MPI_Comm_size(MPI_COMM_WORLD, &size); // Get the number of processes
    MPI_Comm_rank(MPI_COMM_WORLD, &rank); // Get the rank of the process

    // Create the MPI Particle type
    MPI_Datatype MPI_PARTICLE;

    MPI_Aint displacements[12] = {offsetof(particle_t, x), offsetof(particle_t, y), offsetof(particle_t, z), offsetof(particle_t, vx), offsetof(particle_t, vy), offsetof(particle_t, vz), offsetof(particle_t, fx), offsetof(particle_t, fy), offsetof(particle_t, fz), offsetof(particle_t, m), offsetof(particle_t, id), offsetof(particle_t, V)};

    int blocklengths[12];
    for (int i = 0; i < 12; i++)
        blocklengths[i] = 1;

    MPI_Datatype types[12] = {MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_DOUBLE, MPI_INT, MPI_DOUBLE};

    MPI_Type_create_struct(12, blocklengths, displacements, types, &MPI_PARTICLE);
    MPI_Type_commit(&MPI_PARTICLE);

    nbr_iterations = NBRITERATIONS;

    // if (rank == 0)
    //     print_parameters();

    if (argc < 2)
    {
        fprintf(stderr, "Usage: %s [martix-market-filename]\n", argv[0]);
        exit(1);
    }
    else if (rank == 0)
    {
        // printf("Read data from file \n");
        nbr_particles = get_nbr_particles(argv[1]);
        array = read_test_case(argv[1]);
        // printf("Number of particles : %d\n", nbr_particles);
        MPI_Bcast(&nbr_particles, 1, MPI_INT, 0, MPI_COMM_WORLD);
        MPI_Bcast(array, nbr_particles, MPI_PARTICLE, 0, MPI_COMM_WORLD);
    }
    else
    {
        MPI_Bcast(&nbr_particles, 1, MPI_INT, 0, MPI_COMM_WORLD);
        array = (particle_t *)malloc(nbr_particles * sizeof(particle_t));
        MPI_Bcast(array, nbr_particles, MPI_PARTICLE, 0, MPI_COMM_WORLD);
    }

    if (size > nbr_particles)
    {
        if (rank == 0)
            printf("Number of processes is greater than the number of particles, aborting\n");
        MPI_Finalize();
        exit(0);
    }
    // if (rank == 0)
    //     printf("BARNES-HUT simulation starting \n");
    t1 = second();
    nbodybarneshut(array, nbr_particles, nbr_iterations, MPI_PARTICLE, rank, size);
    t2 = second();
    // if (rank == 0)
    // printf("N-Body barnes-hut for %d particles : %f [s] \n", nbr_particles, (t2 - t1));
    free(array);
    if (rank == 0)
        printf("%d %d %d %f\n", nbr_particles, nbr_iterations, size, (t2 - t1));

    MPI_Finalize();
    return 0;
}
