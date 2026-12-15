# RV32I 구조 — 실제 RTL 기준

## 모듈 계층
```mermaid
flowchart TD
    TOP["rv32i_top"] --> CPU["rv32i_cpu"]
    TOP --> ROM["instruction_mem"]
    TOP --> RAM["data_mem"]
    CPU --> CU["rv32i_control_unit"]
    CPU --> DP["rv32i_datapath"]
    DP --> RF["register_file"]
    DP --> ALU["alu"]
    DP --> IMM["imm_extends"]
    DP --> WB["mux_wb"]
    DP --> PC["program_counter"]
```

## 연결과 데이터 폭
- `instr_addr[31:0]` → Instruction ROM; ROM은 `instr_addr[31:2]`를 워드 인덱스로 사용한다.
- `instr[31:0]` → CPU; opcode=[6:0], funct3=[14:12], funct7=[31:25].
- RA1=[19:15], RA2=[24:20], WA=[11:7]. 각각 5비트 레지스터 번호다.
- `daddr = alu_result`, `dwdata = RD2`. Load 읽기값 drdata는 write-back의 입력 1이다.
- `itype[2:0] = funct3`는 Load/Store의 크기·확장을 정한다. `dwe`는 쓰기 허용이다.
- `alusrc=0`: ALU 두 번째 입력 RD2. `alusrc=1`: imm_ext.

## Control Unit
FSM 없이 opcode를 조합 decode한다. always_comb 시작에서 기본값을 정하고 명령어에 맞는 신호를 덮어쓴다.

| opcode enum | rf_we | alusrc | wbsrc | branch | jal | jalr | dwe |
|---|---:|---:|---|---:|---:|---:|---:|
| OP_RTYPE | 1 | 0 | 000 | 0 | 0 | 0 | 0 |
| OP_ITYPE | 1 | 1 | 000 | 0 | 0 | 0 | 0 |
| OP_ILTYPE | 1 | 1 | 001 | 0 | 0 | 0 | 0 |
| OP_STYPE | 0 | 1 | 000 | 0 | 0 | 0 | 1 |
| OP_BTYPE | 0 | 0 | 000 | 1 | 0 | 0 | 0 |
| OP_ULTYPE | 1 | 0 | 010 | 0 | 0 | 0 | 0 |
| OP_UATYPE | 1 | 0 | 011 | 0 | 0 | 0 | 0 |
| OP_JTYPE | 1 | 0 | 100 | 0 | 1 | 0 | 0 |
| OP_JLTYPE | 1 | 0 | 100 | 0 | 1 | 1 | 0 |

값은 업로드한 RTL 그대로다. 쓰지 않는 선택 신호에도 기본값이 들어갈 수 있으며, 무조건 해당 경로가 실행된다는 뜻은 아니다.

## 즉시값 생성
```systemverilog
// 아래 표현은 RTL과 동등한 비트 조합을 읽기 쉽게 표기한 것
imm_I = {{20{instr[31]}}, instr[31:20]};
imm_S = {{20{instr[31]}}, instr[31:25], instr[11:7]};
imm_B = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
imm_U = {instr[31:12], 12'b0};
imm_J = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
```
B/J는 최하위 0을 조합에 포함하므로 PC 계산에서 다시 shift하지 않는다. U형은 하위 12비트가 0이다. JALR는 I형 즉시값을 사용한다.

## ALU·비교기
산술·논리 연산과 b_taken 계산은 각각 always_comb로 구성한다. branch가 0이면 b_taken이 변해도 분기하지 않는다.
SLL/SRL/SRA는 shift 값을 in2[4:0]로 제한한다. SRA는 `$signed(in1) >>> in2[4:0]`, SLT와 signed Branch는 signed 비교를 사용한다.

## 레지스터 파일·PC
x1~x31만 배열에 저장한다. RA=0이면 0을 출력하고 WA=0이면 쓰기를 막는다.
기본 SIM_ROM 빌드에서는 일반 레지스터가 reset으로 0이 되지 않는다. 프로그램이 읽기 전에 필요한 값을 초기화해야 한다. SIM_DEBUG+VCS에서만 reset 시 x1~x31을 1~31로 설정한다.
PC는 비동기 active-high reset으로 0이 된다. PC+4는 링크 저장과 순차 실행에 사용한다.

## Data Memory
`data_men.sv`의 활성 모듈 data_mem은 **256 × 8비트 바이트 배열**이다.
- SB: 1바이트, SH: 2바이트, SW: 4바이트 쓰기.
- LW: 주소 daddr~daddr+3을 little-endian으로 결합.
- LB/LH: 최상위 데이터 비트를 부호 확장.
- LBU/LHU: 0 확장.
- 주소 범위·정렬 예외를 검출하는 로직은 없다.
같은 파일의 data_sram은 별도 워드 배열 예제이며 현재 top에서는 인스턴스화하지 않는다.

[메인으로](../README.md)
