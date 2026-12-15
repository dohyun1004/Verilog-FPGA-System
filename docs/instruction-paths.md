# 🔀 명령어 타입별 Datapath

그림을 누르면 크게 볼 수 있다. 제어 신호와 경로 설명은 실제 RTL 기준이다.

| 타입 | 다이어그램 | 핵심 제어 신호 · 데이터 경로 |
|---|---|---|
| **R-type** | <a href="images/R_type_data_flow.png"><img src="images/R_type_data_flow.png" width="220" alt="R_type datapath"></a> | <code>rf_we=1</code>, <code>alusrc=0</code>, <code>wbsrc=000</code><br>RD1·RD2 → ALU → wb_mux → rd |
| **I-type** | <a href="images/I_type_data_flow.png"><img src="images/I_type_data_flow.png" width="220" alt="I_type datapath"></a> | <code>rf_we=1</code>, <code>alusrc=1</code>, <code>wbsrc=000</code><br>RD1·imm_ext → ALU → wb_mux → rd |
| **Load<br>(I형)** | <a href="images/IL_type_data_flow.png"><img src="images/IL_type_data_flow.png" width="220" alt="IL_type datapath"></a> | <code>rf_we=1</code>, <code>alusrc=1</code>, <code>wbsrc=001</code>, <code>itype=funct3</code><br>RD1+imm_ext → daddr → drdata → rd |
| **S-type<br>(Store)** | <a href="images/S_type_data_flow.png"><img src="images/S_type_data_flow.png" width="220" alt="S_type datapath"></a> | <code>dwe=1</code>, <code>alusrc=1</code>, <code>rf_we=0</code>, <code>itype=funct3</code><br>RD1+imm_ext → daddr · RD2 → dwdata → Memory |
| **B-type** | <a href="images/B_type_data_flow.png"><img src="images/B_type_data_flow.png" width="220" alt="B_type datapath"></a> | <code>branch=1</code>, <code>alusrc=0</code>, <code>rf_we=0</code><br>RD1·RD2 비교 → b_taken → PC+imm_ext / PC+4 |
| **LUI** | <a href="images/LUI_type_data_flow.png"><img src="images/LUI_type_data_flow.png" width="220" alt="LUI_type datapath"></a> | <code>rf_we=1</code>, <code>wbsrc=010</code><br>상위 즉시값·하위 12비트 0 → imm_ext → rd |
| **AUIPC** | <a href="images/AUIPC_type_data_flow.png"><img src="images/AUIPC_type_data_flow.png" width="220" alt="AUIPC_type datapath"></a> | <code>rf_we=1</code>, <code>wbsrc=011</code><br>현재 PC+imm_ext → pc_imm → rd |
| **JAL** | <a href="images/JAL_type_data_flow.png"><img src="images/JAL_type_data_flow.png" width="220" alt="JAL_type datapath"></a> | <code>jal=1</code>, <code>jalr=0</code>, <code>wbsrc=100</code><br>PC+imm_ext로 이동 · PC+4 → rd |
| **JALR<br>(I형)** | <a href="images/JALR_type_data_flow.png"><img src="images/JALR_type_data_flow.png" width="220" alt="JALR_type datapath"></a> | <code>jal=1</code>, <code>jalr=1</code>, <code>wbsrc=100</code><br>RD1+imm_ext로 이동 · PC+4 → rd<br>⚠️ 홀수 목표 주소 bit0 처리 누락 확인 |

[🏠 프로젝트 메인](../README.md) · [🧪 상세 검증](verification.md)
