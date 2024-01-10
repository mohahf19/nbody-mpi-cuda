OPTIM+=-O3 -march=native -fopenmp
CXX=g++
CC=g++
LD=$(CXX)
CXXFLAGS+=-Wall -Wextra -std=c++11 $(OPTIM)
LDFLAGS+=-fopenmp
EXE=pi
OBJS=pi.o

all: clean $(EXE)

clean:
	rm -f $(EXE) *.o *~
