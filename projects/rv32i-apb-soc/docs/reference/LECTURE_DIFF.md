# 교수님 자료에서 바뀐 점

기준 자료는 `20261217_m_apb`(RV32I 멀티사이클 CPU + APB + 데이터 메모리)이고, 비교 대상은 2026-12-27의 이 프로젝트입니다. 두 소스를 파일별로 읽어 비교했습니다. 교수님 자료를 직접 합성하거나 실행해서 비교한 것은 아닙니다.

## 한눈에 보기

| 부분 | 교수님 자료 | 이 프로젝트 |
| --- | --- | --- |
| 명령어 저장 | 없음. ROM 출력을 계속 사용 | FETCH에서 IR에 저장 |
| ALU 제어 신호 | EXECUTE에서 생성 | DECODE에서 만들어 레지스터에 저장 |
| PC 갱신 | EXECUTE에서 `exepc_next`에 담고 FETCH에서 PC로 | EXECUTE에서 PC로 바로 |
| APB 장치 | 데이터 메모리 1개 | 데이터 메모리, GPO, GPI, GPIO, FND, UART |
| 장치가 없는 주소 | `READY`가 오지 않아 CPU가 계속 기다림 | 버스가 대신 응답하고 0을 돌려줌 |
| 명령어 ROM | 128개 | 256개 |
| 대상 | 시뮬레이션용 포트(`clk`, `rst_n`) | Basys-3 핀에 연결 |

**그대로 둔 것**: FSM의 5개 상태(FETCH, DECODE, EXECUTE, MEM, WB)와 이동 순서, 명령어별 클럭 수, APB의 SETUP/ACCESS 동작, 주소 디코더의 구간 배치, 주요 모듈과 신호 이름

## 1. CPU

### 상태별 동작

| 상태 | 교수님 자료 | 이 프로젝트 |
| --- | --- | --- |
| FETCH | `PC <= exepc_next` | `IR <= ROM[PC]` |
| DECODE | ROM을 읽어 레지스터 값과 상수를 저장 | IR로 레지스터 값과 상수를 저장, **ALU 제어 신호도 저장** |
| EXECUTE | ROM 읽기 → 디코드 → ALU → 쓰기, `exepc_next <= 다음 PC` | ALU → 쓰기, `PC <= 다음 PC` |
| MEM | APB 전송이 끝날 때까지 대기 | 같음 |
| WB | 읽은 값을 레지스터 파일에 쓰기 | 같음 |

EXECUTE 한 클럭에 몰려 있던 일을 앞 상태로 나눈 것입니다.

```
교수님 자료:   PC -> ROM -> 디코드 -> ALU -> 레지스터 파일
이 프로젝트:   [FETCH] PC -> ROM -> IR
               [DECODE] IR -> 디코드 -> 제어 신호 레지스터
               [EXECUTE] ALU -> 레지스터 파일
```

이 변경의 전후 WNS는 100 MHz에서 -0.100 ns와 +0.615 ns입니다. 변경 전 값은 교수님 자료가 아니라, 교수님과 같은 PC 구조였던 이 프로젝트의 이전 버전에서 잰 것입니다. 코드와 비교 결과는 [CHANGES.md](CHANGES.md)에 있습니다.

### 파일별 차이

| 파일 | 차이 |
| --- | --- |
| `rv32i_cpu.sv` | `ir` 레지스터 추가. 제어 장치와 데이터패스가 `instr` 대신 `ir`을 받음. 바깥 포트는 같음 |
| `rv32i_control_unit.sv` | `ir_en` 출력 추가. `pc_en`은 FETCH가 아니라 EXECUTE에서 1. `alu_control`과 `alusrc`는 레지스터 출력. `jalr` 명령에서 `jal`은 0이고 `jalr`만 1 |
| | 읽기 명령의 EXECUTE에서 `rf_we`를 켜지 않음. 교수님 자료는 EXECUTE와 WB에서 두 번 쓰고, WB에서 쓴 값이 남음 |
| `rv32i_datapath.sv` | `exepc_next` 레지스터 제거. 분기 주소를 계산할 때 `imm_ext`, `RD1` 대신 DECODE에서 저장한 `decimm_ext`, `decrd1`을 사용 |
| | 공용 `register` 모듈 대신 `dec_exe_register`, `exe_mem_register`, `mem_wb_register`로 묶음 |
| `rv32i_pkg.sv` | FSM의 `state_e`는 패키지가 아니라 `rv32i_control_unit.sv`에 있음. 시뮬레이션용 `define`(`SIM_ROM`, `VCS` 등) 없음 |

## 2. APB 버스

### 주소 배치

구간은 교수님의 주소 디코더와 같고, 비어 있던 `PSELx[1]`~`[5]`에 장치를 연결했습니다.

| 주소 | PSEL | 교수님 자료 | 이 프로젝트 |
| --- | --- | --- | --- |
| `0x1000_0000` | `[0]` | `apb_data_mem` | `apb_data_mem` |
| `0x2000_0000` | `[1]` | 비어 있음 | `apb_gpo` (LD0~7) |
| `0x2000_1000` | `[2]` | 비어 있음 | `apb_gpi` (SW0~7) |
| `0x2000_2000` | `[3]` | 비어 있음 | `apb_gpio` (LD8~11, SW8~11) |
| `0x2000_3000` | `[4]` | 비어 있음 | `apb_fnd` |
| `0x2000_4000` | `[5]` | 비어 있음 | `apb_uart` (FIFO 16바이트) |

### `apb_requester.sv`

- **장치가 없는 주소**: 교수님 자료는 `mux_sel`이 0으로 남아 데이터 메모리의 `PREADY`를 보는데, 이 메모리는 선택되지 않았으므로 응답하지 않습니다. 이 프로젝트는 `mux_sel`을 `3'b111`로 두고 ACCESS에서 `READY`를 1로 만들어 전송을 끝냅니다. 읽은 값은 0입니다.
- **주소와 데이터 저장**: 교수님 자료는 IDLE에서 요청을 받을 때 저장하고, 이 프로젝트는 SETUP으로 넘어갈 때마다 저장합니다. 지금 CPU는 전송 사이에 항상 IDLE을 거치므로 동작은 같습니다.

### `apb_data_mem.sv`

| 항목 | 교수님 자료 | 이 프로젝트 |
| --- | --- | --- |
| `lbu`, `lhu` | 처리하는 부분이 없어 0을 읽음 | 지원 |
| `lh`의 부호 비트 | `data_ram[PADDR][15]` (8비트 값의 15번 비트) | `data_ram[PADDR+1][7]` |
| 크기 | `DEPTH` 파라미터 (256바이트) | 256바이트 고정 |
| 256바이트를 넘는 주소 | 배열 범위를 벗어남 | 아래 8비트만 사용해 처음부터 반복 |

C 프로그램이 `unsigned char`를 읽을 때 `lbu`를 쓰므로 이 부분이 꼭 필요합니다.

## 3. ROM, 최상위, 테스트벤치

| 파일 | 교수님 자료 | 이 프로젝트 |
| --- | --- | --- |
| `instruction_mem.sv` | 128개. 코드에 직접 적은 명령어 또는 `rv32i_instr.rom` | 256개. `instruction_memory.mem`에서 읽음 |
| 최상위 | `rv32i.sv` (모듈 이름 `rv32i_top`) | `rv32i_top.sv` |
| 리셋 | `rst_n` (0이면 리셋) | 보드 버튼 `rst` (1이면 리셋)를 뒤집어 내부 `rst_n`으로 사용 |
| 외부 포트 | 없음 | GPI, GPO, GPIO, RX, TX, `fnd_com`, `fnd_font` |
| `tb_rv32i.sv` | 25 µs 실행 | 100 µs 실행, 보드 입력 값 추가 |

## 4. 새로 추가한 파일

| 파일 | 역할 |
| --- | --- |
| `apb_gpo.sv`, `apb_gpi.sv`, `apb_gpio.sv` | 8핀 출력, 입력, 양방향 |
| `apb_uart.sv`, `uart_tx.sv`, `uart_rx.sv`, `baud_tick_gen.sv`, `fifo.sv` | UART와 송수신 FIFO |
| `apb_fnd.sv`, `fnd_controller.sv` | 4자리 FND 표시 |
| `apb_data_mem_bram.sv` | 데이터 메모리의 Block RAM 버전. 아직 최상위에 연결하지 않음 |
| `Basys-3-Master.xdc` | 보드 핀 배치 |
| `sw/main.c` | 보드에서 실행하는 C 프로그램 |

레지스터 설명은 [DATASHEET.md](DATASHEET.md)에 있습니다.
