#!/bin/bash
# push_swap tester. Run in the project folder:  bash push_swap_tester_42/tester.sh n 50 20 seed=7
# needs: ./checker_linux, shuf, valgrind (memory tests), norminette (optional)

export LC_ALL=C.UTF-8
PS=./push_swap; CK=./checker_linux
GRN=$'\e[32m'; RED=$'\e[31m'; YEL=$'\e[33m'; BLU=$'\e[36m'; DIM=$'\e[2m'; BLD=$'\e[1m'; RST=$'\e[0m'
T=$(mktemp -d); echo 0 >"$T/seq"; FAILDIR=./.test_fails; mkdir -p "$FAILDIR"; rm -f "$FAILDIR"/*
trap 'rm -rf "$T"' EXIT
chmod +x "$CK" 2>/dev/null
declare -A ST SP PERMS MAXO
SECS=(); TR=(); FAILN=0; SKIPN=0; SEC=""
MODES=("" --simple --medium --complex --adaptive)
mname() { echo "${1:-default}"; }

# ---------- helpers ----------
section() { SEC=$1; SECS+=("$1"); ST[$1]=0; SP[$1]=0; printf "\n${BLD}${BLU}▌ %s${RST}\n" "$1"; }

row() { # status name detail
	local lab
	case $1 in OK) lab="${GRN} OK ${RST}";; KO) lab="${RED} KO ${RST}";; *) lab="${YEL}SKIP${RST}";; esac
	if [ "$1" != SKIP ]; then
		ST[$SEC]=$((ST[$SEC] + 1))
		[ "$1" = OK ] && SP[$SEC]=$((SP[$SEC] + 1))
	else SKIPN=$((SKIPN + 1)); fi
	printf " %b │ %-46s │ %b\n" "$lab" "$2" "$3"
}

ko() { # name detail expected got cmd
	FAILN=$((FAILN + 1))
	TR+=("${RED}${BLD}#$FAILN${RST} ${BLD}[$SEC] $1${RST}"$'\n'"   ${DIM}cmd     :${RST} $5"$'\n'"   ${DIM}expected:${RST} $3"$'\n'"   ${DIM}got     :${RST} $4"$'\n')
	row KO "$1" "${RED}$2${RST} ${DIM}(trace #$FAILN)${RST}"
}

repro() {
	local a=() x s
	for x in "$@"; do [[ $x == --* ]] || a+=("$x"); done
	s="$PS $(printf '%q ' "$@")| $CK $(printf '%q ' "${a[@]}")"
	((${#s} > 220)) && s="${s:0:220}…"
	echo "$s"
}

run() { timeout 10 "$PS" "$@" >"$T/out" 2>"$T/err"; RC=$?; OPS=$(wc -l <"$T/out"); OPS=$((OPS)); }

chk() {
	local a=() x
	for x in "$@"; do [[ $x == --* ]] || a+=("$x"); done
	"$CK" "${a[@]}" <"$T/out" 2>&1 | head -1
}

col() { case $1 in excellent) echo "${GRN}${BLD}excellent${RST}";; good) echo "${GRN}good${RST}";; pass) echo "${YEL}pass${RST}";; *) echo "${RED}FAIL${RST}";; esac; }
rate() { local v=$1 p=$2 g=$3 e=$4; if ((v < e)); then echo excellent; elif ((v < g)); then echo good; elif ((v < p)); then echo pass; else echo FAIL; fi; }

permute() {
	local pre=$1 rest=$2 x r
	if [ -z "${rest// /}" ]; then echo "${pre# }"; return; fi
	for x in $rest; do r=" $rest "; r=${r/ $x / }; permute "$pre $x" "$(echo $r)"; done
}

gen() { # kind(seq|full|rev|near) N ; own PRNG (mawk srand is not repeatable), reproducible with SEED
	local c; c=$(<"$T/seq"); echo $((c + 1)) >"$T/seq"
	awk -v n="$2" -v k="$1" -v s=$((SEED + c)) '
	function R() { x = (x * 16807) % 2147483647; return x / 2147483647 }
	BEGIN {
		x = (s * 40503 + 12345) % 2147483646 + 1; for (i = 0; i < 20; i++) R()
		if (k == "full") { for (i = 0; i < n; i++) { do { v = int(R() * 65536) * 65536 + int(R() * 65536) - 2147483648 } while (v in u); u[v] = 1; printf "%d\n", v }; exit }
		for (i = 0; i < n; i++) a[i] = i - int(n / 2)
		if (k == "rev") { for (i = n - 1; i >= 0; i--) printf "%d\n", a[i]; exit }
		if (k == "near") { for (y = 0; y < 10; y++) { i = int(R() * n); j = int(R() * n); t = a[i]; a[i] = a[j]; a[j] = t } }
		else for (i = n - 1; i > 0; i--) { j = int(R() * (i + 1)); t = a[i]; a[i] = a[j]; a[j] = t }
		for (i = 0; i < n; i++) printf "%d\n", a[i]
	}'
}

finish() {
	if ((FAILN)); then
		printf "\n${BLD}${RED}━━ FAILURE TRACES ━━${RST}  ${DIM}(also saved in traces.txt)${RST}\n\n"
		printf '%s\n' "${TR[@]}"
		printf '%s\n' "${TR[@]}" | sed 's/\x1b\[[0-9;]*m//g' >traces.txt
	else rm -f traces.txt; fi
	printf "\n${BLD}━━ SUMMARY ━━${RST}\n"
	printf " ${DIM}%-12s %-9s %-6s${RST}\n" SECTION PASSED SCORE
	local s t p pc c bar tt=0 tp=0 f
	for s in "${SECS[@]}"; do
		t=${ST[$s]}; p=${SP[$s]}; ((t == 0)) && continue
		pc=$((100 * p / t)); tt=$((tt + t)); tp=$((tp + p))
		c=$RED; ((pc == 100)) && c=$GRN; ((pc >= 70 && pc < 100)) && c=$YEL
		f=$((pc / 5)); bar="$(printf '%*s' $f '' | sed 's/ /█/g')$(printf '%*s' $((20 - f)) '' | sed 's/ /░/g')"
		printf " %-12s %-9s ${c}%3d%%${RST}  ${c}%s${RST}\n" "$s" "$p/$t" "$pc" "$bar"
	done
	pc=0; ((tt)) && pc=$((100 * tp / tt))
	printf "\n ${BLD}TOTAL: %d/%d  (%d%%)${RST}  ${DIM}skipped: %d  seed: %s${RST}\n\n" "$tp" "$tt" "$pc" "$SKIPN" "$SEED"
	if ((FAILN == 0)); then printf " \e[42;30;1m  PASS  \e[0m\n\n"; exit 0
	else printf " \e[41;97;1m  FAIL  (%d failed)  \e[0m\n\n" "$FAILN"; exit 1; fi
}

COLS=$(tput cols 2>/dev/null); [[ $COLS =~ ^[0-9]+$ ]] || COLS=80
YLW=$'\e[1;33m'
center_block() { # color ; block of lines on stdin, centered as one block
	local c=$1 l max=0 pad; local -a L=()
	while IFS= read -r l; do l=${l%"${l##*[![:space:]]}"}; L+=("$l"); ((${#l} > max)) && max=${#l}; done
	pad=$(( (COLS - max) / 2 )); ((pad < 0)) && pad=0
	for l in "${L[@]}"; do printf '%*s%s%s%s\n' "$pad" '' "$c" "$l" "$RST"; done
}
center_line() { # text extra_width color
	local w=$((${#1} + $2)) pad
	pad=$(( (COLS - w) / 2 )); ((pad < 0)) && pad=0
	printf '%*s%s%s%s\n' "$pad" '' "$3" "$1" "$RST"
}
echo
center_block "$BLD" <<'EOF'
██████╗ ██╗   ██╗███████╗██╗  ██╗    ███████╗██╗    ██╗ █████╗ ██████╗
██╔══██╗██║   ██║██╔════╝██║  ██║    ██╔════╝██║    ██║██╔══██╗██╔══██╗
██████╔╝██║   ██║███████╗███████║    ███████╗██║ █╗ ██║███████║██████╔╝
██╔═══╝ ██║   ██║╚════██║██╔══██║    ╚════██║██║███╗██║██╔══██║██╔═══╝
██║     ╚██████╔╝███████║██║  ██║    ███████║╚███╔███╔╝██║  ██║██║
╚═╝      ╚═════╝ ╚══════╝╚═╝  ╚═╝    ╚══════╝ ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝
EOF
center_block "$BLD" <<'EOF'
████████╗███████╗███████╗████████╗███████╗██████╗
╚══██╔══╝██╔════╝██╔════╝╚══██╔══╝██╔════╝██╔══██╗
   ██║   █████╗  ███████╗   ██║   █████╗  ██████╔╝
   ██║   ██╔══╝  ╚════██║   ██║   ██╔══╝  ██╔══██╗
   ██║   ███████╗███████║   ██║   ███████╗██║  ██║
   ╚═╝   ╚══════╝╚══════╝   ╚═╝   ╚══════╝╚═╝  ╚═╝
EOF
echo
center_line "!  Found it useful? Leave me a star on my GitHub  !" 2 "$YLW"
center_line "https://github.com/nzrrs/push_swap_tester_42" 0 "$YLW"
echo
BONUS=0; ans=""; R100=10; R500=5; nn=0; SEED=${SEED:-$(((RANDOM << 15) | RANDOM))}
for a in "$@"; do
	case $a in
		y | Y | -b) ans=y;;
		n | N) ans=n;;
		seed=*) SEED=${a#seed=};;
		*[!0-9]* | "") echo "usage: bash push_swap_tester_42/tester.sh [y|n|-b] [runs100] [runs500] [seed=N]"; exit 1;;
		*) if ((nn == 0)); then R100=$a; else R500=$a; fi; nn=$((nn + 1));;
	esac
done
while [[ ! $ans =~ ^[YyNn]$ ]]; do read -r -p " Run the bonus (checker) tests too? (y/n): " ans || { ans=n; break; }; done
[[ $ans =~ ^[Yy]$ ]] && BONUS=1
miss=""; for c in awk make timeout; do command -v $c >/dev/null || miss+="$c "; done
[ -f "$CK" ] || miss+="checker_linux(not in $(pwd)) "
if [ -n "$miss" ]; then printf "\n ${RED}${BLD}Missing: %s${RST}\n Put checker_linux next to push_swap and install the missing tools.\n\n" "$miss"; exit 1; fi
printf "\n ${DIM}seed: %s (repeat with: bash push_swap_tester_42/tester.sh seed=%s)   runs: 100 x%s, 500 x%s${RST}\n" "$SEED" "$SEED" "$R100" "$R500"
printf "\n${BLD} STATUS │ %-46s │ RESULT${RST}\n" TEST

# ---------- BUILD ----------
section BUILD
if [ -f Makefile ]; then row OK "Makefile exists" ""; else ko "Makefile exists" missing Makefile "none" "ls"; fi
miss=""; for r in all clean fclean re; do grep -Eq "^$r *:" Makefile 2>/dev/null || miss+="$r "; done
grep -Eq '^\$\((NAME|PROGRAM)\) *:|^push_swap *:' Makefile 2>/dev/null || miss+="NAME "
[ -z "$miss" ] && row OK "rules NAME all clean fclean re" "" || ko "rules NAME all clean fclean re" "missing: $miss" "all rules" "missing: $miss" "grep Makefile"
if grep -q -- -Wall Makefile 2>/dev/null && grep -q -- -Wextra Makefile && grep -q -- -Werror Makefile; then row OK "flags -Wall -Wextra -Werror" ""
else ko "flags -Wall -Wextra -Werror" "missing flag" "3 flags in Makefile" "not all found" "grep Makefile"; fi
make fclean >/dev/null 2>&1; make >"$T/mk" 2>&1
if [ -x push_swap ]; then row OK "make builds push_swap" ""; else ko "make builds push_swap" "no binary" "./push_swap" "$(tail -5 "$T/mk")" "make"; finish; fi
grep -qi warning "$T/mk" && ko "no compiler warnings" "warnings" "none" "$(grep -i warning "$T/mk" | head -3)" "make" || row OK "no compiler warnings" ""
m1=$(stat -c %Y push_swap); sleep 1; make >/dev/null 2>&1; m2=$(stat -c %Y push_swap)
[ "$m1" = "$m2" ] && row OK "no relink on 2nd make" "" || ko "no relink on 2nd make" relinks "same binary" "binary rebuilt" "make; make"
make clean >/dev/null 2>&1; make re >/dev/null 2>&1
[ -x push_swap ] && row OK "make clean + make re" "" || ko "make clean + make re" "no binary" "./push_swap" "missing" "make re"

if command -v norminette >/dev/null; then
    n=$(norminette 2>&1 | grep -v ': OK!' | grep -v '^Setting locale to en_US$')
    [ -z "$n" ] && row OK "norminette" "" || ko "norminette" "norm errors" "all OK" "$(echo "$n" | head -6)" "norminette"
else
    row SKIP "norminette" "${DIM}not installed${RST}"
fi

# ---------- ERRORS ----------
section ERRORS
err_case() {
	local name=$1; shift; run "$@"; local e; e=$(cat "$T/err")
	if [ -s "$T/out" ]; then ko "$name" "stdout not empty" "Error on stderr only" "stdout: $(head -c 80 "$T/out" | tr '\n' ' ')" "$(repro "$@")"
	elif [ "$e" != "Error" ]; then ko "$name" "bad stderr" "Error" "stderr='$e' rc=$RC" "$(repro "$@")"
	elif ((RC >= 124)); then ko "$name" "crash/timeout" "clean exit" "rc=$RC" "$(repro "$@")"
	else row OK "$name" "${DIM}Error${RST}"; fi
}
err_case "non numeric" abc
err_case "mixed letters" 1 2 a
err_case "digit + letter '3a'" 1 3a
err_case "duplicate" 1 1
err_case "duplicate at end" 1 2 3 3
err_case "duplicate 0 / -0" 0 -0
err_case "duplicate +1 / 1" +1 1
err_case "> INT_MAX" 2147483648
err_case "< INT_MIN" -2147483649
err_case "huge number" 99999999999999999999
err_case "empty string arg" ""
err_case "lone '+'" +
err_case "lone '-'" -
err_case "flag + non numeric" --simple abc
err_case "flag + duplicate" --simple 1 1
err_case "flag typo --simpl" --simpl 1 42
err_case "flag junk --simple5" --simple5 1 42
err_case "unknown flag" --bogus 1 2
err_case "decimal 1.5" 1.5
err_case "hex 0x10" 0x10
err_case "exponent 1e5" 1e5
err_case "double sign ++1" ++1
err_case "mixed signs +-1" +-1
err_case "number then sign 1-2" 1-2
err_case "sign then space '- 1'" "- 1"
err_case "dup with leading zeros" 0001 1
err_case "dup inside one quoted arg" "1 2 3 3"
err_case "INT_MAX + 1 in a list" 2147483647 2147483648
err_case "INT_MIN - 1 in a list" -2147483648 -2147483649
err_case "very long number" 123456789012345678901234567890
run; if [ ! -s "$T/out" ] && [ ! -s "$T/err" ] && ((RC < 124)); then row OK "no args -> nothing" ""
else ko "no args -> nothing" "output on no args" "no output" "out='$(head -c 60 "$T/out")' err='$(head -c 60 "$T/err")'" "$PS"; fi

# ---------- SORT (all permutations) ----------
section SORT
for n in 2 3 4 5; do PERMS[$n]=$(permute "" "$(seq -s' ' 1 $n)"); done
for m in "${MODES[@]}"; do
	tot=0; okc=0; bad=""
	for n in 2 3 4 5; do
		mx=0
		while read -r p; do
			tot=$((tot + 1)); run $m $p; r=$(chk $m $p)
			if [ "$r" = OK ] && ((RC < 124)) && [ ! -s "$T/err" ]; then okc=$((okc + 1)); ((OPS > mx)) && mx=$OPS
			elif [ -z "$bad" ]; then bad="$m $p"; badr="checker=${r:-none} rc=$RC stderr='$(head -c 40 "$T/err")'"; fi
		done <<<"${PERMS[$n]}"
		MAXO["$m,$n"]=$mx
	done
	if [ -z "$bad" ]; then row OK "all perms n=2..5 [$(mname "$m")]" "${DIM}$okc/$tot sorted${RST}"
	else read -ra ba <<<"$bad"; ko "all perms n=2..5 [$(mname "$m")]" "$okc/$tot sorted" "OK for every permutation" "$badr" "$(repro "${ba[@]}")"; fi
done
for m in "" --adaptive; do
	v=${MAXO["$m,3"]}; if ((v <= 3)); then q=good; elif ((v <= 5)); then q=pass; else q=FAIL; fi
	if [ $q = FAIL ]; then ko "3 numbers max ops [$(mname "$m")]" "$v ops" "<= 5 (good <= 3)" "$v ops" "all perms of 1 2 3"
	else row OK "3 numbers max ops [$(mname "$m")]" "$v ops -> $(col $q)"; fi
	v=${MAXO["$m,5"]}; if ((v <= 12)); then q=good; elif ((v <= 15)); then q=pass; else q=FAIL; fi
	if [ $q = FAIL ]; then ko "5 numbers max ops [$(mname "$m")]" "$v ops" "<= 15 (good <= 12)" "$v ops" "all perms of 1 2 3 4 5"
	else row OK "5 numbers max ops [$(mname "$m")]" "$v ops -> $(col $q)"; fi
done

# ---------- IDENTITY ----------
section IDENTITY
SORTED=("42" "1 2" "0 1 2 3" "0 1 2 3 4 5 6 7 8 9" "-5 0 5" "-2147483648 0 2147483647" "$(seq -s' ' -50 49)" "$(seq -s' ' 1 500)")
for m in "${MODES[@]}"; do
	bad=""
	for s in "${SORTED[@]}"; do run $m $s; if [ -s "$T/out" ] || ((RC >= 124)); then bad="$m $s"; break; fi; done
	if [ -z "$bad" ]; then run $m "1 2 3"; [ -s "$T/out" ] && bad="$m \"1 2 3\""; fi
	if [ -z "$bad" ]; then row OK "already sorted -> nothing [$(mname "$m")]" ""
	else ko "already sorted -> nothing [$(mname "$m")]" "printed ops" "empty stdout" "$(head -c 60 "$T/out" | tr '\n' ' ')" "$PS ${bad:0:150}"; fi
done

# ---------- EDGE ----------
section EDGE
edge() { local name=$1; shift; run "$@"; local r; r=$(chk "$@")
	if [ "$r" = OK ] && ((RC < 124)); then row OK "$name" "${DIM}$OPS ops${RST}"; else ko "$name" "not sorted" OK "checker=${r:-none} rc=$RC" "$(repro "$@")"; fi; }
edge "negatives reverse" -1 -2 -3
edge "negatives mixed" 3 -1 0 -5 2
edge "INT_MIN / INT_MAX" 2147483647 -2147483648
edge "INT_MIN / 0 / INT_MAX" 2147483647 0 -2147483648
edge "quoted single arg" "3 2 1"
edge "quoted arg + extra" "3 2" 1
edge "flag after numbers" 5 4 3 2 1 --simple
edge "flag in the middle" 5 4 --medium 3 2 1
edge "10 reversed" 10 9 8 7 6 5 4 3 2 1
edge "leading zeros" 007 3 5
edge "extra spaces in quoted arg" "  3   2 1  "
edge "negative zero" 5 -0

# ---------- RANDOM / OPS ----------
section OPS
rand_test() { # label mode N runs pass good exc graded gen
	local label=$1 m=$2 N=$3 runs=$4 P=$5 Gd=$6 E=$7 graded=$8 g=${9:-seq}
	local i max=0 sum=0 bad="" arr worst=() f="$FAILDIR/${label//[^A-Za-z0-9]/_}.txt" r q d cmd
	((runs < 1)) && runs=1
	local min=999999999
	for ((i = 0; i < runs; i++)); do
		mapfile -t arr < <(gen "$g" "$N")
		run $m "${arr[@]}"; r=$(chk $m "${arr[@]}")
		if [ "$r" != OK ] || ((RC >= 124)); then bad="checker=${r:-none} rc=$RC"; printf '%s\n' "${arr[@]}" >"$f"; break; fi
		sum=$((sum + OPS)); ((OPS < min)) && min=$OPS
		if ((OPS > max)); then max=$OPS; worst=("${arr[@]}"); fi
	done
	cmd="$PS $m \$(cat $f) | $CK \$(cat $f)"
	if [ -n "$bad" ]; then ko "$label [$(mname "$m")]" "not sorted" OK "$bad" "$cmd"; return; fi
	d="${DIM}min $min avg $((sum / runs)) max $max${RST}"
	if [ "$graded" = 1 ]; then
		q=$(rate $max $P $Gd $E)
		if [ $q = FAIL ]; then printf '%s\n' "${worst[@]}" >"$f"; ko "$label [$(mname "$m")]" "worst $max ops" "< $P ops" "worst run: $max ops (avg $((sum / runs)))" "$cmd"
		else row OK "$label [$(mname "$m")]" "$d -> $(col $q)"; fi
	else row OK "$label [$(mname "$m")]" "$d ${DIM}(not graded)${RST}"; fi
}
for m in "${MODES[@]}"; do
	gr=0; [ "$m" = "" ] || [ "$m" = --adaptive ] && gr=1
	rand_test "100 numbers x$R100" "$m" 100 "$R100" 2000 1500 700 $gr
done
rand_test "100 numbers full int range" "" 100 $((R100 / 2 + 1)) 2000 1500 700 1 full
rand_test "100 reverse sorted" "" 100 1 2000 1500 700 1 rev
rand_test "100 nearly sorted (10 swaps)" "" 100 1 2000 1500 700 0 near
for m in "${MODES[@]}"; do
	gr=0; [ "$m" = "" ] || [ "$m" = --adaptive ] && gr=1
	rand_test "500 numbers x$R500" "$m" 500 "$R500" 12000 8000 5500 $gr
done
rand_test "500 numbers full int range" "" 500 $((R500 / 2 + 1)) 12000 8000 5500 1 full
rand_test "500 reverse sorted" "" 500 1 12000 8000 5500 1 rev
rand_test "500 nearly sorted (10 swaps)" "" 500 1 12000 8000 5500 0 near
mapfile -t arr < <(gen seq 1000)
t0=$(date +%s%N); run "${arr[@]}"; t1=$(date +%s%N); ms=$(((t1 - t0) / 1000000)); r=$(chk "${arr[@]}")
if [ "$r" = OK ] && ((RC < 124 && ms < 5000)); then row OK "1000 numbers in < 5s [default]" "${DIM}$ms ms, $OPS ops (not graded)${RST}"
else printf '%s\n' "${arr[@]}" >"$FAILDIR/1000_numbers.txt"; ko "1000 numbers in < 5s [default]" "slow or not sorted" "OK in < 5000 ms" "checker=${r:-none} rc=$RC time=${ms}ms" "$PS \$(cat $FAILDIR/1000_numbers.txt) | $CK \$(cat $FAILDIR/1000_numbers.txt)"; fi

# ---------- SWEEP (one test per size) ----------
section SWEEP
SWEEP_MAX=${SWEEP_MAX:-500}; SWEEP_FLAG_MAX=${SWEEP_FLAG_MAX:-100}
sweep() { # mode max
	local m=$1 hi=$2 n arr r bad="" mx=0 sum=0 cnt=0 f="$FAILDIR/sweep_$(mname "$m").txt"
	for ((n = 1; n <= hi; n++)); do
		mapfile -t arr < <(gen seq "$n")
		run $m "${arr[@]}"; r=$(chk $m "${arr[@]}")
		if [ "$r" != OK ] || ((RC >= 124)) || [ -s "$T/err" ]; then
			bad="size $n: checker=${r:-none} rc=$RC stderr='$(head -c 40 "$T/err")'"; printf '%s\n' "${arr[@]}" >"$f"; break
		fi
		cnt=$((cnt + 1)); sum=$((sum + OPS)); ((OPS > mx)) && mx=$OPS
	done
	if [ -z "$bad" ]; then row OK "every size 1..$hi sorts [$(mname "$m")]" "${DIM}$cnt/$hi sizes sorted, avg $((sum / (cnt > 0 ? cnt : 1))) max $mx ops${RST}"
	else ko "every size 1..$hi sorts [$(mname "$m")]" "failed at size ${bad#size }" "OK for every size" "$bad" "$PS $m \$(cat $f) | $CK \$(cat $f)"; fi
}
sweep "" "$SWEEP_MAX"
for m in --simple --medium --complex --adaptive; do sweep "$m" "$SWEEP_FLAG_MAX"; done

# ---------- BENCH ----------
section BENCH
run --bench 5 4 3 2 1; r=$(chk --bench 5 4 3 2 1)
[ "$r" = OK ] && row OK "sorts with --bench" "" || ko "sorts with --bench" "not sorted" OK "checker=$r" "$(repro --bench 5 4 3 2 1)"
if ! grep -q bench "$T/out" && grep -q '\[bench\]' "$T/err"; then row OK "ops on stdout, bench on stderr only" ""
else ko "ops on stdout, bench on stderr only" "wrong stream" "[bench] only on stderr" "stdout has bench: $(grep -c bench "$T/out"), stderr bench lines: $(grep -c '\[bench\]' "$T/err")" "$PS --bench 5 4 3 2 1"; fi
grep -Eq 'disorder: *[0-9]+\.[0-9]{2}%' "$T/err" && row OK "disorder shown (x.xx%)" "" || ko "disorder shown (x.xx%)" missing "disorder: NN.NN%" "$(head -c 150 "$T/err")" "$PS --bench 5 4 3 2 1"
grep -Eq 'strategy:.*O\(' "$T/err" && row OK "strategy name + complexity" "" || ko "strategy name + complexity" missing "strategy: Name / O(...)" "$(grep strategy "$T/err")" "$PS --bench 5 4 3 2 1"
tot=$(grep -oE 'total_ops: *[0-9]+' "$T/err" | grep -oE '[0-9]+')
[ -n "$tot" ] && [ "$tot" = "$OPS" ] && row OK "total_ops == stdout lines ($OPS)" "" || ko "total_ops == stdout lines" mismatch "$OPS" "total_ops='$tot'" "$PS --bench 5 4 3 2 1"
miss=""; sum=0
for k in sa sb ss pa pb ra rb rr rra rrb rrr; do
	v=$(grep -oE "(^|[ ])$k: *[0-9]+" "$T/err" | grep -oE '[0-9]+$' | head -1)
	[ -z "$v" ] && miss+="$k " || sum=$((sum + v))
done
[ -z "$miss" ] && row OK "all 11 op counters" "" || ko "all 11 op counters" "missing: $miss" "sa..rrr" "missing: $miss" "$PS --bench 5 4 3 2 1"
[ -z "$miss" ] && { [ "$sum" = "$OPS" ] && row OK "counters sum == total ops" "" || ko "counters sum == total ops" "sum=$sum" "$OPS" "sum=$sum" "$PS --bench 5 4 3 2 1"; }
run 5 4 3 2 1; [ ! -s "$T/err" ] && row OK "no bench output without flag" "" || ko "no bench output without flag" "stderr not empty" "empty stderr" "$(head -c 100 "$T/err")" "$PS 5 4 3 2 1"
run --bench 1 2 3 4 5; grep -Eq 'disorder: *0\.00%' "$T/err" && row OK "sorted -> disorder 0.00%" "" || ko "sorted -> disorder 0.00%" wrong "0.00%" "$(grep disorder "$T/err")" "$PS --bench 1 2 3 4 5"
run --bench 5 4 3 2 1; grep -Eq 'disorder: *100\.00%' "$T/err" && row OK "reverse -> disorder 100.00%" "" || ko "reverse -> disorder 100.00%" wrong "100.00%" "$(grep disorder "$T/err")" "$PS --bench 5 4 3 2 1"
run --simple 5 4 3 2 1 --bench; r=$(chk --simple 5 4 3 2 1 --bench)
if [ "$r" = OK ] && grep -qi simple "$T/err"; then row OK "--simple ... --bench (strategy shown)" ""
else ko "--simple ... --bench (strategy shown)" "bad" "sorted + 'Simple' in bench" "checker=$r | $(grep strategy "$T/err")" "$PS --simple 5 4 3 2 1 --bench"; fi
run --bench --medium 5 4 3 2 1; r=$(chk --bench --medium 5 4 3 2 1)
if [ "$r" = OK ] && grep -qi medium "$T/err"; then row OK "--bench --medium (strategy shown)" ""
else ko "--bench --medium (strategy shown)" "bad" "sorted + 'Medium' in bench" "checker=$r | $(grep strategy "$T/err")" "$PS --bench --medium 5 4 3 2 1"; fi

# ---------- MEMORY (valgrind) ----------
section MEMORY
vg_group() {
	local name=$1 line n=0 fails=0 first="" log=""
	while IFS= read -r line; do
		eval "set -- $line"; n=$((n + 1))
		valgrind --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --track-fds=yes --error-exitcode=42 -q "$PS" "$@" >/dev/null 2>"$T/vg" </dev/null
		if [ $? -eq 42 ] || grep -q "Open file descriptor" "$T/vg"; then
			fails=$((fails + 1)); [ -z "$first" ] && { first=$(repro "$@"); log=$(grep -vx 'Error' "$T/vg" | head -10); }
		fi
	done
	if ((fails == 0)); then row OK "$name" "${DIM}$n cases, no leaks / errors${RST}"
	else ko "$name" "$fails/$n cases bad" "no leaks, no invalid access, no open fds" "$log" "valgrind --leak-check=full $first"; fi
}
if command -v valgrind >/dev/null; then
	vg_group "leaks: valid inputs" <<EOF
1
2 1
3 2 1
1 3 2
5 4 3 2 1
2 3 4 1 6
"3 2 1"
$(gen seq 100 | tr '\n' ' ')
$(gen seq 500 | tr '\n' ' ')
EOF
	vg_group "leaks: already sorted" <<EOF
1 2 3
1 2 3 4 5
$(seq -s' ' 1 100)
EOF
	vg_group "leaks: every flag" <<EOF
--simple $(gen seq 20 | tr '\n' ' ')
--medium $(gen seq 20 | tr '\n' ' ')
--complex $(gen seq 20 | tr '\n' ' ')
--adaptive $(gen seq 20 | tr '\n' ' ')
--simple 5 4 3 2 1
--medium 5 4 3 2 1
--complex 5 4 3 2 1
--adaptive 5 4 3 2 1
EOF
	vg_group "leaks: --bench" <<EOF
--bench 5 4 3 2 1
--bench $(gen seq 50 | tr '\n' ' ')
--simple 5 4 3 2 1 --bench
--bench --medium $(gen seq 50 | tr '\n' ' ')
--bench --complex $(gen seq 50 | tr '\n' ' ')
EOF
	vg_group "leaks: error paths" <<EOF
abc
1 2 a
1 1
1 2 3 3
2147483648
-2147483649
--simple abc
--simple 1 1
--simple5 1 42
--simpl 1 42
--bogus 1 2
''
+
-
3a 1

EOF
else row SKIP "valgrind" "${DIM}not installed (sudo apt install valgrind)${RST}"; fi

# ---------- BONUS (checker) ----------
if ((BONUS)); then
	BCK=./checker
	section BONUS-BUILD
	make bonus >"$T/mkb" 2>&1
	if [ -x checker ]; then row OK "make bonus builds checker" ""; else ko "make bonus builds checker" "no binary" "./checker" "$(tail -5 "$T/mkb")" "make bonus"; finish; fi
	[ -x push_swap ] && row OK "push_swap still built after make bonus" "" || ko "push_swap still built after make bonus" "missing" "./push_swap" "no binary" "make bonus"
	grep -qi warning "$T/mkb" && ko "no compiler warnings (bonus)" warnings none "$(grep -i warning "$T/mkb" | head -3)" "make bonus" || row OK "no compiler warnings (bonus)" ""
	m1=$(stat -c %Y checker); sleep 1; make bonus >/dev/null 2>&1; m2=$(stat -c %Y checker)
	[ "$m1" = "$m2" ] && row OK "no relink on 2nd make bonus" "" || ko "no relink on 2nd make bonus" relinks "same binary" "binary rebuilt" "make bonus; make bonus"

	bk() { # name expected(OK|KO|Error|NONE) ops args...
		local name=$1 exp=$2 ops=$3 o e cmd good=0; shift 3
		printf '%b' "$ops" >"$T/bin"
		timeout 10 "$BCK" "$@" <"$T/bin" >"$T/bo" 2>"$T/be"; BRC=$?
		o=$(cat "$T/bo"); e=$(cat "$T/be"); cmd="printf '$ops' | $BCK $(printf '%q ' "$@")"
		case $exp in
			Error) [ -z "$o" ] && [ "$e" = Error ] && good=1;;
			NONE) [ -z "$o" ] && [ -z "$e" ] && good=1;;
			*) [ "$o" = "$exp" ] && [ -z "$e" ] && good=1;;
		esac
		((BRC >= 124)) && good=0
		if ((good)); then row OK "$name" "${DIM}$exp${RST}"
		else ko "$name" "wrong result" "$exp" "stdout='$o' stderr='$e' rc=$BRC" "$cmd"; fi
	}

	section BONUS-ERR
	bk "no args -> nothing" NONE ""
	bk "non numeric" Error "" abc
	bk "duplicate" Error "" 1 1
	bk "> INT_MAX" Error "" 2147483648
	bk "< INT_MIN" Error "" -2147483649
	bk "empty string arg" Error "" ""
	bk "invalid arg + valid ops" Error "sa\n" 1 a
	bk "unknown instruction" Error "xx\n" 3 2 1
	bk "partial instruction 'rrx'" Error "rrx\n" 3 2 1
	bk "uppercase instruction" Error "SA\n" 2 1 3
	bk "instruction with trailing space" Error "sa \n" 2 1 3

	section BONUS-LOGIC
	bk "empty stdin, sorted" OK "" 1 2 3
	bk "empty stdin, unsorted" KO "" 3 1 2
	bk "single number" OK "" 42
	bk "B not empty at end" KO "pb\n" 1 2 3
	bk "pa on empty B ignored" OK "pa\n" 1 2 3
	bk "pb then pa" OK "pb\npa\n" 1 2 3
	bk "sa" OK "sa\n" 2 1
	bk "sb" OK "pb\npb\nsb\npa\npa\n" 2 1
	bk "ss" OK "ss\n" 2 1
	bk "ra" OK "ra\n" 3 1 2
	bk "rb" OK "pb\npb\nrb\npa\npa\n" 2 1
	bk "rr" OK "rr\n" 3 1 2
	bk "rra" OK "rra\n" 2 3 1
	bk "rrb" OK "pb\npb\nrrb\npa\npa\n" 2 1
	bk "rrr" OK "rrr\n" 2 3 1
	bk "valid ops but not sorted" KO "sa\n" 1 2 3
	bk "negatives" OK "ra\n" 0 -1
	bk "INT_MIN / INT_MAX" OK "sa\n" 2147483647 -2147483648
	bk "quoted single arg" OK "sa\n" "2 1 3"

	section BONUS-CMP
	cmp_checker() { # label N runs
		local label=$1 N=$2 runs=$3 i v arr o1 o2 bad="" f="$FAILDIR/bonus_$2.txt"
		for ((i = 0; i < runs; i++)); do
			mapfile -t arr < <(gen seq "$N")
			run "${arr[@]}"
			for v in full dropped junk; do
				case $v in
					full) cp "$T/out" "$T/bin";;
					dropped) tail -n +2 "$T/out" >"$T/bin";;
					junk) { cat "$T/out"; echo xx; } >"$T/bin";;
				esac
				o1=$(timeout 10 "$BCK" "${arr[@]}" <"$T/bin" 2>&1); o2=$("$CK" "${arr[@]}" <"$T/bin" 2>&1)
				if [ "$o1" != "$o2" ] || { [ $v = full ] && [ "$o1" != OK ]; }; then
					bad="variant=$v mine='$o1' checker_linux='$o2'"
					printf '%s\n' "${arr[@]}" >"$f"; cp "$T/bin" "$FAILDIR/bonus_${N}_ops.txt"; break 2
				fi
			done
		done
		if [ -z "$bad" ]; then row OK "$label" "${DIM}$runs inputs x 3 variants match${RST}"
		else ko "$label" "differs from checker_linux" "OK on real ops, same output as checker_linux" "$bad" "$BCK \$(cat $f) < $FAILDIR/bonus_${N}_ops.txt"; fi
	}
	cmp_checker "5 numbers vs checker_linux" 5 20
	cmp_checker "50 numbers vs checker_linux" 50 10
	cmp_checker "100 numbers vs checker_linux" 100 10
	cmp_checker "500 numbers vs checker_linux" 500 3

	section BONUS-MEM
	vgb() { # name ; stdin lines: ops;;args  (ops uses \n escapes)
		local name=$1 line ops args n=0 fails=0 first="" log=""
		while IFS= read -r line; do
			ops=${line%%;;*}; args=${line#*;;}; n=$((n + 1))
			printf '%b' "$ops" >"$T/bin"; eval "set -- $args"
			valgrind --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --track-fds=yes --error-exitcode=42 -q "$BCK" "$@" >/dev/null 2>"$T/vg" <"$T/bin"
			if [ $? -eq 42 ] || grep -q "Open file descriptor" "$T/vg"; then
				fails=$((fails + 1)); [ -z "$first" ] && { first="printf '$ops' | valgrind --leak-check=full $BCK $args"; log=$(grep -vx 'Error' "$T/vg" | head -10); }
			fi
		done
		if ((fails == 0)); then row OK "$name" "${DIM}$n cases, no leaks / errors${RST}"
		else ko "$name" "$fails/$n cases bad" "no leaks, no invalid access, no open fds" "$log" "$first"; fi
	}
	if command -v valgrind >/dev/null; then
		vgb "checker leaks: OK / KO" <<EOF
;;1 2 3
;;3 1 2
sa\n;;2 1 3
pb\npa\n;;1 2 3
pb\n;;1 2 3
ra\nrra\nrr\nrrr\nss\n;;5 4 3 2 1
;;$(gen seq 100 | tr '\n' ' ')
;;$(gen seq 500 | tr '\n' ' ')
EOF
		vgb "checker leaks: error paths" <<EOF
;;abc
;;1 1
;;2147483648
;;''
;;1 a
xx\n;;3 2 1
SA\n;;2 1 3
sa \n;;2 1 3
rrx\n;;3 2 1
sa\n;;
EOF
	else row SKIP "valgrind (bonus)" "${DIM}not installed${RST}"; fi
fi

finish

