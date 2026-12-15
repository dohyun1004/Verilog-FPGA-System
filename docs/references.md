# 참고 자료·그림 변경 내역

- 참고 저장소: https://github.com/minbeddedsystem/RV32I_SingleCycle
- 원본 이미지: https://github.com/minbeddedsystem/RV32I_SingleCycle/tree/main/images
- 사용자 소스: 업로드한 rtl(2).zip. rtl/ 아래 원본 텍스트·메모리·백업을 보존했다.

## 그림 10개
전체 RISCV_SingleCycle, R, I, IL(Load), S, B, LUI, AUIPC, JAL, JALR 그림을 사용했다.
원본 빨간 강조를 민트 계열로, 검정 선·텍스트를 네이비 계열로 변경했다. 픽셀의 위치·크기·글자·선 연결은 유지하며 재생성하지 않았다. 원본 이미지의 메타데이터는 PNG 변환 과정에서 달라질 수 있다.

**참고 설계 표기는 유지**했다. 본인 신호와의 대응:
instr_code→instr, alusrc_sel→alusrc, rf_src_sel→wbsrc, imm_extend→imm_ext, mem_mode→itype, RS1/RS2→RD1/RD2.
참고 ROM/Data Memory 내부 구현이나 그림상의 JALR 표기가 본인 RTL과 완전히 일치한다는 뜻은 아니다.

## 가져오지 않은 주장
- 참고 프로젝트 날짜와 진행 일지
- 누적합 55·버블정렬 성공 등 참고 구현의 결과
- 참고 작성자의 개인 트러블슈팅을 본인 경험으로 표기
- 전체 RV32I 적합성 검증 완료 주장

참고 README의 “R/I형이 같은 opcode” 표현은 따르지 않았다. 두 그룹은 서로 다른 opcode를 사용한다.
본인 ALU는 SRA에 signed + >>>, 레지스터 shift에 하위 5비트를 사용한다. 참고 코드의 해당 부분을 그대로 가져오지 않았다.

[메인으로](../README.md)
