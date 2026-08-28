# Prompt design

All ten LIBERO-Spatial instructions were rewritten to a single structure:

```
target object -> spatial cue and reference object -> same-object continuity
-> safe exit -> destination -> stable completion condition
```

Image labels T1-T10 in the design table map to task IDs 0-9 (T(n) -> task n-1).

| Task | Spatial cue | A original | B rewritten | Words |
|---:|---|---|---|---:|
| 0 | between the plate and the ramekin | pick up the black bowl between the plate and the ramekin and place it on the plate | Locate the black bowl positioned between the plate and the ramekin. Pick up that same bowl and place it fully and stably on the plate. | 17 → 25 |
| 1 | directly next to the ramekin | pick up the black bowl next to the ramekin and place it on the plate | Locate the black bowl directly next to the ramekin. Pick up that same bowl and place it fully and stably on the plate. | 15 → 23 |
| 2 | at the center of the table | pick up the black bowl from the center of the table and place it on the plate | Locate the black bowl positioned at the center of the table. Pick up that same bowl and place it fully and stably on the plate. | 17 → 25 |
| 3 | resting on top of the cookie box | pick up the black bowl on the cookie box and place it on the plate | Locate the black bowl resting on top of the cookie box. Pick up that same bowl, lift it clear of the box, and place it fully and stably on the plate. | 15 → 31 |
| 4 | inside the top drawer of the wooden cabinet | pick up the black bowl in the top drawer of the wooden cabinet and place it on the plate | Locate the black bowl inside the top drawer of the wooden cabinet. Pick up that same bowl, lift it clear of the drawer, and place it fully on the plate. | 19 → 30 |
| 5 | resting on top of the ramekin | pick up the black bowl on the ramekin and place it on the plate | Locate the black bowl resting on top of the ramekin. Pick up that same bowl, lift it clear of the ramekin, and place it fully on the plate. | 14 → 28 |
| 6 | directly next to the cookie box | pick up the black bowl next to the cookie box and place it on the plate | Locate the black bowl directly next to the cookie box. Pick up that same bowl and place it fully and stably on the plate. | 16 → 24 |
| 7 | resting on the stove | pick up the black bowl on the stove and place it on the plate | Locate the black bowl resting on the stove. Pick up that same bowl, lift it clear of the stove, and place it fully and stably on the plate. | 14 → 28 |
| 8 | directly next to the plate | pick up the black bowl next to the plate and place it on the plate | Locate the black bowl directly next to the plate. Pick up that same bowl and place it fully and stably on the plate. | 15 → 23 |
| 9 | resting on top of the wooden cabinet | pick up the black bowl on the wooden cabinet and place it on the plate | Locate the black bowl resting on top of the wooden cabinet. Pick up that same bowl, lift it clear of the cabinet, and place it fully and stably on the plate. | 15 → 31 |

## Template insertion

The server assembles the prompt as:

```python
prompt = f"In: What action should the robot take to {instruction.strip().lower()}?\nOut:"
```

The original instruction is a sentence fragment and slots in cleanly:

```
In: What action should the robot take to pick up the black bowl on the stove
and place it on the plate?
```

The rewritten instruction is two complete sentences, so the result is
ungrammatical:

```
In: What action should the robot take to locate the black bowl resting on the
stove. pick up that same bowl, lift it clear of the stove, and place it fully
and stably on the plate.?
```

`.lower()` removes capitalisation, the sentence boundary is lost, and the
period collides with the question mark. See report section 6.2.

## Supporting-object mentions

| Task | Supporting object | Mentions in A | Mentions in B | B S1 failures |
|---:|---|---:|---:|---:|
| 3 | cookie box | 1 | 1 (shortened to `box`) | 0 |
| 5 | ramekin | 1 | 2 | 1 |
| 7 | stove | 1 | 2 | **36** |
| 9 | cabinet | 1 | 2 | **34** |

Tasks 7 and 9 name a large, high-contrast supporting object twice and account
for almost the entire increase in S1 failures. Task 5 repeats its supporting
object as well and is unaffected, so repetition alone is not a sufficient
explanation. This study did not test the size hypothesis.
