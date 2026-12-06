# Push-Swap-New-Tester

A tester for the 42 / 1337 push_swap project, including the strategy flags (--simple, --medium, --complex, --adaptive, --bench) and the optional bonus checker.

If this tester helped you, please drop a star on the repo.

## Requirements

- Linux (tested on Ubuntu)
- bash, make, shuf, timeout (standard coreutils)
- valgrind, for the memory tests
- norminette (optional)
- checker_linux, downloaded from the project page and placed in your push_swap folder

## Installation

    git clone https://github.com/nzrrs/Push-Swap-New-Tester.git
    chmod +x Push-Swap-New-Tester/test.sh

Your push_swap folder must contain your Makefile and checker_linux.

## Usage

Run it from inside your push_swap project folder:

    bash ../Push-Swap-New-Tester/test.sh

The script asks whether to run the bonus tests. To skip the question:

    bash ../Push-Swap-New-Tester/test.sh y    # with bonus
    bash ../Push-Swap-New-Tester/test.sh n    # mandatory only

The bonus tests expect `make bonus` to build a program named `checker`.

## What is tested

| Section | Content |
| --- | --- |
| BUILD | Makefile rules, flags, relink, warnings, norminette |
| ERRORS | Invalid inputs must print Error on stderr and nothing on stdout |
| SORT | Every permutation of 2 to 5 numbers on every flag, max ops for 3 and 5 numbers |
| IDENTITY | Sorted input must print nothing, on every flag |
| EDGE | INT_MIN, INT_MAX, negatives, quoted argument, flag position |
| OPS | 100 and 500 random numbers, graded on default and adaptive |
| BENCH | Output on stderr, the 11 counters, total_ops, disorder values |
| MEMORY | valgrind: leaks, invalid access, open file descriptors |
| BONUS | Checker build, errors, each instruction, comparison with checker_linux, valgrind |

Grading thresholds:

- 3 numbers: at most 5 operations (good: 3 or fewer)
- 5 numbers: at most 15 operations (good: 12 or fewer)
- 100 numbers: pass under 2000, good under 1500, excellent under 700
- 500 numbers: pass under 12000, good under 8000, excellent under 5500

The other flags (--simple, --medium, --complex) only need to sort correctly.

## Reading the output

- Each test is one row: OK, KO or SKIP.
- Every KO has a numbered trace at the end with the command to reproduce it, the expected result and what was received.
- Inputs that failed on random tests are saved in `.test_fails/`.
- The summary shows a score per section and a total.
- The last line is a PASS (green background) or FAIL (red background) banner. Any KO makes it FAIL.

Add `.test_fails/` to your `.gitignore`.

## Notes

- Memory tests are skipped with a warning if valgrind is not installed.
- The 3 and 5 number op limits count as failures.
