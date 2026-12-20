CC ?= gcc
CFLAGS ?= -O2 -Wall -Wextra -std=c11
.PHONY: all test benchmark clean
all: build/libdlm.so build/workloads
build:
	mkdir -p build
build/libdlm.so: src/lock_manager.c | build
	$(CC) $(CFLAGS) -shared -fPIC $< -o $@ -ldl -pthread
build/workloads: tests/workloads.c | build
	$(CC) $(CFLAGS) $< -o $@ -pthread
test: all
	python3 scripts/test.py
benchmark: all
	python3 scripts/benchmark.py
clean:
	rm -rf build
