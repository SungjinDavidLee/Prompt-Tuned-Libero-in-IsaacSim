#!/bin/bash
# Copy locally held artefacts into this repository tree.
#   bash scripts/assemble_repo.sh
set -u

LIBERO_ROOT="${LIBERO_ROOT:-/home/user/LIBERO}"
ISAACSIM_ROOT="${ISAACSIM_ROOT:-/home/user/isaacsim}"
BRIDGE_SRC="${BRIDGE_SRC:-${ISAACSIM_ROOT}/IsaacSimplerEnv/openvla_isaac_bridge}"
EXP_ROOT="${EXP_ROOT:-${LIBERO_ROOT}/experiments}"
BASE_RUN="${BASE_RUN:-${EXP_ROOT}/v13_base_50ep}"
EXPL_RUN="${EXPL_RUN:-${EXP_ROOT}/v13_explicit_50ep}"

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO}" || exit 1
OK=0; MISS=0
copy() {
  if [ -e "$1" ]; then mkdir -p "$(dirname "$2")"; cp -a "$1" "$2" \
    && { echo "  ok    $3"; OK=$((OK+1)); }
  else echo "  MISS  $3   <- $1"; MISS=$((MISS+1)); fi
}

echo "[data/base]  arm A, original instructions"
for f in summary.json summary.csv benchmark_report.json; do
  copy "${BASE_RUN}/${f}" "data/base/${f}" "data/base/${f}"
done
for f in stage_benchmark_report.json stage_benchmark_report.md \
         stage_episode_summary.csv stage_episode_summary.md; do
  copy "${BASE_RUN}_evaluation/${f}" "data/base_evaluation/${f}" "data/base_evaluation/${f}"
done

echo
echo "[data/explicit]  arm B, rewritten instructions"
for f in summary.json summary.csv benchmark_report.json; do
  copy "${EXPL_RUN}/${f}" "data/explicit/${f}" "data/explicit/${f}"
done
for f in stage_benchmark_report.json stage_benchmark_report.md \
         stage_episode_summary.csv stage_episode_summary.md; do
  copy "${EXPL_RUN}_evaluation/${f}" "data/explicit_evaluation/${f}" "data/explicit_evaluation/${f}"
done

echo
echo "[configs]"
copy "${BRIDGE_SRC}/libero_spatial_environment.yaml" \
     "configs/libero_spatial_environment_base.yaml" "configs/..._base.yaml"
copy "${BRIDGE_SRC}/libero_spatial_environment_explicit_prompts.yaml" \
     "configs/libero_spatial_environment_explicit_prompts.yaml" "configs/..._explicit.yaml"
copy "${BRIDGE_SRC}/libero_spatial_task_prompts_explicit.json" \
     "configs/libero_spatial_task_prompts_explicit.json" "configs/..._prompts.json"

echo
echo "[scripts]"
copy "${EXP_ROOT}/run_prompt_ab_v13.sh" "scripts/run_prompt_ab.sh" "scripts/run_prompt_ab.sh"

echo
echo "[logs]"
copy "${EXP_ROOT}/logs/prompt_ab_v13_50ep_main.log" \
     "logs/prompt_ab_main.log" "logs/prompt_ab_main.log"

echo
echo "[logs/samples]  representative episodes per first failing stage"
python3 - "${EXPL_RUN}" "${REPO}/logs/samples" <<'PYEOF'
import glob, json, os, shutil, sys
root, dst = sys.argv[1], sys.argv[2]
try:
    rows = json.load(open(f"{root}/summary.json"))["rows"]
except Exception as exc:
    print(f"  MISS  logs/samples   <- {exc}"); raise SystemExit
os.makedirs(dst, exist_ok=True)
picked, n = {}, 0
for r in sorted(rows, key=lambda x: (x["task_id"], x["episode_id"])):
    key = r.get("first_failed_stage") or "success"
    if len(picked.setdefault(key, [])) < 2:
        picked[key].append(r)
for key, rs in picked.items():
    for r in rs:
        for f in glob.glob(f"{root}/task_{r['task_id']:02d}/*/{r['episode_id']}/episode.log"):
            shutil.copy(f, f"{dst}/{key}_task{r['task_id']:02d}_{r['episode_id']}.log"); n += 1
print(f"  ok    logs/samples   {n} files")
PYEOF

echo
echo "-------------------------------------------------"
echo "copied ${OK}, missing ${MISS}"
find . -type f -not -path "./.git/*" -not -name "*.pyc" | sort | sed 's|^\./|  |'
du -sh . 2>/dev/null | sed 's|^|total  |'
[ "${MISS}" -eq 0 ] && echo "all artefacts present" || echo "resolve the MISS entries above"
