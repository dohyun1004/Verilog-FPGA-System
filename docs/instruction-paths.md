# 🔀 명령어별 데이터 경로

명령어마다 입력 → 연산·메모리 → 저장·PC 갱신 순서로 읽는다.

**신호 대응:** instr_code→instr · alusrc_sel→alusrc · rf_src_sel→wbsrc · imm_extend→imm_ext · mem_mode→itype · RS1/RS2→RD1/RD2.

[🏗️ 실제 모듈·제어표](architecture.md) · [🧪 검증 시나리오](verification.md)

## ➡️ R
RD1·RD2 → ALU → wb_mux → RD

![R 데이터 경로](images/R_type_data_flow.png)

## ➡️ I
RD1·imm_ext → ALU → wb_mux → RD

![I 데이터 경로](images/I_type_data_flow.png)

## ➡️ Load
RD1+imm_ext → daddr → Data Memory → drdata → RD

![Load 데이터 경로](images/IL_type_data_flow.png)

## ➡️ Store
RD1+imm_ext → daddr, RD2 → dwdata, dwe=1

![Store 데이터 경로](images/S_type_data_flow.png)

## ➡️ Branch
RD1·RD2 비교 → b_taken, branch와 결합 → PC 선택

![Branch 데이터 경로](images/B_type_data_flow.png)

## ➡️ LUI
imm_ext → wbsrc=010 → RD

![LUI 데이터 경로](images/LUI_type_data_flow.png)

## ➡️ AUIPC
pc_imm=PC+imm_ext → wbsrc=011 → RD

![AUIPC 데이터 경로](images/AUIPC_type_data_flow.png)

## ➡️ JAL
PC+imm_ext로 점프, pc_4 → wbsrc=100 → RD

![JAL 데이터 경로](images/JAL_type_data_flow.png)

## ➡️ JALR
RD1+imm_ext를 목표로 선택, pc_4 → RD; bit0 처리 점검 필요

![JALR 데이터 경로](images/JALR_type_data_flow.png)

⚠️ JALR는 I형 인코딩이다. 목표 주소의 최하위 비트 처리는 [점검 문서](troubleshooting.md)에서 확인한다.

[메인으로](../README.md)
