#!/usr/bin/env bash
# Checks the two rules of rulesets/apex-dates.xml: runs them on force-app and
# compares the rule, severity, file and line of each violation with
# rulesets/apex-dates.expected.  The expected violations are all in
# classes/RenewalSchedule.cls, which also has code the rules must not report.
#
# Usage: ./check-date-rules.sh
#
# Set ANALYZER to choose the command.  The default is "force --sf"; with
# ANALYZER=sf the rules run in PMD.

set -u

cd "$(dirname "$0")"

ANALYZER=${ANALYZER:-force --sf}

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

# shellcheck disable=SC2086
if ! $ANALYZER code-analyzer run --workspace force-app -r pmd:ApexDates \
	--output-file "$out/run.json" >"$out/run.out" 2>"$out/run.err"; then
	cat "$out/run.out" "$out/run.err"
	echo "$ANALYZER code-analyzer run failed" >&2
	exit 1
fi

if jq -r '.violations[]
	| .locations[.primaryLocationIndex] as $l
	| "\(.rule) \(.severity) \($l.file):\($l.startLine)"' "$out/run.json" | LC_ALL=C sort |
	diff -u --label expected --label reported rulesets/apex-dates.expected -; then
	echo "The date rules report the $(wc -l <rulesets/apex-dates.expected) expected violations."
else
	exit 1
fi
