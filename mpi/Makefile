CC=mpiicpc
LD=${CC}
DEBUG=
CFLAGS+=-Wall -Wextra -pedantic -O3 $(DEBUG)
LDFLAGS+=-lm -lm $(DEBUG)

OBJS_NBODY=nbody.o reader.o nbody_mpi_barneshut.o utils.o

all: nbody-code

nbody-code: $(OBJS_NBODY)
	$(LD) $(OBJS_NBODY) $(LDFLAGS) -o $@

clean:
	rm -Rf nbody-code *.o *~  gmon.out
