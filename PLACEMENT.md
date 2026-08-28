# 파일 배치 안내

이 저장소에는 문서와 스크립트만 들어 있다. 데이터와 설정은 작업 PC에서
복사해야 한다. `scripts/assemble_repo.sh`가 아래 표대로 자동 복사한다.

## 자동 복사되는 파일

| 저장소 경로 | 원본 |
|---|---|
| `data/base/*` | `$EXP_ROOT/v13_base_50ep/{summary.json,summary.csv,benchmark_report.json}` |
| `data/base_evaluation/*` | `$EXP_ROOT/v13_base_50ep_evaluation/` |
| `data/explicit/*` | `$EXP_ROOT/v13_explicit_50ep/` |
| `data/explicit_evaluation/*` | `$EXP_ROOT/v13_explicit_50ep_evaluation/` |
| `configs/libero_spatial_environment_base.yaml` | `$BRIDGE_SRC/libero_spatial_environment.yaml` |
| `configs/libero_spatial_environment_explicit_prompts.yaml` | `$BRIDGE_SRC/` |
| `configs/libero_spatial_task_prompts_explicit.json` | `$BRIDGE_SRC/` |
| `scripts/run_prompt_ab.sh` | `$EXP_ROOT/run_prompt_ab_v13.sh` |
| `logs/prompt_ab_main.log` | `$EXP_ROOT/logs/prompt_ab_v13_50ep_main.log` |
| `logs/samples/*.log` | 실패 단계별 대표 `episode.log` |

기본 경로는 환경변수로 덮어쓸 수 있다.

```
LIBERO_ROOT=/home/user/LIBERO
ISAACSIM_ROOT=/home/user/isaacsim
BRIDGE_SRC=$ISAACSIM_ROOT/IsaacSimplerEnv/openvla_isaac_bridge
EXP_ROOT=$LIBERO_ROOT/experiments
BASE_RUN=$EXP_ROOT/v13_base_50ep
EXPL_RUN=$EXP_ROOT/v13_explicit_50ep
```

## 실행

```bash
cd /path/to/this/repo
bash scripts/assemble_repo.sh
```

`A 조건 데이터를 Tuned-Libero-in-IsaacSim 저장소에서 가져오셔도 된다.`
그 저장소의 `data/improved/`가 본 저장소의 `data/base/`와 동일한 실행이다.

## 자동 복사되지 않는 것

| 대상 | 사유 |
|---|---|
| `figures/` 그래프 | 생성 스크립트 미포함. `make_figures.py` 작성 후 실행 |
| 브리지 코드 | `Tuned-Libero-in-IsaacSim` 저장소에 이미 있음 |
| 전체 에피소드 mp4·png | 용량. `.gitignore`가 제외 |
| 모델 가중치 | Hugging Face에서 배포 |

## 게시 전 확인

```bash
find . -type f | wc -l
du -sh .
git status --short | wc -l
```
