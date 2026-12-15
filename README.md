# 🖥️ RV32I Single-Cycle CPU

**SystemVerilog로 작성한 32비트 싱글사이클 RISC-V CPU의 RTL·데이터 경로·제어 신호·검증 기록을 정리한 프로젝트입니다.**

**서도현** · 대한상공회의소 서울기술교육센터 AI 시스템반도체 설계 2기

![SystemVerilog](https://img.shields.io/badge/HDL-SystemVerilog-3156A3) ![RV32I](https://img.shields.io/badge/ISA-RV32I-169C86) ![Single Cycle](https://img.shields.io/badge/Architecture-Single--Cycle-566579)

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
| 소스 | RTL·명령어 ROM·레지스터 데이터·패키지 |

> 🔎 **검증 현황:** 정적 분석 오류 **0개** · 경고 **41개**. 기능 시뮬레이션 결과는 별도 확인이 필요합니다.
>
> ⚠️ **실행 전 점검:** ROM 용량 불일치와 JALR 주소 처리를 확인하세요. [상세 점검 목록](docs/troubleshooting.md)

## 🧭 바로가기

| 🏗️ 구조 | 🔀 명령어 경로 | 🧪 실행·검증 | 🛠️ 문제 점검 |
|---|---|---|---|
| [모듈·신호·제어표](docs/architecture.md) | [유형별 그림과 설명](docs/instruction-paths.md) | [명령·파형·시나리오](docs/verification.md) | [확인 사항과 수정 방향](docs/troubleshooting.md) |

## 🎯 프로젝트 목표

명령어를 opcode·funct3·funct7로 해석하고, 레지스터와 즉시값을 선택해 연산한 뒤 결과를 레지스터 또는 메모리에 저장한다. 분기·점프는 다음 PC를 변경하며, JAL/JALR에서는 복귀 주소 PC+4도 저장한다.

싱글사이클의 핵심은 **한 클록 주기 안의 조합 경로와 클록 에지에서의 상태 갱신을 연결해 이해하는 것**이다.

## 🏗️ 전체 블록 다이어그램

![RV32I Core CPU](docs/images/RISCV_SingleCycle.png)


### 📡 주요 신호

| 신호 | 역할 |
|---|---|
| `instr` / `instr_addr` | 현재 명령어 / 명령어 주소 |
| `alusrc` | ALU 두 번째 입력 선택 |
| `wbsrc[2:0]` | 레지스터에 저장할 결과 선택 |
| `imm_ext` | 형식별로 조합·확장한 즉시값 |
| `RD1` / `RD2` | rs1 / rs2 레지스터 읽기값 |
| `daddr` / `dwdata` / `drdata` | 데이터 메모리 주소 / 쓰기값 / 읽기값 |
| `dwe` / `itype[2:0]` | 메모리 쓰기 허용 / 접근 크기·확장 선택 |

`data_mem`은 **256 × 8비트** 배열에 바이트 주소로 접근한다. [세부 구조 보기](docs/architecture.md)

## 📋 명령어별 핵심 동작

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

## 🔀 Write-back과 PC 제어

| `wbsrc` | 입력 | 사용 |
|---|---|---|
| 000 | `alu_result` | R/I형 연산 |
| 001 | `drdata` | Load |
| 010 | `imm_ext` | LUI |
| 011 | `pc_imm` | AUIPC |
| 100 | `pc_4` | JAL/JALR |

다음 PC 선택은 실제 코드의 `jal | (b_taken & branch)`를 사용한다. JALR opcode에서는 제어부가 **jal=1, jalr=1**을 동시에 출력한다. jalr가 목표 주소의 기준을 PC에서 RD1으로 바꾼다.

**확인 필요:** 현재 JALR 목표 주소에는 최하위 비트를 0으로 만드는 처리가 없다. 수정 제안과 검증 방법은 점검 문서에 정리했다.

## 🗺️ 명령어별 경로 그림

### R형 — 레지스터 연산

**RD1·RD2 → ALU → write-back → rd**

![R형 — 레지스터 연산](docs/images/R_type_data_flow.png)

### I형 — 즉시값 연산

**RD1·imm_ext → ALU → write-back → rd**

![I형 — 즉시값 연산](docs/images/I_type_data_flow.png)

### Load — 메모리 읽기

**RD1+imm_ext → daddr → Data Memory → drdata → rd**

![Load — 메모리 읽기](docs/images/IL_type_data_flow.png)

### Store — 메모리 쓰기

**RD1+imm_ext → daddr · RD2 → dwdata · dwe=1**

![Store — 메모리 쓰기](docs/images/S_type_data_flow.png)

### Branch — 조건 분기

**RD1·RD2 비교 → b_taken과 branch → 다음 PC 선택**

![Branch — 조건 분기](docs/images/B_type_data_flow.png)

### LUI — 상위 즉시값 저장

**imm_ext → wbsrc=010 → rd**

![LUI — 상위 즉시값 저장](docs/images/LUI_type_data_flow.png)

### AUIPC — PC 기준 주소 계산

**PC+imm_ext → pc_imm → wbsrc=011 → rd**

![AUIPC — PC 기준 주소 계산](docs/images/AUIPC_type_data_flow.png)

### JAL — PC 상대 점프

**PC+imm_ext로 이동 · PC+4 → wbsrc=100 → rd**

![JAL — PC 상대 점프](docs/images/JAL_type_data_flow.png)

### JALR — 레지스터 기준 점프

**RD1+imm_ext를 목표로 선택 · PC+4 → rd. 목표 주소 bit0 처리는 점검 필요.**

![JALR — 레지스터 기준 점프](docs/images/JALR_type_data_flow.png)

## 📁 파일 구성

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

## 🚀 실행과 검증

VCS/Verdi가 설정된 환경의 저장소 루트에서 실행한다.

```sh
make comp    # 컴파일
make sim     # 시뮬레이션
make verdi   # 신호·파형 분석
```

**먼저 확인:** 현재 ROM 깊이 불일치를 해결해야 제공된 프로그램 전체를 올릴 수 있다. 컴파일 성공만으로 프로그램 실행 결과가 검증된 것은 아니다.

파형은 **PC → instr → 제어 신호 → ALU/메모리 → write-back → 다음 PC** 순서로 확인한다. [검증 시나리오·실행 옵션](docs/verification.md)
