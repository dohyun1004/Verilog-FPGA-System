# 🧪 실행·검증 기록

## 현재 상태
| 항목 | 상태 |
|---|---|
| ZIP의 RTL·ROM·mem·bak 10개 파일 업로드 | 원본 보존 |
| 모듈·포트·wbsrc·메모리 구조 대조 | 소스 검토 |
| 전체 BD + 명령어별 그림 9개 | 데이터 경로별 정리 |
| ROM 깊이 | 107워드 데이터 / 64워드 배열 불일치 발견 |
| 추가 TB | 클록·reset·실행 추적·종료 기능, 신규 작성 |
| VCS/Verdi 실행 | 사용 환경에서 실행 필요 |
| SystemVerilog 정적 분석 | pyslang 12.2.0, 기본 timescale 1ns/1ps: 오류 0 · 경고 41 |
| 전체 명령어 PASS·coverage·정렬 성공 | 이번 작업에서 측정하지 않음 |

## VCS 환경에서 실행
저장소 루트에서 실행한다. ROM 읽기 경로가 ./rtl/rv32i_instr.rom으로 고정돼 있다.
```sh
make comp
make sim
make verdi
```
Makefile은 패키지 우선 컴파일과 SIM_ROM/VCS/SIGNAL_DEBUG를 명시한다. Verdi FSDB 플러그인은 설치 환경별로 다르므로 기본 TB는 표준 VCD를 만든다. FSDB 설정이 있는 기존 실습 Makefile과 합칠 때 해당 옵션을 유지한다.
라이선스와 명령 경로가 준비돼 있어야 한다. ROM 깊이 불일치를 먼저 해결한다.

## 파형 신호 묶음
| 그룹 | 실제 신호·계층 |
|---|---|
| Clock/Reset/PC | clk, rst, dut.instr_addr |
| 명령어 | dut.instr |
| 제어 | dut.U_RV32I_CPU.rf_we, alusrc, alu_control, wbsrc, branch, jal, jalr |
| 레지스터·연산 | dut.U_RV32I_CPU.U_RV32I_DATAPATH.RD1, RD2, imm_ext, alu_result, wb_mux |
| 메모리 | dut.daddr, dut.dwdata, dut.drdata, dut.dwe, dut.itype |
| PC 선택 | Datapath.U_PC의 pc_4, pc_imm, pc_next, b_taken |

TB는 negedge에서 현재 명령어·write-back 후보를 기록한다. **이 기록은 다음 posedge의 저장이 완료됐다는 판정이 아니다.** 실제 저장값은 posedge 후 NBA 갱신 이후에 비교한다.

## 검증 시나리오
| 대상 | 입력·확인 | 기대 |
|---|---|---|
| R/I형 | ADD/SUB, 논리, signed/unsigned, shift 0·31 | rd와 기대 계산값 일치 |
| Store/Load | SB/SH/SW 후 LB/LBU/LH/LHU/LW | 바이트 순서·확장·보존 바이트 확인 |
| Branch | 6조건 각각 성립·불성립 | 목표 PC / PC+4 |
| LUI/AUIPC | 같은 U형 즉시값, 서로 다른 PC | imm / PC+imm |
| JAL/JALR | 링크·목표, JALR 홀수 목표 | rd=PC+4, 올바른 목표 |
| x0 | rd=0인 산술·점프 | x0 읽기 항상 0 |
| reset | 클록 중간 rst 활성화 | PC 즉시 0 |
| 프로그램 | 전체 ROM 로드, 스택·배열 범위 | 최종 값·반복 종료를 독립 기대값과 비교 |

기본 ROM에는 배열 초기화·함수 호출·분기·스택 접근을 포함한 명령어열이 있다. 이를 실행한 최종 정렬 결과나 C 소스의 정체는 시뮬레이션과 원본 소스로 확인하기 전까지 성공으로 기록하지 않는다.

[🏠 프로젝트 메인](../README.md)

## 이번 정적 분석 범위
패키지 우선 소스 목록과 신규 TB를 pyslang으로 분석했다. 기본 timescale 1ns/1ps에서 오류 0개·경고 41개였다. 주요 경고는 enum/logic case 비교, default 생략, 들여쓰기, signed 결과 대입이다. 기본값이 선행하는 case의 default 경고를 곧바로 latch 발생으로 해석하지 않는다. 이는 VCS 실행·ROM 로드·프로그램 결과 검증을 대신하지 않는다. [전체 진단](static-check.txt)
