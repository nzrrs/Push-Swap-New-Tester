# push_swap_tester_42
<div align="center">

![42](https://img.shields.io/badge/42-000000?style=flat&logo=42&logoColor=white)
![Push Swap](https://img.shields.io/badge/Project-Push--Swap-blue)
![Bash](https://img.shields.io/badge/Language-Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/Platform-Linux-FCC624?logo=linux&logoColor=black)
![Ubuntu](https://img.shields.io/badge/Tested%20on-Ubuntu-E95420?logo=ubuntu&logoColor=white)

</div>

A tester for the 42 / 1337 push_swap project. It supports the strategy flags (`--simple`, `--medium`, `--complex`, `--adaptive`, `--bench`) and the optional bonus checker.

If it helped you, please drop a star on the repo ;].


## Requirements

- Linux (tested on Ubuntu)
- `bash`, `make`, `awk`, `timeout`
- `valgrind` (memory tests, skipped if missing)
- `norminette` (optional)
- `checker_linux`

## Setup

1. Clone the tester:
```
git clone https://github.com/nzrrs/push_swap_tester_42.git
```

2. Move the checker to your root if you don't have it already:
```
mv push_swap_tester_42/checker_linux .
```


## Run

From your push_swap folder (At the root of the project):

    bash push_swap_tester_42/tester.sh

The script asks if you want to run the bonus tests (y/n).

## Options

    bash push_swap_tester_42/tester.sh y                # with bonus, no question
    bash push_swap_tester_42/tester.sh n                # mandatory only
    bash push_swap_tester_42/tester.sh -b 250 250       # bonus, 250 runs of 100 numbers, 250 runs of 500 numbers
    bash push_swap_tester_42/tester.sh n 50 20 seed=7   # fixed seed, to repeat a failure
    
**Seed:** A starting value for the random number generator. Using the same seed with the same generator settings produces the same sequence of numbers, making tests reproducible.

The bonus tests expect `make bonus` to build a program named `checker`.

## What it tests

- BUILD: Makefile rules, flags, relink, warnings, norminette
- ERRORS: invalid input must print `Error\n` on stderr only
- SORT: Tests every permutation of 2–5 numbers with each supported flag. Checks maximum operation limits for stacks of 3 and 5 numbers.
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

## Gitignore

- To avoid committing tester-generated files and the tester repository itself along with the checker_linux, add the following entries to your .gitignore:

```
echo "push_swap_tester_42/" >> .gitignore
echo "*.txt" >> .gitignore
echo ".test_fails/" >> .gitignore
echo "checker_linux" >> .gitignore
```

---

<div align="center">
  <sub>Made with care by <a href="https://github.com/nzrrs">nsadiki</a> · 42 / 1337</sub>
</div>
