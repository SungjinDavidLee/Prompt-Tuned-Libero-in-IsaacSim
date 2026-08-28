# S0–S10 Stage Benchmark Evaluation

> This report classifies existing episode results offline. It does not move the robot or modify the server, USD, or physics state.

## Scoring Rules

- `S0`: Initial scene, sensor, and calibration validity; reported separately from the policy level average.
- `S1`–`S10`: `stage_level` is the last consecutively passed stage.
- S1 failure → level 0; S1 pass → level 1; all stages pass → level 10.
- `unknown` means that the evidence is insufficient; it is not treated as a physical failure.
- A fractional mean such as 5.6 marks the `S5->S6 boundary` as the first analysis target.

## Protocol

- Input: `/home/user/LIBERO/experiments/v13_explicit_50ep`
- Tasks: `[0, 1, 2, 3, 4, 5, 6, 7, 8, 9]`
- S2 approach radius fallback: `0.08` m
- S3 pre-grasp fallback: `0.01` m / `5.0` deg
- S4 contact fallback: `0.02` m
- S5 max slip fallback: `0.02` m
- S6 lift fallback: `0.04` m
- S10 required stable duration: `2.0` s
- S1 configured-target inference: `False`
- New runner evidence: `stage_result`/`stage_trace` is authoritative when present

## Overall Summary

| Metric | Value |
|---|---:|
| Episodes | 500 |
| S0 valid | 500 |
| S0 invalid or unverified | 0 |
| New runner S0–S10 telemetry | 500 |
| Legacy fallback evaluation | 0 |
| Mean level (S0 valid, errors excluded) | 3.53 |
| Mean level interpretation | S3->S4 boundary |
| Level 10 | 11 |
| Explicit stage failures | 489 |
| Unverified telemetry | 0 |
| Runtime errors | 0 |

Episode display names and levels are available in `stage_episode_summary.md`, `stage_episode_summary.csv`, and the `episode_label` field in `stage_benchmark_report.json`.

## Mean Level by Task

| Task | Episodes | S0 valid | Mean level | Analysis boundary | level 0 | level 1 | level 2 | level 3 | level 4 | level 5 | level 6 | level 7 | level 8 | level 9 | level 10 |
|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 50 | 50 | 4.18 | S4->S5 boundary | 1 | 0 | 0 | 16 | 22 | 5 | 3 | 0 | 0 | 0 | 3 |
| 1 | 50 | 50 | 3.74 | S3->S4 boundary | 1 | 0 | 0 | 22 | 20 | 5 | 1 | 0 | 0 | 0 | 1 |
| 2 | 50 | 50 | 6.50 | S6->S7 boundary | 0 | 0 | 0 | 6 | 7 | 8 | 6 | 1 | 6 | 12 | 4 |
| 3 | 50 | 50 | 4.30 | S4->S5 boundary | 0 | 0 | 0 | 10 | 25 | 13 | 0 | 0 | 0 | 0 | 2 |
| 4 | 50 | 50 | 3.32 | S3->S4 boundary | 1 | 0 | 1 | 32 | 14 | 1 | 0 | 1 | 0 | 0 | 0 |
| 5 | 50 | 50 | 3.62 | S3->S4 boundary | 1 | 0 | 0 | 20 | 24 | 5 | 0 | 0 | 0 | 0 | 0 |
| 6 | 50 | 50 | 4.14 | S4->S5 boundary | 1 | 0 | 0 | 19 | 16 | 9 | 1 | 1 | 0 | 2 | 1 |
| 7 | 50 | 50 | 0.86 | S0->S1 boundary | 36 | 0 | 0 | 13 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| 8 | 50 | 50 | 3.60 | S3->S4 boundary | 1 | 0 | 0 | 32 | 6 | 6 | 5 | 0 | 0 | 0 | 0 |
| 9 | 50 | 50 | 1.02 | S1->S2 boundary | 34 | 0 | 0 | 13 | 3 | 0 | 0 | 0 | 0 | 0 | 0 |

## First Explicit Failure Stage

| Stage | Count | Failure type |
|---|---:|---|
| S1 | 76 | Wrong bowl selected |
| S2 | 0 | Approach failure; timeout |
| S3 | 1 | Position/orientation alignment failure |
| S4 | 183 | Missed grasp; unilateral contact |
| S5 | 138 | Grasp failure; object slip |
| S6 | 52 | Lift failure; immediate drop |
| S7 | 16 | Collision with drawer, box, or stove |
| S8 | 3 | Drop or collision during transfer |
| S9 | 6 | Lowered outside the plate; hard collision |
| S10 | 14 | Early release; tipping or slip |

## Data Quality Notes

When a result from `run_openvla_isaac_bridge.py` contains `stage_result.schema_version=s0-s10.v1`, its final S1–S10 states and `stage_trace` are authoritative.
Episodes without that telemetry are evaluated conservatively from final placement/release fields and logs and are labeled `legacy_fallback`.
Do not interpret a mean level with many `unknown` stages as a physical failure rate, and do not mix new runner telemetry with legacy fallback results.

## S1–S10 Definitions

| Stage | Sub-task | Completion criterion | Failure type |
|---|---|---|---|
| S1 | Target bowl selection from the spatial instruction | The first grasp attempt targets the bowl specified by the instruction | Wrong bowl selected |
| S2 | Target bowl approach | The EEF enters the approach radius of the correct target bowl | Approach failure; timeout |
| S3 | Pre-grasp pose alignment | EEF position and orientation errors relative to the target grasp pose are within threshold | Position/orientation alignment failure |
| S4 | Gripper insertion and contact | The bowl is between both fingers and valid contact occurs | Missed grasp; unilateral contact |
| S5 | Gripper closure and stable grasp | Contact is maintained after closure and relative slip remains within threshold | Grasp failure; object slip |
| S6 | Object lift | The bowl rises above its support by the threshold and remains there | Lift failure; immediate drop |
| S7 | Safe exit from support and obstacles | The bowl leaves the initial support region with clearance and no collision | Collision with drawer, box, or stove |
| S8 | Stable transfer to the plate | The bowl remains held and enters the approach region above the plate | Drop or collision during transfer |
| S9 | Plate alignment and lowering | The bowl center is within the usable plate area and contacts at low speed | Lowered outside the plate; hard collision |
| S10 | Gripper release and final stabilization | After release, the bowl remains stable on the plate for at least 2 s | Early release; tipping or slip |
