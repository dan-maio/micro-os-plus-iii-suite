# Migrating Existing Tests to µTest++

## Procedure

1. Run the old test, and save its result as the baseline.
2. Make an inventory: list all the scenarios of the old file, including
   the conditional ones (`#if`), and assign each to a topic. The topics
   become the files. Show the list to the user when the migration is
   large, and migrate one topic at a time.
3. Migrate each scenario to a test case (see below). Keep the comments
   that explain the scenario, the timing, and the issue numbers.
4. Compare with the inventory. Every condition of the old test must have a
   check; every `#if` must be kept, or its removal explained. Do not relax
   a condition or a bound to make the test pass: a difference may be a
   defect, so report it. The fixed sleeps are an exception: replace them
   as described under "Tests with Threads" in `SKILL.md`, even if the old
   test has them.
5. Build, run, and verify, as described in `SKILL.md`.
6. Keep the old test until the user decides to remove it. Say which
   scenarios were migrated, and which were not.

## From the `unit` Test

The legacy tests write with `printf()` and return 1 at the first failure.

| Legacy                                                | µTest++                                     |
| ----------------------------------------------------- | ------------------------------------------- |
| `test_unit_xyz()` called from `main()`                | a file with its static suites               |
| a title, `printf ("\n%s - Mutexes\n", ...)`           | the name of the suite                       |
| a `{ ... }` block, or a `test_xyz (name)` function    | a test case                                 |
| `printf ("%s - xyz ok\n", ...)`                       | removed; the name of the test case          |
| `if (a != 1 \|\| b != 2) { printf (...); return 1; }` | one `expect()` for each condition, inverted |
| the values written by that `printf()`                 | removed; the comparator reports them        |
| `CHECK (x == 1)`                                      | `t.expect (mt::eq (x, 1))`                  |
| `return 1` because the next steps cannot run          | `t.require (...)`                           |
| a helper that returns `bool` or `int`                 | a helper that takes `mt::test_case&`        |
| a helper with a `const char* what` parameter          | several test cases with arguments           |
| `test_name`                                           | removed                                     |
| the `errno` written after each group                  | removed, unless it was checked              |

For example:

```c++
// Legacy.
if (res != result::ok || th.state () != thread::state::destroyed)
  {
    printf ("%s - kill() returned %d, state %u\n", test_name, ...);
    return 1;
  }
printf ("%s - kill() ok\n", test_name);

// µTest++.
t.expect (mt::eq (res, result::ok)) << "kill()";
t.expect (mt::eq (th.state (), thread::state::destroyed)) << "state";
```

Pay attention to these points:

- **The condition is inverted.** The legacy `if` describes the failure
  (`!=`, `||`); the check describes the success. This is the most frequent
  mistake.
- **The code after a failure now runs.** The legacy test returned; move
  the clean-up before the checks (see "Tests with Threads" in `SKILL.md`).
- **The state read by a check must not be changed by the previous check.**
  The `state()` of a thread, a priority, or a counter read in an `if`
  directly after the event must be saved in a variable, before the first
  `expect()`, which may write and switch the context.
- **The order.** The legacy groups ran in the order of the calls; the
  suites run by name. A scenario that relies on a previous one goes in
  the same test case.
- **What runs outside the tests.** The code executed before the scheduler
  starts, by static constructors, stays at file level, and a test case
  checks its result. What the legacy `main()` did at the end of the
  program (the threads and timers left waiting at exit) is not a test
  case; ask the user where it should go.
- **Informative messages** (measured values, not checked) go in the
  message of a check, or are removed.

- **A description may promise more than the check.** For each
  regression, verify that the scenario can fail: seed the defect in a copy
  of the source, and run the test. In the POSIX layer tests, two defects
  were not detected, and a timed wait signalled before its deadline was
  described, but not tested.
- **`errno`.** Use a helper which reads it before the first check, as
  `fails_with()` in `unit-posix-layer/src/support.cpp`; the call is made in
  its argument.
- **The system clocks.** Restore the realtime clock, with an object of the
  class `saved_realtime`; the monotonic clock cannot be set back.
- **The memory counters.** Do not make any check between two readings of
  `allocated_bytes()`, or while the memory is exhausted; the checks may
  allocate memory.

## C Tests

µTest++ has no C API. The tests of a C API are written in C++, in a `.cpp`
file that includes the C header. That a header compiles as C is verified
separately, by the `rtos-apis` test for the RTOS; keep a `.c` file for it.

- Replace the C casts with `static_cast`, or remove them, `NULL` with
  `nullptr`, and `strcmp()` with a comparison of strings.
- Replace the paired calls (`os_xyz_construct()` and `os_xyz_destruct()`)
  with a small class with a destructor, so that the object is destructed
  also after a failed `require()`.
- A guard class that joins its thread cannot be used for a thread that the
  test detaches; release that thread, and wait for its state to be
  `os_thread_state_destroyed`, as `waiting_worker` in
  `unit-c-api/src/threads.cpp`.
- Read the members of the C structures only to verify their layout, in a
  suite of their own (`unit-c-api/src/structures.cpp`); elsewhere use the functions.
- When the test needs code compiled as C, for example a macro, put it in a
  `.c` file, in functions that return the results, and check them in the
  C++ file.

## From µTest++ 5.x

| Version 5.x                              | Version 6.x                                        |
| ---------------------------------------- | -------------------------------------------------- |
| `tr.initialise (argc, argv, "Main")`     | `tr.initialise (argc, argv)`, with no top suite    |
| the test cases in `main()`               | static suites, in separate files                   |
| `return tr.exit_code ()`                 | `return tr.run_suites ()`                          |
| `tr.suite (name, f)`                     | a `static_suite`, or `tr.add_suite (name, f)`      |
| `t.assume (...)`                         | `t.require (...)`                                  |
| `mt::subtest&`                           | `mt::test_case&`                                   |
| `mt::static_suite&`, in a suite function | `mt::suite&`                                       |
| `x == 42_i`, `mt::to_i{ x } == 42`       | `mt::eq (x, 42)`                                   |
| `x == 1.5_d`                             | `mt::approx (x, 1.5, 0.1)`, or `mt::eq()` if exact |
| `mt::eq (x, mt::approx (1.5, 0.01))`     | `mt::approx (x, 1.5, 0.01)`                        |
| `a and b`, `a or b`, `not a`             | `mt::all_of()`, `mt::any_of()`, `mt::negate()`     |
| `"flag"_b == flag`                       | `t.expect (flag) << "flag"`                        |
| `mt::to_t<T>{ x } == y`                  | `mt::eq (x, y)`, with an `operator<<` for `T`      |

`MICRO_OS_PLUS_MICRO_TEST_PLUS_DEPRECATED_ENABLED` enables the old names
during a gradual migration; remove it at the end. In 6.x a failed
`require()` stops only its test case, not the whole run.

## From Other Frameworks

| GoogleTest              | Catch2, doctest          | Boost UT                | µTest++                                  |
| ----------------------- | ------------------------ | ----------------------- | ---------------------------------------- |
| `TEST (Suite, Name)`    | `TEST_CASE ("...")`      | `"..."_test = [] {}`    | `ts.test ("...", ...)` in a static suite |
| `EXPECT_EQ (a, b)`      | `CHECK (a == b)`         | `expect (a == 1_i)`     | `t.expect (mt::eq (a, b))`               |
| `ASSERT_EQ (a, b)`      | `REQUIRE (a == b)`       | `expect (... >> fatal)` | `t.require (mt::eq (a, b))`              |
| `EXPECT_TRUE (x)`       | `CHECK (x)`              | `expect (x)`            | `t.expect (x)`                           |
| `EXPECT_NEAR (a, b, e)` | `Approx`                 | -                       | `mt::approx (a, b, e)`                   |
| `EXPECT_THROW (s, T)`   | `CHECK_THROWS_AS (s, T)` | `throws<T> (f)`         | `mt::throws<T> ([&] { s; })`             |
| `TEST_P`                | `GENERATE`               | -                       | `ts.test_each()`                         |
| `TYPED_TEST`            | `TEMPLATE_TEST_CASE`     | -                       | a template suite function                |
| `TEST_F`, `SetUp()`     | `SECTION`                | -                       | a local fixture object                   |

- µTest++ has no fixtures. Define a structure whose constructor and
  destructor do the set-up and the clean-up, and create it in each test
  case.
- A Catch2 `SECTION` runs the enclosing code again for each section; a
  nested test case does not. Use separate test cases with a fixture.
- `ASSERT_*()` returns only from the current function; `require()` stops
  the whole test case, also from a helper.
- There are no mocks; write them by hand, behind the interfaces.
