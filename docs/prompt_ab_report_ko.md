# 프롬프트 재작성이 파인튜닝된 VLA에 미치는 영향

LIBERO-Spatial · Isaac Sim · OpenVLA 통제 A/B 실험

---

## 결과 요약

| 지표 | A 원본 명령문 | B 재작성 명령문 | 변화 |
|---|---:|---:|---:|
| Task 성공 | 88 / 500 (**17.6%**) | 25 / 500 (**5.0%**) | **−71.6%** |
| 연속 Level 10 | 32 / 500 (6.4%) | 11 / 500 (2.2%) | −65.6% |
| 평균 stage level | 4.34 | 3.53 | −0.81 |
| S1 실패 (잘못된 그릇 선택) | 12 | **76** | **6.3배** |
| IK 실패 에피소드 | 276 | 292 | +16 |
| 평균 applied steps | 85.9 | 92.0 | +6.1 |

두 비율 검정: Task 성공 z = −6.29 (p < 0.0001), Level 10 z = −3.27 (p < 0.01).

**더 명확하고 구체적으로 재작성한 명령문이 성능을 3분의 1 이하로 떨어뜨렸다.**

---

## 1. 실험 설계

### 1.1 가설

LIBERO-Spatial의 원본 명령문은 간결하다.

```
pick up the black bowl on the stove and place it on the plate
```

목표 물체의 위치를 더 명시적으로 지시하고, 들어 올리는 동작과 최종 배치
조건을 문장으로 분리하면 정책의 공간 지시 해석이 개선될 것이라는 가설을
세웠다.

```
Locate the black bowl resting on the stove. Pick up that same bowl,
lift it clear of the stove, and place it fully and stably on the plate.
```

### 1.2 통제 조건

명령문 외의 모든 변수를 고정했다.

| 항목 | 값 |
|---|---|
| 모델 | `openvla/openvla-7b-finetuned-libero-spatial` |
| `unnorm_key` | `libero_spatial` |
| 정책 서버 | 동일 프로세스, A/B 사이 재시작 없음 |
| 서버 crop | `0.35`, `224×224` |
| 브리지 | 동일 (하네스 v1.3) |
| Seed | 7 |
| 에피소드 | 조건당 500 (Task당 50) |
| 최대 policy step | 220 |
| 초기 물체 배치 | 태스크별 고정, 두 조건 동일 |

실행 스크립트가 시작 전에 두 YAML을 파싱해 **`task.tasks.*.instruction` 외에
차이가 없음을 검증**하고, 하나라도 다르면 중단하도록 했다. 또한 각 조건의 첫
에피소드 로그에서 의도한 명령문이 실제로 사용되었는지 확인했다.

A와 B는 순차 실행했다. 동시 실행 시 GPU 경합으로 타이밍이 달라진다.

### 1.3 명령문 설계

10개 태스크 전부를 다음 구조로 재작성했다.

```
목표 물체 → 공간 단서·기준 물체 → 동일 대상 유지 → 안전 이탈 → 목적지 → 안정적 완료 조건
```

| Task | A (원본) | B (재작성) | 단어 수 |
|---:|---|---|---|
| 0 | pick up the black bowl between the plate and the ramekin and place it on the plate | Locate the black bowl positioned between the plate and the ramekin. Pick up that same bowl and place it fully and stably on the plate. | 17 → 25 |
| 3 | pick up the black bowl on the cookie box and place it on the plate | Locate the black bowl resting on top of the cookie box. Pick up that same bowl, lift it clear of the box, and place it fully and stably on the plate. | 15 → 31 |
| 7 | pick up the black bowl on the stove and place it on the plate | Locate the black bowl resting on the stove. Pick up that same bowl, lift it clear of the stove, and place it fully and stably on the plate. | 14 → 28 |
| 9 | pick up the black bowl on the wooden cabinet and place it on the plate | Locate the black bowl resting on top of the wooden cabinet. Pick up that same bowl, lift it clear of the cabinet, and place it fully and stably on the plate. | 15 → 31 |

전체 10개는 [`configs/libero_spatial_task_prompts_explicit.json`](../configs/libero_spatial_task_prompts_explicit.json)에 있다.
평균 길이가 15.7단어에서 26.8단어로 **1.7배** 늘었다.

### 1.4 프롬프트 템플릿

OpenVLA 서버는 다음 템플릿으로 프롬프트를 조립한다.

```python
prompt = f"In: What action should the robot take to {instruction.strip().lower()}?\nOut:"
```

원본 명령문은 문장 조각이라 템플릿에 자연스럽게 삽입된다.

```
In: What action should the robot take to pick up the black bowl on the stove
and place it on the plate?
```

재작성 명령문은 완결된 두 문장이므로 삽입 결과가 문법적으로 어긋난다.

```
In: What action should the robot take to locate the black bowl resting on the
stove. pick up that same bowl, lift it clear of the stove, and place it fully
and stably on the plate.?
```

`.lower()`로 대문자가 소실되고 문장 경계가 사라지며, 마침표와 물음표가
중복된다. 이는 템플릿의 구조적 제약이며 본 실험에서 분리하지 못한 교란
요인이다(6.2절).

---

## 2. 전체 결과

| 지표 | A | B | 변화 |
|---|---:|---:|---:|
| Task 성공 | 88 (17.6%) | 25 (5.0%) | −63건 |
| 연속 Level 10 | 32 (6.4%) | 11 (2.2%) | −21건 |
| 평균 stage level | 4.34 | 3.53 | −0.81 |
| 조기 종료 | 381 | 442 | +61 |
| IK 실패 에피소드 | 276 | 292 | +16 |
| 평균 applied steps | 85.9 | 92.0 | +6.1 |

두 성공 지표 모두 통계적으로 유의하게 하락했다. 에피소드가 더 오래 돌면서도
더 적게 성공했다는 것은, 정책이 목표에 도달하지 못한 채 더 오래 헤맸음을
뜻한다.

---

## 3. 태스크별 결과

| Task | 공간 단서 | A 성공 | B 성공 | A 평균level | B 평균level | Δ |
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

**task 6이 34에서 3으로 무너졌다.** A에서 최다 성공 태스크였던 것이 거의
전멸했다. task 8도 9에서 0이 되었다.

task 2와 task 4는 평균 level이 소폭 상승했으나 성공 건수는 각각 13→6, 1→0으로
감소했다. 후반 단계에 더 자주 도달했으나 완주로 이어지지 않았다는 뜻이다.

---

## 4. 단계별 분석

### 4.1 통과 수

| 단계 | A | B | Δ |
|---|---:|---:|---:|
| S1 목표 선택 | 488 | **424** | **−64** |
| S2 접근 | 489 | 427 | −62 |
| S3 pre-grasp 정렬 | 475 | **497** | **+22** |
| S4 삽입·접촉 | 278 | 240 | −38 |
| S5 폐쇄·안정 파지 | 231 | **135** | **−96** |
| S6 들어올리기 | 148 | 63 | −85 |
| S7 지지면 이탈 | 91 | 44 | −47 |
| S8 접시로 이송 | 75 | 39 | −36 |
| S9 정렬·하강 | 64 | 30 | −34 |
| S10 해제·안정화 | 47 | 13 | −34 |

두 지점이 특이하다.

**S1이 64건 감소했다.** S1은 "최초 파지 시도 대상이 명령이 지정한 그릇인가"를
판정한다. 이 단계의 실패는 **정책이 잘못된 물체를 향해 접근했음**을 의미한다.

**S3만 증가했다(+22).** 파지 자세 정렬 자체는 오히려 나아졌다. 그러나 S1에서
목표를 잘못 고른 에피소드가 늘었으므로, "엉뚱한 물체에 대해 정확히 정렬했다"고
읽는 것이 타당하다.

### 4.2 S1 실패의 분포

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
| 합계 | 12 | 76 |

**증가분 64건 중 67건이 task 7과 task 9에 집중된다.** 나머지 8개 태스크는
합쳐서 7건이다.

---

## 5. Task 7·9의 붕괴

### 5.1 두 태스크의 공통점

| | Task 7 | Task 9 |
|---|---|---|
| 지지 물체 | 스토브 | 나무 캐비닛 |
| A 평균 level | 3.86 | 3.00 |
| B 평균 level | **0.86** | **1.02** |
| B의 S1 실패 | 36 / 50 | 34 / 50 |

level 0은 S1 실패를 뜻한다. B에서 이 두 태스크는 **에피소드의 70%가 목표
그릇을 고르지도 못했다.**

### 5.2 명령문 대조

```
task 7
  A: pick up the black bowl on the stove and place it on the plate
     → 'stove' 1회

  B: Locate the black bowl resting on the stove. Pick up that same bowl,
     lift it clear of the stove, and place it fully and stably on the plate.
     → 'stove' 2회

task 9
  A: pick up the black bowl on the wooden cabinet and place it on the plate
     → 'cabinet' 1회

  B: Locate the black bowl resting on top of the wooden cabinet. Pick up that
     same bowl, lift it clear of the cabinet, and place it fully and stably
     on the plate.
     → 'cabinet' 2회
```

두 태스크 모두 **지지 물체가 두 번 언급된다.** "resting on the stove"와
"lift it clear of the stove"이다.

### 5.3 지지 물체 반복이 유일한 설명은 아니다

같은 구조를 가진 다른 태스크와 비교하면 단순하지 않다.

| Task | 지지 물체 | B에서 언급 횟수 | B의 S1 실패 |
|---:|---|---:|---:|
| 3 | cookie box / box | 1회 (`box`로 축약) | 0 |
| 5 | ramekin | 2회 | 1 |
| 7 | stove | 2회 | **36** |
| 9 | cabinet | 2회 | **34** |

task 5도 `ramekin`을 두 번 언급하지만 S1 실패가 1건뿐이다. 따라서
**반복 언급만으로는 설명되지 않는다.**

task 7·9와 task 5의 차이는 지지 물체의 시각적 크기다. 스토브와 캐비닛은
장면에서 가장 크고 대비가 높은 물체이며, 라메킨은 작다. 큰 물체를 두 번
언급했을 때 정책의 주의가 그쪽으로 이동했을 가능성이 있으나, **본 실험은 이
가설을 검증하지 않았다.**

---

## 6. 해석

### 6.1 확인된 것

**파인튜닝된 VLA에서 명령문 재작성은 성능을 개선하지 않았다.** 오히려
Task 성공률이 17.6%에서 5.0%로 하락했다(z = −6.29, p < 0.0001).

`openvla-7b-finetuned-libero-spatial`은 LIBERO 원본 명령문으로 파인튜닝된
체크포인트다. 학습 시 관측한 문장 형태에 강하게 적응되어 있으며, 의미가
동일하더라도 표현이 달라지면 성능이 저하된다.

**언어 이해에 개선 여지가 없었다.** 사전 진단에서 A의 S1 통과율은 97.6%였다.
공간 지시로 올바른 그릇을 고르는 능력은 이미 포화 상태였으므로, 명령문을
명확히 해서 얻을 것이 구조적으로 없었다. 실제로는 그 포화 상태를 무너뜨리는
결과가 되었다.

**하락이 언어 단계에서 시작되었다.** S1 실패가 12건에서 76건으로 6.3배
증가했다. 이는 물리나 제어의 문제가 아니라 목표 물체 식별의 문제다.

### 6.2 분리하지 못한 교란 요인

**프롬프트 템플릿과의 부정합.** 1.4절에서 서술했듯 재작성 명령문은 템플릿에
삽입될 때 문법이 깨진다. 따라서 관측된 하락이 다음 중 어느 것에 기인하는지
본 실험은 구분하지 못한다.

- 명령문 내용의 변화 (어휘·구조)
- 명령문 길이의 증가 (15.7 → 26.8 단어)
- 템플릿 삽입 시의 문법 파괴 (`.?`, 대문자 소실)

이를 분리하려면 원본과 같은 문장 조각 형태를 유지하면서 어휘만 바꾸는 조건이
추가로 필요하다.

**단일 프롬프트 변형.** 본 실험은 하나의 재작성 방식만 검증했다. 다른 방식이
개선을 낼 가능성을 배제하지 않는다. 다만 S1이 이미 97.6%였다는 점에서 큰
개선 여지는 없어 보인다.

### 6.3 남은 병목은 변하지 않았다

두 조건 모두 S4(삽입·접촉)가 최다 실패 단계다.

| 단계 | A 최초 실패 | B 최초 실패 |
|---|---:|---:|
| S4 | 185 | 183 |
| S5 | 121 | 138 |

**접촉 단계의 병목은 프롬프트와 무관하다.** 이 시스템의 주된 격차는 언어가
아니라 물리·접촉 영역에 있다는 기존 진단이 유지된다.

---

## 7. 한계

**태스크당 초기 배치가 1종이다.** 본 실험은 태스크별로 고정된 배치를 50회
반복한다. LIBERO 표준은 50가지 배치를 각 1회 평가한다. 고정 배치는 배치 변동에
대한 일반화를 요구하지 않으므로 **더 유리한 조건**이며, 두 조건 모두 동일하게
적용되므로 A/B 비교 자체는 유효하다. 다만 절대 성공률을 원본 LIBERO의 84.7%와
직접 비교해서는 안 된다.

**순수 closed-loop 평가가 아니다.** 파지 전이 시 하네스가 최대 60 물리스텝의
수렴 대기를 수행하며, 그 동안 정책은 새 관측을 받지 못한다. 목표는 정책
출력에서만 유도되며 물체 좌표를 참조하지 않음을 로그로 확인했다.

**성공 판정이 두 가지다.** Task 성공(러너의 배치 판정)과 연속 Level 10(S1–S10
전 단계 통과)의 차이는 주로 조기 종료에 기인한다. 배치 성공 판정이 나면
에피소드가 즉시 끝나 후반 단계의 관측 증거가 `unknown`으로 남는다. 두 지표
모두 같은 방향으로 하락했으므로 결론은 지표 선택에 의존하지 않는다.

**표본 크기.** 태스크당 50 에피소드는 태스크 단위 결론을 내리기에 충분하지
않다. 전체 500 에피소드 기준의 결론만 통계적으로 뒷받침된다.

---

## 8. 재현

### 8.1 환경

| 항목 | 값 |
|---|---|
| Isaac Sim | 6.0.1 (linux-x86_64) |
| GPU | NVIDIA RTX 5090 32 GB, driver 580.65.06, CUDA 13.0 |
| PyTorch | 2.7.1+cu128 |
| transformers | 4.40.1 |

### 8.2 실행

```bash
# 정책 서버 (A/B 공용, 재시작하지 않음)
python bridge/openvla_server.py \
  --model openvla/openvla-7b-finetuned-libero-spatial \
  --unnorm-key libero_spatial \
  --host 127.0.0.1 --port 8000 \
  --device cuda --dtype bfloat16 \
  --center-crop --square-crop --center-crop-area 0.35

# A/B 순차 실행 + 조건별 S0-S10 평가 + 비교
bash scripts/run_prompt_ab.sh 50
```

스크립트는 시작 전에 두 YAML이 instruction 외에 동일한지 검증하고, 각 조건
종료 시 프롬프트가 실제로 사용되었는지 로그에서 확인한다.

### 8.3 데이터

| 자료 | 경로 |
|---|---|
| A 조건 원자료 | `data/base/summary.json` |
| A 조건 S0–S10 | `data/base_evaluation/` |
| B 조건 원자료 | `data/explicit/summary.json` |
| B 조건 S0–S10 | `data/explicit_evaluation/` |
| 명령문 정의 | `configs/libero_spatial_task_prompts_explicit.json` |
| 실행 로그 | `logs/prompt_ab_main.log` |

본 보고서의 모든 수치는 위 원자료에서 재계산할 수 있다.
