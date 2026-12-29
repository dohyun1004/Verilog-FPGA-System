# 변경 내용 정리

기준: GPIO 핀을 LED8~11, SW8~11로 옮긴 커밋(`88f0aeb`) 이후의 변경입니다. 정리한 날짜는 2026-12-27입니다.

| 번호 | 변경 | 바뀐 파일 |
| --- | --- | --- |
| 1 | CPU에 명령어 레지스터(IR) 추가 | `rv32i_control_unit.sv`, `rv32i_cpu.sv`, `rv32i_datapath.sv` |
| 2 | ALU 제어 신호를 DECODE에서 생성 | `rv32i_control_unit.sv` |
| 3 | FND와 UART의 주소 교체 | `rv32i_top.sv` |
| 4 | UART FIFO를 4바이트에서 16바이트로 확대 | `rv32i_top.sv` |
| 5 | C 프로그램 작성, 명령어 메모리 교체 | `sw/main.c`, `instruction_memory.mem` |

## 1. 명령어 레지스터(IR) 추가

### 바꾼 이유

명령어 ROM은 클럭 없이 주소만 주면 바로 값이 나오는 회로입니다. 기존 구조에는 ROM 출력을 저장하는 곳이 없어서, EXECUTE의 한 클럭 안에 아래 과정이 모두 끝나야 했습니다.

```
기존:  PC -> ROM 읽기 -> 디코드 -> ALU -> 레지스터 파일 쓰기
변경:  IR             -> 디코드 -> ALU -> 레지스터 파일 쓰기
```

새 프로그램을 넣었더니 이 경로가 100 MHz에서 0.100 ns 모자랐습니다. ROM 읽기를 FETCH로 옮기고 결과를 IR에 저장해, 가장 긴 경로에서 ROM 읽기를 뺐습니다.

### 상태별 동작

| 상태 | 기존 | 변경 |
| --- | --- | --- |
| FETCH | `PC <= exepc_next` | `IR <= ROM[PC]` |
| DECODE | ROM 출력으로 레지스터 파일 읽기 | IR로 레지스터 파일 읽기 |
| EXECUTE | ROM 출력으로 계산, `exepc_next <= 다음 PC` | IR로 계산, `PC <= 다음 PC` |
| MEM, WB | ROM 출력 사용 | IR 사용 |

- 기존 구조는 교수님 자료와 같습니다. IR은 교수님 자료에 없는, 이 프로젝트에서 바꾼 부분입니다.
- 명령어마다 걸리는 클럭 수는 그대로입니다(일반 명령 3, 쓰기 6, 읽기 7).
- PC 레지스터는 그대로 있습니다. ROM 주소와 분기, `jal`, `auipc` 계산에 쓰입니다.
- `rv32i_cpu`의 포트와 `instruction_mem.sv`는 바뀌지 않았습니다.

### 코드

`rv32i_cpu.sv`: IR을 추가하고, 제어 장치와 데이터패스가 `instr` 대신 `ir`을 받습니다.

```systemverilog
logic [31:0] ir;

always_ff @(posedge clk, negedge rst_n) begin
    if (!rst_n) ir <= 32'd0;
    else if (ir_en) ir <= instr;
end
```

`rv32i_control_unit.sv`: `ir_en` 출력을 추가하고, `pc_en`을 켜는 상태를 FETCH에서 EXECUTE로 옮겼습니다.

```systemverilog
FETCH: ir_en = 1'b1;  // IR <= ROM[PC]
...
EXECUTE: begin
    pc_en = 1'b1;     // PC <= next PC
```

`rv32i_datapath.sv`: 다음 PC를 임시로 담던 `exe_fetch_register`를 없애고, `pc_next`를 PC에 바로 연결했습니다.

### 결과

IR만 적용했을 때 WNS는 -0.100 ns에서 -0.019 ns로 줄었지만, 100 MHz를 만족하지는 못했습니다. `디코드 -> ALU -> 레지스터 파일 쓰기`가 여전히 한 클럭에 남아 있었기 때문입니다. 그래서 2번 변경을 이어서 했습니다.

## 2. ALU 제어 신호를 DECODE에서 생성

### 바꾼 이유

DECODE 상태가 있는데도 ALU 제어 신호(`alu_control`, `alusrc`)는 EXECUTE에서 만들고 있었습니다. IR 덕분에 DECODE에서 이미 명령어가 준비되어 있으므로, 이 신호를 DECODE에서 만들어 레지스터에 저장했습니다.

```
IR만:  EXECUTE = 디코드 -> ALU -> 레지스터 파일 쓰기
변경:  DECODE  = 디코드 -> 제어 신호 저장
       EXECUTE =           ALU -> 레지스터 파일 쓰기
```

### 코드

`rv32i_control_unit.sv`: 저장한 값은 다음 명령어의 DECODE까지 유지되므로, MEM에서 주소를 계산할 때도 그대로 쓰입니다.

```systemverilog
always_ff @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        alusrc      <= 1'b0;
        alu_control <= ADD;
    end else if (c_state == DECODE) begin
        alusrc      <= (opcode == OP_ITYPE || opcode == OP_STYPE || opcode == OP_ILTYPE);
        alu_control <= ADD;
        case (opcode)
            OP_RTYPE: alu_control <= {funct7[5], funct3};
            OP_ITYPE: alu_control <= {(funct3 == 3'b101) & funct7[5], funct3};
            OP_BTYPE: alu_control <= {1'b0, funct3};
            default: ;
        endcase
    end
end
```

### 결과

Vivado 2020.2 기본 설정으로 배치배선까지 실행한 결과입니다. 모두 새 프로그램을 넣은 상태입니다.

| 구성 | 계산 명령 | WNS (100 MHz) | LUT | 레지스터 |
| --- | --- | --- | --- | --- |
| 기존 | 3클럭 | -0.100 ns | 11,206 | 2,760 |
| IR 추가 | 3클럭 | -0.019 ns | 11,217 | 2,759 |
| **IR + DECODE에서 제어 신호 생성 (적용)** | 3클럭 | **+0.615 ns** | 10,668 | 2,760 |
| (비교) IR + 계산 결과를 WB에서 쓰기 | 4클럭 | +0.340 ns | 11,152 | 2,777 |

- **100 MHz 타이밍을 만족합니다.** 명령어마다 걸리는 클럭 수는 그대로입니다. 위 표는 방법을 비교할 때 잰 값이고, 현재 버전의 WNS는 +0.831 ns입니다.
- 클럭을 하나 늘리는 방법은 쓰지 않았습니다. 분기 결과로 다음 PC를 정하는 경로가 줄지 않아 효과가 더 작았습니다.
- 지금 가장 느린 경로는 CPU가 아니라 데이터 메모리에 쓰는 경로입니다.
- WNS는 프로그램과 배치 결과에 따라 달라지므로, 최종 비트스트림의 값을 확인해야 합니다.

## 3. FND와 UART 주소 교체

| 장치 | 기존 | 변경 | PSEL |
| --- | --- | --- | --- |
| `apb_fnd` | `0x2000_4000` | `0x2000_3000` | `PSELx[4]` |
| `apb_uart` | `0x2000_3000` | `0x2000_4000` | `PSELx[5]` |

레지스터 오프셋과 보드 핀은 그대로입니다. 예전 주소를 쓰는 C 코드는 에러 없이 다른 장치에 접근하게 되므로 꼭 고쳐야 합니다.

## 4. UART FIFO 16바이트

`rv32i_top`에서 `apb_uart`의 `FIFO_DEPTH`를 16으로 설정했습니다. 모듈의 기본값은 4 그대로입니다.

9600 baud에서는 한 글자가 약 1 ms마다 들어옵니다. C 프로그램의 메인 루프가 10 ms씩 쉬므로 그동안 약 10글자가 쌓일 수 있는데, 4바이트로는 모자라고 16바이트면 충분합니다.

## 5. C 프로그램

`sw/main.c`를 컴파일한 기계어에 시작 코드를 더해 `instruction_memory.mem`에 넣었습니다. 명령어는 138개입니다(최대 256개).

| 기능 | 동작 |
| --- | --- |
| 스위치와 LED | SW0~11 중 올린 스위치의 LED가 약 500 ms마다 켜지고 꺼짐 |
| UART | 받은 글자를 그대로 다시 보냄 |
| FND | 시작할 때 `0000`, 이후 받은 글자를 오른쪽부터 밀어 넣어 표시 (`0`~`9`, `A`~`F`) |

- 컴파일 옵션: `-march=rv32i -mabi=ilp32 -O1 -ffreestanding`
- 시작 코드: `sp`를 `0x1000_0100`(데이터 메모리의 끝)으로 정하고 `main`으로 점프
- 데이터 메모리에 초기값을 넣는 과정이 없으므로, 초기값이 있는 전역 변수와 문자열 상수는 쓸 수 없습니다.

## 확인한 것과 남은 것

| 항목 | 상태 |
| --- | --- |
| IR 적용 전후의 동작 비교 | RTL 시뮬레이션 10,000클럭 동안 동작 일치. 프로그램 시작부터 첫 딜레이까지의 구간만 해당 |
| DECODE 변경 전후의 동작 비교 | 위와 같은 구간과, 무작위로 만든 프로그램 3개에서 레지스터 쓰기와 메모리 접근의 값·시점 일치. 무작위 프로그램에는 RV32I의 계산·읽기·쓰기·분기·점프 명령이 모두 들어 있음 |
| 37개 명령어 | RAM을 직접 연결한 CPU에서 54개를 실행해 모두 기대값과 일치 (`sim/run.bat cpu`) |
| C 프로그램과 SoC 전체 | RTL 시뮬레이션 42 ms 동안 LED 출력, UART 에코(`1A7f`), FND 표시(`1A7F`) 일치. 바뀐 주소와 FIFO 16바이트 버전 기준 (`sim/run.bat soc`) |
| LED 점멸 | 500 ms 간격이라 시뮬레이션하지 않음 |
| `apb_data_mem_bram` | 37개 명령어 테스트에서 기존 메모리와 동작 일치 (`sim/run.bat bram`). 최상위에는 연결하지 않음 |
| 100 MHz 타이밍 | 만족 (현재 버전 WNS +0.831 ns) |
| 보드 동작 | 아직 확인하지 않음 |
