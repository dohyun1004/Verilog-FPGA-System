# 이번 추가 구성 확인

- 추가된 sim 폴더의 CPU·SoC·BRAM 테스트 파일 8개 포함.
- 새 업로드의 원본 RTL·ROM·테스트벤치·문서를 변경 없이 보존하고 바이트 비교 완료.
- 이전 업로드 대비 RTL 변경 없음. 이전 패키지의 Vivado 2020.2 RTL elaboration 검증 결과와 동일한 설계 소스.
- 이번 버전에서는 Vivado 2020.2 프로젝트 생성 및 simulation set 4개 등록 확인 완료.
- sim_cpu / sim_soc / sim_bram의 Top 및 독립 ROM 파일 연결 확인.
- 기능 시뮬레이션 PASS/FAIL은 이번 포장 과정에서 실행하지 않음.
- 합성·배치배선·비트스트림·보드 검증은 별도 진행.
