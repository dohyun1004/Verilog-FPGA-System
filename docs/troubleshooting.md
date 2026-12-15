# 🛠️ 코드 점검·수정 제안

이 문서는 실제 ZIP을 읽고 찾은 항목이다. **rtl/ 파일은 업로드 원본 그대로이며 아래 수정은 자동 적용하지 않았다.**

| 우선순위 | 확인한 내용 | 영향·제안 |
|---|---|---|
| 1 | rv32i_instr.rom 107워드 / instr_rom[0:63] 64워드 | 원본 실행 실패를 재현. 검증용 [0:127] 사본에서 버블소트 PASS 확인; rtl/ 원본은 유지 |
| 1 | JALR 목표 = RD1 + imm_ext; bit0 마스킹 없음 | JALR에는 (RD1+imm_ext)&32'hffff_fffe가 필요하다. 홀수 목표 테스트에서 PC=0x45(기대 0x44) 재현. 수정 필요 |
| 2 | Data Memory DEPTH=256바이트 | SW는 daddr+3까지 사용. 스택·배열·주소 범위와 미초기화 읽기 확인 |
| 2 | 기본 SIM_ROM에서 RF reset 초기화 없음 | 프로그램의 초기화 전 레지스터 읽기는 X일 수 있다. reset으로 모든 RF가 0이 된다고 가정하지 않음 |
| 2 | TB·파형·실행 로그가 ZIP에 없음 | 관찰용 TB에 더해 tests/에 self-checking 테스트를 추가. Icarus 결과·로그는 verification.md에 기록; VCS 결과와 구분 |
| 3 | register_file.mem은 현재 RTL에서 $readmem으로 읽지 않음 | 파일이 있다고 자동으로 RF가 초기화되는 것은 아님 |
| 3 | data_men.sv의 파일명 / module data_mem | 원본 오탈자 파일명 유지. 컴파일 목록은 실제 파일명, 인스턴스는 module 이름 사용 |
| 3 | rv32i_pkg.sv.bak 포함 | 원본 백업 보존, 컴파일에서는 제외 |
| 3 | SIM_ROM·VCS·SIGNAL_DEBUG 매크로가 패키지 파일에 정의됨 | 패키지 우선 순서 사용. define 공유 설정은 도구별로 확인; Makefile도 같은 define을 명시 |

## 이전 실습 기록과 현재 소스 대조
- wb_mux 선택 폭: 현재 wbsrc는 3비트이며 000~100의 5입력 선택이 구현돼 있다.
- daddr·dwdata: 현재 CPU top과 Datapath에서 출력되며 각각 alu_result·RD2와 연결돼 있다.
- OP_ULTYPE/OP_UATYPE: 현재 패키지·Control Unit·즉시값 생성기에 대응 이름이 있다.
- pc_imm: 현재 Datapath에 한 번 선언돼 있다.
이 항목은 현재 소스 상태를 확인한 것이며, 이전 경고가 이 환경에서 재현됐다는 뜻은 아니다.

## JALR 주소 처리
program_counter에서 **JALR일 때만** 목표 주소 bit0을 지운다. pc_imm은 AUIPC·Branch·JAL에서도 사용되므로, 모든 연산 결과를 임의로 마스킹하는 방식은 피한다.
수정 후 RD1+imm이 홀수인 경우, rd=x0 링크 버리기, 일반 JAL·AUIPC가 유지되는지 함께 확인한다.

[🏠 프로젝트 메인](../README.md)
