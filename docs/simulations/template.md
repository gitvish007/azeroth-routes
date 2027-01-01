# [Scenario name]

## Question

Describe the symptom, the expected behavior and how to recognize a failure. Name the baseline tag or commit and the client or server assumptions. Link the existing GitHub issue if this reproduces an in-game bug on a stable release.

## Reproduce

Link the [addon test](../../tests/README.md) under `tests/addon/` and its inputs. List prerequisites, exact commands from the repository root, and any seed, route, offsets, event order or settings that affect the result.

## Results

| Case and input | Expected | Baseline | After change |
| --- | --- | --- | --- |
| [Smallest failing case] | | | |
| [Control that should still pass] | | | |

Give units, sample counts and excluded cases. Separate simulated results from in-game observations. When relevant, compare retained memory at the same benchmark stage and record the ZIP size change in bytes.

## Decision and remaining checks

Explain the change or why none was needed. Link the regression check and record the build result. Identify any uncertainties and the shortest in-game check that could resolve them.
