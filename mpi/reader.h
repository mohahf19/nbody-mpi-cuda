#ifndef READER_H_
#define READER_H_

#include <stdio.h>
#include <stdlib.h>
#include <float.h>
#include "utils.h"
#include "parameters.h"

particle_t getMinMax(particle_t *array, int nbr_particles);
particle_t *read_test_case(const char *__restrict__ fn);
int get_nbr_particles(const char *__restrict__ fn);

#endif /*READER_H_*/
