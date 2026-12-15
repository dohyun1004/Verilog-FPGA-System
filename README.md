# RV32I Single-Cycle CPU

**SystemVerilog로 작성한 32비트 싱글사이클 RISC-V CPU의 RTL·데이터 경로·제어 신호·검증 기록을 정리한 프로젝트입니다.**

서도현 · 대한상공회의소 서울기술교육센터 AI 시스템반도체 설계 2기

| 항목 | 내용 |
|---|---|
| 설계 | RV32I 명령어 서브셋, Single Cycle |
| 최상위 모듈 | `rv32i_top` — [rtl/rv32i.sv](rtl/rv32i.sv) |
| 구현 언어 | SystemVerilog |
| 개인 실습 도구 | VCS / Verdi, Linux·vi, Makefile |
| 주요 구성 | Control Unit · Datapath · Instruction ROM · Data Memory |
| Register File | x1~x31 저장, x0 읽기 0·쓰기 차단 |
| Write-back | 5입력 MUX, 3비트 `wbsrc` |
| Data Memory | 256바이트, little-endian |
| 소스 기준 | 업로드한 `rtl(2).zip`; 원본 RTL·메모리·백업 파일 포함 |

> **현재 상태:** 실제 RTL을 업로드하고 코드 기준으로 문서를 대조했다. 제공 ROM은 107워드인데 Instruction Memory는 64워드이므로 프로그램 전체 실행 전에 수정이 필요하다. 정적 분석은 오류 0개·경고 41개였다. 테스트벤치·실행 명령은 보조 자료로 추가했으며, 이 환경에서 VCS 시뮬레이션 PASS를 새로 확인한 결과는 아니다. [점검 사항](docs/troubleshooting.md)

[전체 구조](docs/architecture.md) · [명령어별 경로](docs/instruction-paths.md) · [검증·실행](docs/verification.md) · [점검 사항](docs/troubleshooting.md) · [그림 출처](docs/references.md)

## 프로젝트 목표

명령어를 opcode·funct3·funct7로 해석하고, 레지스터와 즉시값을 선택해 연산한 뒤 결과를 레지스터 또는 메모리에 저장한다. 분기·점프는 다음 PC를 변경하며, JAL/JALR에서는 복귀 주소 PC+4도 저장한다.

싱글사이클의 핵심은 **한 클록 주기 안의 조합 경로와 클록 에지에서의 상태 갱신을 연결해 이해하는 것**이다.

## 전체 블록 다이어그램

![RV32I Core CPU](docs/images/RISCV_SingleCycle.png)

*그림: [minbeddedsystem 원본](https://github.com/minbeddedsystem/RV32I_SingleCycle/blob/main/images/RISCV_SingleCycle.png)의 색상 변경본. 원본 배치·연결·표기를 유지했다. 실제 RTL의 이름 대응은 아래 표와 상세 문서 참고.*

| 참고 그림 | 본인 RTL |
|---|---|
| `instr_code` / `instr_addr` | `instr` / `instr_addr` |
| `alusrc_sel` | `alusrc` |
| `rf_src_sel` | `wbsrc[2:0]` |
| `imm_extend` | `imm_ext` |
| `mem_mode` | `itype[2:0]` |
| RS1 / RS2 | `RD1` / `RD2` |
| `daddr`, `dwdata`, `drdata`, `dwe` | 같은 이름으로 CPU와 Data Memory 연결 |

**메모리 차이:** 참고 설계는 워드 배열에서 byte/halfword를 선택한다. 본인 `data_mem`은 8비트 배열을 직접 바이트 주소로 접근한다. 그림은 기능 경로 참고용이며 이 내부 구조 차이는 [architecture.md](docs/architecture.md)에 정리했다.

## 명령어별 핵심 동작

| 분류 | 대표 명령어 | 결과 / 다음 PC |
|---|---|---|
| R형 | ADD, SUB, XOR, OR, AND, SLL, SRL, SRA, SLT, SLTU | rs1·rs2 연산 → rd |
| I형 연산 | ADDI, XORI, ORI, ANDI, SLLI, SRLI, SRAI, SLTI, SLTIU | rs1·즉시값 연산 → rd |
| Load | LB, LH, LW, LBU, LHU | 주소 rs1+imm → 메모리 읽기·확장 → rd |
| Store | SB, SH, SW | 주소 rs1+imm, rs2 데이터를 메모리에 저장 |
| Branch | BEQ, BNE, BLT, BGE, BLTU, BGEU | 성립 시 PC+imm, 아니면 PC+4 |
| U형 | LUI, AUIPC | imm / PC+imm → rd |
| Jump | JAL, JALR | PC 이동 + PC+4 → rd |

표는 RTL decode·연산 경로에서 확인한 기능이다. 전체 조합·예외 처리를 포함한 ISA 인증 결과는 아니다. Load와 JALR는 I형 인코딩이며, 수업의 IL형은 Load를 구분하는 이름이다.

## Write-back과 PC 제어

| `wbsrc` | 입력 | 사용 |
|---|---|---|
| 000 | `alu_result` | R/I형 연산 |
| 001 | `drdata` | Load |
| 010 | `imm_ext` | LUI |
| 011 | `pc_imm` | AUIPC |
| 100 | `pc_4` | JAL/JALR |

다음 PC 선택은 실제 코드의 `jal | (b_taken & branch)`를 사용한다. JALR opcode에서는 제어부가 **jal=1, jalr=1**을 동시에 출력한다. jalr가 목표 주소의 기준을 PC에서 RD1으로 바꾼다.

**확인 필요:** 현재 JALR 목표 주소에는 최하위 비트를 0으로 만드는 처리가 없다. 원본은 그대로 보존했고 수정 제안과 검증 방법은 점검 문서에 적었다.

## 명령어별 경로 그림

전체 BD와 명령어별 그림 **총 10개**를 같은 민트·네이비 계열로 정리했다. 각 그림은 원본의 강조 경로와 라벨을 유지한다.

| 경로 | 그림 | 설명 |
|---|---|---|
| R형 | [보기](docs/images/R_type_data_flow.png) | RS1·RS2 → ALU → write-back |
| I형 | [보기](docs/images/I_type_data_flow.png) | RS1·즉시값 → ALU → write-back |
| Load | [보기](docs/images/IL_type_data_flow.png) | 주소 계산 → 메모리 읽기 → rd |
| Store | [보기](docs/images/S_type_data_flow.png) | 주소 계산·RS2 저장 |
| Branch | [보기](docs/images/B_type_data_flow.png) | 비교 → b_taken → PC 선택 |
| LUI | [보기](docs/images/LUI_type_data_flow.png) | U형 즉시값 → rd |
| AUIPC | [보기](docs/images/AUIPC_type_data_flow.png) | PC+U형 즉시값 → rd |
| JAL | [보기](docs/images/JAL_type_data_flow.png) | PC 상대 점프·링크 저장 |
| JALR | [보기](docs/images/JALR_type_data_flow.png) | RS1 상대 점프·링크 저장 |

[그림과 본인 신호를 함께 읽기](docs/instruction-paths.md)

## 파일 구성

```text
rtl/
  pkg/rv32i_pkg.sv       opcode·ALU·메모리·분기 enum 및 매크로
  pkg/rv32i_pkg.sv.bak   ZIP에 포함된 백업; 컴파일에서 제외
  rv32i.sv              rv32i_top
  rv32i_cpu.sv          Control Unit·Datapath 연결
  rv32i_control_unit.sv 조합 제어 신호 생성
  rv32i_datapath.sv     RF·ALU·즉시값·MUX·PC
  instruction_mem.sv   명령어 ROM
  data_men.sv          data_mem / data_sram; 원본 파일명 유지
  rv32i_instr.rom      프로그램 ROM 데이터
  register_file.mem    원본 데이터; 현재 RTL에서 읽지 않음
tb/tb_rv32i.sv         추가한 실행 관찰용 TB
sim/files.f           패키지 우선 컴파일 목록
Makefile              VCS comp / sim / verdi
docs/                 구조·그림·검증·점검 기록
archive/fpga-system/  기존 별도 FPGA 통합 프로젝트 문서
```

## 실행과 검증

저장소 루트에서 `make comp` → `make sim` → `make verdi` 순서로 실행한다. VCS/Verdi 설치와 라이선스가 필요하다.

**먼저 확인:** 현재 ROM 깊이 불일치를 해결해야 제공된 프로그램 전체를 올릴 수 있다. 컴파일 성공만으로 프로그램 실행 결과가 검증된 것은 아니다.

파형은 **PC → instr → 제어 신호 → ALU/메모리 → write-back → 다음 PC** 순서로 확인한다. [검증 시나리오·실행 옵션](docs/verification.md)

## 참고

문서 구성·그림 참고: [minbeddedsystem/RV32I_SingleCycle](https://github.com/minbeddedsystem/RV32I_SingleCycle).
날짜·검증 수치·누적합 및 정렬 성공 기록은 가져오지 않았다. 본인 RTL과 차이가 있는 신호명·메모리 구조·구현 상태를 명시했다.
