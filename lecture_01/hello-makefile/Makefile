CXX=g++
LD=${CXX}
CXXFLAGS+=-Wall -Werror
LDFLAGS+=
OBJS=hello.o greetings.o

.cc.o:
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) -c $<

hello: $(OBJS)
	$(LD) $(LDFLAGS) -o $@ $^

clean:
	rm -f hello *.o *~
