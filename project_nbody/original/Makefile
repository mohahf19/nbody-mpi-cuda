CC=gcc
LD=${CC}
DEBUG=-g
CFLAGS+=-Wall -Wextra -pedantic -O3  $(DEBUG) -pg
LDFLAGS+=-lm -lm $(DEBUG)

OBJS_NBODY_BRUTE=nbody-brute.o nbody_bruteforce.o reader.o
OBJS_NBODY_BARNES=nbody-barneshut.o nbody_barneshut.o reader.o

all: nbody-code-barnes nbody-code-brute

nbody-code-brute: $(OBJS_NBODY_BRUTE)
	$(LD) $(OBJS_NBODY_BRUTE) $(LDFLAGS) -o $@

nbody-code-barnes: $(OBJS_NBODY_BARNES)
	$(LD) $(OBJS_NBODY_BARNES) $(LDFLAGS) -o $@

clean:
	rm -Rf nbody-code *.o *~  gmon.out
