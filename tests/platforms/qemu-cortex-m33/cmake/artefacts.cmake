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

set (XPACK_QEMU_BINARY "qemu-system-arm")
set (XPACK_QEMU_MACHINE_ARGS --machine mps2-an505 --cpu cortex-m33)
set (XPACK_QEMU_EXTRA_ARGS --nographic -d unimp,guest_errors)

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

  add_qemu_test (NAME "rtos-apis-test" COMMAND rtos-apis-test)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_UNIT_TEST)
  add_cross_test_executable (unit-test)
  target_link_cross_tests_libraries (unit-test test::unit)

  target_compile_definitions (unit-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT)

  xpack_display_target_lists (unit-test)
  message (VERBOSE "A> unit-test")

  add_qemu_test (NAME "unit-test" COMMAND unit-test)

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

  add_qemu_test (NAME "mutex-stress-test" COMMAND mutex-stress-test)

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

  add_qemu_test (NAME "cmsis-os-validator-test" COMMAND cmsis-os-validator-test)

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------

if (XPACK_ENABLE_TINY_USART_TEST)
  add_cross_test_executable (tiny-usart-test)
  target_link_cross_tests_libraries (tiny-usart-test test::tiny-usart)

  target_compile_definitions (
    tiny-usart-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT
  )

  xpack_display_target_lists (tiny-usart-test)
  message (VERBOSE "A> tiny-usart-test")

  # UART0 is sent to the terminal and logged to a file, to be checked after
  # the run. The monitor is disabled, since `--nographic` already connects it
  # to the terminal, which cannot be used by two character devices. The
  # arguments are changed only for this test.
  set (xpack_saved_qemu_extra_args ${XPACK_QEMU_EXTRA_ARGS})
  list (
    APPEND
    XPACK_QEMU_EXTRA_ARGS
    -monitor
    none
    -chardev
    stdio,id=uart0,logfile=tiny-usart-test-serial.log
    -serial
    chardev:uart0
  )

  # 3 lines, as in `expected-output.txt`.
  add_qemu_test (NAME "tiny-usart-test" COMMAND tiny-usart-test 3)

  set (XPACK_QEMU_EXTRA_ARGS ${xpack_saved_qemu_extra_args})

  add_test (
    NAME "tiny-usart-test-output"
    COMMAND
      ${CMAKE_COMMAND} -D ACTUAL_FILE=tiny-usart-test-serial.log -D
      EXPECTED_FILE=${CMAKE_SOURCE_DIR}/xpacks/@micro-os-plus/micro-os-plus-iii-tests-sources/sources/tiny-usart/expected-output.txt
      -P "${CMAKE_SOURCE_DIR}/cmake/check-file-content.cmake"
  )
  set_tests_properties (
    "tiny-usart-test-output" PROPERTIES DEPENDS "tiny-usart-test"
  )
  message (VERBOSE "T> tiny-usart-test-output")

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

  # QEMU reports the LED changes only in its log. The arguments are changed
  # only for this test, which must remain the last one.
  list (APPEND XPACK_QEMU_EXTRA_ARGS -trace led_change_intensity)

  # 10 ticks, 10 cycles.
  add_qemu_test (NAME "blinky-test" COMMAND blinky-test 10 10)

  # The expected changes are: on, by the reset of QEMU; off and on, by
  # `power_up()`; 10 cycles; off, by `power_down()`.
  add_test (
    NAME "blinky-test-led"
    COMMAND
      ${CMAKE_COMMAND} -D LOG_FILE=blinky-test-qemu.log -D LED_NAME=USERLED0 -D
      EXPECTED_CHANGES=14 -P
      "${CMAKE_SOURCE_DIR}/cmake/check-led-changes.cmake"
  )
  set_tests_properties ("blinky-test-led" PROPERTIES DEPENDS "blinky-test")
  message (VERBOSE "T> blinky-test-led")

  message (VERBOSE "") # Separator for readability
endif ()

# -----------------------------------------------------------------------------
