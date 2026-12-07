#!/usr/bin/env bash
# Runs the same code-analyzer commands with the Salesforce CLI and with the
# force CLI in sf-compatible mode, and shows the differences between their
# outputs.
#
# Usage: ./compare.sh [rule selector...]
#
# The default selectors name the engines that both implementations have, the
# ESLint rules that the port implements ("eslint" alone would also select the
# ESLint rules that only sf has), the custom PMD rules of
# rulesets/apex-dates.xml, and the PMD rules of rulesets/sca-extra, selected
# by the names of their rulesets.  The regex rules of sca-extra are selected
# by "regex".  Set SF and FORCE to choose the commands, e.g.
# FORCE="./force --sf".

set -u

cd "$(dirname "$0")"

SF=${SF:-sf}
FORCE=${FORCE:-force --sf}

if [ $# -gt 0 ]; then
	selectors=("$@")
else
	selectors=(regex retire-js flow sfge uibundle
		no-compare-neg-zero no-debugger no-dupe-else-if no-dupe-keys no-empty
		no-lonely-if no-undef use-isnan @lwc/lwc/no-api-reassignments
		@lwc/lwc/no-document-query @lwc/lwc/no-inner-html
		pmd:ApexDates pmd:ApexBestPracticesRules pmd:ApexCodeStyleRules
		pmd:ApexDesignRules pmd:ApexDocumentationRules)
fi
# Only the project source is analyzed, so that the results folder is not.
selector_flags=(--workspace force-app)
for selector in "${selectors[@]}"; do
	selector_flags+=(-r "$selector")
done

out=results
rm -rf "$out"
mkdir -p "$out/sf" "$out/force"

# Removes the parts of the terminal output that differ from run to run: the
# log file path, elapsed times and the progress lines of the spinners.
# Without a terminal, the spinners print each status without a line break,
# so everything from "Selecting rules..." or "Executing rules..." to the
# final "done." is removed.  The update notice of sf is removed too.
normalize() {
	perl -0777 -pe '
		s/(Selecting|Executing) rules\.\.\..*?\1 rules\.\.\. done\.[^\n]*\n//gs;
		s#/\S*sfca-[0-9_]+\.log#<LOG_FILE>#g;
		s/^.*update available from.*\n//mg;
	'
}

# Removes the fields of the JSON results file that hold versions and paths
# specific to one run.
normalize_json() {
	jq --sort-keys 'del(.versions) | .runDir = "<RUN_DIR>"' "$1"
}

# Runs one command with both implementations.  @OUT@ in an argument is
# replaced by the output folder of the implementation.
run_both() {
	local name=$1
	shift
	echo "== $name: $*"
	local impl command
	for impl in sf force; do
		if [ "$impl" = sf ]; then command=$SF; else command=$FORCE; fi
		local args=("${@//@OUT@/$out/$impl}")
		# shellcheck disable=SC2086
		$command "${args[@]}" >"$out/$impl/$name.out" 2>"$out/$impl/$name.err"
		echo $? >"$out/$impl/$name.status"
		for stream in out err; do
			normalize <"$out/$impl/$name.$stream" >"$out/$impl/$name.$stream.normalized"
		done
	done
	local same=yes
	for file in out.normalized err.normalized status; do
		if ! diff -u --label "sf $name.$file" --label "force $name.$file" \
			"$out/sf/$name.$file" "$out/force/$name.$file"; then
			same=no
		fi
	done
	echo "-- $name: same=$same"
	echo
}

export NO_COLOR=1
export SF_DISABLE_TELEMETRY=true
export SF_HIDE_RELEASE_NOTES=true
export SF_AUTOUPDATE_DISABLE=true

run_both rules code-analyzer rules "${selector_flags[@]}"
run_both rules-detail code-analyzer rules "${selector_flags[@]}" --view detail
run_both config code-analyzer config "${selector_flags[@]}"
run_both run-table code-analyzer run "${selector_flags[@]}"
run_both run-detail code-analyzer run "${selector_flags[@]}" --view detail
run_both run-threshold code-analyzer run "${selector_flags[@]}" --severity-threshold 3
run_both run-files code-analyzer run "${selector_flags[@]}" \
	--output-file @OUT@/run.json --output-file @OUT@/run.csv --output-file @OUT@/run.sarif

# The flow engine of sf reports violations in an order that changes from run
# to run, so the violations are also compared as a sorted list: engine, rule,
# file, line, column and message.
violation_list() {
	jq -r '.violations[]
		| .locations[.primaryLocationIndex] as $l
		| "\(.engine):\(.rule) \($l.file):\($l.startLine):\($l.startColumn) \(.message)"' "$1" | LC_ALL=C sort
}

echo "== Violations, ignoring order"
if [ -f "$out/sf/run.json" ] && [ -f "$out/force/run.json" ]; then
	violation_list "$out/sf/run.json" >"$out/sf/violations.txt"
	violation_list "$out/force/run.json" >"$out/force/violations.txt"
	diff -u --label "sf violations" --label "force violations" \
		"$out/sf/violations.txt" "$out/force/violations.txt" &&
		echo "-- violations: same=yes ($(wc -l <"$out/sf/violations.txt") violations)"
fi
echo

echo "== JSON results file"
if [ -f "$out/sf/run.json" ] && [ -f "$out/force/run.json" ]; then
	diff -u --label "sf run.json" --label "force run.json" \
		<(normalize_json "$out/sf/run.json") <(normalize_json "$out/force/run.json") &&
		echo "-- run.json: same=yes"
else
	echo "-- run.json: missing (see $out/*/run-files.err)"
fi
echo
echo "== CSV results file"
if [ -f "$out/sf/run.csv" ] && [ -f "$out/force/run.csv" ]; then
	diff -u --label "sf run.csv" --label "force run.csv" "$out/sf/run.csv" "$out/force/run.csv" &&
		echo "-- run.csv: same=yes"
fi

echo
echo "Outputs are in $out/sf and $out/force."
