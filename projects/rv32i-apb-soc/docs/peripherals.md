# 레지스터와 핀

CPU는 주변장치 레지스터를 읽고 써서 장치를 제어합니다. DDR·IDR·ODR은 레지스터 이름입니다.

| 장치 | DDR의 의미 | 입력과 출력 |
|---|---|---|
| GPO | 1: 출력 허용, 0: high-Z | ODR → LED0~7 |
| GPI | 1: 입력 사용, 0: 읽기 0 | SW0~7 → 동기화 → IDR |
| GPIO | 1: 출력, 0: 입력 | 하위 4핀 LED8~11, 상위 4핀 SW8~11. DDR=0x0F |

GPIO에서 출력으로 설정한 핀의 IDR 비트는 0으로 처리합니다. 입력은 2단 플립플롭을 통해 동기화합니다.

## FND

CTR[4]=0이면 4비트씩 글꼴을 선택하고, 1이면 ASCII 8비트씩 해석합니다. 코드상 'BCD'라는 이름을 쓰지만 A~F도 표시하는 16진 글꼴 모드입니다. CTR[3:0]은 자리별 사용 여부이며 bit0이 오른쪽 끝입니다. ODR 0x1A7F와 ASCII 0x31413746은 모두 1A7F로 표시할 수 있습니다. 자리 전환 2 kHz는 네 자리 전체 갱신으로 약 500 Hz입니다.

## UART

| 레지스터 | 의미 |
|---|---|
| STATUS bit0 / bit1 | TX FIFO empty / full |
| STATUS bit2 / bit3 | RX FIFO empty / full |
| TX_DATA[7:0] | 쓰면 송신 FIFO에 추가. full이면 버려짐 |
| RX_DATA[7:0] | 읽으면 수신 FIFO에서 한 바이트 꺼냄. empty이면 0 |

9600 baud / 8N1의 한 프레임은 시작 1 + 데이터 8 + 정지 1 = 10비트이며 약 1.04 ms입니다. C 코드가 STATUS를 확인하고 송수신합니다.

## Basys3 주요 핀

| 용도 | 핀 |
|---|---|
| 100 MHz | W5 |
| BTNC reset | U18, active high |
| UART RX / TX | B18 / A18 |
| GPI[0:7] | V17 V16 W16 W17 W15 V15 W14 W13 |
| GPO[0:7] | U16 E19 U19 V19 W18 U15 U14 V14 |
| GPIO[0:3] / [4:7] | V13 V3 W3 U3 / V2 T3 T2 R3 |
| fnd_com[0:3] | U2 U4 V4 W4 |
| fnd_font[0:7] | W7 W6 U8 V8 U5 V5 U7 V7 |

전체 설정은 hardware 안 Basys-3-Master.xdc가 기준입니다. 표의 [0:7] 표기는 나열 순서이며 RTL 벡터 선언은 [7:0]입니다.
