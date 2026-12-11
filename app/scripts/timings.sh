#!/bin/sh
# Summarises voxxloop's step timings from the unified log against the targets in
# SPEC.md section 9. Only timings are read: the log holds no transcript text.
#
#   scripts/timings.sh        the last hour
#   scripts/timings.sh 30m    any `log show --last` value
set -eu
since="${1:-1h}"

/usr/bin/log show --predicate 'subsystem == "de.baseloop.voxxloop"' --info --last "$since" --style compact |
    sed -nE 's/.*\] ([a-z -]+): ([0-9]+) ms$/\1	\2/p' |
    sort -t '	' -k1,1 -k2,2n |
    awk -F '	' '
        BEGIN {
            target["key to recording"] = 100
            target["context capture"] = 50
            target["transcription"] = 700
            target["cleanup first token"] = 500
            target["cleanup complete"] = 1200
            printf "%-22s %6s %8s %8s %8s %8s\n", "step", "count", "median", "p90", "max", "target"
        }
        function report(   median, p90, goal) {
            if (n == 0) return
            median = v[int((n + 1) / 2)]
            p90 = v[int(n * 0.9 + 0.999)]
            goal = (step in target) ? target[step] " ms" : "-"
            printf "%-22s %6d %6d ms %5d ms %5d ms %8s%s\n", step, n, median, p90, v[n], goal, \
                (step in target && median > target[step]) ? "  over" : ""
        }
        $1 != step { report(); step = $1; n = 0 }
        { v[++n] = $2 }
        END {
            report()
            if (NR == 0) print "No timings in this period. Dictate a few times, then run this again."
        }'
echo
echo "transcription: the target is for 10 s of speech with the model warm."
echo "cleanup complete: the target is for about 50 words."
