# sf-plugin-use-example

A small Salesforce DX project for comparing `sf code-analyzer` from the
Salesforce CLI with the Go port of Code Analyzer that runs as a plugin of the
force CLI (`force --sf code-analyzer`, from
[code-analyzer-plugin](https://github.com/ForceCLI/code-analyzer-plugin)).

The source in `force-app` produces violations for the regex, retire-js, flow,
sfge, uibundle, eslint and pmd engines, and for two custom PMD rules for
dates in Apex (see [Custom Rules For Dates](#custom-rules-for-dates)):

| Engine | Files | What it finds |
|---|---|---|
| regex | `classes/AccountController.cls`, `classes/LegacyHelper.cls`, the `-meta.xml` files | Trailing whitespace, mixed indentation, a term with implicit bias, `Limits.getHeapSize()` in a loop, API versions 59.0 or older |
| retire-js | `staticresources/jquery.js` | jQuery 1.8.1, which has known vulnerabilities |
| flow | `flows/*.flow-meta.xml` | User data passed to database elements with and without sharing, missing fault handlers, and the other Flow Scanner rules |
| sfge | `classes/*.cls` | CRUD/FLS violations, a class without sharing, SOQL and DML in a loop, `Schema.getGlobalDescribe()` in a loop, a bind variable without a null check, an abstract class without an implementation |
| uibundle | `uiBundles/sampleBundle` | A UI bundle with a missing source map, a broken source map, invalid VLQ mappings, absolute source paths and unmapped code |
| eslint | `lwc/eslintExamples/eslintExamples.js` | Each of the 11 ESLint rules the port implements: `no-compare-neg-zero`, `no-debugger`, `no-dupe-else-if`, `no-dupe-keys`, `no-empty`, `no-lonely-if`, `no-undef`, `use-isnan`, `@lwc/lwc/no-api-reassignments`, `@lwc/lwc/no-document-query`, `@lwc/lwc/no-inner-html` |
| eslint | `lwc/formatUtils/formatUtils.ts`, `lwc/tsconfig.json` | ESLint rules on TypeScript, including `@typescript-eslint/no-floating-promises`, which needs type information |
| eslint | `aura/pmdExamples/pmdExamplesController.js`, `staticresources/legacyWidget.js` | ESLint rules on an Aura controller, and the parsing error Babel gives for a `with` statement |
| pmd | `classes/AccountSearchController.cls`, `classes/AccountSearchControllerTest.cls` | SOQL injection, an insecure endpoint, a static initialization vector, a hard-coded Id, a class without sharing, an empty catch block, and a test class with `SeeAllData=true`, no assertions and no `System.runAs` |
| pmd | `aura/pmdExamples`, `staticresources/legacyWidget.js` | PMD's JavaScript rules (a console statement, global variables, a `for-in` variable without a declaration, `parseInt` without a radix, inconsistent returns, an `if` without braces, a `with` statement) and unescaped HTML in Aura |
| pmd | `lwc/eslintExamples/eslintExamples.html` | An inline style and an image without `alt` |
| pmd | `pages/AccountSearch.page` | An unescaped expression and an action method that runs on page load (Visualforce) |
| pmd | `remoteSiteSettings`, `connectedApps`, `messageChannels`, `objects/Account/webLinks` | PMD's metadata rules: an HTTP remote site with protocol security disabled, a connected app with an HTTP callback and full scope, an exposed message channel, an XML declaration without an encoding, and a JavaScript button |
| pmd | `classes/RenewalSchedule.cls`, with the rules of `rulesets/apex-dates.xml` | Date formats with `Y`, the week year, and calls to `addMonths` and `addDays` whose results are not used |

The flows come from the test data of code-analyzer-core's Flow engine, and
the UI bundle from the test data of the plugin's uibundle engine.

## Setup

Code Analyzer 5.16.0 for sf:

```
sf plugins install @salesforce/plugin-code-analyzer@5.16.0
```

The Go port for force, from a release or from a local build:

```
force --sf plugins install code-analyzer
# or
(cd ~/git/code-analyzer-plugin && go build -o code-analyzer .)
force --sf plugins link ~/git/code-analyzer-plugin/code-analyzer
```

The sfge and PMD engines of sf need Java 11 or later. The sfge engine of the
port needs an `aer` whose `aer deduce` provides the code occurrence facts, on
the path or set with `engines.sfge.aer_command` in a `code-analyzer.yml`.

## Running

```
sf code-analyzer run --workspace force-app -r regex -r retire-js -r flow -r sfge -r uibundle -r eslint -r pmd
force --sf code-analyzer run --workspace force-app -r regex -r retire-js -r flow -r sfge -r uibundle -r eslint -r pmd
```

Both read `code-analyzer.yml` from the folder they run in. It adds the custom
rules to the pmd engine, so `-r pmd` selects them too.

`compare.sh` runs `rules`, `config` and `run` (table, detail, a severity
threshold, and JSON, CSV and SARIF files) with both and prints the
differences:

```
./compare.sh                    # the engines both implementations have, the port's ESLint rules, and the custom date rules
./compare.sh regex flow         # other selectors
./compare.sh eslint pmd         # every ESLint and PMD rule
SF="sf" FORCE="force --sf" ./compare.sh
```

The default selectors name the 11 ESLint rules of the port one by one,
because `eslint` alone selects every ESLint rule, including the ones only sf
runs. `pmd:ApexDates` selects the two custom date rules.

Outputs are kept in `results/sf` and `results/force`. Before comparing, the
script removes the log file paths, the progress lines of the spinners and the
update notice of sf, and in the JSON results file the `versions` field and
`runDir`.

Use `--workspace force-app` (as the script does) so that the `results` folder
is not analyzed.

## Custom Rules For Dates

`code-analyzer.yml` adds two rules for Apex to the pmd engine. They are XPath
rules in `rulesets/apex-dates.xml`: sf evaluates them in PMD, and the port
evaluates them without Java.

| Rule | Reports |
|---|---|
| `WeekYearInDateFormat` | A date format with the letter `Y` that is passed to `format` or `formatGmt` of a Datetime. `Y` is the week year, the year of the week that the date is in. Java's `SimpleDateFormat`, whose formats these methods take, formats 2024-12-31 with `YYYY-MM-dd` as `2025-12-31`, and with `yyyy-MM-dd` as `2024-12-31`. |
| `UnusedDateMethodResult` | A call to `addDays`, `addMonths`, `addYears`, `addHours`, `addMinutes`, `addSeconds`, `addMilliseconds`, `toStartOfMonth` or `toStartOfWeek` whose result is not used. Date, Datetime and Time values cannot be changed: these methods return a new value, and the value they are called on stays as it was. |

Code Analyzer gives custom PMD rules the tags `Recommended`, `Custom`, the
language (`Apex`) and the name of the ruleset without spaces (`ApexDates`),
so a run without `-r` includes both rules. The highest PMD priority gives the
severity High; the `rules` section of `code-analyzer.yml` raises both rules to
Critical, so `--severity-threshold 1` makes a run with one of these
violations exit with status 1.

```
sf code-analyzer run --workspace force-app -r pmd:ApexDates
force --sf code-analyzer run --workspace force-app -r pmd:ApexDates
```

Both report five violations in `classes/RenewalSchedule.cls`:

| Line | Rule | Code |
|---|---|---|
| 4 | `WeekYearInDateFormat` | `INVOICE_DATE = 'dd/MM/YYYY'`, which line 17 passes to `formatGmt` |
| 13 | `WeekYearInDateFormat` | `renewsAt.format('YYYY-MM-dd')` |
| 33 | `UnusedDateMethodResult` | `start.addMonths(12);` |
| 39 | `UnusedDateMethodResult` | `opp.CloseDate.addDays(30);` |
| 46 | `UnusedDateMethodResult` | `day.addDays(1)` as the update of a `for` loop |

The class also has code that the rules do not report: a format with `y`, a
`Y` in single quotes (`'FY'yy`), and calls whose results are assigned or
returned.

`WeekYearInDateFormat` reports every `Y` outside single quotes, including a
week year that is used with a week number (`YYYY-'W'ww`). End such a line
with `// NOPMD`, as line 8 of the class does; PMD then reports nothing for
that line.

PMD's Apex tree has no data types, so the rules select calls by name:

- `WeekYearInDateFormat` checks the first argument of each call to a method
  named `format` or `formatGmt`, except `String.format` and calls without a
  receiver or on `this` or `super`. It checks the argument when it is a
  string literal, and when it is a variable or field, the string literals
  that the same file assigns to that name. A literal is reported when,
  outside single quotes, it has a `Y` and no letter other than the pattern
  letters of `SimpleDateFormat`. `'Yes'` is therefore not reported, and
  `'YES'` passed to a `format` method of another class is. Formats that are
  concatenated, returned by a method or defined in another class are not
  checked.
- `UnusedDateMethodResult` reports the nine methods when they are called with
  the number of arguments that Date, Datetime and Time take (one for the
  `add` methods, none for `toStartOfMonth` and `toStartOfWeek`) and the call
  is a statement or the initialization or update of a `for` loop. It does not
  report calls without a receiver or on `this` or `super`, and calls on a
  variable, parameter or field that the same file declares with another type
  only. A method of another class with one of these names is reported when
  the file does not declare its receiver, for example an inherited field.

`check-date-rules.sh` runs the two rules on `force-app` and compares the
rule, severity, file and line of each violation with
`rulesets/apex-dates.expected`:

```
./check-date-rules.sh                 # with force --sf
ANALYZER=sf ./check-date-rules.sh     # with sf, in PMD
```

`code-analyzer ast-dump --file <file>` prints the tree that the XPath
expressions select from.

## Expected Differences

- `config` describes the engine settings of the port: `python_command` is
  accepted and unused by the flow engine, `java_command` is accepted and
  unused by the pmd engine, and the sfge engine has `aer_command` in place of
  its Java settings.
- `rules` lists no ApexNullPointerException rule for sfge; the port does not
  provide it.
- The sfge rules are evaluated with `aer deduce` and approximate Salesforce
  Graph Engine. See `engines/sfge/README.md` in code-analyzer-plugin.
- The port's ESLint engine lists every ESLint rule but runs only the 11 named
  above. With other ESLint rules selected it reports none of their
  violations and logs a warning with the number of rules it did not run. It
  has none of the rules that need TypeScript type information, such as
  `@typescript-eslint/no-floating-promises`.
- Parsing errors of the ESLint engine follow the wording of the port's
  parser, not Babel's or TypeScript's: for `staticresources/legacyWidget.js`
  sf logs `'with' in strict mode. (2:4)`.
- The pmd engine of the port lists the rules sf lists and does not reproduce
  some bugs of PMD (see `engines/pmd/PORT_NOTES.md` in code-analyzer-plugin).
  With `./compare.sh eslint pmd`, sf reports 167 violations and the port 169.
  The messages of AvoidHardcodingId, AvoidWithStatement, ConsistentReturn and
  ScopeForInVariable have apostrophes that sf leaves out, ScopeForInVariable
  names the loop variable `key` where sf prints `null`, and the port reports
  two NoElseReturn violations in `lwc/eslintExamples/eslintExamples.js` that
  sf does not. The two custom date rules give the same violations in both.
- The flow engine of sf reports violations in an order that changes from run
  to run (Flow Scanner stores its results in Python sets). The table, the
  detail view and the results files of sf therefore list flow violations
  with the same severity, file and line in a different order each time. The
  port reports them in a fixed order. The "Violations, ignoring order"
  section of `compare.sh` compares the violations without their order.
