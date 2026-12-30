---
name: micro-test-plus-tests
description: 'Write new tests with the µTest++ framework (micro-test-plus), or migrate existing tests to it, in the µOS++ IIIe Suite and its submodules: no top suite, one or more static suites per source file, similar tests grouped in the same file, with the RTOS-specific rules for threads, clean-up, and timing. Use when the user asks to add, write, or create a unit test, a test case, a test suite, or a regression test with µTest++, to convert or migrate tests (the printf()/return 1 tests of `unit`, C tests, µTest++ 5.x, GoogleTest, Catch2, Boost UT) to µTest++, to split a large test file into suites, to comment the tests and verify the comments against the code, or to extend the `unit-cpp-api`, `unit-c-api`, `unit-posix-layer`, or `unit-posix-io` tests.'
argument-hint: 'What to test or to migrate (a class, a function, a test file, or an issue number)'
---

# Tests with µTest++ — µOS++ IIIe Suite

This skill is owned by the project; it is not generated. It is based on
the µTest++ User's Guide
(<https://micro-os-plus.github.io/micro-test-plus-xpack/docs/user/>)
and on the migration of the `unit` test to several programs.

## Programs

The legacy `unit` test, now in `tests/sources/deprecated`, is replaced by
one program for each API, in `tests/sources/sources`, built for all the
platforms of `tests` and `rtos/tests`. Add the new tests only to the
programs below:

| Program            | Tests                                          | Status |
| ------------------ | ---------------------------------------------- | ------ |
| `unit-cpp-api`     | the C++ API, and the behaviour of the RTOS     | done   |
| `unit-c-api`       | the C API, and the layout of the C structures  | done   |
| `unit-posix-layer` | the POSIX layer (`test-posix-layer.cpp`)       | done   |
| `unit-posix-io`    | the POSIX I/O, a C++ API (`test-posix-io.cpp`) | done   |

A test of the same feature through another API goes in the program of that
API, in a file with the same name (both have `timers.cpp`). The names of
the files and of the suites do not repeat the name of the program.

## Before Starting

1. Read the rules of the repository that owns the tests: for the IIIe
   tests, `tests/sources/CLAUDE.md`. The changes are committed there,
   not in the suite, and only when the user asks.
2. Read an existing suite, as a model:
   `tests/sources/sources/unit-cpp-api/src/timers.cpp` (simple) or
   `mutexes.cpp` (threads, two suites, a parametrised test case).
3. Read, in this folder:
   - `references/checks.md`, before writing the checks;
   - `references/migration.md`, before migrating existing tests.

The tests of µTest++ itself (`libraries/micro-test-plus/tests`) verify
failures on purpose and count the checks; they are not a model for the
usual tests.

## Structure

- **No top suite.** Do not call `add_top_suite()`, and do not write test
  cases in `main()`. The main file only defines the runner, initialises
  it, and returns `run_suites()`.
- **Static suites.** Each test file defines its suites as
  `static mt::static_suite` objects, which register themselves with the
  runner. No list of suites is kept anywhere.
- **Several files.** Split the tests by the component or the feature that
  they test, never one file with everything. Similar tests go in the same
  file; unrelated tests go in different files.
- **Several suites in a file** when the file covers one component with
  distinct topics (`Mutexes - priority inheritance` and
  `Mutexes - wake-ups`).

A practical size is up to about ten test cases for a suite, and up to
about 400 lines for a file; beyond this, split by topic.

| Item           | Convention                                        | Example                     |
| -------------- | ------------------------------------------------- | --------------------------- |
| file           | the topic, in lower case, with hyphens            | `condition-variables.cpp`   |
| suite name     | the topic, then `-` and the sub-topic, unique     | `Mutexes - wake-ups`        |
| suite object   | `ts_` and the topic                               | `ts_condition_variables`    |
| suite function | `check_` and the topic                            | `check_condition_variables` |
| test case name | the scenario, not `Test 1`; no `ok`, no file name | `The only waiter times out` |
| shared header  | `include/test-<program>.h`                        | `test-unit-cpp-api.h`       |
| shared helpers | `src/support.cpp`, declared in the shared header  | `mutex_lock_func()`         |

The suites run sorted by name, byte by byte (`"Zeta"` before `"alpha"`,
`"Suite 10"` before `"Suite 2"`), not in the order of the files. The
suites must not depend on each other. Use a zero-padded numeric prefix
(`"01 - Init"`) only when an order is really required. When the topic
already gives the order, state the constraint in the comment at the
beginning of the file, as `no-memory.cpp` and `timers-long-durations.cpp`
of `unit-posix-layer`, which must run before the timers, and last.

The functions of the POSIX layer have the names of those of the host, so
on a host `redefinitions.h` maps them, and must be included after all the
system headers. In `unit-posix-layer` all the headers are included by
`test-unit-posix-layer.h`; do not include others in the test files.

## Files

Each file starts with the licence header of the project, and a comment
that says what it tests. The includes, the pragmas, and the code are
separated by separator lines, as in the existing files.

The shared header declares the runner. The pragma is for the unnamed
enumerations of the RTOS (`result::ok`, the states, the priorities): when
µTest++ writes such an operand, GCC, unlike clang, warns with
`-Wsign-promo` (micro-os-plus/micro-test-plus-xpack#295):

```c++
#pragma GCC diagnostic push
#if defined(__GNUC__) && !defined(__clang__) // GCC only.
#pragma GCC diagnostic ignored "-Wsign-promo"
#endif // defined(__GNUC__) && !defined(__clang__)
#include "micro-os-plus/micro-test-plus.h"
#pragma GCC diagnostic pop

extern micro_os_plus::micro_test_plus::runner tr;
```

`src/main.cpp` (with the RTOS, the entry point is `os_main()`, which runs
in the main thread, after the scheduler was started; without it, `main()`):

```c++
#include "test-unit-cpp-api.h"

#include <cmsis-plus/rtos/os.h>

namespace mt = micro_os_plus::micro_test_plus;

mt::runner tr;

int
os_main (int argc, char* argv[])
{
  tr.initialise (argc, argv);

  return tr.run_suites ();
}
```

A test file, for example `src/timers.cpp`:

```c++
#include "test-unit-cpp-api.h"

#include <cmsis-plus/rtos/os.h>

#include <cerrno>

namespace mt = micro_os_plus::micro_test_plus;

using namespace os;
using namespace os::rtos;

namespace
{
  uint32_t volatile calls;

  void
  count_func (void*)
  {
    calls = calls + 1;
  }

  void
  check_timers (mt::suite& ts)
  {
    // A one-shot timer must call its function once, and then report that
    // it is not running. It is started for two ticks, and left for ten.
    ts.test ("One-shot", [] (auto& t)
      {
        calls = 0;
        timer tm{ "tm-once", count_func, nullptr };
        tm.start (2);
        sysclock.sleep_for (10);

        t.expect (mt::eq (calls, 1U)) << "called once";
        t.expect (mt::eq (tm.stop (), EAGAIN)) << "completed";
      });
  }
} // namespace

static mt::static_suite ts_timers{ "Timers", tr, check_timers };
```

The warnings are errors (`-Weverything -Werror` with clang). Each test
file needs these pragmas, and only when required, others:

```c++
#if defined(__GNUC__) // Both GCC and Clang, since Clang defines it too.
#pragma GCC diagnostic ignored "-Waggregate-return"
#endif // defined(__GNUC__)

#if defined(__clang__) // Clang only.
#pragma clang diagnostic ignored "-Wc++98-compat"
#pragma clang diagnostic ignored "-Wc++98-compat-bind-to-temporary-copy"
#pragma clang diagnostic ignored "-Wexit-time-destructors"
#pragma clang diagnostic ignored "-Wglobal-constructors"
#endif // defined(__clang__)
```

A structure with the arguments of a thread usually triggers `-Wpadded`;
enclose it in a `#pragma GCC diagnostic push`/`pop` group, as in
`test-unit-cpp-api.h`.

## Writing the Test Cases

- One scenario for each test case. Every test case creates its own
  objects, and resets the static variables that it uses, since it may run
  alone (`--filter`) and after a failed one.
- Make the checks on the parameter of the innermost test case.
- Use a comparator (`mt::eq (actual, expected)`), not `==`, so that a
  failure reports the values. Put the actual value first.
- Append a short message that says what is checked. Do not use
  `printf()`: the report is on `stdout`.
- `expect()` continues after a failure, `require()` stops the test case.
  Use `require()` only when the next statements would crash or be
  meaningless (a null pointer, an iterator at the end).
- For the same test with several values, use `ts.test_each()`, or pass
  additional arguments to `ts.test()`; for the same test on several types,
  use a template function, instantiated by one static suite for each type.
- Nested test cases (`t.test()`) are for a few variants of the same
  scenario; each level uses more stack.
- Do not declare the bodies of the tests and of the suites `noexcept`.
  A failed `require()` in a `noexcept` test body terminates the program.
- Keep only `ts.test()` calls in the suite function. Its code also runs
  for `--list-tests`, so the set-up belongs to the test cases.
- Comment every test case, and the checks which are not obvious (see
  "Comments").

### Tests with Threads

- **Collect, clean up, then check.** Run the scenario and save the results
  in local variables; then release the mutexes and join the threads; make
  the checks at the end. Unlike the legacy tests, which ended the program
  at the first failure, the run continues after a failed check, so a
  mutex that remains locked, or a blocked thread, affects the next tests.
  When a check must be made earlier, use a scope guard (`scoped_thread` in
  `threads.cpp` of `unit-c-api`).
- **Check only in the thread that runs the suite.** The runner and the
  reporters are not protected by locks. The other threads, the timer
  callbacks, and the interrupt handlers only store results, in an argument
  structure or in `volatile` variables, checked after `join()`. A
  `require()` that fails in another thread does not stop the test case.
- **No checks in a critical section**, nor between two time-sensitive
  steps: a check may write to `stdout`, which is slow with semihosting,
  may block, and may switch the context.
- **A lost wake-up must fail, not hang.** When a waiter may remain
  blocked, detect it, release it (`post()`, `interrupt()`), join it, and
  then check.
- Do not compare exact durations. The lower bounds are strict; derive the
  upper bounds and the timeouts from `OS_INTEGER_TEST_STALL_TICKS`.
- **No fixed sleep to synchronise with a thread.** Before the event, use
  `wait_until_blocked()`; after it, `wait_until_done()` (in `support.cpp`).
  When the host is loaded, a `sleep_for (1)` may return before the waiter
  blocks; then nothing waits, and the test passes with a defective RTOS.
- Restore everything that is global: the preemptive mode of the scheduler,
  the priority of the main thread, the interrupted flag.

### Portability

The same sources run natively and on the targets.

- Guard the tests specific to an architecture inside the file, so that the
  suite exists everywhere with the common tests. When nothing is common
  (`cortexm.cpp`), guard the whole file, with its suites.
- Guard `mt::throws()` and `mt::nothrow()` with
  `#if defined(__cpp_exceptions)`. Without exceptions, a failed
  `require()` aborts the whole run.
- On the targets, the main thread also runs the reporters; check
  `OS_INTEGER_RTOS_MAIN_STACK_SIZE_BYTES` in `os-app-config.h`. The guide
  gives about 2.5 KiB for one level in a Cortex-M33 debug build, without
  the locals of the test and the calls that it makes. Most Cortex-M cores
  do not detect an overflow.

## Comments

The comments are for a developer who has to decide, after a failure,
whether the test or the code under test is wrong. Write them with the
test, not afterwards. They follow the language rules of the project, and
are wrapped before column 80.

### Before Each Test Case

Put a comment before **each** `ts.test()`, `ts.test_each()`, and nested
`t.test()`, with:

1. **Why** the test is needed: the behaviour that must hold, and what
   would go wrong for an application otherwise.
2. **How** it is tested: the threads and their priorities, the event, the
   order in which things happen, and what is observed.

```c++
// A thread cancelled in a condition wait must re-acquire the mutex
// before the handlers run, so that they can safely unlock it. The handler
// stores the result of the unlock.
ts.test ("pthread_cond_wait()", [] (auto& t)
```

- With consecutive registrations of the same function, the first comment
  explains the method, and the others say only what differs (`As above,
  for a full queue.`). Keep such a comment next to the one that it refers
  to when the test cases are moved.
- With a registration in a loop, one comment before it covers all the
  cases.
- Do not repeat the name of the test case, or describe the statements one
  by one.
- For a regression test, begin with `Regression:` or with the issue
  (`Regression (#7).`), and say what used to fail.

### Before the Checks

Comment an `expect()` or a `require()` only when the reason for the
expected value is not evident from the statement and its message:

- a value which stands for something (`Stage 2 would show that
  sem_wait() returned.`);
- a margin or a bound (`One millisecond less, since the start was read
  before the deadline was computed.`);
- an error code which the standard or the implementation requires, when
  another one would be expected;
- a check which guards the test itself (`Otherwise the scenario was not
  exercised.`);
- a `require()`: what could not be done after its failure.

### Check the Comments Against the Code

A wrong comment is worse than none, and neither the build nor the tests
detect it. Verify every statement before reporting the work:

1. **The method against the test**: read the thread functions, the
   fixtures, and the helpers, not only the body of the test case. The
   priorities, the number of threads, the times, the sizes, and the values
   in the comment must be those of the code.
2. **The reason against the implementation**: read the code under test
   (`rtos/src`, `rtos/include`, and the port), and check that it does what
   the comment says, including the statements such as "which is a separate
   path" or "the memory is released". Where the comment and the
   implementation disagree, find out which is wrong; a test which does not
   reach the path that it claims to test is a defect of the test, to be
   reported to the user.
3. **The standard**: check what the comment says that POSIX or ISO
   requires, or do not attribute it to the standard.
4. **The history**: confirm a `Regression` statement with the Git log or
   the issue; do not infer it from the test.
5. **The position**: each comment is immediately before the statement that
   it explains, not before its neighbour.

Say which statements could not be verified.

### Commenting Existing Tests

- Improve the existing comments, but keep all their facts, especially the
  regression history, the references to issues and to reviews, and the
  explanations of the timing.
- Change only comment lines, and confirm it: the files without the lines
  which start with `//` must be the same before and after. Then format,
  build, and run the tests.
- The inserted lines move the checks; update the line numbers in
  `tests/sources/maintenance/docs/unit-tests-migration.md`.

## Adding the Files to the Build

A file that is not in the build is not reported: its suites silently do
not run. The same happens if the file is packed in a static library.

To add a file to an existing program of `tests/sources`:

1. Add it to `sourceFiles` in `sources/<program>/xcdl-test.jsonc`
   (`main.cpp` first, then in alphabetical order).
2. Regenerate `CMakeLists.txt`, which must not be edited by hand. The
   export rewrites the files of all the programs, without the formatting,
   so always run the three actions:

   ```sh
   xpm run xcdl-export -C tests/sources
   xpm run cmake-format -C tests/sources
   xpm run clang-format -C tests/sources
   ```

3. Check with `git -C tests/sources status` that only the files of the
   program changed.

To add a new program, or to enable one that is not yet built:

1. Create `sources/<program>/`, with the layout of `unit-c-api`:
   `xcdl-test.jsonc`, `include/test-<program>.h`,
   `include/cmsis-plus/os-app-config.h`,
   `include/micro-os-plus/micro-test-plus-defines.h` (which defines
   `MICRO_OS_PLUS_MICRO_TEST_PLUS_ENABLED`; without it the header is
   empty), and `src/`.
2. Add its name to `tests` in `tests/config/tests-templates.json`, and run
   `npm run generate-tests-commons -C tests`, which sets
   `XPACK_ENABLE_<PROGRAM>_TEST` in `project-definitions.cmake`. It
   regenerates all the common files; if it changes unrelated ones, tell
   the user, and do not mix them with this change.
3. Add the executable and the `add_test()` to `cmake/artefacts.cmake` of
   each platform, in `tests/platforms` and in `rtos/tests/platforms`, as
   for `unit-cpp-api-test`. The flag alone does not build it.
4. Define `OS_INCLUDE_POSIX_LAYER` in `os-app-config.h` only if the
   program tests the POSIX layer. It then must also link the POSIX layer
   headers, as `unit-posix-layer` does in its `xcdl-test.jsonc`; the cross
   builds fail without them (`sys/utsname.h: No such file or directory`).

Prefer a new file in an existing program to a new program.

## Building and Running

Start with `synthetic-posix`. When the configuration was already set up,
build only the program, from the root of the suite:

```sh
B=tests/build/synthetic-posix-cmake-clang-debug
PATH="$PWD/$B/xpacks/.bin:$PWD/tests/xpacks/.bin:$PATH" \
  cmake --build $B --target unit-cpp-api-test

$B/unit-cpp-api-test
$B/unit-cpp-api-test --list-tests
$B/unit-cpp-api-test --verbose --filter='Mutexes*' --filter='*interrupted*'
```

The first `--filter` selects the suites, the second one the test cases.
The exit code is 0 if all the checks passed, 1 if one failed or if there
are no suites, and 2 for an option error or if nothing was selected.

Before reporting the work as done:

1. `--list-tests` shows all the new suites and test cases.
2. All the checks pass, and the build has no warnings.
3. Each suite also passes alone, with `--filter`.
4. The tests with threads or timers pass about 20 times in a row, also
   with the processors of the host loaded.
5. The new tests can fail: break the expected value, or, for a regression
   test, the fix, see the failure, and restore it. For the tests with
   threads, do it under load too: a defect detected only sometimes shows a
   wrong synchronisation in the test.
6. Run also the release configuration, and
   `synthetic-posix-cmake-sys-debug`; then the QEMU platforms, as listed
   under "Tests" in `.github/skills/project.md`. The physical boards are
   used only after the user confirms.

7. Each test case has a comment, and the comments were checked against
   the code (see "Comments").

Say which configurations were run, and which were not. On macOS the
native tests are not built with GCC, whose warnings differ; compile the
files at least for one QEMU platform, in debug and in release, since some
warnings appear only with the optimisations. The debug builds are large:
the linker script of `qemu-cortex-m55` puts the code in the 2 MB SRAM,
since it does not fit in the 512 KB of the ITCM.
