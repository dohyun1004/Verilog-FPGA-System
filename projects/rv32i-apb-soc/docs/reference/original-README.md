# rv32i_project

RV32I 멀티사이클 CPU에 APB 버스를 연결하고, 그 위에 데이터 메모리와 GPIO, UART, FND 주변장치를 붙인 Vivado 프로젝트입니다.

- 보드: Digilent Basys-3 (`xc7a35tcpg236-1`, LVCMOS33)
- 도구: Vivado 2020.2
- 언어: SystemVerilog

## 문서

| 문서 | 내용 |
| --- | --- |
| [docs/DATASHEET.md](docs/DATASHEET.md) | 주변장치 레지스터, 동작, C 예제, 검증 상태 |
| [docs/LECTURE_DIFF.md](docs/LECTURE_DIFF.md) | 교수님 자료에서 바뀐 점과 이유 |
| [docs/CHANGES.md](docs/CHANGES.md) | CPU 타이밍 개선(IR, DECODE) 등 최근 변경 내용 |
| [docs/BRAM_GUIDE.md](docs/BRAM_GUIDE.md) | 데이터 메모리를 Block RAM으로 바꾸는 방법과 합성 결과 |
| [docs/BRAM_REFERENCE.md](docs/BRAM_REFERENCE.md) | Block RAM 합성 조건을 정리한 참고 자료 |

## 구성

```
rv32i_top
├── instruction_mem      명령어 ROM (instruction_memory.mem에서 읽음)
├── rv32i_cpu            CPU (FETCH → DECODE → EXECUTE → MEM → WB, FETCH에서 명령어를 IR에 저장)
│   ├── rv32i_control_unit
│   └── rv32i_datapath
├── apb_requester        CPU의 읽기/쓰기 요청을 APB 전송으로 바꿈 (IDLE → SETUP → ACCESS)
│   ├── addr_dec         주소로 대상 장치(PSEL) 선택
│   └── mux_8x1          선택된 장치의 PRDATA / PREADY 전달
├── apb_data_mem         APB 장치 0: 256바이트 RAM
├── apb_gpo              APB 장치 1: 8비트 출력
├── apb_gpi              APB 장치 2: 8비트 입력
├── apb_gpio             APB 장치 3: 8비트 입출력
├── apb_fnd              APB 장치 4: 4자리 FND (BCD / ASCII)
└── apb_uart             APB 장치 5: UART (9600 baud, 송수신 FIFO 각 16바이트)
```

`apb_data_mem_bram`은 `apb_data_mem`의 Block RAM 버전입니다. 프로젝트에 들어 있지만 아직 `rv32i_top`에는 연결하지 않았습니다.

## 메모리 맵

| 장치 | 주소 | 레지스터 |
| --- | --- | --- |
| apb_data_mem | `0x1xxx_xxxx` | 하위 8비트로 바이트 주소 지정 |
| apb_gpo | `0x2000_0000` | `+0x00` DDR (방향, 1 = 출력), `+0x04` ODR (출력 값) |
| apb_gpi | `0x2000_1000` | `+0x00` DDR (1 = 입력 사용), `+0x04` IDR (입력 값, 읽기 전용) |
| apb_gpio | `0x2000_2000` | `+0x00` DDR (0 = 입력, 1 = 출력), `+0x04` IDR (입력 값, 읽기 전용), `+0x08` ODR (출력 값) |
| apb_fnd | `0x2000_3000` | `+0x00` CTR (`[4]` mode, `[3:0]` 자리별 en), `+0x04` ODR (표시 값) |
| apb_uart | `0x2000_4000` | `+0x00` STATUS (FIFO 상태, 읽기 전용), `+0x04` TX_DATA, `+0x08` RX_DATA (읽기 전용) |

- 위에 없는 주소는 읽으면 0이고, 쓰기는 무시
- GPO: DDR 비트가 0인 핀은 high-Z
- GPI: 입력은 2단 동기화 후 DDR과 AND 해서 IDR에 저장
- GPIO: 출력으로 설정한 핀의 IDR 비트는 0으로 읽힘

## 핀 배치 (Basys-3)

| 포트 | 연결 | 핀 |
| --- | --- | --- |
| `clk` | 100 MHz 클럭 | W5 |
| `rst` | 가운데 버튼 (BTNC), active-high | U18 |
| `GPI[7:0]` | 스위치 SW7 ~ SW0 | W13, W14, V15, W15, W17, W16, V16, V17 |
| `GPO[7:0]` | LED LD7 ~ LD0 | V14, U14, U15, W18, V19, U19, E19, U16 |
| `GPIO[7:4]` | 스위치 SW11 ~ SW8 (입력) | R3, T2, T3, V2 |
| `GPIO[3:0]` | LED LD11 ~ LD8 (출력) | U3, W3, V3, V13 |
| `RX`, `TX` | USB-UART | B18, A18 |
| `fnd_font[7:0]` | FND dp, g ~ a | V7, U7, V5, U5, V8, U8, W6, W7 |
| `fnd_com[3:0]` | FND 자리 선택 (`[0]`이 오른쪽 끝) | W4, V4, U4, U2 |

## 폴더 구조

```
rv32i_project.xpr                         Vivado 프로젝트
docs/                                     문서
sw/main.c                                 보드에서 실행하는 C 프로그램
rv32i_project.srcs/
  sources_1/imports/rtl/                  설계 소스, instruction_memory.mem
  sources_1/imports/rtl/pkg/rv32i_pkg.sv
  sim_1/imports/tb/tb_rv32i.sv            테스트벤치
  constrs_1/imports/JH/Basys-3-Master.xdc 핀 제약
sim/                                      검증용 테스트벤치, 테스트 프로그램, 실행 파일
```

## 검증

`sim` 폴더에서 실행합니다. Vivado 2020.2의 `bin` 폴더가 PATH에 있어야 하고, `cpu`는 Python 3도 필요합니다. 마지막에 `PASS` 또는 `FAIL`이 나옵니다.

| 명령 | 내용 | 결과 |
| --- | --- | --- |
| `.\run.bat cpu` | RAM을 직접 연결한 CPU에서 37개 명령어를 실행하고, 규격대로 계산한 값과 비교 | 54개 실행, 175클럭, 불일치 0 |
| `.\run.bat soc` | C 프로그램을 SoC 전체에서 42 ms 실행해 LED, UART 에코, FND 확인 | 불일치 0 |
| `.\run.bat bram` | `apb_data_mem`과 `apb_data_mem_bram`의 동작을 매 클럭 비교 | 불일치 0 |

LED 점멸(500 ms 간격)과 보드 동작은 여기에 포함되지 않습니다.

## 사용 방법

1. Vivado 2020.2에서 `rv32i_project.xpr`를 연다
2. 시뮬레이션: Run Simulation (top: `tb_rv32i`)
3. 보드: Generate Bitstream 후 Program Device (top: `rv32i_top`)

※ 실행할 프로그램은 `instruction_memory.mem`(16진수, 한 줄에 명령어 하나)을 바꿔서 넣는다.
※ Vivado 생성물(`.runs`, `.sim`, `.cache` 등)은 `.gitignore`로 제외되어 있어 처음 열면 새로 만들어진다.
