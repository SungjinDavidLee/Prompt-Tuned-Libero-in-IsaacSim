# Does Rewriting the Instruction Help a Fine-Tuned VLA?

[English](README.md) | [한국어](README_ko.md)

A controlled A/B study on LIBERO-Spatial in Isaac Sim. Only the instruction
text differs between the two arms; the model, server process, bridge, seed,
and object layout are identical.

## Results at a glance

| Metric | A original | B rewritten | Change |
|---|---:|---:|---:|
| Task success | 88 / 500 (**17.6%**) | 25 / 500 (**5.0%**) | **−71.6%** |
| Consecutive Level 10 | 32 / 500 (6.4%) | 11 / 500 (2.2%) | −65.6% |
| Mean stage level | 4.34 | 3.53 | −0.81 |
| S1 failures (wrong bowl) | 12 | **76** | **6.3×** |

Two-proportion tests: task success z = −6.29 (p < 0.0001), Level 10 z = −3.27
(p < 0.01).

## Key findings

**1. Clearer instructions made the policy worse.** Rewriting all ten
instructions to name the target more explicitly and to separate the lift and
placement conditions cut task success to less than one third. The checkpoint is
fine-tuned on the original LIBERO phrasing and is strongly adapted to it.

**2. The degradation began at language grounding, not at control.** S1 asks
whether the first grasp attempt targets the instructed bowl. S1 failures rose
6.3×, from 12 to 76. S3 (pre-grasp alignment) was the only stage that improved,
which is consistent with the arm aligning precisely against the wrong object.

**3. Two tasks account for almost all of it.** Tasks 7 (on the stove) and 9 (on
the wooden cabinet) contributed 67 of the 64-episode S1 increase; their mean
stage level fell from 3.86 to 0.86 and from 3.00 to 1.02. Both rewrites name
the large supporting object twice. Task 5 also repeats its supporting object
yet is unaffected, so repetition alone does not explain the collapse.

**4. There was no headroom to begin with.** Arm A already passed S1 in 97.6% of
episodes. The bottleneck of this system is contact (S4, 55.6%), not language,
and that did not change: S4 first failures were 185 under A and 183 under B.

## Documents

| Document | Contents |
|---|---|
| [`docs/prompt_ab_report_en.md`](docs/prompt_ab_report_en.md) | Full report (English) |
| [`docs/prompt_ab_report_ko.md`](docs/prompt_ab_report_ko.md) | Full report (Korean) |
| [`docs/prompt_design.md`](docs/prompt_design.md) | All ten rewritten instructions and the T1–T10 mapping |

## Repository layout

```
.
├── README.md / README_ko.md
├── docs/          reports and prompt design
├── data/          raw results and S0-S10 evaluations for both arms
├── configs/       instruction definitions (YAML + JSON)
├── scripts/       A/B driver, assembly
├── logs/          run log and representative episode logs
└── figures/       generated plots
```

## Related repositories

| Repository | Contents |
|---|---|
| [Libero-Spatial-in-IsaacSim](https://github.com/SungjinDavidLee/Libero-Spatial-in-IsaacSim) | Initial Isaac Sim reproduction, 43/500 (8.6%) |
| [Libero-Spatial-Failure-Analysis-in-IsaacSim](https://github.com/SungjinDavidLee/Libero-Spatial-Failure-Analysis-in-IsaacSim) | S0–S10 protocol; 48/500 (9.6%) |
| [Tuned-Libero-in-IsaacSim](https://github.com/SungjinDavidLee/Tuned-Libero-in-IsaacSim) | Harness termination policy revised; 88/500 (17.6%). Arm A of this study |
| This repository | Prompt A/B; 25/500 (5.0%) under rewritten instructions |

## Scope and limitations

- One initial layout per task, repeated 50 times. This is a **more favourable**
  condition than the LIBERO standard (50 layouts once each) and applies equally
  to both arms, so the A/B comparison holds; absolute rates are not comparable
  to the 84.7% reported for original LIBERO.
- The rewritten instructions are two full sentences, which breaks grammatically
  when inserted into OpenVLA's prompt template. Instruction content, length,
  and template mismatch are not separated. See report section 6.2.
- Grasp transitions include harness-side convergence waiting, so this is not a
  pure closed-loop evaluation.

## License

MIT. LIBERO and OpenVLA are likewise MIT-licensed.
