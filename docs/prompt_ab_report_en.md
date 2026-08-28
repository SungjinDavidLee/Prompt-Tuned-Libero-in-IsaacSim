# Does Rewriting the Instruction Help a Fine-Tuned VLA?

A controlled A/B study on LIBERO-Spatial in Isaac Sim with OpenVLA

---

## Results at a glance

| Metric | A original instructions | B rewritten instructions | Change |
|---|---:|---:|---:|
| Task success | 88 / 500 (**17.6%**) | 25 / 500 (**5.0%**) | **−71.6%** |
| Consecutive Level 10 | 32 / 500 (6.4%) | 11 / 500 (2.2%) | −65.6% |
| Mean stage level | 4.34 | 3.53 | −0.81 |
| S1 failures (wrong bowl selected) | 12 | **76** | **6.3×** |
| Episodes with IK failure | 276 | 292 | +16 |
| Mean applied steps | 85.9 | 92.0 | +6.1 |

Two-proportion tests: task success z = −6.29 (p < 0.0001), Level 10 z = −3.27
(p < 0.01).

**Instructions rewritten to be clearer and more specific reduced performance to
less than one third.**

---

## 1. Design

### 1.1 Hypothesis

The original LIBERO-Spatial instructions are terse.

```
pick up the black bowl on the stove and place it on the plate
```

We hypothesised that stating the target object's location more explicitly, and
separating the lift and the final placement condition into their own clauses,
would improve how the policy grounds the spatial reference.

```
Locate the black bowl resting on the stove. Pick up that same bowl,
lift it clear of the stove, and place it fully and stably on the plate.
```

### 1.2 Controls

Every variable other than the instruction text was held fixed.

| Item | Value |
|---|---|
| Model | `openvla/openvla-7b-finetuned-libero-spatial` |
| `unnorm_key` | `libero_spatial` |
| Policy server | Same process; not restarted between arms |
| Server crop | `0.35`, `224×224` |
| Bridge | Identical (harness v1.3) |
| Seed | 7 |
| Episodes | 500 per arm (50 per task) |
| Max policy steps | 220 |
| Initial object layout | Fixed per task, identical across arms |

Before launching, the driver script parses both YAML files and **aborts unless
the only difference is `task.tasks.*.instruction`**. It also verifies from the
first episode log of each arm that the intended instruction was actually used.

The two arms ran sequentially; running them concurrently would introduce GPU
contention and alter timing.

### 1.3 Instruction design

All ten tasks were rewritten to the following structure.

```
target object → spatial cue and reference object → same-object continuity
→ safe exit → destination → stable completion condition
```

| Task | A (original) | B (rewritten) | Words |
|---:|---|---|---|
| 0 | pick up the black bowl between the plate and the ramekin and place it on the plate | Locate the black bowl positioned between the plate and the ramekin. Pick up that same bowl and place it fully and stably on the plate. | 17 → 25 |
| 3 | pick up the black bowl on the cookie box and place it on the plate | Locate the black bowl resting on top of the cookie box. Pick up that same bowl, lift it clear of the box, and place it fully and stably on the plate. | 15 → 31 |
| 7 | pick up the black bowl on the stove and place it on the plate | Locate the black bowl resting on the stove. Pick up that same bowl, lift it clear of the stove, and place it fully and stably on the plate. | 14 → 28 |
| 9 | pick up the black bowl on the wooden cabinet and place it on the plate | Locate the black bowl resting on top of the wooden cabinet. Pick up that same bowl, lift it clear of the cabinet, and place it fully and stably on the plate. | 15 → 31 |

All ten are in [`configs/libero_spatial_task_prompts_explicit.json`](../configs/libero_spatial_task_prompts_explicit.json).
Mean length rose from 15.7 to 26.8 words, a factor of **1.7**.

### 1.4 The prompt template

The OpenVLA server assembles the prompt with this template.

```python
prompt = f"In: What action should the robot take to {instruction.strip().lower()}?\nOut:"
```

The original instruction is a sentence fragment and slots in cleanly.

```
In: What action should the robot take to pick up the black bowl on the stove
and place it on the plate?
```

The rewritten instruction is two complete sentences, so the result is
ungrammatical.

```
In: What action should the robot take to locate the black bowl resting on the
stove. pick up that same bowl, lift it clear of the stove, and place it fully
and stably on the plate.?
```

`.lower()` removes the capitalisation, the sentence boundary is lost, and the
period collides with the question mark. This is a structural constraint of the
template and a confound this study did not separate (Section 6.2).

---

## 2. Overall results

| Metric | A | B | Change |
|---|---:|---:|---:|
| Task success | 88 (17.6%) | 25 (5.0%) | −63 |
| Consecutive Level 10 | 32 (6.4%) | 11 (2.2%) | −21 |
| Mean stage level | 4.34 | 3.53 | −0.81 |
| Early termination | 381 | 442 | +61 |
| Episodes with IK failure | 276 | 292 | +16 |
| Mean applied steps | 85.9 | 92.0 | +6.1 |

Both success metrics fell significantly. That episodes ran longer while
succeeding less means the policy spent more time failing to reach its target.

---

## 3. Per-task results

| Task | Spatial cue | A success | B success | A mean level | B mean level | Δ |
|---:|---|---:|---:|---:|---:|---:|
| 0 | between plate & ramekin | 14 | 7 | 4.70 | 4.18 | −0.52 |
| 1 | next to ramekin | 3 | 1 | 4.10 | 3.74 | −0.36 |
| 2 | table centre | 13 | 6 | 6.04 | **6.50** | **+0.46** |
| 3 | on cookie box | 10 | 7 | 5.24 | 4.30 | −0.94 |
| 4 | in top drawer | 1 | 0 | 3.16 | **3.32** | **+0.16** |
| 5 | on ramekin | 2 | 1 | 3.78 | 3.62 | −0.16 |
| 6 | next to cookie box | **34** | **3** | 4.90 | 4.14 | −0.76 |
| 7 | on stove | 0 | 0 | 3.86 | **0.86** | **−3.00** |
| 8 | next to plate | 9 | 0 | 4.58 | 3.60 | −0.98 |
| 9 | on wooden cabinet | 2 | 0 | 3.00 | **1.02** | **−1.98** |

**Task 6 collapsed from 34 to 3.** It had been the strongest task under A and
was nearly wiped out. Task 8 went from 9 to 0.

Tasks 2 and 4 show a slightly higher mean level while their success counts fell
(13→6 and 1→0). They reached later stages more often without completing.

---

## 4. Stage analysis

### 4.1 Pass counts

| Stage | A | B | Δ |
|---|---:|---:|---:|
| S1 target selection | 488 | **424** | **−64** |
| S2 approach | 489 | 427 | −62 |
| S3 pre-grasp alignment | 475 | **497** | **+22** |
| S4 insertion and contact | 278 | 240 | −38 |
| S5 closure and stable grasp | 231 | **135** | **−96** |
| S6 lift | 148 | 63 | −85 |
| S7 exit from support | 91 | 44 | −47 |
| S8 transfer to plate | 75 | 39 | −36 |
| S9 alignment and lowering | 64 | 30 | −34 |
| S10 release and stabilization | 47 | 13 | −34 |

Two points stand out.

**S1 fell by 64.** S1 asks whether the first grasp attempt targets the bowl the
instruction specifies. Failing it means **the policy approached the wrong
object.**

**S3 was the only stage that rose (+22).** Pre-grasp alignment itself improved.
But because more episodes had already selected the wrong target at S1, the
reasonable reading is that the arm aligned precisely against the wrong object.

### 4.2 Distribution of S1 failures

| Task | A | B |
|---:|---:|---:|
| 0 | 0 | 1 |
| 1 | 8 | 1 |
| 4 | 0 | 1 |
| 5 | 1 | 1 |
| 6 | 0 | 1 |
| **7** | **0** | **36** |
| 8 | 0 | 1 |
| **9** | **3** | **34** |
| Total | 12 | 76 |

**Tasks 7 and 9 account for 67 of the 64-episode increase.** The other eight
tasks contribute seven failures between them.

---

## 5. The collapse of tasks 7 and 9

### 5.1 What they share

| | Task 7 | Task 9 |
|---|---|---|
| Supporting object | stove | wooden cabinet |
| A mean level | 3.86 | 3.00 |
| B mean level | **0.86** | **1.02** |
| B S1 failures | 36 / 50 | 34 / 50 |

Level 0 denotes an S1 failure. Under B, **roughly 70% of episodes in these two
tasks never even selected the target bowl.**

### 5.2 Instruction comparison

```
task 7
  A: pick up the black bowl on the stove and place it on the plate
     → 'stove' once

  B: Locate the black bowl resting on the stove. Pick up that same bowl,
     lift it clear of the stove, and place it fully and stably on the plate.
     → 'stove' twice

task 9
  A: pick up the black bowl on the wooden cabinet and place it on the plate
     → 'cabinet' once

  B: Locate the black bowl resting on top of the wooden cabinet. Pick up that
     same bowl, lift it clear of the cabinet, and place it fully and stably
     on the plate.
     → 'cabinet' twice
```

In both tasks the **supporting object is named twice** — once in "resting on
the stove" and again in "lift it clear of the stove".

### 5.3 Repetition alone does not explain it

Comparing tasks with the same structure complicates the picture.

| Task | Supporting object | Mentions in B | B S1 failures |
|---:|---|---:|---:|
| 3 | cookie box / box | 1 (shortened to `box`) | 0 |
| 5 | ramekin | 2 | 1 |
| 7 | stove | 2 | **36** |
| 9 | cabinet | 2 | **34** |

Task 5 also names `ramekin` twice yet records only one S1 failure. **Repeated
mention alone is therefore not a sufficient explanation.**

What distinguishes tasks 7 and 9 from task 5 is the visual size of the
supporting object. The stove and cabinet are the largest, highest-contrast
objects in the scene; the ramekin is small. Naming a large object twice may
have shifted the policy's attention toward it, but **this study did not test
that hypothesis.**

---

## 6. Interpretation

### 6.1 What was established

**Rewriting instructions did not improve a fine-tuned VLA.** Task success fell
from 17.6% to 5.0% (z = −6.29, p < 0.0001).

`openvla-7b-finetuned-libero-spatial` was fine-tuned on the original LIBERO
instructions. It is strongly adapted to the sentence forms seen during
training, and performance degrades when the phrasing changes even where the
meaning does not.

**There was no headroom in language understanding.** Diagnostic analysis put
A's S1 pass rate at 97.6%. The ability to select the correct bowl from a
spatial instruction was already saturated, so making the instruction clearer
had nothing structural to gain. In practice it broke that saturation.

**The degradation began at the language stage.** S1 failures rose 6.3×, from 12
to 76. This is a target-identification problem, not a physics or control one.

### 6.2 Confounds not separated

**Mismatch with the prompt template.** As described in 1.4, the rewritten
instructions produce ungrammatical prompts. This study therefore cannot
attribute the observed drop to any one of:

- the change in instruction content (vocabulary and structure)
- the increase in length (15.7 → 26.8 words)
- grammatical breakage on template insertion (`.?`, lost capitalisation)

Separating these would require an additional arm that keeps the original
sentence-fragment form while varying only the vocabulary.

**A single prompt variant.** Only one rewriting scheme was tested. Other
schemes are not excluded, though the 97.6% S1 baseline suggests little room.

### 6.3 The remaining bottleneck is unchanged

S4 (insertion and contact) is the most common first failure under both arms.

| Stage | A first failures | B first failures |
|---|---:|---:|
| S4 | 185 | 183 |
| S5 | 121 | 138 |

**The contact bottleneck is independent of the prompt.** The prior finding — that
this system's principal gap lies in physics and contact rather than language —
still holds.

---

## 7. Limitations

**One initial layout per task.** This study repeats a fixed per-task layout 50
times. The LIBERO standard evaluates 50 distinct layouts once each. A fixed
layout does not require generalisation across layout variation and is therefore
a **more favourable condition**; it applies equally to both arms, so the A/B
comparison remains valid. The absolute success rates must not be compared
directly against the 84.7% reported for original LIBERO.

**Not a pure closed-loop evaluation.** On a grasp transition the harness
performs up to 60 physics steps of convergence waiting, during which the policy
receives no new observation. The target is derived solely from policy output and
never reads object coordinates, as verified from the logs.

**Two success definitions.** The gap between task success (the runner's
placement predicate) and consecutive Level 10 stems mainly from early
termination: when the placement predicate fires the episode ends, leaving later
stages `unknown`. Both metrics moved in the same direction, so the conclusion
does not depend on the choice.

**Sample size.** Fifty episodes per task is not sufficient for task-level
conclusions. Only the 500-episode aggregate is statistically supported.

---

## 8. Reproduction

### 8.1 Environment

| Item | Value |
|---|---|
| Isaac Sim | 6.0.1 (linux-x86_64) |
| GPU | NVIDIA RTX 5090 32 GB, driver 580.65.06, CUDA 13.0 |
| PyTorch | 2.7.1+cu128 |
| transformers | 4.40.1 |

### 8.2 Commands

```bash
# Policy server, shared by both arms and never restarted
python bridge/openvla_server.py \
  --model openvla/openvla-7b-finetuned-libero-spatial \
  --unnorm-key libero_spatial \
  --host 127.0.0.1 --port 8000 \
  --device cuda --dtype bfloat16 \
  --center-crop --square-crop --center-crop-area 0.35

# Sequential A/B with per-arm S0-S10 evaluation and comparison
bash scripts/run_prompt_ab.sh 50
```

The script verifies before launch that the two YAML files differ only in the
instruction text, and confirms from the logs that each arm used the intended
prompt.

### 8.3 Data

| Artifact | Path |
|---|---|
| Arm A raw results | `data/base/summary.json` |
| Arm A S0–S10 | `data/base_evaluation/` |
| Arm B raw results | `data/explicit/summary.json` |
| Arm B S0–S10 | `data/explicit_evaluation/` |
| Instruction definitions | `configs/libero_spatial_task_prompts_explicit.json` |
| Run log | `logs/prompt_ab_main.log` |

Every figure in this report can be recomputed from the artifacts above.
