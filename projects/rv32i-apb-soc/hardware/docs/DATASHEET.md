# RV32I APB Peripherals Datasheet

RV32I CPU의 APB 버스에 연결하는 8비트 GPIO 3종, UART, 4자리 FND의 레지스터와 동작을 정리한 문서입니다.

| 항목 | 값 |
| --- | --- |
| 대상 보드 | Digilent Basys-3 (`xc7a35tcpg236-1`) |
| 버스 | APB, 주소 32비트 / 데이터 32비트 |
| 클럭 (PCLK) | 100 MHz |
| 리셋 (PRESETn) | active-low (보드의 BTNC를 반전해서 사용) |
| I/O 전압 | 3.3 V (LVCMOS33) |
| 문서 기준일 | 2026-12-27 |

## 목차

1. [주요 특징](#1-주요-특징)
2. [블록 다이어그램](#2-블록-다이어그램)
3. [메모리 맵](#3-메모리-맵)
4. [APB 인터페이스](#4-apb-인터페이스)
5. [GPO](#5-gpo--8비트-출력)
6. [GPI](#6-gpi--8비트-입력)
7. [GPIO](#7-gpio--8비트-입출력)
8. [UART](#8-uart)
9. [FND](#9-fnd--4자리-7세그먼트)
10. [핀 배치](#10-핀-배치)
11. [주의 사항](#11-주의-사항)

---

## 1. 주요 특징

| 모듈 | 기능 | `rv32i_top` 연결 |
| --- | --- | --- |
| `apb_gpo` | 8비트 출력, 핀별 high-Z | 연결됨 |
| `apb_gpi` | 8비트 입력, 핀별 입력 사용 설정 | 연결됨 |
| `apb_gpio` | 8비트 입출력, 핀별 방향 설정 | 연결됨 |
| `apb_uart` | 8N1, 9600 baud, 송수신 FIFO 각 16바이트 | 연결됨 |
| `apb_fnd` | 4자리 표시, BCD / ASCII 모드, 2000 Hz 자리 전환 | 연결됨 |

## 2. 블록 다이어그램

```
                 +---------------+
 rv32i_cpu <---->| apb_requester |
                 +-------+-------+
                         | APB
    +---------+----------+-----------+------------+-----------+
    | PSEL0   | PSEL1    | PSEL2     | PSEL3      | PSEL4     | PSEL5
+---+----+ +--+------+ +-+-------+ +-+--------+ +-+-------+ +-+--------+
| apb_   | | apb_gpo | | apb_gpi | | apb_gpio | | apb_fnd | | apb_uart |
|data_mem| |         | |         | |          | |         | |          |
+--------+ +---+-----+ +---+-----+ +---+------+ +---+-----+ +---+------+
               |           |           |            |           |
            GPO[7:0]    GPI[7:0]   GPIO[7:0]   fnd_com[3:0]   RX, TX
                                               fnd_font[7:0]
```

## 3. 메모리 맵

| 시작 주소 | 모듈 | PSEL | 상태 |
| --- | --- | --- | --- |
| `0x1000_0000` | `apb_data_mem` (256바이트) | `PSELx[0]` | 연결됨 |
| `0x2000_0000` | `apb_gpo` | `PSELx[1]` | 연결됨 |
| `0x2000_1000` | `apb_gpi` | `PSELx[2]` | 연결됨 |
| `0x2000_2000` | `apb_gpio` | `PSELx[3]` | 연결됨 |
| `0x2000_3000` | `apb_fnd` | `PSELx[4]` | 연결됨 |
| `0x2000_4000` | `apb_uart` | `PSELx[5]` | 연결됨 |

**레지스터 요약**

| 모듈 | 오프셋 | 이름 | 접근 | 리셋 값 | 설명 |
| --- | --- | --- | --- | --- | --- |
| GPO | `0x00` | DDR | R/W | `0x00` | 출력 사용 |
| GPO | `0x04` | ODR | R/W | `0x00` | 출력 값 |
| GPI | `0x00` | DDR | R/W | `0x00` | 입력 사용 |
| GPI | `0x04` | IDR | R | `0x00` | 입력 값 |
| GPIO | `0x00` | DDR | R/W | `0x00` | 방향 |
| GPIO | `0x04` | IDR | R | `0x00` | 입력 값 |
| GPIO | `0x08` | ODR | R/W | `0x00` | 출력 값 |
| FND | `0x00` | CTR | R/W | `0x00` | 모드, 자리별 켜기 |
| FND | `0x04` | ODR | R/W | `0x0000_0000` | 표시 값 |
| UART | `0x00` | STATUS | R | `0x05` | FIFO 상태 |
| UART | `0x04` | TX_DATA | R/W | `0x00` | 송신 데이터 |
| UART | `0x08` | RX_DATA | R | `0x00` | 수신 데이터 |

- 사용하지 않는 비트는 0으로 읽히고, 써도 무시됩니다.
- 표에 없는 오프셋은 0으로 읽히고, 써도 무시됩니다.
- GPI와 GPIO의 IDR 리셋 값은 리셋 중의 값입니다. 리셋이 풀리면 핀 상태를 따라갑니다.

## 4. APB 인터페이스

모든 주변장치는 `PREADY = PSEL && PENABLE`이라서 wait state 없이 동작합니다. 한 번의 전송은 SETUP 1클럭과 ACCESS 1클럭입니다.

```
           SETUP   ACCESS
PCLK     __|--|__|--|__|--|__
PADDR    --<  address     >--
PWRITE   --<  1:W / 0:R   >--
PSEL     __|--------------|__
PENABLE  ________|--------|__
PREADY   ________|--------|__
PWDATA   --<  write data  >--
PRDATA   --------< valid  >--
```

- 할당되지 않은 주소는 `apb_requester`가 직접 응답해 같은 타이밍으로 전송을 끝냅니다.
- 쓰기 값은 ACCESS가 끝나는 PCLK 상승 에지에 레지스터에 저장됩니다.
- 바이트 단위 쓰기 신호(PSTRB)가 없습니다. 주변장치 레지스터는 **32비트 `lw` / `sw`로만** 접근하십시오.

---

## 5. GPO — 8비트 출력

**DDR (`0x00`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | DDR | 핀별 출력 사용. 0: high-Z, 1: ODR 값 출력 |

**ODR (`0x04`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | ODR | 핀별 출력 값 |

## 6. GPI — 8비트 입력

**DDR (`0x00`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | DDR | 핀별 입력 사용. 0: IDR이 0으로 고정, 1: 핀 값 읽기 |

**IDR (`0x04`, R, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | IDR | 핀별 입력 값 (`핀 & DDR`) |

핀이 바뀐 뒤 IDR에 반영되기까지 2단 동기화를 포함해 3클럭이 걸립니다.

> GPI의 DDR은 **1이 입력 사용**입니다. GPIO의 DDR(0이 입력)과 반대이므로 주의하십시오.

## 7. GPIO — 8비트 입출력

**DDR (`0x00`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | DDR | 핀별 방향. 0: 입력 (high-Z), 1: 출력 |

**IDR (`0x04`, R, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | IDR | 핀별 입력 값. 출력으로 설정한 핀은 0으로 읽힘 |

**ODR (`0x08`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | ODR | 핀별 출력 값. DDR이 1인 핀에만 나타남 |

핀이 바뀐 뒤 IDR에 반영되기까지 2클럭이 걸립니다.

보드에서는 `GPIO[3:0]`이 LD8 ~ LD11, `GPIO[7:4]`가 SW8 ~ SW11에 연결되어 있으므로 **DDR에 `0x0F`를 쓰십시오.** 다음은 스위치 값을 LED에 표시하는 예입니다.

```c
#define GPIO_BASE 0x20002000u
#define GPIO_DDR  (*(volatile unsigned int *)(GPIO_BASE + 0x00))
#define GPIO_IDR  (*(volatile unsigned int *)(GPIO_BASE + 0x04))
#define GPIO_ODR  (*(volatile unsigned int *)(GPIO_BASE + 0x08))

GPIO_DDR = 0x0F;                       /* [3:0] 출력, [7:4] 입력 */
while (1) GPIO_ODR = GPIO_IDR >> 4;    /* SW8~11 -> LD8~11 */
```

---

## 8. UART

### 8.1 구조

```
              push  +---------+ ~empty -> tx_start +---------+
          +-------->| TX FIFO |------------------->| uart_tx |--> TX
+-----------+ data  | 16 bytes|<-------------------|         |
|   APB     |       +---------+    pop <- ~tx_busy +---------+
| completer |
|           | data  +---------+      push, data    +---------+
+-----------+<------| RX FIFO |<-------------------| uart_rx |<-- RX
          +-------->| 16 bytes|      (rx_done)     +---------+
              pop   +---------+
```

### 8.2 통신 규격

| 항목 | 값 |
| --- | --- |
| 프레임 | start 1비트, data 8비트 (LSB first), parity 없음, stop 1비트 |
| 기본 속도 | 9600 baud (실제 9600.6 baud) |
| 1바이트 전송 시간 | 약 1.04 ms |
| 샘플링 | 16배 오버샘플링, 비트 중앙에서 샘플 |
| RX 입력 | 2단 동기화 |

| 파라미터 | 기본값 | 설명 |
| --- | --- | --- |
| `BAUD_RATE` | 9600 | 통신 속도. PCLK 100 MHz 기준 |
| `FIFO_DEPTH` | 4 | 송신·수신 FIFO 각각의 깊이. 2의 거듭제곱만 가능. `rv32i_top`에서는 16으로 설정 |

| `BAUD_RATE` | 분주비 | 실제 속도 | 오차 |
| --- | --- | --- | --- |
| 9600 | 651 | 9600.6 | +0.01 % |
| 19200 | 325 | 19230.8 | +0.16 % |
| 38400 | 162 | 38580.2 | +0.47 % |
| 57600 | 108 | 57870.4 | +0.47 % |
| 115200 | 54 | 115740.7 | +0.47 % |

### 8.3 레지스터

**STATUS (`0x00`, R, 리셋 `0x05`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:4 | - | 예약 |
| 3 | RX_FULL | 1: 수신 FIFO가 가득 참 |
| 2 | RX_EMPTY | 1: 읽을 데이터가 없음 |
| 1 | TX_FULL | 1: 송신 FIFO가 가득 참 |
| 0 | TX_EMPTY | 1: 송신 FIFO가 비었음 |

`TX_EMPTY = 1`이어도 마지막 바이트는 아직 TX 핀으로 전송 중일 수 있습니다.

**TX_DATA (`0x04`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | TX_DATA | 쓰면 송신 FIFO에 추가. 읽으면 마지막으로 쓴 값 |

`TX_FULL = 1`일 때 쓴 값은 전송되지 않고 버려집니다.

**RX_DATA (`0x08`, R, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:8 | - | 예약 |
| 7:0 | RX_DATA | 가장 먼저 받은 바이트. `RX_EMPTY = 1`이면 0 |

**읽을 때마다 수신 FIFO에서 1바이트가 제거됩니다.**

### 8.4 오류 처리

- **수신 넘침**: 수신 FIFO가 가득 찬 상태에서 받은 바이트는 버려지며, 이를 알리는 플래그는 없습니다.
- **프레임 오류**: stop 비트가 0이면 그 바이트는 저장하지 않고 버리며, 이를 알리는 플래그는 없습니다.

### 8.5 사용 예 (C)

```c
#define UART_BASE     0x20004000u
#define UART_STATUS   (*(volatile unsigned int *)(UART_BASE + 0x00))
#define UART_TX_DATA  (*(volatile unsigned int *)(UART_BASE + 0x04))
#define UART_RX_DATA  (*(volatile unsigned int *)(UART_BASE + 0x08))

#define UART_TX_FULL  (1u << 1)
#define UART_RX_EMPTY (1u << 2)

void UART_putc(unsigned char data) {
    while (UART_STATUS & UART_TX_FULL);
    UART_TX_DATA = data;
}

/* 1: 읽기 성공, 0: 받은 데이터 없음 */
int UART_getc(unsigned char *data) {
    if (UART_STATUS & UART_RX_EMPTY) return 0;
    *data = (unsigned char)UART_RX_DATA;
    return 1;
}
```

---

## 9. FND — 4자리 7세그먼트

### 9.1 구조

```
+---------------+  control {mode, en}   +----------------+
| APB completer |---------------------->|                |--> fnd_com[3:0]
|   CTR, ODR    |  wdata[31:0]          | fnd_controller |
|               |---------------------->|                |--> fnd_font[7:0]
+---------------+                       +-------+--------+
                                                |
                                         2000 Hz tick
```

### 9.2 표시 규격

| 항목 | 값 |
| --- | --- |
| 출력 극성 | `fnd_com`, `fnd_font` 모두 active-low (common anode) |
| 자리 전환 | 2000 Hz (한 자리 0.5 ms) |
| 전체 갱신 | 500 Hz (네 자리 2 ms) |
| 소수점 (dp) | 항상 꺼짐 |

| 파라미터 | 기본값 | 설명 |
| --- | --- | --- |
| `TICK_FREQ` | 2000 | 자리 전환 주파수 [Hz]. PCLK 100 MHz 기준 |

### 9.3 레지스터

**CTR (`0x00`, R/W, 리셋 `0x00`)**

| 비트 | 이름 | 설명 |
| --- | --- | --- |
| 31:5 | - | 예약 |
| 4 | MODE | 0: BCD, 1: ASCII |
| 3:0 | EN | 자리별 켜기. 0: 꺼짐, 1: 표시. `[0]`이 오른쪽 끝, `[3]`이 왼쪽 끝 |

| CTR 값 | 동작 |
| --- | --- |
| `0x00` | 전체 꺼짐 |
| `0x0F` | BCD, 네 자리 모두 표시 |
| `0x03` | BCD, 오른쪽 두 자리만 표시 |
| `0x1F` | ASCII, 네 자리 모두 표시 |

**ODR (`0x04`, R/W, 리셋 `0x0000_0000`)**

| 모드 | 왼쪽 첫째 자리 | 둘째 | 셋째 | 오른쪽 끝 | `1234` 표시 |
| --- | --- | --- | --- | --- | --- |
| BCD | `[15:12]` | `[11:8]` | `[7:4]` | `[3:0]` | `0x0000_1234` |
| ASCII | `[31:24]` | `[23:16]` | `[15:8]` | `[7:0]` | `0x3132_3334` |

- BCD 모드에서 `ODR[31:16]`은 표시에 쓰이지 않습니다. `0xA`~`0xF`는 `A`~`F`로 표시됩니다.
- ASCII 모드는 `0`~`9`, `A`~`F`, `a`~`f`만 표시합니다. 소문자도 대문자와 같은 모양이며, 그 외 글자는 그 자리만 꺼집니다.

### 9.4 글꼴 표

`fnd_font = {dp, g, f, e, d, c, b, a}`, 0이 켜짐

| 표시 | 값 | 표시 | 값 | 표시 | 값 | 표시 | 값 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | `0xC0` | 4 | `0x99` | 8 | `0x80` | C | `0xC6` |
| 1 | `0xF9` | 5 | `0x92` | 9 | `0x90` | D | `0xA1` |
| 2 | `0xA4` | 6 | `0x82` | A | `0x88` | E | `0x86` |
| 3 | `0xB0` | 7 | `0xF8` | B | `0x83` | F | `0x8E` |

### 9.5 사용 예 (C)

```c
#define FND_BASE  0x20003000u
#define FND_CTR   (*(volatile unsigned int *)(FND_BASE + 0x00))
#define FND_ODR   (*(volatile unsigned int *)(FND_BASE + 0x04))

#define FND_EN_ALL 0x0Fu        /* bit 0: 오른쪽 끝 자리 */
#define FND_ASCII  (1u << 4)

/* BCD: FND_showBcd(0x1234, FND_EN_ALL) -> "1234"
        FND_showBcd(0x0012, 0x03)       -> "  12" */
void FND_showBcd(unsigned int bcd, unsigned int en) {
    FND_ODR = bcd;
    FND_CTR = en & FND_EN_ALL;
}

/* ASCII: FND_showAscii("12AB") -> "12AB" (4글자 필요) */
void FND_showAscii(const char *s) {
    FND_ODR = ((unsigned int)(unsigned char)s[0] << 24)
            | ((unsigned int)(unsigned char)s[1] << 16)
            | ((unsigned int)(unsigned char)s[2] << 8)
            |  (unsigned int)(unsigned char)s[3];
    FND_CTR = FND_ASCII | FND_EN_ALL;
}
```

---

## 10. 핀 배치

비트 순서는 모두 `[0]`부터입니다.

| 신호 | 보드 연결 | FPGA 핀 | 상태 |
| --- | --- | --- | --- |
| `clk` | 100 MHz 클럭 | W5 | 연결됨 |
| `rst` | BTNC (active-high) | U18 | 연결됨 |
| `GPI[0:7]` | SW0 ~ SW7 | V17, V16, W16, W17, W15, V15, W14, W13 | 연결됨 |
| `GPO[0:7]` | LD0 ~ LD7 | U16, E19, U19, V19, W18, U15, U14, V14 | 연결됨 |
| `GPIO[0:3]` | LD8 ~ LD11 (출력) | V13, V3, W3, U3 | 연결됨 |
| `GPIO[4:7]` | SW8 ~ SW11 (입력) | V2, T3, T2, R3 | 연결됨 |
| `RX` | USB-UART (PC → FPGA) | B18 | 연결됨 |
| `TX` | USB-UART (FPGA → PC) | A18 | 연결됨 |
| `fnd_font[0:7]` | 세그먼트 a ~ g, dp | W7, W6, U8, V8, U5, V5, U7, V7 | 연결됨 |
| `fnd_com[0:3]` | 자리 선택, `[0]`이 오른쪽 끝 | U2, U4, V4, W4 | 연결됨 |

## 11. 주의 사항

1. **할당되지 않은 주소는 읽으면 0이고, 써도 무시됩니다.** 에러를 알리는 신호(`PSLVERR`)나 예외는 없으므로, 주소를 잘못 써도 프로그램은 계속 진행됩니다.
2. **주소는 일부 비트만 비교합니다.** 장치는 `[31:28]`과 `[15:12]`로, 레지스터는 `[7:0]`으로 고르므로 같은 레지스터가 여러 주소에서 보입니다. 이 문서의 주소만 사용하십시오. (`apb_data_mem`은 `[31:28]`로만 선택)
3. **`GPIO[7:4]`는 출력으로 설정하지 마십시오.** 스위치가 이미 구동하는 핀이라 출력끼리 충돌합니다.
4. **인터럽트가 없습니다.** UART는 STATUS를 반복해서 읽어(polling) 확인해야 합니다.

**검증 상태**

| 모듈 | 단독 시뮬레이션 | CPU 연동 시뮬레이션 |
| --- | --- | --- |
| `apb_gpo`, `apb_gpi` | - | 통과 |
| `apb_gpio` | 통과 | 통과 |
| `apb_uart` | 이전 버전 통과 | 통과 (9600 baud, 4글자 에코) |
| `apb_fnd` | 현재 버전 미실행 | ASCII 모드 통과, BCD 모드 미실행 |
| 할당되지 않은 주소의 응답 | 미실행 | 미실행 |

보드 동작 확인 결과는 이 문서에 포함되어 있지 않습니다. CPU 연동 결과는 `sw/main.c`를 최상위 모듈에서 42 ms 동안 실행한 것입니다(`sim/run.bat soc`). `apb_uart`의 단독 시뮬레이션은 stop 비트 검사를 추가하고 FIFO 깊이를 4에서 16으로 늘리기 전의 것이며, stop 비트 오류와 FIFO가 가득 찬 경우는 현재 버전으로 시험하지 않았습니다. 전체 설계는 현재 버전으로 합성·배치배선을 통과했고, Vivado 기본 설정에서 100 MHz 타이밍을 만족합니다(WNS +0.831 ns). 명령어 ROM이 LUT로 만들어지므로 이 값은 프로그램에 따라 달라집니다. 이 문서의 C 예제는 컴파일해 보지 않은 참고용 코드입니다.
