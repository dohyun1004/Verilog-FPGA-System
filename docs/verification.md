# 🧪 Simulation & Verification

## 이번 실행 결과

- 실행기: **Icarus Verilog 12.0** (SystemVerilog, -g2012).
- DUT: 업로드한 RTL. `rtl/` 원본은 변경하지 않았다.
- 타입별 대표 시나리오 **45개 중 44개 정상 PASS**, **JALR 홀수 주소 문제 1개 재현**.
- 버블소트 원본 ROM 구성: 실패.
- 버블소트 검증 사본: Instruction ROM 깊이만 64→128워드로 바꿔 PASS.
- 정적 분석: 기존 pyslang 검사 오류 0 · 경고 41. 동작 시뮬레이션 결과와 별개다.
- VCS/Verdi에서 같은 결과를 새로 측정한 것은 아니다.

## 타입별 비교

| 항목 | 대표 테스트 수 | 비교 기준 | 결과 |
|---|---:|---|---|
| R-type | 10 | rd 결과, PC+4 | ✅ 10 PASS |
| I-type | 9 | 즉시값·shift·signed/unsigned 결과, PC+4 | ✅ 9 PASS |
| Load | 5 | LB/LH/LW/LBU/LHU, 원본 값 0x89ABCDEF | ✅ 5 PASS |
| Store | 3 | SB/SH/SW, 쓰기 후 워드와 미변경 바이트 | ✅ 3 PASS |
| Branch | 12 | 6조건 각각 taken/not-taken, PC+8/PC+4 | ✅ 12 PASS |
| U-type | 2 | LUI=0x12345000 / AUIPC=0x12345020 (PC=32) | ✅ 2 PASS |
| Jump | 2 | JAL·짝수 주소 JALR: 링크 PC+4와 목표 PC | ✅ 2 PASS |
| x0 | 1 | 쓰기 차단 후 x0를 읽어 0 확인 | ✅ 1 PASS |
| JALR 경계 | 1 | 목표합 0x45 → 규칙상 PC=0x44 | ⚠️ 실제 PC=0x45, 문제 재현 |

45개는 대표 입력 벡터 수다. 모든 레지스터·즉시값·메모리 주소·정렬·예외 조합을 탐색한 결과가 아니다.
테스트는 현재 상태를 초기화하고 한 명령어 실행 후 posedge+1ns에 저장값과 PC를 비교한다. x0 검사는 다음 명령어의 읽기 결과까지 확인한다.
현재 TB에서 1ns는 NBA 갱신 후 값을 관찰하기 위한 테스트벤치 샘플링 여유다. CPU의 회로 지연을 1ns로 모델링했다는 뜻은 아니다.

[전체 타입별 로그](results/directed-result.log) · [테스트 생성기](../tests/generate_directed.py) · [생성된 TB](../tests/tb_directed.sv)

## 🫧 우리 Bubble Sort

[C 소스](../examples/bubble_sort.c):
- 입력: `int data[6] = {5,3,1,2,4};`
- 호출: `bubble_sort(data,5)`
- 교환 조건: `arr[j] < arr[j+1]` → **내림차순**
- 기대 최종 배열: **5,4,3,2,1,0**. 여섯 번째 원소는 0으로 초기화되고 정렬에서 제외.
- 상수: `lui=0x12345678`
- 마지막 `while(1)`: ROM의 PC=116(0x74), `jal x0,0` 자기 반복과 대조.

기존 `rtl/rv32i_instr.rom` 107워드를 실행했다. 이번 검증에서 C를 다시 크로스 컴파일하지 않았으며, ROM 생성 당시의 컴파일러·최적화 옵션은 제공되지 않았다.

### 원본 / 검증용 사본

| 실행 조건 | 결과 | 관찰 |
|---|---|---|
| 원본 instr_rom[0:63] | ❌ FAIL | readmemh 초과 경고, 10,000사이클 내 종료 루프 미도달, 정렬·상수 저장 불일치 |
| 검증 사본 instr_rom[0:127] | ✅ PASS | 같은 CPU·메모리·ROM 데이터, 451사이클 관찰 후 종료 루프 연속 3회 확인 |

검증 사본은 `tests/run_verification.py`가 `sim/instruction_mem_expanded.sv`로 만든다. 원본 파일은 덮어쓰지 않는다. 128워드에 107워드만 로드하므로 부족 워드 경고가 발생하지만, 테스트가 실행하는 범위는 로드한 107워드 내에서 확인한다.

### 최종 메모리 비교

| 바이트 주소 | 변수 | 기대값 | 실제값 |
|---|---|---|---|
| 212 (0xD4) | data[0] | 5 | 5 ✅ |
| 216 (0xD8) | data[1] | 4 | 4 ✅ |
| 220 (0xDC) | data[2] | 3 | 3 ✅ |
| 224 (0xE0) | data[3] | 2 | 2 ✅ |
| 228 (0xE4) | data[4] | 1 | 1 ✅ |
| 232 (0xE8) | data[5] | 0 | 0 ✅ |
| 236 (0xEC) | lui | 0x12345678 | 0x12345678 ✅ |

주소는 현재 ROM 프로그램의 스택 배치 기준이며, C를 다시 컴파일하면 달라질 수 있다.
[원본 실패 로그](results/bubble-original-result.log) · [확장 ROM 통과 로그](results/bubble-result.log) · [Bubble Sort TB](../tests/tb_bubble_sort.sv)

## 재실행

Python 3와 Icarus Verilog 12.0이 설정된 환경에서 저장소 루트에서 실행한다.

```sh
python3 tests/run_verification.py
```

세 실행을 순서대로 재현한다: 대표 명령어 → 원본 버블소트 → 확장 ROM 버블소트.
스크립트의 성공 종료는 **44개 PASS·JALR 알려진 문제·원본 ROM 실패·확장 ROM 성공이 모두 같은 방식으로 재현됨**을 뜻한다. 원본 RTL의 모든 문제가 해결됐다는 판정은 아니다.
상세 로그·JSON 결과는 sim/에 생성된다.

VCS/Verdi 실습에서는 기존 실행도 사용할 수 있다.

```sh
make comp
make sim
make verdi
```

기본 Makefile은 관찰용 tb_rv32i를 실행한다. 이번 self-checking 검증은 별도 tests/ 경로와 위 Python 스크립트를 사용한다.
FSDB 설정은 설치 환경에 맞춰 적용하며, 기본 관찰용 TB는 VCD를 생성한다.

## 파형 확인 순서

PC → instr → rf_we/alusrc/alu_control/wbsrc → RD1/RD2/imm_ext → alu_result·메모리 → wb_mux → 다음 PC.
실제 저장값은 posedge 후 NBA 갱신 이후에 비교한다. negedge에 보이는 write-back 후보를 저장 완료로 판단하지 않는다.

[🏠 프로젝트 메인](../README.md)
