# -----------------------------------------------------------------------------
#
# This file is part of the µOS++ project (https://micro-os-plus.github.io/).
# Copyright (c) 2022-2026 Liviu Ionescu. All rights reserved.
#
# Permission to use, copy, modify, and/or distribute this software for any
# purpose is hereby granted, under the terms of the MIT license.
#
# If a copy of the license was not distributed with this file, it can be
# obtained from https://opensource.org/licenses/mit.
#
# -----------------------------------------------------------------------------

# Create the platform specific test executables.

# -----------------------------------------------------------------------------

message (VERBOSE
         "Including 'tests/platforms/${PLATFORM_NAME}/cmake/artefacts.cmake'..."
)

# -----------------------------------------------------------------------------

# Program the tests via the ST-LINK probe, and run them with semihosting
# (see `add_openocd_test()` in `cmake/common-functions.cmake`).
set (XPACK_OPENOCD_ARGS)
list (APPEND XPACK_OPENOCD_ARGS -c "gdb port disabled")
list (APPEND XPACK_OPENOCD_ARGS -c "tcl port disabled")
list (APPEND XPACK_OPENOCD_ARGS -c "telnet port disabled")
list (APPEND XPACK_OPENOCD_ARGS -f interface/stlink-dap.cfg)
list (APPEND XPACK_OPENOCD_ARGS -f target/stm32f4x.cfg)

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_RTOS_APIS_TEST)
  add_cross_test_executable (rtos-apis-test)
  target_link_cross_tests_libraries (rtos-apis-test test::rtos-apis)

  # Portable dependencies.
  target_link_libraries (rtos-apis-test PRIVATE xpack-3rd-party::chan-fatfs)

  target_compile_definitions (
    rtos-apis-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT
  )

  xpack_display_target_lists (rtos-apis-test)
  message (VERBOSE "A> rtos-apis-test")

  add_openocd_test (NAME "rtos-apis-test" COMMAND rtos-apis-test)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_UNIT_TEST)
  add_cross_test_executable (unit-test)
  target_link_cross_tests_libraries (unit-test test::unit)

  target_compile_definitions (unit-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT)

  xpack_display_target_lists (unit-test)
  message (VERBOSE "A> unit-test")

  add_openocd_test (NAME "unit-test" COMMAND unit-test)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_MUTEX_STRESS_TEST)
  add_cross_test_executable (mutex-stress-test)
  target_link_cross_tests_libraries (mutex-stress-test test::mutex-stress)

  target_compile_definitions (
    mutex-stress-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT
  )

  xpack_display_target_lists (mutex-stress-test)
  message (VERBOSE "A> mutex-stress-test")

  add_openocd_test (NAME "mutex-stress-test" COMMAND mutex-stress-test)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_CMSIS_OS_VALIDATOR_TEST)
  add_cross_test_executable (cmsis-os-validator-test)
  target_link_cross_tests_libraries (
    cmsis-os-validator-test test::cmsis-os-validator
  )

  # Portable dependencies.
  target_link_libraries (
    cmsis-os-validator-test PRIVATE xpack-3rd-party::arm-cmsis-rtos-validator
  )

  target_compile_definitions (
    cmsis-os-validator-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT
  )

  xpack_display_target_lists (cmsis-os-validator-test)
  message (VERBOSE "A> cmsis-os-validator-test")

  add_openocd_test (
    NAME "cmsis-os-validator-test" COMMAND cmsis-os-validator-test
  )

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_BLINKY_TEST)
  add_cross_test_executable (blinky-test)
  target_link_cross_tests_libraries (blinky-test test::blinky)

  target_compile_definitions (
    blinky-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT
  )

  xpack_display_target_lists (blinky-test)
  message (VERBOSE "A> blinky-test")

  add_openocd_test (NAME "blinky-test" COMMAND blinky-test 100 100)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_INSTRUMENTATION_TEST)
  add_cross_test_executable (instrumentation-test)
  target_link_cross_tests_libraries (instrumentation-test test::instrumentation)

  # Other dependencies.
  target_link_libraries (
    instrumentation-test PRIVATE xpack-segger::rtt xpack-segger::system-view
  )

  target_compile_definitions (
    instrumentation-test
    PRIVATE # OS_USE_TRACE_SEGGER_RTT
            OS_USE_TRACE_SEMIHOSTING_STDOUT
            # OS_USE_TRACE_SEMIHOSTING_STDERR
            # OS_USE_TRACE_SEMIHOSTING_ITM
            OS_INCLUDE_INSTRUMENTATION
            # OS_DISABLE_INSTRUMENTATION_AUTOSTART
  )

  # Silence the warnings in the SEGGER headers, which are included by the
  # RTOS sources too, when the instrumentation is enabled. The library is
  # linked after the common options, so its options override them; it is
  # used only by this test.
  add_library (instrumentation-warnings INTERFACE EXCLUDE_FROM_ALL)
  target_compile_options (
    instrumentation-warnings INTERFACE -Wno-padded -Wno-unused-parameter
  )
  target_link_libraries (instrumentation-test PRIVATE instrumentation-warnings)

  xpack_display_target_lists (instrumentation-test)
  message (VERBOSE "A> instrumentation-test")

  # There is no automated test, it requires manual invocation using SEGGER
  # tools.

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------
