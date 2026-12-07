#!/usr/bin/env bash
# Runs the rules of rulesets/sca-extra and the four regex rules of sca-extra
# with the Salesforce CLI and with the force CLI on the test fixtures of
# sca-extra (tests/fixtures), and shows the differences between the
# violations they report and between the files that PMD could not parse.
#
# Usage: ./compare-sca-extra-fixtures.sh [sca-extra checkout]
#
# Without an argument, the script clones https://github.com/starch-uk/sca-extra
# at the commit that rulesets/sca-extra was copied from.  Set SF and FORCE to
# choose the commands, as for compare.sh.

set -u

checkout=
if [ $# -gt 0 ]; then
	checkout=$(realpath "$1") || exit 1
fi

cd "$(dirname "$0")"

SF=${SF:-sf}
FORCE=${FORCE:-force --sf}
COMMIT=e457516f605fe669608af55d1f00fa2ed7aa09fe

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ -z "$checkout" ]; then
	checkout=$work/sca-extra
	git init -q "$checkout" &&
		git -C "$checkout" fetch -q --depth 1 https://github.com/starch-uk/sca-extra "$COMMIT" &&
		git -C "$checkout" checkout -q FETCH_HEAD || exit 1
fi
if [ ! -d "$checkout/tests/fixtures" ]; then
	echo "$checkout/tests/fixtures does not exist" >&2
	exit 1
fi

# The analyzers run in a folder with the project's configuration and
# rulesets, so that the file paths of the results start with fixtures/.
project=$work/project
mkdir -p "$project"
cp -r code-analyzer.yml rulesets "$project"
cp -r "$checkout/tests/fixtures" "$project/fixtures"

out=results/sca-extra-fixtures
rm -rf "$out"
mkdir -p "$out/sf" "$out/force"

selector_flags=(--workspace fixtures
	-r pmd:ApexBestPracticesRules -r pmd:ApexCodeStyleRules
	-r pmd:ApexDesignRules -r pmd:ApexDocumentationRules
	-r regex:NoConsecutiveBlankLines -r regex:ProhibitSuppressWarnings
	-r regex:NoLongLines -r regex:ProhibitPrettierIgnore)

export NO_COLOR=1
export SF_DISABLE_TELEMETRY=true
export SF_HIDE_RELEASE_NOTES=true
export SF_AUTOUPDATE_DISABLE=true

for impl in sf force; do
	if [ "$impl" = sf ]; then command=$SF; else command=$FORCE; fi
	dir=$PWD/$out/$impl
	# shellcheck disable=SC2086
	(cd "$project" && $command code-analyzer run "${selector_flags[@]}" \
		--output-file "$dir/run.json" >"$dir/run.out" 2>"$dir/run.err")
	if [ ! -f "$dir/run.json" ]; then
		cat "$dir/run.out" "$dir/run.err"
		echo "$command code-analyzer run failed" >&2
		exit 1
	fi

	jq -r '.violations[]
		| .locations[.primaryLocationIndex] as $l
		| "\(.engine):\(.rule) \(.severity) \($l.file):\($l.startLine):\($l.startColumn) \(.message)"' \
		"$dir/run.json" | LC_ALL=C sort >"$dir/violations.txt"

	# The log file lists each file that PMD could not parse, followed by
	# the syntax errors, indented.
	log=$(grep -ho '/\S*sfca-[0-9_]*\.log' "$dir/run.out" "$dir/run.err" | head -1)
	if [ -n "$log" ] && [ -f "$log" ]; then
		cp "$log" "$dir/run.log"
		perl -ne '
			if (/processing error for file .*\/(fixtures\/[^\x27]+)\x27/) { $file = $1; next }
			if (defined $file && /^\s+Syntax error at (.*)/) { print "$file $1\n"; next }
			undef $file unless /^\s/;
		' "$dir/run.log" | LC_ALL=C sort >"$dir/parse-errors.txt"
		cut -d' ' -f1 "$dir/parse-errors.txt" | uniq >"$dir/parse-error-files.txt"
	else
		echo "No log file found for $impl" >&2
		: >"$dir/parse-errors.txt"
		: >"$dir/parse-error-files.txt"
	fi
done

status=0

echo "== Violations, ignoring order"
if diff -u --label "sf violations" --label "force violations" \
	"$out/sf/violations.txt" "$out/force/violations.txt"; then
	echo "-- violations: same=yes ($(wc -l <"$out/sf/violations.txt") violations)"
else
	echo "-- violations: same=no (sf $(wc -l <"$out/sf/violations.txt"), force $(wc -l <"$out/force/violations.txt"))"
	status=1
fi
echo

echo "== Files that PMD could not parse"
if diff -u --label "sf files" --label "force files" \
	"$out/sf/parse-error-files.txt" "$out/force/parse-error-files.txt"; then
	echo "-- files: same=yes ($(wc -l <"$out/sf/parse-error-files.txt") files)"
else
	echo "-- files: same=no"
	status=1
fi
echo

echo "== Syntax errors"
if diff -u --label "sf syntax errors" --label "force syntax errors" \
	"$out/sf/parse-errors.txt" "$out/force/parse-errors.txt" >"$out/parse-errors.diff"; then
	echo "-- syntax errors: same=yes"
else
	echo "-- syntax errors: same=no (see $out/parse-errors.diff)"
fi

echo
echo "Outputs are in $out/sf and $out/force."
exit $status
