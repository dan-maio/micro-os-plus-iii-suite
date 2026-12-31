Yes, mostly. The difference is in Work_SMP_smp: its kernel isn't on smp, but on a dated branch, smp-2026-11-27.

┌──────────────────────────────────────┬─────────────────────────────────────┬───────────────────────────┐
│                                      │              Work_SMP               │       Work_SMP_smp        │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ Suite branch                         │ smp-development-8.1                 │ smp                       │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ Kernel (rtos) branch on dan-maio     │ smp-development-8.1                 │ smp-2026-11-27            │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ AArch64 port branch on dan-maio      │ smp-development-8.1                 │ smp                       │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ Upstream merged into the kernel      │ xpack-development-8.1-posix, 25 Dec │ xpack-development, 29 Dec │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ Version in the kernel's package.json │ 7.2.0-pre.1                         │ 8.0.0-beta.1              │
├──────────────────────────────────────┼─────────────────────────────────────┼───────────────────────────┤
│ POSIX layer                          │ yes                                 │ no                        │
└──────────────────────────────────────┴─────────────────────────────────────┴───────────────────────────┘

- Work_tutor: it uses the same suite, kernel and AArch64 port commits as Work_SMP, so it is on the 8.1 line you asked for. My changes on top are uncommitted.
- Version numbers: they are misleading, because the 8.1 line still says 7.2.0-pre.1.
- Source: I read this from your local copies and didn't fetch, so anything newer on GitHub won't show here.


Here is the table with both GitHub sources for each part:

┌──────────────┬───────────────┬─────────────────────────────────────────────────────────┬───────────────────────────────────────────────────────────────────────────┐
│    Suite     │     Part      │                dan-maio GitHub (branch)                 │                  Upstream GitHub, micro-os-plus (branch)                  │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│ Work_SMP     │ suite         │ dan-maio/micro-os-plus-iii-suite: smp-development-8.1   │ micro-os-plus-iii-suite                                                   │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│              │ kernel (rtos) │ dan-maio/micro-os-plus-iii: smp-development-8.1         │ micro-os-plus-iii: xpack-development-8.1-posix at eeccccf4, merged 25 Dec │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│              │ AArch64 port  │ dan-maio/micro-os-plus-iii-aarch64: smp-development-8.1 │ micro-os-plus-iii-architecture-aarch64-xpack: no merge commit found       │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│ Work_SMP_smp │ suite         │ dan-maio/micro-os-plus-iii-suite: smp                   │ micro-os-plus-iii-suite                                                   │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│              │ kernel (rtos) │ dan-maio/micro-os-plus-iii: smp-2026-11-27              │ micro-os-plus-iii: xpack-development at 116dd953, merged 29 Dec           │
├──────────────┼───────────────┼─────────────────────────────────────────────────────────┼───────────────────────────────────────────────────────────────────────────┤
│              │ AArch64 port  │ dan-maio/micro-os-plus-iii-aarch64: smp                 │ micro-os-plus-iii-architecture-aarch64-xpack: no merge commit found       │
└──────────────┴───────────────┴─────────────────────────────────────────────────────────┴───────────────────────────────────────────────────────────────────────────┘



Here is the earlier table in its original layout, with the GitHub details added:

┌────────────────────────────────────────────────────────────┬──────────────────────────────────────────────────────┬────────────────────────────────────────────┐
│                                                            │                       Work_SMP                       │                Work_SMP_smp                │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ dan-maio GitHub                                            │                                                      │                                            │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Suite: dan-maio/micro-os-plus-iii-suite                    │ smp-development-8.1, 41693b8, 27 Dec                 │ smp, 1bd56e9, 30 Dec                       │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Kernel (rtos): dan-maio/micro-os-plus-iii                  │ smp-development-8.1, 1f9ef2d7, 25 Dec                │ smp-2026-11-27, 36fe932a, 30 Dec           │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ AArch64 port: dan-maio/micro-os-plus-iii-aarch64           │ smp-development-8.1, e931689, 25 Dec                 │ smp, 07b607b, 30 Dec                       │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Upstream GitHub (micro-os-plus)                            │                                                      │                                            │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Suite: micro-os-plus-iii-suite                             │ set as upstream; branch not checked                  │ set as upstream; branch not checked        │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Kernel: micro-os-plus-iii                                  │ xpack-development-8.1-posix, df1162b6, merged 31 Dec │ xpack-development, 116dd953, merged 29 Dec │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ AArch64 port: micro-os-plus-iii-architecture-aarch64-xpack │ set as upstream; no merge commit found               │ set as upstream; no merge commit found     │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Kernel contents                                            │                                                      │                                            │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ Version in package.json                                    │ 7.2.0-pre.1                                          │ 8.0.0-beta.1                               │
├────────────────────────────────────────────────────────────┼──────────────────────────────────────────────────────┼────────────────────────────────────────────┤
│ POSIX layer                                                │ yes                                                  │ no                                         │
└────────────────────────────────────────────────────────────┴──────────────────────────────────────────────────────┴────────────────────────────────────────────┘

Work_tutor is at the same dan-maio branches and commits as the Work_SMP column, plus my uncommitted changes. All of this comes from your local copies without a fetch, so GitHub may have newer commits.

The Work_tutor work is still paused, with the Pi 3 validator failures and the lesson 20 build errors open. Tell me to go on and I'll start with those two.




The 8.1 changes come from the original µOS++ kernel repository by Liviu Ionescu: micro-os-plus/micro-os-plus-iii, branch xpack-development-8.1-posix.

micro-os-plus/micro-os-plus-iii                      (upstream, Liviu Ionescu)
  xpack-development  (116dd953, 20 Dec)
     └─ xpack-development-8.1-posix  (+91 commits, eeccccf4, 24 Dec)
                      │
                      │ merged 25 Dec (07e8a5dc)
                      ▼
dan-maio/micro-os-plus-iii                           (your fork)
  smp-development-8.1  (1f9ef2d7) = upstream 8.1 + 122 commits on your side (SMP)
                      │
                      ▼
~/Work_SMP and ~/Work_tutor                          (same kernel commit)

┌──────────────────────────────────────────────┬───────────────────────┐
│        8.1 feature used in the tutor         │    Upstream commit    │
├──────────────────────────────────────────────┼───────────────────────┤
│ Hand-off of semaphore tokens and pool blocks │ 9dee5779 (#197)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ Hand-off of messages to waiting threads      │ a217dcf1 (#198)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ Absolute deadlines (receive_until, …)        │ a15582e3 (#199)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ mx_interruptible                             │ c02df73a (#201)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ timer::start(first, interval)                │ c1c745ce (#202)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ priority_assigned()                          │ b2e15ebb (#203)       │
├──────────────────────────────────────────────┼───────────────────────┤
│ POSIX layer                                  │ #207, several commits │
└──────────────────────────────────────────────┴───────────────────────┘

- Not in upstream's main branches: when last fetched, xpack-development and xpack did not contain these commits.
- "8.1" is only in the branch name: package.json still says 7.2.0-pre.1, and your merge message calls it 8.0.0.
- Update, 31 Dec: upstream's 8.1 branch up to df1162b6 is merged, tested and committed on smp-development-8.1. HOWTO.md section 13.7 has the commits and the results. The tables above show the state of 27 to 30 Dec, except the kernel's upstream row.