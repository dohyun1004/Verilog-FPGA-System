# 명령어별 데이터 경로

원본 참고 그림의 배치·강조 경로를 유지하고 색상을 통일했다. 그림상의 신호명은 원본이며, 아래 설명은 업로드한 본인 RTL 기준이다. [출처·이름 대응](references.md)

## R
RD1·RD2 → ALU → wb_mux → RD

![R 데이터 경로](images/R_type_data_flow.png)

## I
RD1·imm_ext → ALU → wb_mux → RD

![I 데이터 경로](images/I_type_data_flow.png)

## Load
RD1+imm_ext → daddr → Data Memory → drdata → RD

![Load 데이터 경로](images/IL_type_data_flow.png)

## Store
RD1+imm_ext → daddr, RD2 → dwdata, dwe=1

![Store 데이터 경로](images/S_type_data_flow.png)

## Branch
RD1·RD2 비교 → b_taken, branch와 결합 → PC 선택

![Branch 데이터 경로](images/B_type_data_flow.png)

## LUI
imm_ext → wbsrc=010 → RD

![LUI 데이터 경로](images/LUI_type_data_flow.png)

## AUIPC
pc_imm=PC+imm_ext → wbsrc=011 → RD

![AUIPC 데이터 경로](images/AUIPC_type_data_flow.png)

## JAL
PC+imm_ext로 점프, pc_4 → wbsrc=100 → RD

![JAL 데이터 경로](images/JAL_type_data_flow.png)

## JALR
RD1+imm_ext를 목표로 선택, pc_4 → RD; bit0 처리 점검 필요

![JALR 데이터 경로](images/JALR_type_data_flow.png)

JALR는 I형 인코딩이다. 참고 그림은 목표 주소의 최하위 비트 처리를 생략하므로 실제 구현과 검증에서 따로 확인한다.

[메인으로](../README.md)
