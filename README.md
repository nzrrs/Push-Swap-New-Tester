# Push-Swap-New-Tester

A tester for the 42 / 1337 push_swap project. It supports the strategy flags (`--simple`, `--medium`, `--complex`, `--adaptive`, `--bench`) and the optional bonus checker.

If it helped you, please drop a star on the repo.

## Requirements

- Linux (tested on Ubuntu)
- `bash`, `make`, `awk`, `timeout`
- `valgrind` (memory tests, skipped if missing)
- `norminette` (optional)
- `checker_linux` from the project page

## Setup

1. Clone the tester:

        git clone https://github.com/nzrrs/Push-Swap-New-Tester.git

2. Put `checker_linux` in your push_swap folder, next to your Makefile.

## Run

From inside your push_swap folder:

    bash ../Push-Swap-New-Tester/test.sh

The script asks if you want to run the bonus tests (y/n).

## Options

    bash test.sh y                # with bonus, no question
    bash test.sh n                # mandatory only
    bash test.sh -b 250 250       # bonus, 250 runs of 100 numbers, 250 runs of 500 numbers
    bash test.sh n 50 20 seed=7   # fixed seed, to repeat a failure

The bonus tests expect `make bonus` to build a program named `checker`.

## What it tests

- BUILD: Makefile rules, flags, relink, warnings, norminette
- ERRORS: invalid input must print `Error` on stderr only
- SORT: every permutation of 2 to 5 numbers on every flag, max ops for 3 and 5 numbers
- IDENTITY: sorted input prints nothing
- EDGE: INT_MIN, INT_MAX, negatives, leading zeros, quoted arguments
- OPS: 100 and 500 numbers, random, reverse sorted and nearly sorted (graded on default and adaptive)
- SWEEP: every size from 1 to 500
- BENCH: stderr output, counters, total_ops, disorder
- MEMORY: valgrind leaks, invalid access, open file descriptors
- BONUS: checker build, errors, each instruction, comparison with `checker_linux`, valgrind

Limits used:

| Size | Pass | Good | Excellent |
| --- | --- | --- | --- |
| 3 numbers | 5 or less | 3 or less | - |
| 5 numbers | 15 or less | 12 or less | - |
| 100 numbers | under 2000 | under 1500 | under 700 |
| 500 numbers | under 12000 | under 8000 | under 5500 |

## Reading the result

- Each test is one row: OK, KO or SKIP.
- Every KO has a numbered trace at the end: the command to repeat it, what was expected and what you got.
- Traces are also saved in `traces.txt`, and failing inputs in `.test_fails/`.
- The summary shows a score per section.
- The last line is a green PASS or a red FAIL. Any KO makes it FAIL.

Add `traces.txt` and `.test_fails/` to your `.gitignore`.
