# Verilog · FPGA Projects

**서도현 · 대한상공회의소 AI 시스템반도체 설계 2기**

싱글사이클 CPU 학습에서 멀티사이클 APB SoC 팀 프로젝트로 확장한 기록입니다. 프로젝트별 코드·구조·검증 조건을 구분해 정리했습니다.

| 프로젝트 | 주요 내용 | 자료 |
|---|---|---|
| RV32I Single-Cycle CPU | 타입별 데이터 경로, 기본 CPU 실행·버블소트 검증 | [프로젝트 설명](SINGLE_CYCLE.md) · [RTL](rtl/) · [검증](docs/verification.md) |
| RV32I Multi-Cycle APB SoC | CPU 상태 분할, APB, GPIO·FND·UART, C 프로그램과 Basys3 | [프로젝트 설명](projects/rv32i-apb-soc/) · [Vivado 프로젝트](projects/rv32i-apb-soc/hardware/vivado/rv32i_vivado.xpr) · [블록도](projects/rv32i-apb-soc/docs/diagrams/rv32i_soc.drawio) |

## 이번 팀 프로젝트

CPU의 메모리 접근을 APB 전송으로 바꾸고, 스위치 입력·LED 점멸·UART 에코·FND 표시를 한 프로그램에서 수행합니다.

- **팀:** 1조 서도현 · 이재성 · 황진하
- **환경:** Basys3 / Vivado 2020.2 / 100 MHz
- **구성:** RV32I 멀티사이클 CPU + APB Requester + RAM·GPO·GPI·GPIO·FND·UART
- **자료:** [구조](projects/rv32i-apb-soc/docs/architecture.md) · [레지스터와 핀](projects/rv32i-apb-soc/docs/peripherals.md) · [검증 범위](projects/rv32i-apb-soc/docs/verification.md) · [발표 내용](projects/rv32i-apb-soc/docs/presentation-notes.md)

수업 제공 코드를 기반으로 한 팀 프로젝트입니다. 팀 결과와 개인 설명 범위를 구분하며, 문서의 보고 수치와 이번에 직접 재실행한 검증을 혼동하지 않도록 기록했습니다. 기존 싱글사이클 소스·검증 기록은 유지했습니다.

기존 FPGA 통합 프로젝트 문서는 [archive/fpga-system](archive/fpga-system/)에 있습니다.
