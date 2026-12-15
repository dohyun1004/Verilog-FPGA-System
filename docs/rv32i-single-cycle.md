# RV32I Single-Cycle CPU — 설계·검증 정리

서도현 · 대한상공회의소 서울기술교육센터 AI 시스템반도체 설계 2기

SystemVerilog로 학습한 RV32I 싱글사이클 CPU의 **명령어 해석 → 데이터 경로 → 제어 신호 → 상태 갱신**을 정리한다. 개인 실습 프로젝트 `261209_rv32i`와 발표에서 다룬 PC 제어, 즉시값 생성, write-back 선택, 데이터 메모리 연결을 중심으로 구성했다.

> **현재 공개 범위:** 이 문서는 개인 실습·발표 기록을 바탕으로 작성했다. 이 저장소에는 본인의 RV32I RTL·테스트벤치·ROM·파형·실행 로그가 아직 올라오지 않았다. 아래 동작표는 설계 이해와 검증 기준이며, 명령어 전체 PASS 또는 ISA 적합성 검증 결과를 뜻하지 않는다.

## 1. 목표와 환경

| 항목 | 내용 |
|---|---|
| 구조 | 32비트 RV32I 싱글사이클 CPU 학습 설계 |
| 언어 | SystemVerilog |
| 개인 실습 환경 | VCS / Verdi, Linux 터미널·vi, Makefile |
| 주요 분석 범위 | R/I/S/B/U/J 형식, Load/Store, 분기·점프, write-back |
| 핵심 연결 | Control Unit + Datapath + Instruction/Data Memory |
| 검증 방법 | 명령어·제어 신호·중간값·레지스터/메모리 갱신·PC를 파형과 대조 |

싱글사이클은 한 명령어의 조합 연산을 한 클록 주기 안에 완료하고, 클록 에지에서 PC·레지스터·쓰기 메모리 등 상태를 갱신하는 구조다. 실제 주기는 가장 긴 조합 경로의 지연에 제약된다.

## 2. 전체 구조

```mermaid
flowchart TD
    PC["PC"] --> IM["Instruction Memory"]
    IM --> CU["Control Unit"]
    IM --> RF["Register File"]
    IM --> IG["Immediate Generator"]
    RF --> EX["ALU · 비교"]
    IG --> EX
    EX --> DM["Data Memory"]
    EX --> WB["Write-back 선택"]
    DM --> WB
    WB --> RF
    CU -. "연산 · 쓰기 · 선택" .-> EX
    CU -. "메모리 제어" .-> DM
    CU -. "결과 선택" .-> WB
    EX --> NPC["Next PC 선택"]
    IG --> NPC
    PC --> NPC
    NPC --> PC
```

그림은 기능 관계를 나타낸다. PC+4·U형 즉시값 등 추가 write-back 경로와 정확한 포트 배치는 최종 RTL에 맞춰 확인한다. 모든 명령어가 Data Memory를 거치는 것은 아니다.

| 블록 | 역할 | 개인 실습에서 연결해 볼 이름 |
|---|---|---|
| CPU top | 제어부와 데이터 경로 연결 | `rv32i_cpu.sv` |
| Control Unit | opcode·funct 해석, 쓰기/선택 제어 | `rv32i_control_unit.sv` |
| Datapath | 연산·비교·PC·write-back 연결 | `rv32i_datapath.sv` |
| 명령어 메모리 | PC에 해당하는 명령어 출력 | `instruction_mem.sv` |
| 데이터 메모리 | 주소·쓰기 데이터·크기별 접근 | `data_mem.sv` |
| Register File | rs1/rs2 읽기, rd 쓰기, x0 처리 | `register_file.sv` |
| 공통 정의 | opcode 등 상수 관리 | `rv32i_pkg` |

위 파일·이름은 실습 기록 기준이다. 실제 업로드 후 모듈 선언·인스턴스·파일 목록을 일치시킨다.

## 3. 명령어별 데이터 경로

| 명령어 그룹 | 연산·주소 계산 | 저장 대상 | 다음 PC |
|---|---|---|---|
| R형 연산 | rs1과 rs2를 ALU로 연산 | rd ← ALU 결과 | PC+4 |
| I형 연산 | rs1과 즉시값을 ALU로 연산 | rd ← ALU 결과 | PC+4 |
| Load (I형 인코딩) | 주소 = rs1 + imm_I | rd ← 메모리 읽기·확장 결과 | PC+4 |
| Store (S형) | 주소 = rs1 + imm_S, 데이터 = rs2 | Data Memory | PC+4 |
| Branch (B형) | rs1/rs2 비교 | 일반적으로 rd 쓰기 없음 | 성립: PC+imm_B / 불성립: PC+4 |
| LUI (U형) | imm_U 생성 | rd ← imm_U | PC+4 |
| AUIPC (U형) | 현재 PC + imm_U | rd ← PC+imm_U | PC+4 |
| JAL (J형) | 점프 주소 = 현재 PC + imm_J | rd ← 현재 PC+4 | 점프 주소 |
| JALR (I형) | 점프 주소 = (rs1+imm_I) & ~1 | rd ← 현재 PC+4 | 점프 주소 |

- 수업에서 Load를 IL형으로 부르더라도 명령어 인코딩 형식은 I형이다.
- **JALR는 점프 명령이지만 인코딩은 I형**이다.
- R형 연산과 I형 연산은 opcode가 다르다. 같은 ALU를 공유하므로 입력 선택과 연산 decode를 함께 확인한다.
- Store는 명령어 동작을 뜻한다. 본인 RTL에 실제 `store`라는 신호가 있는지는 별도 확인하며, 메모리 쓰기는 `dwe` 등 실제 포트명으로 설명한다.

## 4. 핵심 설계 포인트

### PC — 순차 실행·분기·점프

기본 경로는 PC+4다. 조건 분기는 `branch`와 비교 결과 `b_taken`을 함께 확인한다. JAL은 PC 기준, JALR는 rs1 기준으로 목표 주소를 만든다.

**파형 확인:** 현재 PC → 명령어 → 비교/점프 제어 → 목표 주소 → 다음 에지 PC. 분기 성립·불성립을 둘 다 시험한다. JAL/JALR에서는 PC 이동과 rd의 PC+4 저장을 동시에 확인한다.

### Immediate Generator — 흩어진 비트를 재조합

아래는 규칙을 설명하는 표기이며, 본인 RTL을 전사한 코드는 아니다. `instr`는 32비트 명령어다.

```systemverilog
imm_I = {{20{instr[31]}}, instr[31:20]};
imm_S = {{20{instr[31]}}, instr[31:25], instr[11:7]};
imm_B = {{19{instr[31]}}, instr[31], instr[7],
         instr[30:25], instr[11:8], 1'b0};
imm_U = {instr[31:12], 12'b0};
imm_J = {{11{instr[31]}}, instr[31], instr[19:12],
         instr[20], instr[30:21], 1'b0};
```

I/S/B/J는 부호 확장을 확인하고, U형은 하위 12비트를 0으로 채운다. B/J 즉시값에는 최하위 0이 이미 들어가므로 PC 계산에서 다시 두 배로 만들지 않는다.

### Write-back MUX — 최종 결과의 출처

| 결과 출처 | 사용하는 동작 |
|---|---|
| ALU 결과 | R/I형 산술·논리 |
| Data Memory 읽기값 | Load |
| U형 즉시값 | LUI |
| 현재 PC + U형 즉시값 | AUIPC |
| 현재 PC + 4 | JAL/JALR 링크 |

개인 실습에서 기존 write-back 선택 경로를 확장하고 연결을 수정했다. **최종 선택값 인코딩·입력 수는 본인 RTL 기준으로 확정**해야 한다. 참고 저장소는 5입력·3비트 선택을 사용하므로, 본인 실습의 중간 4입력 버전과 그대로 대응시키지 않는다.

### Data Memory — 주소와 저장할 값을 구분

- `daddr`: ALU로 계산한 유효 주소.
- `dwdata`: Store에서 저장할 rs2 데이터.
- `dwe`: 메모리 쓰기 허용.
- 메모리 읽기 결과: Load의 write-back 경로로 전달.
- 바이트 주소에서 워드 배열 인덱스·바이트 위치를 분리한다. 접근 크기, 정렬, signed/unsigned 확장도 검증한다.
- 개인 실습의 `itype` 같은 포트는 실제 선언을 확인한 뒤 의미를 설명한다. 참고 저장소의 `mem_mode`와 이름만 바꿔 동일 신호로 간주하지 않는다.

## 5. 개인 실습의 수정·점검 기록

| 항목 | 정리한 내용 | GitHub에서 남길 근거 |
|---|---|---|
| wb_mux 연결 | 선택 경로와 입력 폭·선택 폭을 맞추는 수정 | 최종 RTL, LUI/AUIPC/Load/JAL 파형 |
| 메모리 인터페이스 | daddr·dwdata 출력과 데이터 메모리 연결 수정 | CPU top ↔ datapath ↔ memory 포트 |
| opcode 이름 | OP_UTYPE 오타와 OP_ULTYPE/OP_UATYPE 정의 구분 점검 | rv32i_pkg와 Control Unit |
| PC 관련 선언 | pc_imm 중복 선언 경고 점검 | 수정 diff·컴파일 로그 |
| ROM 파일 | readmem 파일 경로·실행 위치 점검 | 실제 ROM 파일과 실행 명령 |
| instr_rom[7]/[9] | 교수 예제와 값 불일치를 확인하던 항목 | 최종 명령어·주소·기대값 대조 |

본인 기록에는 wb_mux·데이터 메모리 수정 후 시뮬레이션 실행이 확인돼 있다. 다만 현재 저장소에 로그와 파형이 없어 전체 명령어 검증 완료, coverage 수치, 완전한 RV32I 지원으로 확대해 기재하지 않는다.

## 6. 검증 계획과 파형 읽기

| 시나리오 | 확인 신호·값 | 기대 동작 |
|---|---|---|
| R/I형 대표 연산 | 명령어, ALU 입력/결과, rd, write enable | 기대 계산값을 rd에 기록 |
| Load/Store | daddr, dwdata, dwe, 읽기값, rd | 계산 주소에 쓰고 해당 값을 읽음 |
| Branch 성립/불성립 | branch, b_taken, PC, 목표 주소 | 분기 주소 / PC+4를 각각 선택 |
| LUI/AUIPC | imm, 현재 PC, write-back 값 | imm / PC+imm 구분 |
| JAL/JALR | 목표 주소, 다음 PC, 링크 값 | 목표로 이동하고 rd에 PC+4 기록 |
| x0 보호 | rd=0인 연산·점프 후 x0 | 항상 0 유지 |
| 부호·경계 | 음수 즉시값, signed/unsigned 비교 | 확장·비교 결과 일치 |

대표 명령어마다 **명령어 → 제어 신호 → 데이터 → 저장 결과 → 다음 PC** 순서로 읽는다. 클록 에지의 논블로킹 갱신 전후를 구분해 샘플링한다.

실습 실행 흐름은 `make comp` → `make sim` → `make verdi`다. 실제 Makefile·소스 목록·ROM 위치를 먼저 맞춘다. 이 문서만으로 바로 실행할 수 있는 프로젝트 패키지는 아직 제공하지 않는다.

**현재 증거 상태**
- 설계·발표 기록 기반 설명: 정리 완료.
- 본인 RTL/TB/ROM 및 Makefile: 업로드 대기.
- 컴파일 로그·대표 파형: 업로드 대기.
- 명령어별 자동 비교 결과·coverage: 공개 근거 없음.
- 누적합·버블정렬: 참고 저장소의 사례이며 본인 검증 결과로 포함하지 않음.

## 7. 참고 자료와 차이

[참고 프로젝트: minbeddedsystem/RV32I_SingleCycle](https://github.com/minbeddedsystem/RV32I_SingleCycle)

참고 README의 개요·아키텍처·명령어별 경로·검증·트러블슈팅 구성을 바탕으로 **본인 실습 중심의 문서 구조**를 작성했다. 참고 코드·그림·날짜·검증 수치를 본인 구현으로 복사하지 않았다.

참고 RTL과 README를 대조할 때 다음 차이도 확인했다.

- README의 “R/I형이 같은 opcode” 설명은 잘못된 표현이다. 서로 다른 opcode를 사용한다.
- 참고 JALR 경로는 rs1+imm을 계산하지만 최하위 비트 0 처리가 보이지 않는다. 본인 RTL에서는 해당 규칙을 별도로 확인한다.
- 참고 SRA 구현은 `>>`를 사용한다. 산술 우측 시프트는 signed 피연산자와 `>>>` 사용 여부를 확인해야 한다.
- 참고 SLL은 전체 rs2를 shift 값으로 사용한다. RV32 레지스터 시프트에서는 하위 5비트 처리를 확인한다.

이 항목은 참고 코드 검토 사항이다. 도현의 RTL에 같은 오류가 있다고 판단한 내용은 아니다.

[기존 FPGA 통합 프로젝트로 돌아가기](../README.md)
