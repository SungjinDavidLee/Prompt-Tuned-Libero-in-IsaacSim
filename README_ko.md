# 프롬프트 재작성이 파인튜닝된 VLA에 도움이 되는가

[English](README.md) | [한국어](README_ko.md)

Isaac Sim의 LIBERO-Spatial에서 수행한 통제 A/B 실험. 두 조건 사이에서 다른
것은 명령문 텍스트뿐이며, 모델·서버 프로세스·브리지·seed·물체 배치는 동일하다.

## 결과 요약

| 지표 | A 원본 | B 재작성 | 변화 |
|---|---:|---:|---:|
| Task 성공 | 88 / 500 (**17.6%**) | 25 / 500 (**5.0%**) | **−71.6%** |
| 연속 Level 10 | 32 / 500 (6.4%) | 11 / 500 (2.2%) | −65.6% |
| 평균 stage level | 4.34 | 3.53 | −0.81 |
| S1 실패 (잘못된 그릇) | 12 | **76** | **6.3배** |

두 비율 검정: Task 성공 z = −6.29 (p < 0.0001), Level 10 z = −3.27 (p < 0.01).

## 핵심 결과

**1. 더 명확한 명령문이 성능을 떨어뜨렸다.** 10개 명령문 전부를 목표를 더
명시적으로 지시하고 들어올리기·배치 조건을 분리하도록 재작성한 결과, Task
성공률이 3분의 1 이하로 하락했다. 이 체크포인트는 LIBERO 원본 표현으로
파인튜닝되어 그 형태에 강하게 적응해 있다.

**2. 하락은 제어가 아니라 언어 접지 단계에서 시작됐다.** S1은 최초 파지 시도
대상이 명령이 지정한 그릇인지를 판정한다. S1 실패가 12건에서 76건으로 6.3배
증가했다. S3(pre-grasp 정렬)만 유일하게 개선됐는데, 이는 팔이 **엉뚱한 물체에
대해 정확히 정렬했다**는 해석과 부합한다.

**3. 두 태스크가 거의 전부를 설명한다.** task 7(스토브 위)과 task 9(캐비닛
위)가 S1 증가분 64건 중 67건을 차지하며, 평균 stage level이 각각 3.86 → 0.86,
3.00 → 1.02로 떨어졌다. 두 재작성 모두 크기가 큰 지지 물체를 두 번 언급한다.
다만 task 5도 지지 물체를 반복하지만 영향이 없어, 반복 언급만으로는 설명되지
않는다.

**4. 애초에 개선 여지가 없었다.** A 조건에서 S1 통과율은 이미 97.6%였다. 이
시스템의 병목은 언어가 아니라 접촉(S4, 55.6%)이며, 그 사실은 변하지 않았다.
S4 최초 실패는 A에서 185건, B에서 183건이다.

## 문서

| 문서 | 내용 |
|---|---|
| [`docs/prompt_ab_report_ko.md`](docs/prompt_ab_report_ko.md) | 전체 보고서 (한국어) |
| [`docs/prompt_ab_report_en.md`](docs/prompt_ab_report_en.md) | 전체 보고서 (영어) |
| [`docs/prompt_design.md`](docs/prompt_design.md) | 재작성 명령문 10개와 T1–T10 매핑 |

## 저장소 구조

```
.
├── README.md / README_ko.md
├── docs/          보고서 및 프롬프트 설계
├── data/          두 조건의 원자료와 S0-S10 평가
├── configs/       명령문 정의 (YAML + JSON)
├── scripts/       A/B 실행기, 조립
├── logs/          실행 로그 및 대표 에피소드 로그
└── figures/       생성 그래프
```

## 관련 저장소

| 저장소 | 내용 |
|---|---|
| [Libero-Spatial-in-IsaacSim](https://github.com/SungjinDavidLee/Libero-Spatial-in-IsaacSim) | 최초 Isaac Sim 재현, 43/500 (8.6%) |
| [Libero-Spatial-Failure-Analysis-in-IsaacSim](https://github.com/SungjinDavidLee/Libero-Spatial-Failure-Analysis-in-IsaacSim) | S0–S10 프로토콜, 48/500 (9.6%) |
| [Tuned-Libero-in-IsaacSim](https://github.com/SungjinDavidLee/Tuned-Libero-in-IsaacSim) | 하네스 종료 정책 수정, 88/500 (17.6%). 본 연구의 A 조건 |
| 본 저장소 | 프롬프트 A/B, 재작성 조건 25/500 (5.0%) |

## 범위와 한계

- 태스크당 초기 배치 1종을 50회 반복한다. LIBERO 표준(50배치 각 1회)보다
  **유리한 조건**이며 두 조건에 동일하게 적용되므로 A/B 비교는 유효하다.
  다만 절대 성공률은 원본 LIBERO의 84.7%와 직접 비교할 수 없다.
- 재작성 명령문은 완결된 두 문장이라 OpenVLA 프롬프트 템플릿에 삽입될 때
  문법이 깨진다. 명령문 내용·길이·템플릿 부정합이 분리되지 않았다.
  보고서 6.2절 참조.
- 파지 전이 시 하네스 측 수렴 대기가 있어 순수 closed-loop 평가가 아니다.

## 라이선스

MIT. LIBERO와 OpenVLA도 MIT 라이선스다.
