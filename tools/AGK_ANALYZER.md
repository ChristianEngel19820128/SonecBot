# AGK Static Code Analyzer

A local, read-only static source inventory for AppGameKit Tier 1. This is a preview intended for developer validation, not a compiler or runtime profiler.

## Quick start (XAMPP)

Requires PHP 7.4 or newer. Copy the single file `ref_audit.php` next to your source folder:

```text
htdocs/
  ref_audit.php
  source/
    main.agc
    player.agc
    ...
```

Open `http://localhost/ref_audit.php`. The default is `source/main.agc`. If `source` has exactly one immediate project subfolder containing `main.agc`, it is selected automatically. For multiple projects, enter the precise relative directory, such as `source/MyGame`, and select **Scan project**. A leading slash in the input is interpreted as relative to the local base, not an absolute OS path. In this repository the checked-in tools/ location also works with source/sonec/main.agc. The heading shows the selected relative folder. The optional detected literal window title and AGK project filenames are displayed separately.

Alternatively, from the directory containing the PHP file:

```sh
php ref_audit.php
php ref_audit.php --source=source/MyGame --json
php -S 127.0.0.1:8088
```

With the built-in server, open `http://127.0.0.1:8088/ref_audit.php`. HTTP is restricted to loopback addresses. The analyzer follows AGC includes/inserts under the selected source directory, never modifies files and has no external dependencies. Do not expose a project checkout through a public web server.

## What the report means

- REF/value counts cover recognized UDT and array input parameters; scalar value parameters are not included. Intentional local copies are valid.
- Type depth counts the outer UDT as level 1 and follows nested member types, including array elements.
- The array inventory counts declaration sites (including DIM), not accesses or actual allocated elements. Initial AGK array bounds are inclusive: [40,32] means 41 x 33 elements. Empty brackets and -1 denote an initially empty dimension. Unsupported expressions are unknown. Safe integer arithmetic supports +, -, *, parentheses and named constants only; no source evaluation.
- Memory is nominal numeric payload, assuming 4 bytes per integer or float. Known initial global payload is a subtotal of recognized top-level or explicitly global declarations, not process memory. Unknown fields/bounds and unsupported declarations are identified. Local declarations are not summed as simultaneously live RAM. String contents, padding, array metadata/capacity, engine allocations, images, sounds, GPU, WASM and browser memory are excluded. The calculator multiplies the known payload of a selected type by a scenario element count.
- Function calls are lexical occurrences, not runtime call frequency. Return inference is limited to directly typed variables, simple member paths and known direct function returns; unresolved return expressions remain visible. A function without a recognized direct call is not necessarily unused.
- The HTML5 review flags syntactic candidates for inspection, not confirmed bugs. Measure hot paths, object counts and frame-time tails before changing behavior. Broadphase, cache invariants, compact records, time-based lifecycle, stable array ordering, shared sprites and gated diagnostics are suggestions, not universal speed guarantees.
- Includes are followed once for the inventory; the graph retains recognized edges. The parser is line-oriented and not a complete AGK grammar. Missing/out-of-root includes, unsupported function/member syntax or cyclic types are reported. Preprocessor alternatives, indirect calls and complex expressions are not semantically resolved.

Official AGK array reference: https://appgamekit.com/documentation/guides/arrays_005.htm

## Validation status

PHP 8.4 syntax and 34 assertions across two synthetic projects passed, plus three path-rejection checks. PHP HTTP JSON response and seven browser HTML/JS checks passed; the generated HTML was inspected in Chromium. SonecBot developer validation passed 10/10 on d9ec480 (2026-12-01), including the full inventory, memory calculator and JSON output. Validation on other real AGK projects remains pending community feedback. PHP 7.4 compatibility is intended, not separately executed. No measured RAM or performance improvements are claimed by the analyzer.

The developer plans to share the repository link and an example PDF with the community for feedback. No license change is implied.

## Open community feedback (separate tool workstream)

Collected 2026-12-02. Proposed backlog only; analyzer implementation remains paused pending more feedback. First external report represents a small procedural project, unlike SonecBot.

- [ ] PHP9 (high): Verify AGK comment syntax, including backtick and REMSTART/REMEND; avoid commented-code findings, preserve line numbers, add regression fixtures.
- [ ] PHP10 (high): Explain each metric, its relevance, whether action is warranted, practical next steps and limitations, with AGK examples. Users reported uncertainty about incomplete globals and how to use results.
- [ ] PHP11 (high): Project-specific summary; distinguish information, optional optimization and potential correctness issues. Support procedural and modular projects; no arbitrary quality scores or unmeasured speed claims.
- [ ] PHP12 (high): Rename incomplete globals to incomplete memory estimates; show variable, file, line, known bytes and reason (e.g. strings, unresolved bounds/types, arithmetic limits). Separate unrecognized declarations; nominal payload is not actual RAM.
- [ ] PHP13 (medium): Investigate implicit variables and declaration coverage; distinguish inferred symbols from recognized declarations; avoid double counting or unsupported RAM claims.
- [ ] PHP14 (medium): Differentiate main game loop from inner loops, startup vs repeated work where identifiable; review duplicate timer/math queries and invariants without assuming measured bottlenecks.
- [ ] PHP15 (medium): Review forward array removal, index adjustments and inclusive Length vs Length-1; flag candidates, not proven bugs, unless context warrants. No auto-edits.
- [ ] PHP16 (low): Optional print-friendly summary/detail layout, contrast, widths and page breaks. Existing compact browser print is usable; external print settings also matter.

Future validation: retain PHP1–PHP8 accepted behavior; test new rules with synthetic fixtures, SonecBot and an independent procedural project if source/permission available. Keep local read-only analysis and explicit heuristic limitations. Further feedback may change scope/priorities. No implementation authorized by this backlog.
