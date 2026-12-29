# RV32I Multi-Cycle APB SoC

RV32I 멀티사이클 CPU에 APB 버스를 연결하고, C 프로그램으로 스위치·LED·FND·UART를 제어하는 Basys3 팀 프로젝트입니다.

**대한상공회의소 AI 시스템반도체 설계 2기 · 1조**  
**서도현 · 이재성 · 황진하 / 발표 2026.12.29**

수업에서 제공한 CPU·APB·주변장치 모듈을 기반으로 팀에서 구조를 보완하고, 프로그램 실행과 FPGA 동작을 확인한 프로젝트입니다. 제공된 모든 모듈을 개인이 처음부터 설계했다는 의미가 아닙니다. 개인 발표 담당은 APB와 주변장치 설명(발표자료 16~25페이지)입니다.

## 핵심 구성

| 항목 | 내용 |
|---|---|
| CPU | 32비트 RV32I, FETCH / DECODE / EXECUTE / MEM / WB |
| 지원 대상 | 37개 명령어. FENCE·ECALL·EBREAK 제외; 전체 ISA 인증 결과를 의미하지 않음 |
| FPGA | Basys3, xc7a35tcpg236-1 |
| 클록 | 100 MHz |
| 명령어 ROM | 32비트 × 256워드 = 1 KB; C 자체가 아닌 컴파일된 기계어 저장 |
| 데이터 RAM | 256 byte, little-endian, byte / halfword / word |
| APB | Requester 1개, Completer 6개 |
| 주변장치 | GPO / GPI / GPIO / FND / UART |
| UART | 9600 baud, 8N1, TX·RX FIFO 각각 16 byte |
| 도구 | Vivado 2020.2 / SystemVerilog / C |

## 전체 구조

```mermaid
flowchart TD
  ROM[Instruction ROM] --> CPU[RV32I CPU]
  CPU -->|addr · wdata · wreq · rreq| REQ[APB Requester]
  REQ -->|rdata · READY| CPU
  REQ <-->|APB| RAM[Data RAM]
  REQ <-->|APB| IO[GPO · GPI · GPIO]
  REQ <-->|APB| FND[FND]
  REQ <-->|APB| UART[UART]
```

원본 편집용 블록도: [rv32i_soc.drawio](docs/diagrams/rv32i_soc.drawio)  
그림과 현재 RTL의 대응 관계: [구조 설명](docs/architecture.md)

## 메모리 맵

| 장치 | 시작 주소 | 선택 | 레지스터 |
|---|---|---|---|
| RAM | `0x10000000` | PSELx[0] | 256 byte 데이터 메모리 |
| GPO | `0x20000000` | PSELx[1] | DDR +0x00 / ODR +0x04 |
| GPI | `0x20001000` | PSELx[2] | DDR +0x00 / IDR +0x04 |
| GPIO | `0x20002000` | PSELx[3] | DDR +0x00 / IDR +0x04 / ODR +0x08 |
| FND | `0x20003000` | PSELx[4] | CTR +0x00 / ODR +0x04 |
| UART | `0x20004000` | PSELx[5] | STATUS +0x00 / TX_DATA +0x04 / RX_DATA +0x08 |

현재 코드 기준 FND가 PSELx[4], UART가 PSELx[5]입니다. 초기 수업 자료의 배치와 혼동하지 않도록 구분했습니다. 장치가 없는 주소는 Requester가 완료 응답을 만들고 읽기 0 / 쓰기 무시로 처리합니다.

## 보드 동작

| 조작 | 동작 |
|---|---|
| 가운데 BTNC | 리셋 후 프로그램이 FND를 0000으로 초기화 |
| SW0~7 | GPI 입력을 읽어 GPO로 LED0~7 제어 |
| SW8~11 | GPIO 상위 4비트 입력 → 하위 4비트 출력으로 LED8~11 제어 |
| LED 마스크 반전 | 소프트웨어 반복과 delay로 약 0.5초마다 점멸; 정밀 타이머 아님 |
| PC에서 1A7f 송신 | CPU가 수신 FIFO를 읽고 송신 FIFO에 써서 에코 |
| UART 문자 수신 | 최근 네 문자를 FND에 표시. 표시 지원 범위는 0~9, A~F, a~f |

UART는 CPU가 데이터를 읽고 다시 쓰는 소프트웨어 에코입니다. RX와 TX를 단순히 직결한 회로가 아닙니다.

## Vivado에서 열기

1. 저장소 ZIP 전체를 짧은 영문 경로에 압축 해제합니다.
2. Vivado 2020.2의 Tcl Console에서 아래 `source` 명령으로 프로젝트를 생성합니다.
3. 생성 후에는 **Open Project** → `build/vivado/rv32i_soc.xpr`로 다시 열 수 있습니다.
설계 Top은 `rv32i_top`, 기본 시뮬레이션 Top은 `tb_rv32i`입니다.

프로젝트를 생성할 때 실제 경로에 맞춰 실행합니다.

```tcl
source {C:/work/Verilog-FPGA-System/projects/rv32i-apb-soc/scripts/create_project.tcl}
```

다른 프로젝트가 열려 있다면 먼저 닫습니다. 스크립트는 `build/` 아래에만 프로젝트와 테스트 ROM 복사본을 생성합니다. 원본 소스는 `src/`, 보드용 ROM은 `mem/board/`, C 코드는 [sw/main.c](sw/main.c)입니다.

## 파일 구성

| 폴더 | 내용 |
|---|---|
| [src/top](src/top/) | SoC 최상위 연결 |
| [src/cpu](src/cpu/) | CPU·Control Unit·Datapath |
| [src/apb](src/apb/) | APB Requester·주소 디코더·응답 MUX |
| [src/memory](src/memory/) | Instruction ROM·APB RAM·BRAM 비교안 |
| [src/peripherals](src/peripherals/) | GPIO·FND·UART별 장치 모듈 |
| [src/pkg](src/pkg/) | opcode·ALU enum 패키지 |
| [tb](tb/) | CPU·SoC·BRAM 테스트벤치와 검증용 메모리 |
| [mem](mem/) | 보드용·테스트용 ROM 데이터 |
| [sw](sw/) | 보드 제어 C 프로그램 |
| [constraints](constraints/) | Basys3 핀·클록 XDC |
| [scripts](scripts/) | Vivado 프로젝트 생성·시뮬레이션·CPU 결과 비교 |
| [docs](docs/) | 구조·검증·블록도·파형·참고 기록 |

생성 파일 `build/`는 Git 추적에서 제외합니다. [이전 경로 → 새 경로](docs/reorganization.md)를 참고하세요.

## 테스트 구성

| Simulation set | Top | 목적 |
|---|---|---|
| sim_1 | tb_rv32i | 기본 SoC 실행 관찰, 100 us |
| sim_cpu | tb_cpu | CPU 명령어 실행 기록 및 비교 |
| sim_soc | tb_soc | GPIO·UART 에코·FND 통합, 약 42 ms |
| sim_bram | tb_bram | 일반 RAM과 BRAM 구현의 동작 비교 |

```tcl
current_fileset -simset [get_filesets sim_soc]
launch_simulation
run all
```

다른 테스트를 실행하기 전에 `close_sim`으로 현재 시뮬레이션을 닫습니다. 배치 실행은 프로젝트 폴더에서 `vivado -mode batch -source scripts/run_sim.tcl -tclargs soc`를 사용합니다. 자세한 신호·검증 범위는 [검증 문서](docs/verification.md)를 확인하세요.

## 발표자료에 보고된 결과

| 항목 | 발표자료의 기록 |
|---|---|
| 명령어 | 지원 대상 37개 명령어의 기대값·측정값 일치 |
| 통합 동작 | 스위치 입력·LED 출력·UART 1A7f 에코·FND 1A7F 표시 |
| 최종 구현 | 100 MHz, WNS +0.831 ns, LUT 10,654, FF 2,758 |
| BRAM 비교안 | WNS +0.885 ns, LUT 1,384, FF 538, BRAM 1개 |

위 수치는 **첨부 발표자료의 보고값**입니다. 이번 GitHub 정리 과정에서 재측정하거나 모든 기능 테스트를 재실행하지 않았습니다. BRAM은 별도 비교 모듈이며 보드 검증 전이라 최종 Top에는 적용되지 않았습니다. 이전 패키지 작업에서는 동일 RTL의 Vivado RTL elaboration과 ROM 로딩을 확인했습니다.

## 발표자료의 파형과 구현 화면

아래는 첨부 발표자료에 포함된 화면이며, 이번 GitHub 정리에서 새로 생성한 실행 결과가 아닙니다.

### APB 쓰기 / 읽기

![APB write](docs/images/slide-17-1.png)

![APB read](docs/images/slide-17-2.png)

### 통합 동작

![SoC waveform](docs/images/slide-30-1.png)

### 타이밍과 자원

![Timing report](docs/images/slide-31-1.png)

![Resource report](docs/images/slide-31-2.png)

## 자료와 출처

- [발표 슬라이드 내용 기록](docs/presentation-notes.md): 업로드 PPT의 텍스트를 페이지별 정리
- [구조와 제어 흐름](docs/architecture.md)
- [레지스터·핀 설명](docs/peripherals.md)
- [검증과 한계](docs/verification.md)
- [폴더 정리 후 경로·RTL 점검](docs/layout-check.md)
- [입력 파일 추적 정보](docs/source-manifest.json)
- [원본 팀 저장소](https://github.com/jinha1544/rv32i_project)
- [원본 패키지 참고 문서](docs/reference/original-README.md)

첨부 ZIP 안의 RTL·ROM·테스트벤치·C 코드는 그대로 보존했습니다. 별도로 제안됐던 FND 컨트롤러 수정본은 이 업로드 ZIP에 포함되지 않아 적용하지 않았습니다.

구성 참고: [suminY9/kcci_2026의 team_project](https://github.com/suminY9/kcci_2026/tree/main/06_RISC-V/0_team_project). src·tb·핀 설정을 구분하는 방식을 참고했으며, 다른 팀 RTL이나 ROM을 가져와 섞지 않았습니다.
