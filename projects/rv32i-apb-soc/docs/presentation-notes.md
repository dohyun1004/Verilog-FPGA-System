# 발표자료 내용 기록

대한상공회의소 AI 시스템반도체 설계 2기 1조 · 서도현 · 이재성 · 황진하 · 2026-12-29

업로드된 54장 PPT에서 추출한 텍스트입니다. 그림·영상은 포함하지 않으며, 페이지 번호는 실제 슬라이드 순서입니다. 일부 슬라이드에 인쇄된 번호와 다를 수 있습니다. 보고된 측정값은 이번 저장소 정리 과정에서 다시 측정하지 않았습니다.

## 1. AI 시스템 반도체 설계 2기 1조

RV32I SoC
RISC-V 멀티사이클 CPU와 APB 기반 주변장치 설계
서도현 · 이재성 · 황진하

## 2. 목차

개요
목표, 이전 프로젝트와의 차이, 설계 사양
CPU 설계
명령어 형식, 구조 비교, 데이터패스, 제어 유닛, 검증
SoC와 APB
SoC 정의와 구조, 메모리 맵, APB 신호와 전송, Requester
주변장치
구성, GPO · GPI · GPIO · FND · UART 데이터시트
소프트웨어와 검증
레지스터 접근, 메인 프로그램, 통합 시뮬레이션, 구현 결과, 보드
결론 및 고찰
타이밍 위반 해결, Block RAM 전환, 결론 및 향후 과제

## 3. 1. 개요

프로젝트 개요
설계 사양

## 4. 프로젝트 개요

설계 목표
1.  멀티사이클 CPU
명령어 실행을 5개 상태로 분할
보드 clock 100 MHz에서 동작
2.  APB 기반 SoC
표준 버스 APB로 CPU · 메모리 · 장치 연결
주소만으로 장치를 구분해 접근
3.  C 프로그램 실행
컴파일한 기계어를 ROM에 저장해 실행
LED · 스위치 · FND · UART 제어
이전 프로젝트와의 차이
항목
이전 프로젝트
이번 프로젝트
CPU 구조
싱글 사이클
멀티사이클 (FSM 5개 상태)
동작 clock
50 MHz
100 MHz (WNS +0.831 ns)
메모리 · 장치 연결
데이터 메모리를 CPU에 직접 연결
APB 버스에 데이터 메모리와 주변장치 5개 연결
입출력
없음, 시뮬레이션 파형으로 결과 확인
GPO · GPI · GPIO · FND · UART
실행 프로그램
1부터 10까지 더하는 C 코드
입력을 읽어 장치를 제어하는 C 코드 (명령어 138개)
※ SoC (System on Chip) : 시스템을 칩 하나에 집적한 것     APB (Advanced Peripheral Bus) : 주변장치용 표준 버스     WNS (Worst Negative Slack) : 가장 느린 경로의 여유 시간
※ GPO · GPI · GPIO : 범용 출력 · 입력 · 입출력     FND : 7-segment 숫자 표시     UART : PC와의 직렬 통신

## 5. 설계 사양

항목
내용
ISA
RV32I 40개 중 37개 (FENCE · ECALL · EBREAK 제외)
CPU
멀티사이클, FSM 5개 상태, 명령어당 3 ~ 7 clock (APB 연결 기준)
명령어 메모리
ROM 32bit × 256개 (1 KB), .mem 파일로 초기화
데이터 메모리
RAM 256 byte, byte · half · word 접근, Little Endian
버스
APB, Requester 1개 + Completer 6개 (데이터 메모리, 주변장치 5개)
주변장치
GPO 8bit, GPI 8bit, GPIO 8bit, FND 4자리, UART 9600 baud
FPGA 보드
Digilent Basys-3 (AMD Artix-7 XC7A35T), 100 MHz clock
자원 사용량
LUT 10,654개 (51 %), 플립플롭 2,758개 (7 %)
개발 도구 · 언어
Vivado 2020.2, SystemVerilog, C

## 6. 2. CPU 설계

RV32I 명령어 형식
싱글 사이클과 멀티사이클 구조 비교
CPU 데이터패스
제어 유닛과 상태 천이
명령어 실행 파형
명령어 검증

## 7. RV32I 명령어 형식

RV32I
RISC-V 32bit Integer
RISC-V : 규격이 공개되어 누구나 구현할 수 있는 ISA (Instruction Set Architecture, 명령어 집합 구조)
RV32I : 32bit 레지스터 32개와 정수 명령어로 이루어진 기본 규격
형식
31 ~ 25
24 ~ 20
19 ~ 15
14 ~ 12
11 ~ 7
6 ~ 0
구현한 명령어
개수
R
funct7
rs2
rs1
funct3
rd
opcode
레지스터 연산 ADD SUB SLL …
I
imm[11:0]
rs1
funct3
rd
opcode
상수 연산 9, Load 5, JALR 1
S
imm[11:5]
rs2
rs1
funct3
imm[4:0]
opcode
SB SH SW
B
imm[12|10:5]
rs2
rs1
funct3
imm[4:1|11]
opcode
BEQ BNE BLT BGE BLTU BGEU
U
imm[31:12]
rd
opcode
LUI AUIPC
J
imm[20|10:1|11|19:12]
rd
opcode
JAL
제외한 명령어
FENCE · ECALL · EBREAK : 멀티코어, 운영체제, 디버거용 명령어

## 8. 싱글 사이클과 멀티사이클 구조 비교

싱글 사이클
명령어 읽기
레지스터 읽기
연산
메모리 접근
결과 저장
1 clock에 전부
멀티사이클
명령어 읽기
FETCH
레지스터 읽기
DECODE
연산
EXECUTE
메모리 접근
MEM
결과 저장
WB
단계마다 1 clock
■ 단계 사이 레지스터
비교
싱글 사이클 (이전 프로젝트)
멀티사이클 (이번 프로젝트)
명령어 1개
1 clock
3 ~ 5 clock
clock 속도
50 MHz   (100 MHz에서 slack -6.352 ns)
100 MHz   (slack +0.831 ns)
명령어 1개의 시간
20 ns
30 ~ 50 ns
응답이 늦은 장치
연결 불가, 1 clock 안에 값이 와야 함
연결 가능, MEM 상태에서 응답을 기다림
※ slack : 0 이상이면 해당 clock에서 동작 (6장에서 설명).  싱글은 CPU만, 멀티는 주변장치를 포함한 SoC 전체의 배치배선 결과.  clock 수는 메모리를 직접 연결했을 때 기준

## 9. CPU 데이터패스

FETCH
DECODE
EXECUTE
MEM
WB
PC
명령어
메모리
ROM
IR
Control Unit
상태 · 제어 신호
Register File
32bit × 32개
Extend
ALU
RD1
RD2
imm
ALU
+ 비교기
데이터 메모리
또는
APB 버스
계산 결과는 바로 저장
다음 PC 계산
PC+4 · PC+imm · RD1+imm
b_taken
imm · PC+imm · PC+4
rd에 저장
다음 PC
■ 싱글 사이클에 없던 레지스터
→ 결과 저장   → PC 이동
단계가 끝날 때
FETCH
DECODE
EXECUTE
MEM
저장하는 값
IR (명령어)
RD1 · RD2 · imm · ALU 제어
ALU 결과 (주소) · 쓸 값
읽은 값

## 10. 제어 유닛과 상태 천이

FETCH
명령어를 읽어
IR에 저장
DECODE
레지스터 값 · 상수
ALU 제어 신호 준비
EXECUTE
ALU 계산, PC 이동
계산 결과 저장
MEM
메모리 읽기 · 쓰기
READY까지 대기
WB
읽은 값을
레지스터에 저장
계산 · 분기 · 점프 완료
Store 완료
READY = 0
Load 완료
명령어
거치는 상태
메모리 직접 연결
APB 버스 연결
3 clock
3 clock
계산 · 분기 · 점프  29개
FETCH
DECODE
EXECUTE
4 clock
6 clock
Store  3개
FETCH
DECODE
EXECUTE
MEM
5 clock
7 clock
Load  5개
FETCH
DECODE
EXECUTE
MEM
WB
MEM 상태
READY = 1이 될 때까지 대기.   APB 연결 시 요청 1 + SETUP 1 + ACCESS 1 = 3 clock

## 11. 명령어 실행 파형

add x3, x1, x2 : 3 clock
DECODE    x1 = FFFFFFF6 (-10), x2 = 3을 저장
EXECUTE   -10 + 3 = -7 (FFFFFFF9)을 x3에 저장
beq x1, x1, +8 : 3 clock
EXECUTE   x1 == x1 → b_taken = 1
다음 PC   0x84 + 8 = 0x8C
lw x24, 0(x13) : 5 clock
EXECUTE   주소 = x13 + 0 = 0x10
MEM   주소 0x10에서 123484F0을 읽음
WB   읽은 값을 x24에 저장
※ Vivado xsim 시뮬레이션 화면

## 12. 명령어 검증

타입
명령어
개수
확인한 값
clock
일치
R
ADD  SUB  SLL  SLT  SLTU  XOR  SRL  SRA  OR  AND
저장된 값
I (연산)
ADDI  SLTI  SLTIU  XORI  ORI  ANDI  SLLI  SRLI  SRAI
저장된 값
I (Load)
LB  LH  LW  LBU  LHU
저장된 값, 부호 확장
S (Store)
SB  SH  SW
메모리에 쓰인 값
B (Branch)
BEQ  BNE  BLT  BGE  BLTU  BGEU
이동할 때와 안 할 때의 PC
U
LUI  AUIPC
저장된 값
J · JR
JAL  JALR
이동한 PC, 복귀 주소
합계
검증 환경
최종 CPU에 RAM을 직접 연결
버스 지연을 빼고 CPU만 검증
Vivado xsim 2020.2
테스트 프로그램
이전 프로젝트의 프로그램을 그대로 사용
37종, 명령어 54개 실행 (175 clock)
분기는 성립 · 불성립을 모두 실행
판정 기준
규격대로 계산하는 Python 모델과 비교
저장 값 · 메모리 쓰기 · 다음 PC · clock 수
명령어마다 자동 비교, 불일치 0건

## 13. 3. SoC와 APB

SoC의 정의와 구성 요소
SoC 구조와 메모리 맵
APB 개요와 신호 구성
APB 전송 타이밍
APB Requester 설계

## 14. SoC의 정의와 구성 요소

SoC
System on Chip
프로세서 · 메모리 · 버스 · 주변장치 등 시스템을 이루는 기능 블록을 하나의 칩에 집적한 것
각 블록은 칩 내부의 버스로 연결되며, 검증된 블록(IP, Intellectual Property)을 재사용해 구성
보드 단위 시스템
SoC
PCB (보드)
칩 1개
CPU 칩
메모리 칩
I/O 칩
통신 칩
칩 사이를 보드 배선으로 연결
CPU
메모리
GPIO
UART
칩 내부 버스 (on-chip bus)
구성 요소
역할
본 설계
프로세서
명령어 실행, 전체 동작 제어
RV32I 멀티사이클 CPU
메모리
프로그램과 데이터 저장
명령어 ROM 1 KB, 데이터 RAM 256 byte
버스
블록 사이의 데이터 전달
APB (Requester 1개, Completer 6개)
주변장치
외부 입출력과 통신
GPO · GPI · GPIO · FND · UART
외부 연결
칩의 핀과 외부 부품 연결
Basys-3의 LED · 스위치 · 7-segment · USB-UART
※ SoC 구조를 FPGA(Artix-7)의 로직으로 구현한 설계

## 15. SoC 구조와 메모리 맵

명령어 메모리 (ROM)
32bit × 256개, C 프로그램 저장
RV32I CPU
멀티사이클, 100 MHz
주소 · 쓸 값
요청
읽은 값
READY
APB Requester
주소를 보고 장치 1개를 선택 (PSEL)
응답을 CPU에 전달 (READY)
A
P
B
PSEL0
데이터 메모리
0x1000_0000
256 byte RAM
변수 · 스택
PSEL1
GPO
0x2000_0000
8bit 출력
LED 0 ~ 7
PSEL2
GPI
0x2000_1000
8bit 입력
스위치 0 ~ 7
PSEL3
GPIO
0x2000_2000
8bit 입출력
LED · 스위치 8 ~ 11
PSEL4
FND
0x2000_3000
4자리 표시
7-segment
PSEL5
UART
0x2000_4000
직렬 통신
PC (USB)
Memory-mapped I/O
장치의 레지스터에 메모리 주소를 할당하고 lw · sw로 접근하는 방식.  입출력 전용 명령어가 필요 없음
주소 해석
[31:28] 1 = 메모리, 2 = 주변장치     [15:12] 장치 번호     [7:0] 레지스터          예) 0x2000_3004 → FND의 ODR

## 16. APB 개요와 신호 구성

APB
Advanced Peripheral Bus
Arm의 버스 규격 AMBA (Advanced Microcontroller Bus Architecture)에 포함된 주변장치용 버스
한 번에 하나씩 전송, 전송마다 SETUP과 ACCESS 2단계 (최소 2 clock)
APB
Requester
CPU 쪽
전송을 시작
APB
Completer
장치 쪽
응답을 보냄
PADDR [31:0]
PWDATA [31:0]
PWRITE
PSELx
PENABLE
PRDATA [31:0]
PREADY
신호
폭
역할
PCLK
버스 clock (100 MHz)
PRESETn
리셋, 0일 때 동작
PADDR
접근할 주소
PWDATA
장치에 쓸 값
PWRITE
1 = 쓰기, 0 = 읽기
PSELx
장치 선택, 장치마다 1bit
PENABLE
ACCESS 단계 표시
PRDATA
장치에서 읽은 값
PREADY
전송 완료 응답, 0이면 대기
Requester · Completer
전송을 시작하는 쪽과 응답하는 쪽 (이전 명칭 : Master · Slave).   본 설계는 Requester 1개, Completer 6개

## 17. APB 전송 타이밍

쓰기 전송   sw → GPO의 ODR
읽기 전송   lw ← GPIO의 IDR
버스 상태
신호
동작
다음 상태로 가는 조건
IDLE
PSELx = 0
CPU 요청이 있으면 주소와 데이터를 저장
wreq 또는 rreq = 1 → SETUP
SETUP
PSELx = 1, PENABLE = 0
주소 · 데이터 · 방향을 장치에 전달
항상 1 clock 뒤 ACCESS
ACCESS
PSELx = 1, PENABLE = 1
쓰기 값 저장 또는 읽은 값 전달
PREADY = 1 → 완료,  0 → ACCESS 유지
※ SoC에서 C 프로그램을 실행한 Vivado xsim 시뮬레이션 화면

## 18. APB Requester 설계

CPU
MEM 상태
FSM
IDLE → SETUP → ACCESS
주소 · 데이터 레지스터
SETUP 진입 때 저장
응답 MUX (8 → 1)
PRDATA · PREADY 선택
주소 디코더
PADDR[31:28], [15:12]
장치 6개
Completer
wreq, rreq
addr, wdata
READY, rdata
PENABLE
PADDR
PSELx[5:0]
PRDATA0~5, PREADY[5:0]
mux_sel
[31:28]
[15:12]
PSELx
선택되는 장치
-
데이터 메모리
GPO
GPI
GPIO
FND
UART
그 외
그 외
없음, Requester가 응답
장치가 없는 주소의 처리
문제
응답할 장치가 없으면 READY가 계속 0,
CPU가 MEM 상태에서 멈춤
처리
Requester가 ACCESS에서 READY = 1을 직접 생성
읽기는 0을 반환, 쓰기는 무시

## 19. 4. 주변장치

주변장치 구성
GPO
GPI
GPIO
FND
UART

## 20. 주변장치 구성

APB 버스
주소 · 데이터 · 제어
APB Completer
레지스터 읽기 · 쓰기, PREADY 응답
장치 회로
레지스터 값에 따라 동작
보드
핀 · 외부 부품
장치
기능
레지스터
보드 연결
GPO
8bit 출력
DDR · ODR
LED 0 ~ 7
GPI
8bit 입력
DDR · IDR
스위치 0 ~ 7
GPIO
8bit 입출력, 핀마다 방향 설정
DDR · IDR · ODR
LED · 스위치 8 ~ 11
FND
4자리 표시, BCD · ASCII 모드
CTR · ODR
7-segment
UART
9600 baud 송수신, FIFO 각 16 byte
STATUS · TX_DATA · RX_DATA
USB-UART (PC)

## 21. GPO

명칭
General Purpose Output
모듈
apb_gpo
기준 주소
0x2000_0000
보드 연결
LED 0 ~ 7
주요 기능
8bit 출력 포트
비트마다 출력 허용 설정
3-state 출력, 리셋 후 high-Z
블록도
레지스터 맵
오프셋
이름
접근
리셋 값
비트
설명
0x00
DDR
R/W
0x00
[7:0]
출력 허용.  1 = 출력, 0 = high-Z
0x04
ODR
R/W
0x00
[7:0]
핀으로 내보낼 값
C 사용 예
GPO_init(GPOA, 0xff);   GPO_write(GPOA, 0xa5);
Completer
APB 접근
ODR
DDR
LED
출력 허용

## 22. GPI

명칭
General Purpose Input
모듈
apb_gpi
기준 주소
0x2000_1000
보드 연결
스위치 0 ~ 7
주요 기능
8bit 입력 포트
비트마다 입력 허용 설정
입력 동기화 (플립플롭 2단)
블록도
레지스터 맵
오프셋
이름
접근
리셋 값
비트
설명
0x00
DDR
R/W
0x00
[7:0]
입력 허용.  1 = 입력 사용, 0 = 0으로 고정
0x04
IDR
R
0x00
[7:0]
핀에서 읽은 값
C 사용 예
GPI_init(GPIB, 0xff);   sw = GPI_read(GPIB);
Completer
APB 접근
IDR
DDR
&
동기화
스위치
입력 허용

## 23. GPIO

명칭
General Purpose Input / Output
모듈
apb_gpio
기준 주소
0x2000_2000
보드 연결
LED · 스위치 8 ~ 11
주요 기능
8bit 입출력 포트
핀마다 방향 설정, 리셋 후 전체 입력
입력 동기화 (플립플롭 2단)
[3:0] LED 8 ~ 11, [7:4] 스위치 8 ~ 11
블록도
레지스터 맵
오프셋
이름
접근
리셋 값
비트
설명
0x00
DDR
R/W
0x00
[7:0]
핀 방향.  1 = 출력, 0 = 입력
0x04
IDR
R
0x00
[7:0]
핀에서 읽은 값.  출력으로 정한 핀은 0
0x08
ODR
R/W
0x00
[7:0]
핀으로 내보낼 값
C 사용 예
GPIO_init(GPIOC, 0x0f);   GPIO_write(GPIOC, GPIO_read(GPIOC) >> 4);
Completer
APB 접근
ODR
DDR
IDR
핀
동기화

## 24. FND

명칭
Flexible Numeric Display
모듈
apb_fnd
기준 주소
0x2000_3000
보드 연결
7-segment 4자리
주요 기능
4자리 7-segment 표시
BCD · ASCII 표시 모드
자리마다 켜기 · 끄기
0 ~ 9, A ~ F 표시, 자리 전환 2000 Hz
블록도
레지스터 맵
오프셋
이름
접근
리셋 값
비트
설명
0x00
CTR
R/W
0x00
[4]
표시 모드.  0 = BCD, 1 = ASCII
[3:0]
자리별 켜기.  1 = 켜짐, [0]이 오른쪽 끝 자리
0x04
ODR
R/W
0x0
[15:0]
BCD 모드 : 4bit가 한 자리.   0x1A7F → 1A7F
[31:0]
ASCII 모드 : 8bit가 한 자리.   0x31413746 → 1A7F
C 사용 예
FND_init(FND, FND_EN_ALL | FND_ASCII);   FND_ascii(FND, ascii_buffer);
Completer
CTR · ODR
자리 선택
2000 Hz
글자 변환
BCD · ASCII

## 25. UART

명칭
Universal Asynchronous Receiver / Transmitter
모듈
apb_uart
기준 주소
0x2000_4000
보드 연결
USB-UART (PC)
주요 기능
9600 baud, 8N1 (data 8bit, parity 없음, stop 1bit)
송신 · 수신 FIFO 각 16 byte
송신과 수신 동시 동작
블록도
레지스터 맵
오프셋
이름
접근
리셋 값
비트
설명
0x00
STATUS
R
0x05
[0]
송신 FIFO 비어 있음
[1]
송신 FIFO 가득 참
[2]
수신 FIFO 비어 있음
[3]
수신 FIFO 가득 참
0x04
TX_DATA
R/W
0x00
[7:0]
쓰면 송신 FIFO에 추가.  가득 찼으면 버려짐
0x08
RX_DATA
R
0x00
[7:0]
읽으면 수신 FIFO에서 1 byte를 꺼냄.  비어 있으면 0
C 사용 예
if (UART_getc(UART, &uart_data) == SYS_OK) UART_putc(UART, uart_data);
Completer
레지스터 3개
송신 FIFO
16 byte
uart_tx
PC
TX
수신 FIFO
16 byte
uart_rx
PC
RX

## 26. 5. 소프트웨어와 검증

C 코드의 레지스터 접근
메인 프로그램
SoC 통합 시뮬레이션
SoC 통합 시뮬레이션 파형
Vivado 구현 결과
보드 동작 (1) 스위치와 LED
보드 동작 (2) UART와 FND

## 27. C 코드의 레지스터 접근

C 코드
gpo->ODR = 0xA5;
포인터가 가리키는 주소에
값을 쓰는 코드
명령어
sw x15, 4(x22)
x22 = 0x2000_0000
x15 = 0x0000_00A5
CPU
주소 20000004
EXECUTE에서 주소 계산
MEM에서 쓰기 요청
APB
PSELx[1] = 1
주소 2000_0xxx
→ GPO를 선택
GPO
ODR ← A5
주소 하위 04
→ ODR 레지스터에 저장
구조체 선언
typedef struct {
volatile unsigned int DDR;
volatile unsigned int ODR;
} GPO_typedef;
#define GPOA (GPO_typedef *) 0x20000000
멤버
위치
버스 주소
DDR
+ 0x00
0x2000_0000
ODR
+ 0x04
0x2000_0004
구조체 멤버의 순서를 레지스터 주소와 같게 선언

## 28. 메인 프로그램

APP_init();                 // DDR, CTR 설정
FND_ascii(FND, ascii_buffer);   // "0000"
초기화
핀 방향과 FND 모드를 설정
FND에 0000 표시
while (1) {
GPO_write(GPOA, GPI_read(GPIB) & led_mask);
GPIO_write(GPIOC, (GPIO_read(GPIOC) >> 4)
& led_mask);
스위치 → LED
스위치 12개의 값을 같은 번호 LED로
led_mask로 한꺼번에 켜고 끔
while (UART_getc(UART, &uart_data) == SYS_OK) {
while (UART_putc(UART, uart_data) != SYS_OK);
ascii_buffer[3] = ascii_buffer[2];
ascii_buffer[2] = ascii_buffer[1];
ascii_buffer[1] = ascii_buffer[0];
ascii_buffer[0] = uart_data;
FND_ascii(FND, ascii_buffer);
}
UART → PC · FND
받은 글자를 그대로 돌려보냄 (에코)
글자를 한 칸씩 밀어 FND에 표시
수신 FIFO가 빌 때까지 반복
cnt++;
if (cnt == 50) { led_mask ^= 0xff; cnt = 0; }
delay(10);
점멸과 대기
50번(약 0.5초)마다 led_mask를 뒤집음
한 바퀴에 약 10 ms
}

## 29. SoC 통합 시뮬레이션

확인 항목
입력
출력
판정
GPI → GPO
스위치 [7:0] = 10100101
LED [7:0] = 10100101
일치
GPIO
스위치 [11:8] = 1001
LED [11:8] = 1001
일치
FND 초기 표시
프로그램 시작
글자 모양 C0 C0 C0 C0 = 0000
일치
UART 에코
RX에 1A7f 전송 (9600 baud)
TX로 1A7f 수신, 정지 비트 정상
일치
FND 표시
UART로 받은 1A7f
글자 모양 F9 88 F8 8E = 1A7F
일치
LED 점멸
반복 50회 (약 0.52초)
시뮬레이션 시간(42 ms)을 넘음
보드에서 확인
실행 조건
최상위 모듈 rv32i_top 전체 RTL
보드에 올리는 것과 같은 .mem 파일 (명령어 138개)
100 MHz, 42 ms (약 420만 clock), Vivado xsim
확인 방법
UART : 테스트벤치가 9600 baud 신호를 만들어 RX에 입력하고, TX를 다시 문자로 변환
FND : 자리 선택 신호에 맞춰 글자 모양을 모아 4자리로 복원

## 30. SoC 통합 시뮬레이션 파형

스위치 → LED
스위치 [7:0] = 10100101
LED [7:0] = 10100101
UART 에코
RX로 1A7f 입력
TX로 1A7f 출력
FND 표시
처음 : C0 C0 C0 C0 = 0000
수신 후 : F9 88 F8 8E = 1A7F
※ rv32i_top 전체 RTL, 100 MHz, Vivado xsim 시뮬레이션 화면

## 31. Vivado 구현 결과

타이밍
자원 사용량
100 MHz 만족
WNS +0.831 ns (주기 10 ns)
보드 clock 100 MHz에서 동작 가능
FPGA 사용량
LUT 10,654개 (51 %), 플립플롭 2,758개 (7 %)
LUT의 대부분은 데이터 메모리가 사용
※ Vivado 2020.2 기본 설정, Basys-3 (xc7a35tcpg236-1), 배치배선 후

## 32. 보드 동작 (1) 스위치와 LED

1. 시작
조작 : 가운데 버튼으로 리셋
결과 : FND에 0000
2. 스위치 · LED
조작 : 스위치 0 ~ 11을 올림
결과 : 같은 번호의 LED가 약 0.5초마다 점멸
0 ~ 7번은 GPI와 GPO가 담당
8 ~ 11번은 GPIO가 담당

## 33. 보드 동작 (2) UART와 FND

보드
PC 터미널
3. FND
조작 : UART 수신과 동시에 갱신
결과 : FND에 1A7F
4. UART 에코
조작 : PC에서 1A7f 전송 (9600 baud)
결과 : PC 화면에 1A7f가 돌아옴

## 34. 6. 결론 및 고찰

트러블슈팅 : 타이밍 위반 분석
트러블슈팅 : CPU 구조 개선과 결과
고찰 : 데이터 메모리의 Block RAM 전환
결론 및 고찰

## 35. 트러블슈팅 : 타이밍 위반 분석

WNS
Worst Negative Slack, 가장 느린 경로의 여유 시간.   음수이면 해당 clock에서 동작을 보장할 수 없음
Vivado 타이밍 보고서 : 최장 경로
항목
값
시작
PC 레지스터 pc_q_reg[7]
도착
레지스터 파일 register_file_reg
데이터 경로 지연
9.857 ns, LUT 8단
지연 구성
로직 1.942 ns (20 %) + 배선 7.915 ns (80 %)
slack
-0.100 ns
1 clock의 시간 사용
데이터 경로 9.857 ns
clock 주기 10.000 ns
9.857 (경로) + 0.243 (setup 시간 · clock 오차) = 10.100 ns
주기를 0.100 ns 초과
원인 : 상태별 작업량의 불균형
FETCH
DECODE
EXECUTE
PC 갱신
레지스터 값 · 상수 저장
ROM 읽기
디코드
ALU 계산
저장
명령어를 저장하는 레지스터가 없어, EXECUTE에서도 PC로 ROM을 읽은 값을 그대로 사용
ALU 제어 신호를 EXECUTE에서 만들어, 디코드와 ALU 계산이 한 clock에 이어짐

## 36. 트러블슈팅 : CPU 구조 개선과 결과

FETCH
DECODE
EXECUTE
변경 전
PC 갱신
레지스터 값 · 상수 저장
ROM
디코드
ALU
저장
변경 후
ROM 읽기 → IR에 저장
디코드 → 제어 신호 저장
ALU
저장
방법별 slack (100 MHz, 0 이상이면 만족)
방법
계산 명령
slack
변경 전
3 clock
-0.100
① IR 추가
3 clock
-0.019
② ① + 제어 신호 이동
3 clock
+0.615
(비교) ① + WB에서 저장
4 clock
+0.340
※ Vivado 2020.2 기본 설정, 배치배선 후.  최종 버전은 +0.831 ns
개선 후 최장 경로
APB 쓰기 데이터 → 데이터 메모리 경로로 이동

## 37. 고찰 : 데이터 메모리의 Block RAM 전환

지금 : LUT · 플립플롭으로 만든 RAM
LUT 사용량
10,654개
주소를 주면 바로 읽힘 (clock 없이 읽기)
8bit × 256칸, sw 한 번에 4칸을 따로 씀
FPGA의 LUT 51 % 사용
개선안 : Block RAM
LUT 사용량
1,384개
clock에 맞춰 읽기
32bit × 64칸, byte별 쓰기 신호 4개
LUT 7 %와 Block RAM 1개 사용
읽는 데 1 clock이 걸려도 전체 clock 수는 그대로
SETUP
ACCESS
주소가 이미 나와 있음
→ 이때 Block RAM 읽기
읽은 값이 준비됨
→ CPU로 전달
추가 대기
0 clock
항목
지금
Block RAM
플립플롭
2,758
Block RAM
1개
명령어 37개 시뮬레이션
일치
일치
slack (100 MHz)
+0.831 ns
+0.885 ns
Block RAM (BRAM)
FPGA에 내장된 전용 메모리.  XC7A35T에는 36 Kbit 블록 50개.  읽기와 쓰기가 clock에 동기되어야 합성 가능
적용 상태
별도 모듈로 작성해 배치배선과 37개 명령어 시뮬레이션까지 확인.  보드에서 확인하지 않아 최종 설계에는 미적용

## 38. 결론 및 고찰

결론
목표
결과
근거
멀티사이클 CPU
5개 상태로 실행, 37개 명령어가 기대값과 모두 일치
p.5 ~ 10
100 MHz 동작
단계별 작업을 재배치해 WNS -0.100 → +0.615 ns, 최종 +0.831 ns
p.29 ~ 30
APB 기반 SoC
표준 버스에 데이터 메모리와 주변장치 5개를 연결, 장치 없는 주소도 처리
p.11 ~ 21
C 프로그램 실행
스위치 · LED · UART · FND를 한 프로그램에서 제어, 통합 시뮬레이션으로 확인
p.22 ~ 28
고찰
상태를 나누는 것보다 단계별 작업량을 고르게 나누는 것이 중요
타이밍 문제는 시뮬레이션에 보이지 않아 배치배선까지 확인 필요
공통 버스 규격 덕분에 CPU를 바꾸지 않고 장치를 추가
향후 과제
APB 타이머를 추가해 정확한 주기 생성
Block RAM 적용 : LUT 10,654 → 1,384개
파이프라인 구조로 명령어를 겹쳐 실행

## 39. 감사합니다


## 40. 부록

용어 정리
명령어 37개 구성
Control Unit 제어 신호
명령어 타입별 시뮬레이션 파형
주소와 핀 배치
타이밍 · 자원 비교
데이터 메모리의 Block RAM 변경 사항
참고 자료

## 41. 명령어 37개 구성

타입
개수
명령어
동작
R
ADD  SUB  SLL  SLT  SLTU  XOR  SRL  SRA  OR  AND
레지스터끼리 연산
I (연산)
ADDI  SLTI  SLTIU  XORI  ORI  ANDI  SLLI  SRLI  SRAI
레지스터와 상수 연산
I (Load)
LB  LH  LW  LBU  LHU
메모리 → 레지스터
S (Store)
SB  SH  SW
레지스터 → 메모리
B (Branch)
BEQ  BNE  BLT  BGE  BLTU  BGEU
조건이 참이면 PC 이동
U
LUI  AUIPC
상위 20bit 상수 생성
J
JAL
PC 이동 + 복귀 주소 저장
JR
JALR
레지스터 값으로 PC 이동 + 복귀 주소 저장
※ JR (JALR) : 규격상 형식은 I-type, PC를 이동하는 동작이 달라 RTL에서 따로 구분
제외 (3개)
원래 기능
제외한 이유
FENCE
메모리 접근 순서 보장
코어 1개가 명령어를 순서대로 하나씩 실행, 순서가 바뀔 일이 없음
ECALL
운영체제에 기능 요청
운영체제 없이 프로그램 하나만 실행, 요청을 받을 대상이 없음
EBREAK
실행을 멈추고 디버거로 이동
디버거를 연결하지 않음, 동작은 시뮬레이션 파형으로 확인
부록

## 42. Control Unit 제어 신호

부록
타입
opcode
alusrc
alu_control
rf_we
wbsrc
wreq
rreq
branch
jal / jalr
R
funct
0 (ALU)
I (연산)
funct
0 (ALU)
I (Load)
ADD
1 (WB)
1 (메모리)
1 (MEM)
S
ADD
-
1 (MEM)
B
funct3
-
LUI
-
-
2 (imm)
AUIPC
-
-
3 (PC + imm)
JAL
-
-
4 (PC + 4)
1 / 0
JALR
-
-
4 (PC + 4)
0 / 1
상태
1이 되는 신호
하는 일
FETCH
ir_en
IR <= ROM[PC]
DECODE
-
alusrc, alu_control, 레지스터 값, 상수를 레지스터에 저장
EXECUTE
pc_en, rf_we (계산 · 점프)
계산 결과 저장, PC <= 다음 PC
MEM
wreq 또는 rreq
READY = 1이 될 때까지 유지
WB
rf_we
읽은 값을 rd에 저장
※ 괄호는 신호가 1이 되는 상태.  표시가 없으면 EXECUTE.  alusrc와 alu_control은 DECODE에서 만들어 저장

## 43. R-type 시뮬레이션

부록
※ x1 = -10, x2 = 3.  Vivado xsim 시뮬레이션 화면
명령어
ADD
SUB
SLL
SLT
SLTU
XOR
SRL
SRA
OR
AND
저장 위치
x3
x4
x5
x6
x7
x8
x9
x10
x11
x12
기대값
FFFFFFF9
FFFFFFF3
FFFFFFB0
FFFFFFF5
1FFFFFFE
FFFFFFFE
FFFFFFF7
측정값
FFFFFFF9
FFFFFFF3
FFFFFFB0
FFFFFFF5
1FFFFFFE
FFFFFFFE
FFFFFFF7
판정
PASS
PASS
PASS
PASS
PASS
PASS
PASS
PASS
PASS
PASS

## 44. I-type (연산) 시뮬레이션

부록
※ x1 = FFFFFFF6 (-10).  Vivado xsim 시뮬레이션 화면
명령어
ADDI
SLTI
SLTIU
XORI
ORI
ANDI
SLLI
SRLI
SRAI
저장 위치
x13
x14
x15
x16
x17
x18
x19
x20
x21
기대값
FFFFFFF9
FFFFFFFF
FFFFFF60
0FFFFFFF
FFFFFFFF
측정값
FFFFFFF9
FFFFFFFF
FFFFFF60
0FFFFFFF
FFFFFFFF
판정
PASS
PASS
PASS
PASS
PASS
PASS
PASS
PASS
PASS

## 45. I-type (Load) 시뮬레이션

부록
※ x13 = 00000010.  Vivado xsim 시뮬레이션 화면
명령어
LW
LH
LB
LHU
LBU
읽는 방법
32bit 그대로
16bit, 부호 확장
8bit, 부호 확장
16bit, 0으로 확장
8bit, 0으로 확장
저장 위치
x24
x25
x26
x27
x28
기대값
123484F0
FFFF84F0
FFFFFFF0
000084F0
000000F0
측정값
123484F0
FFFF84F0
FFFFFFF0
000084F0
000000F0
판정
PASS
PASS
PASS
PASS
PASS

## 46. S-type 시뮬레이션

부록
※ x13 = 00000010, x22 = 123484F0.  Vivado xsim 시뮬레이션 화면
명령어
SW
SH
SB
주소
저장하는 크기
32bit
하위 16bit
하위 8bit
기대값
123484F0
84F0
F0
메모리 값
123484F0
84F0
F0
판정
PASS
PASS
PASS

## 47. B-type 시뮬레이션 (1/2)

부록
※ addi x29는 분기하지 않았을 때만 실행되는 확인용.  Vivado xsim 시뮬레이션 화면
명령어
BEQ
BEQ
BNE
BNE
BLT
BLT
비교
-10 == -10
-10 == 3
-10 != 3
-10 != -10
-10 < 3
3 < -10
b_taken
기대하는 다음 PC
PC + 8
PC + 4
PC + 8
PC + 4
PC + 8
PC + 4
측정한 다음 PC
0x8C
0x90
0x9C
0xA0
0xAC
0xB0
판정
PASS
PASS
PASS
PASS
PASS
PASS

## 48. B-type 시뮬레이션 (2/2)

부록
※ addi x29는 분기하지 않았을 때만 실행되는 확인용.  Vivado xsim 시뮬레이션 화면
명령어
BGE
BGE
BLTU
BLTU
BGEU
BGEU
비교
3 >= -10
-10 >= 3
3 < -10 (unsigned)
-10 < 3 (unsigned)
-10 >= 3 (unsigned)
3 >= -10 (unsigned)
b_taken
기대하는 다음 PC
PC + 8
PC + 4
PC + 8
PC + 4
PC + 8
PC + 4
측정한 다음 PC
0xBC
0xC0
0xCC
0xD0
0xDC
0xE0
판정
PASS
PASS
PASS
PASS
PASS
PASS

## 49. U · J · JR-type 시뮬레이션

부록
U-type
J · JR-type
※ ADDI(Store에 쓸 값 준비)와 JAL x0(프로그램 끝)은 확인 대상이 아닌 명령어.  Vivado xsim 시뮬레이션 화면
명령어
동작
저장 위치
기대값
측정값
다음 PC
판정
LUI
0x12348 << 12
x22
0x58
PASS
AUIPC
PC (0x5C) + 0x1000
x23
0000105C
0000105C
0x60
PASS
JAL
PC (0xE4) + 12로 이동
x30
000000E8
000000E8
0xF0
PASS
JALR
x30 (0xE8) + 4로 이동
x31
000000F4
000000F4
0xEC
PASS

## 50. 주소와 핀 배치

부록
장치
시작 주소
PSEL
보드 연결
FPGA 핀 ([0]부터)
데이터 메모리
0x1000_0000
[0]
내부 256 byte, 스택은 끝 주소부터 사용
-
GPO
0x2000_0000
[1]
LED 0 ~ 7
U16 E19 U19 V19
W18 U15 U14 V14
GPI
0x2000_1000
[2]
스위치 0 ~ 7
V17 V16 W16 W17
W15 V15 W14 W13
GPIO
0x2000_2000
[3]
[3:0] LED 8 ~ 11 (출력)
[7:4] 스위치 8 ~ 11 (입력)
V13 V3 W3 U3
V2 T3 T2 R3
FND
0x2000_3000
[4]
fnd_font[7:0] 글자 모양
fnd_com[3:0] 자리 선택, [0]이 오른쪽 끝
W7 W6 U8 V8 U5 V5 U7 V7
U2 U4 V4 W4
UART
0x2000_4000
[5]
USB-UART   RX / TX
B18 / A18
clock · 리셋
-
-
100 MHz clock / 가운데 버튼 (누르면 리셋)
W5 / U18

## 51. 타이밍 · 자원 비교

부록
구성
계산 명령
slack (100 MHz)
LUT
플립플롭
100 MHz
싱글 사이클 (이전 프로젝트, CPU만)
1 clock
-6.352 ns
-
-
불만족
1. 변경 전
3 clock
-0.100 ns
11,206
2,760
불만족
2. IR 추가
3 clock
-0.019 ns
11,217
2,759
불만족
3. IR + 제어 신호를 DECODE로
3 clock
+0.615 ns
10,668
2,760
만족
4. (비교) IR + 계산 결과를 WB에서 저장
4 clock
+0.340 ns
11,152
2,777
만족
최종 버전 (3번 + 이후 수정)
3 clock
+0.831 ns
10,654
2,758
만족
최종 버전 + Block RAM (미적용)
3 clock
+0.885 ns
1,384
만족
측정 조건
Vivado 2020.2 기본 설정, Basys-3 (xc7a35tcpg236-1), 배치배선 후 가장 느린 경로

## 52. 데이터 메모리의 Block RAM 변경 사항

부록
지금 : apb_data_mem
logic [7:0] data_ram[0:255];
always_ff @(posedge PCLK)
data_ram[PADDR]   <= PWDATA[7:0];
data_ram[PADDR+1] <= PWDATA[15:8];
...                    // 4곳에 따로 씀
always_comb                // clock 없이 읽기
PRDATA = {data_ram[PADDR+3], ... };
변경 : apb_data_mem_bram
(* ram_style = "block" *)
logic [31:0] data_ram[0:63];
always_ff @(posedge PCLK) if (ram_en) begin
for (int i = 0; i < 4; i = i + 1)
if (ram_we[i]) data_ram[word_addr][i*8+:8]
<= ram_wdata[i*8+:8];
if (!PWRITE)           // clock에 맞춰 읽기
ram_rdata <= data_ram[word_addr];
end
항목
지금
변경
쓰기
8bit 주소 최대 4곳
32bit 주소 1곳 + byte별 쓰기 신호 4개
읽기
주소가 바뀌면 바로
SETUP이 끝나는 clock edge에서 읽음
주소 제한
없음
lw / sw는 4의 배수, lh / sh는 2의 배수

## 53. 참고 자료

부록
문서
발행
참고한 내용
AMBA APB Protocol Specification (IHI 0024)
Arm
APB 신호와 SETUP · ACCESS 전송 순서
The RISC-V Instruction Set Manual, Volume I
RISC-V International
RV32I 명령어 형식과 동작
Basys 3 Reference Manual
Digilent
LED · 스위치 · 7-segment · USB-UART 핀
Vivado Design Suite User Guide : Synthesis (UG901)
AMD
Block RAM으로 합성되는 코드 형식
7 Series FPGAs Memory Resources (UG473)
AMD
Block RAM의 구조와 동작
멀티사이클 CPU · APB 수업 자료
수업
FSM 상태 구성, APB 기본 구조

## 54. GPIO 스케메틱

부록
