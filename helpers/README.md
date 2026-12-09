# Helpers

This folder holds the helper projects used to maintain the suite and to
build and test the µOS++ IIIe components. Each is a Git submodule, with
its own repository, and is not part of the µOS++ runtime.

| Folder | Repository | Content |
| --- | --- | --- |
| `top` | [xpack/npm-packages-helper](https://github.com/xpack/npm-packages-helper) | the common maintenance scripts and templates, from which the generated files of all projects (scripts, skills, instruction files) are produced |
| `tests` | [micro-os-plus/build-helper-xpack](https://github.com/micro-os-plus/build-helper-xpack) | the support files included by the builds and tests (CMake and Meson helpers, Doxygen and VS Code configurations, development scripts) |
