# µTest++ Checks — Quick Reference

A digest of the "Writing checks", "Extending the framework", and "Running
tests" pages of the User's Guide, for µTest++ 6.x. For what is not here,
read the guide:
<https://micro-os-plus.github.io/micro-test-plus-xpack/docs/user/checks/>.

Refer to the functions with the `mt::` prefix, not with
`using namespace`. Include only `micro-os-plus/micro-test-plus.h`.

## Comparators

| Check              | Write                                                      |
| ------------------ | ---------------------------------------------------------- |
| equal, not equal   | `mt::eq (x, 42)`, `mt::ne (x, 42)`                         |
| ordering           | `mt::lt()`, `mt::le()`, `mt::gt()`, `mt::ge()`             |
| within a tolerance | `mt::approx (x, 1.5, 0.01)`                                |
| all, any, not      | `mt::all_of (a, b)`, `mt::any_of (a, b)`, `mt::negate (a)` |
| a condition        | `t.expect (flag) << "flag"`                                |
| throws anything    | `mt::throws ([] { f (); })`                                |
| throws a type      | `mt::throws<std::runtime_error> ([] { f (); })`            |
| does not throw     | `mt::nothrow ([] { f (); })`                               |
| at compile time    | `static_assert (mt::eq (f (), 42));`                       |

- `all_of()` and `any_of()` evaluate all their operands. Do not write
  `mt::all_of (mt::ne (p, nullptr), mt::eq (p->x, 1))`; use `require()`
  for the pointer first. Prefer separate checks to `all_of()`, except for
  a range.
- A plain `bool` (`x == 42`) is accepted, but a failure reports only the
  line.

## Operands

- The integers of different signedness are compared by value, so no cast
  is needed; `-1` is not equal to `UINT_MAX`.
- The C strings are compared by content, also with `std::string` and
  `std::string_view`. The other arrays are compared element by element.
  The other pointers are compared by address.
- To compare a memory block with a text, use
  `std::string_view{ p, size }`, not `memcmp()`.
- A `char*` is always a C string, also when it is compared with `nullptr`:
  `mt::ne (p, nullptr)` calls `strlen()` on it. For a memory block, for
  example from `malloc()`, write `t.expect (p != nullptr)`.
- The named operands are copied; on a small target, compare a view, not a
  large container.
- The `volatile` variables are accepted.
- The containers, `std::pair`, `std::tuple`, `std::optional`,
  `std::chrono` durations, and scoped enumerations are printed.
- The RTOS results, states, and priorities are integers, and are reported
  as numbers, for example `0u == 60` for `mt::eq (res, ETIMEDOUT)`, so
  name the operation in the message.
- The addresses of RTOS objects: `t.expect (mx.owner () == &crt)`; the
  numeric addresses rarely help.

Rejected at compile time, since they would always pass or would mislead:
string literals, arrays, function names, and C strings used as conditions,
`std::optional<bool>`, and smart pointers to `bool`. The smart pointers
are conditions (`t.expect (p)`), not operands.

## Statements

- The message is appended in the same statement, with `<<`; several values
  can be appended. The numbers have no suffixes there.
- A lambda without arguments is called only after a failure:
  `<< [&r] { return r.error (); }`.
- Never store the result of `expect()` or `require()`.
- A helper that makes checks takes `mt::test_case& t`. To report the line
  of its caller, add a last parameter
  `const mt::reflection::source_location& sl =
mt::reflection::source_location::current ()`, and pass it to `expect()`.
- `catch (...)` in a test body must rethrow, otherwise it hides a failed
  `require()`.
- `tr.abort ()` ends the whole run; use it only when no other test can
  run (for example the device does not open).

## Test Cases and Suites

```c++
ts.test ("Name", [] (auto& t) { ... });
ts.test ("Name", function, 5, true);            // void (mt::test_case&, ...)
ts.test_each ("Sizes", { 1, 16 }, [] (auto& t, int size) { ... });
t.test ("Nested", [] (auto& nt) { nt.expect (...); });

static mt::static_suite ts_a{ "A", tr, check_a };
static mt::static_suite ts_b{ "B", tr, check_b, 16 };  // An argument.
static mt::static_suite ts_c{ "C", tr, check_type<some_type> };
```

- With `mt::test_case&` instead of `auto&`, the compiler diagnostics are
  much shorter.
- The arguments are copied; use a pointer, `std::ref()`, or a capture to
  refer to an object.
- The checks of a nested test case are made on `nt`, not on `t`.

## Application Types

`mt::eq()` on an application type needs its `operator==`, and an
`operator<<` in the namespace of the type:

```c++
inline mt::expression_formatter&
operator<< (mt::expression_formatter& formatter, const point& p)
{
  return formatter << "{ " << p.x << ", " << p.y << " }";
}
```

For a custom comparator that reports its operands, see
`mt::extension::compare_op` and `predicate_op` in "Extending the
framework".

## Command Line

| Option                             | Effect                                   |
| ---------------------------------- | ---------------------------------------- |
| `--verbose`, `--quiet`, `--silent` | what the console displays                |
| `--filter=<pattern>`               | one for each level; `*`, `?`, and `\|`   |
| `--list-tests`                     | list the suites and the test cases       |
| `--reporter=human`                 | the readable report; the default is TAP  |
| `--output-file=<path>`             | the complete report, also with `--quiet` |

In the debug builds, the trace messages of the RTOS are also written to
`stdout`, between the lines of the report; they are not errors.
