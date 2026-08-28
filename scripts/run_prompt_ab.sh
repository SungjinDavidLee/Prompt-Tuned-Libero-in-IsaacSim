#!/bin/bash
# =====================================================================
# Prompt A/B benchmark with per-condition S0-S10 evaluation.  BRIDGE v1.3.
#
#   A = base LIBERO instructions      (libero_spatial_environment.yaml)
#   B = explicit instructions          (libero_spatial_environment_explicit_prompts.yaml)
#
# Order: A benchmark -> A evaluation -> B benchmark -> B evaluation
# Only --config differs between the two arms.
#
# Usage:
#   bash run_prompt_ab.sh              # default 100 episodes per task
#   bash run_prompt_ab.sh 50           # 50 episodes per task
#
# NOTE: every episode of a task uses the same seed and therefore the same
# initial scene. This measures run-to-run variance at one fixed initial
# state, not generalization across LIBERO's 50 init states. That makes it a
# clean controlled A/B, but the numbers are not comparable to OpenVLA's
# published 84.7% (which is over 50 distinct init states per task).
# v1.3 harness defaults (differences from the original bridge):
#   --ik-failure-policy                     stop     -> hold
#   --ik-recovery-max-consecutive-failures  3        -> 5
#   --online-close-failure-policy           stop     -> continue
#   --online-close-failure-retries          3        -> 3   (unchanged)
#   --max-close-transitions                 (none)   -> 6   (new)
# Everything affecting the policy input or gripper timing is left at the
# original values: init_qpos, gripper-mode auto, BILINEAR resize, vfov 58.
# =====================================================================

set -u

EPISODES="${1:-100}"

ISAACSIM_ROOT="/home/user/isaacsim"
LIBERO_ROOT="/home/user/LIBERO"
BRIDGE_ROOT="${ISAACSIM_ROOT}/IsaacSimplerEnv/openvla_isaac_bridge"
REPO_ROOT="/home/user/Libero-Spatial-Failure-Analysis-in-IsaacSim"
EXP_ROOT="${LIBERO_ROOT}/experiments"
LOG_DIR="${EXP_ROOT}/logs"

A_NAME="v13_base_${EPISODES}ep"
B_NAME="v13_explicit_${EPISODES}ep"
A_CFG="${BRIDGE_ROOT}/libero_spatial_environment.yaml"
B_CFG="${BRIDGE_ROOT}/libero_spatial_environment_explicit_prompts.yaml"

mkdir -p "${LOG_DIR}"
MAIN_LOG="${LOG_DIR}/prompt_ab_v13_${EPISODES}ep_main.log"

say() { echo "$(date '+%F %T')  $*" | tee -a "${MAIN_LOG}"; }

# ---------------------------------------------------------------- checks
say "=== prompt A/B start: ${EPISODES} episodes/task, 10 tasks, $((EPISODES*10)) per arm ==="

for f in "${ISAACSIM_ROOT}/python.sh" \
         "${BRIDGE_ROOT}/run_openvla_isaac_bridge.py" \
         "${BRIDGE_ROOT}/libero_spatial_env_isaac601.py" \
         "${A_CFG}" "${B_CFG}" \
         "${LIBERO_ROOT}/libero_spatial_task_poses.json" \
         "${REPO_ROOT}/scripts/run_openvla_task0_9_50_batch.py" \
         "${REPO_ROOT}/scripts/evaluate_openvla_stage_benchmark.py"; do
  if [ ! -f "${f}" ]; then say "MISSING: ${f}"; exit 1; fi
done
say "file check OK"

if ! curl -s --max-time 10 http://127.0.0.1:8000/health > /dev/null; then
  say "ABORT: OpenVLA server is not responding on 127.0.0.1:8000"
  exit 1
fi
say "server check OK"

# Confirm the two configs differ ONLY in the instruction text.
python3 - "${A_CFG}" "${B_CFG}" <<'PYEOF' || exit 1
import sys, yaml
a = yaml.safe_load(open(sys.argv[1]))
b = yaml.safe_load(open(sys.argv[2]))
ok = True
if {k: v for k, v in a.items() if k != 'task'} != {k: v for k, v in b.items() if k != 'task'}:
    print("ABORT: configs differ outside the task section"); ok = False
if {k: v for k, v in a['task'].items() if k != 'tasks'} != {k: v for k, v in b['task'].items() if k != 'tasks'}:
    print("ABORT: task-level settings differ"); ok = False
sa = {k: {kk: vv for kk, vv in v.items() if kk != 'instruction'} for k, v in a['task']['tasks'].items()}
sb = {k: {kk: vv for kk, vv in v.items() if kk != 'instruction'} for k, v in b['task']['tasks'].items()}
if sa != sb:
    print("ABORT: per-task settings other than instruction differ"); ok = False
same = [k for k in a['task']['tasks']
        if a['task']['tasks'][k]['instruction'] == b['task']['tasks'][k]['instruction']]
if same:
    print(f"ABORT: instructions identical for tasks {same}; B is not a real variant"); ok = False
print("config check OK: only instruction text differs")
sys.exit(0 if ok else 1)
PYEOF
say "config check OK"

# --------------------------------------------------------------- helpers
run_arm() {   # $1=label  $2=output name  $3=config path  $4=expected phrase
  local label="$1" name="$2" cfg="$3" phrase="$4"
  local out="${EXP_ROOT}/${name}"
  local log="${LOG_DIR}/${name}.log"

  say "--- ${label}: benchmark start -> ${out}"
  cd "${REPO_ROOT}" || return 1
  "${ISAACSIM_ROOT}/python.sh" \
    scripts/run_openvla_task0_9_50_batch.py \
    --runner "${BRIDGE_ROOT}/run_openvla_isaac_bridge.py" \
    --env-script "${BRIDGE_ROOT}/libero_spatial_env_isaac601.py" \
    --config "${cfg}" \
    --pose-json-path "${LIBERO_ROOT}/libero_spatial_task_poses.json" \
    --isaac-python "${ISAACSIM_ROOT}/python.sh" \
    --server-url http://127.0.0.1:8000 \
    --seed 7 --server-center-crop-area 0.35 \
    --tasks 0 1 2 3 4 5 6 7 8 9 \
    --episodes-per-task "${EPISODES}" \
    --steps 220 --capture-every-n-steps 1 \
    --output-root "${out}" \
    --benchmark-label "${name}" \
    --inter-episode-delay-s 1 --timeout-per-episode-s 1800 \
    > "${log}" 2>&1
  local rc=$?

  local done_n
  done_n=$(find "${out}" -name episode_result.json 2>/dev/null | wc -l)
  say "--- ${label}: benchmark finished rc=${rc} episodes=${done_n}/$((EPISODES*10))"

  # Verify the arm actually used the intended prompt.
  local ep_log
  ep_log=$(find "${out}" -name episode.log 2>/dev/null | head -1)
  if [ -n "${ep_log}" ] && grep -qi "${phrase}" "${ep_log}"; then
    say "--- ${label}: prompt verified (\"${phrase}\")"
  else
    say "--- ${label}: WARNING prompt phrase \"${phrase}\" not found in ${ep_log}"
  fi

  say "--- ${label}: S0-S10 evaluation start"
  python3 "${REPO_ROOT}/scripts/evaluate_openvla_stage_benchmark.py" \
    --input-root  "${out}" \
    --output-root "${out}_evaluation" \
    --tasks 0 1 2 3 4 5 6 7 8 9 \
    --require-runner-telemetry \
    > "${LOG_DIR}/evaluate_${name}.log" 2>&1
  say "--- ${label}: S0-S10 evaluation finished rc=$? -> ${out}_evaluation"

  cd "${REPO_ROOT}" || return 1
  python3 scripts/make_task_stage_percentage_materials.py \
    --input-csv  "${out}_evaluation/stage_episode_summary.csv" \
    --data-dir   "${out}_evaluation/data" \
    --docs-dir   "${out}_evaluation/docs" \
    --figure-dir "${out}_evaluation/figures" \
    > "${LOG_DIR}/figures_${name}.log" 2>&1
  say "--- ${label}: figures finished rc=$?"

  # Compact summary straight into the main log.
  python3 - "${out}/summary.json" "${out}_evaluation/stage_benchmark_report.json" <<'PYEOF' | tee -a "${MAIN_LOG}"
import json, sys, collections
try:
    rows = json.load(open(sys.argv[1]))["rows"]
except Exception as e:
    print("  summary unavailable:", e); raise SystemExit
n = len(rows)
ok = sum(1 for r in rows if r.get("task_success"))
l10 = sum(1 for r in rows if r.get("stage_level") == 10)
print(f"  runner success {ok}/{n} = {100*ok/max(1,n):.1f}%   verified L10 {l10}/{n} = {100*l10/max(1,n):.1f}%")
per = collections.defaultdict(lambda: [0, 0, 0])
for r in rows:
    t = r["task_id"]; per[t][1] += 1
    if r.get("task_success"): per[t][0] += 1
    if r.get("stage_level") == 10: per[t][2] += 1
print("  per task (success/total, L10): " +
      "  ".join(f"t{t}:{v[0]}/{v[1]}({v[2]})" for t, v in sorted(per.items())))
ff = collections.Counter(r.get("first_failed_stage") or "none" for r in rows)
print("  first failed stage: " + "  ".join(f"{k}:{v}" for k, v in sorted(ff.items(), key=lambda x: str(x[0]))))
term = collections.Counter(r.get("termination_reason") or "none" for r in rows)
print("  termination: " + "  ".join(f"{k}:{v}" for k, v in sorted(term.items(), key=lambda x: str(x[0]))))
ikep = sum(1 for r in rows if r.get("ik_failures", 0) > 0)
steps = sum(r.get("applied_steps", 0) for r in rows) / max(1, n)
print(f"  IK-failure episodes {ikep}/{n}   mean applied steps {steps:.1f}")
try:
    rep = json.load(open(sys.argv[2]))["aggregate"]["overall"]
    print(f"  mean stage level {rep.get('mean_level')}  ({rep.get('mean_level_focus')})")
except Exception:
    pass
PYEOF
  return 0
}

# ------------------------------------------------------------------ run
run_arm "A (base prompt)"     "${A_NAME}" "${A_CFG}" "pick up the black bowl"
say "waiting 60s for GPU memory to settle"
sleep 60
run_arm "B (explicit prompt)" "${B_NAME}" "${B_CFG}" "locate the black bowl"

# ------------------------------------------------------------- compare
say "=== A/B comparison ==="
python3 - "${EXP_ROOT}/${A_NAME}/summary.json" "${EXP_ROOT}/${B_NAME}/summary.json" <<'PYEOF' | tee -a "${MAIN_LOG}"
import json, sys

def load(p):
    return {(r["task_id"], r["episode_id"]): r for r in json.load(open(p))["rows"]}

try:
    a, b = load(sys.argv[1]), load(sys.argv[2])
except Exception as e:
    print("comparison unavailable:", e); raise SystemExit

keys = sorted(set(a) & set(b))
print(f"matched episodes: {len(keys)}")

def agg(d, ks):
    return (sum(1 for k in ks if d[k].get("task_success")),
            sum(1 for k in ks if d[k].get("stage_level") == 10),
            sum(1 for k in ks if d[k].get("ik_failures", 0) > 0),
            sum(d[k].get("applied_steps", 0) for k in ks) / max(1, len(ks)))

for name, d in (("A base    ", a), ("B explicit", b)):
    s, l, i, st = agg(d, keys)
    print(f"{name}  success {s:4d}  L10 {l:4d}  IKfail {i:4d}  mean steps {st:6.1f}")

print("\nper task  (A success/L10  ->  B success/L10):")
for t in range(10):
    ks = [k for k in keys if k[0] == t]
    if not ks: continue
    sa, la, *_ = agg(a, ks)
    sb, lb, *_ = agg(b, ks)
    print(f"  task {t}:  {sa}/{la}  ->  {sb}/{lb}   (n={len(ks)})")

print("\nstage pass counts:")
for s in range(1, 11):
    ka = sum(1 for k in keys if a[k].get(f"S{s}_status") == "pass")
    kb = sum(1 for k in keys if b[k].get(f"S{s}_status") == "pass")
    print(f"  S{s:<2}  A {ka:4d}  ->  B {kb:4d}   ({kb-ka:+d})")
PYEOF

say "=== all done ==="
say "A benchmark : ${EXP_ROOT}/${A_NAME}"
say "A evaluation: ${EXP_ROOT}/${A_NAME}_evaluation"
say "B benchmark : ${EXP_ROOT}/${B_NAME}"
say "B evaluation: ${EXP_ROOT}/${B_NAME}_evaluation"
say "main log    : ${MAIN_LOG}"
