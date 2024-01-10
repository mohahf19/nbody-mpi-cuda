CXX=mpiicpc # Use here the MPI compiler

LD=${CXX}
CXXFLAGS+=-Wall -Wextra -Werror -pedantic -std=c++11 -no-multibyte-chars

# Do not modify the optimization flag below
CXXFLAGS+=-O2

LDFLAGS+=-lm $(CXXFLAGS)

OBJS=poisson.o simulation.o double_buffer.o grid.o dumpers.o

all: poisson

poisson: $(OBJS)
	$(LD) -o $@ $(OBJS) $(LDFLAGS)

clean:
	rm -f poisson *.o *~
