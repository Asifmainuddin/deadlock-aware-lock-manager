> **Source package:** Download [project-source.zip](project-source.zip), extract it, then run the commands below from the extracted `deadlock-aware-lock-manager` directory. GitHub Actions automatically extracts and tests the same package.

# Deadlock-Aware Lock Manager

CSE323 operating systems project for Linux. A dynamically loaded C shared library
observes real POSIX mutex operations, reports wait-for cycles and warns about
historical lock-order cycles. It does not modify the test programs.

## Build and run

Use Linux (Ubuntu or WSL2), GCC, GNU Make, Python 3 and glibc.

```sh
make
make test
make benchmark
```

Optional: install matplotlib in a Python virtual environment to regenerate the
benchmark graph. The CSV and summary are always generated.

## Live demonstration

Run a normal program with the monitor:

```sh
DLM_SUMMARY=1 LD_PRELOAD="$PWD/build/libdlm.so" ./build/workloads normal
```

Show a potential lock-order issue without a deadlock:

```sh
LD_PRELOAD="$PWD/build/libdlm.so" ./build/workloads risk
```

Show the actual two-thread deadlock (external watchdog stops it after 2 s):

```sh
timeout 2s env LD_PRELOAD="$PWD/build/libdlm.so" ./build/workloads deadlock
```

Repeat with `dining` for a five-thread cycle representing dining philosophers.
The timeout exit code 124 is expected: the library warns rather than forcibly
unlocking another thread's resources. The plain program can also be run without
LD_PRELOAD to verify that it really hangs.

## How it works

- The dynamic linker loads our wrappers before glibc's mutex functions.
  `dlsym(RTLD_NEXT,...)` resolves the originals.
- An internal mutex protects the ownership table and the wait table.
- A real trylock is used as a fast path; if busy, the wrapper records the waiter
  and calls the original blocking lock outside the bookkeeping lock.
- Each waiting thread points to the current owner of its requested mutex.
  Following these edges detects a cycle when the walk returns to its start
  (a DFS on a graph with at most one outgoing edge per waiting thread).
- A separate historical directed graph records mutex acquisition/request
  order. DFS detects an order cycle even when no current deadlock exists.
- Thread-local storage caches thread IDs to avoid repeated gettid syscalls.
- Destroying a tracked mutex removes its ownership and order edges.

## Evidence

`results/test-output.txt`: four passing workload tests (normal contention,
historical risk, two-thread deadlock and five-thread deadlock).
`results/benchmark.csv`: seven alternating paired trials, four threads,
400,000 completed mutex lock/unlock pairs per trial.
`results/benchmark-before.csv`: first version before thread-ID caching and
cycle-search instrumentation. Timing varies with machine load; the two runs are
not a controlled causal estimate. Cycle search duration in warnings measures
the graph walk, not end-to-end recovery latency.

`make test` checks exit status, warnings and the shared counter;
the intentional deadlocks are terminated externally by the Python watchdog.
GitHub Actions runs builds, tests and benchmarks on Linux after publishing.

## Scope and limitations

Designed for ordinary process-private pthread mutexes in dynamically linked
Linux programs. It is a teaching prototype, not a transparent production
replacement. It has fixed capacity (128 distinct tracked mutexes and 256
simultaneous waiters) and warns when capacity is exceeded. Only lock,
unlock and destroy are intercepted; direct trylock, timedlock, condition
variables, robust/error-checking mutexes, semaphores, fork and process-shared
locks are outside the validated scope. A contended acquisition has a small
bookkeeping window between return from the original lock and registration,
so the monitor may miss cycles under some schedules. Thread IDs are cached
per thread (not fork-safe). A historical risk is a warning, not proof of a
live deadlock. The internal guard serializes bookkeeping and adds measurable
overhead. Warning-only operation deliberately avoids unsafe forced unlocking.


## Video Demonstration

[Watch the project demonstration on Google Drive](https://drive.google.com/file/d/1NY5OqAt66USqPLKTu6Z3yk0zDXt_KuyN/view?usp=drive_link)

The video introduces the project, walks through the C implementation, demonstrates the test cases, and shows the performance benchmark.
