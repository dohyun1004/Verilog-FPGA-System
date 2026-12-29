# 구조와 제어 흐름

## CPU의 상태

| 상태 | 주요 동작 |
|---|---|
| FETCH | ROM 명령어를 IR에 저장 |
| DECODE | 레지스터 입력·즉시값과 ALU 제어 신호 저장 |
| EXECUTE | ALU 연산·분기·점프 및 다음 PC 갱신. 계산·점프 명령의 레지스터 쓰기 |
| MEM | wreq / rreq 발생. READY가 올 때까지 유지 |
| WB | Load로 읽은 값을 rd에 기록 |

계산·분기·점프는 FETCH로 돌아가고, 메모리 명령만 MEM으로 갑니다. Store는 완료 후 FETCH, Load는 WB를 거칩니다. 모든 명령이 반드시 다섯 상태를 거치는 구조는 아닙니다.

## APB Requester

CPU의 addr / wdata / wreq / rreq를 받아 전송을 시작하고, 주소 디코더가 PSELx를 선택합니다. 장치별 PRDATA와 PREADY는 응답 MUX에서 선택되어 CPU의 rdata / READY로 돌아옵니다.

| 상태 | 신호와 동작 |
|---|---|
| IDLE | 요청 대기 |
| SETUP | 주소·데이터·방향 제시, PSELx 선택, PENABLE=0 |
| ACCESS | PENABLE=1, PREADY=1인 클록에서 완료. 0이면 대기 |

PREADY는 각 장치의 응답, READY는 선택된 응답을 CPU에 전달하는 신호입니다. 소프트웨어는 일반 메모리와 같은 Load/Store 명령으로 주변장치 레지스터에 접근합니다.

## 편집용 블록도

[첨부 원본 draw.io](diagrams/rv32i_soc.drawio)는 수정하지 않고 보존했습니다. 코드의 최종 동작은 hardware 안 RTL이 기준입니다. 수업 구조와 최종 보완판의 IR·제어 신호 타이밍 등 차이는 [원본 변경 기록](../hardware/docs/CHANGES.md)에 정리되어 있습니다.

## 타이밍 개선 기록

발표자료에서는 ROM 읽기를 FETCH의 IR 저장으로 분리하고, ALU 제어 신호를 DECODE에서 저장해 EXECUTE의 조합 경로를 줄인 과정을 설명합니다. 변경 전 -0.100 ns → IR 추가 -0.019 ns → 제어 신호 이동 +0.615 ns, 이후 최종 버전 +0.831 ns를 보고합니다. 이 문서의 값은 발표자료 기록이며 새 측정 결과가 아닙니다.
