# 디렉터리 정리 후 확인

확인일: 2026-12-29 / 도구: Vivado 2020.2 / FPGA: xc7a35tcpg236-1

| 확인 | 결과 |
|---|---|
| 원본 RTL·테스트벤치·ROM·C·XDC | 이동 전후 바이트 동일 |
| scripts/create_project.tcl | 새 폴더 구조에서 프로젝트 생성 성공 |
| rv32i_top RTL elaboration | 완료, 오류 0 |
| 보드 instruction_memory.mem | RTL 검사에서 읽기 성공 |
| sim_1 / sim_cpu / sim_soc / sim_bram | XSim compile·elaborate·simulate 배치 스크립트 생성 성공 |
| 각 XSim 실행 폴더의 ROM | sim_1·sim_soc=보드 ROM, sim_cpu=cpu_test, sim_bram=soc_test와 SHA-256 일치 |
| 기능 시뮬레이션 | 이번 경로 정리에서 재실행하지 않음 |
| 합성·배치배선·보드 검증 | 이번 경로 정리에서 재실행하지 않음 |

기존 RTL의 case/default 관련 정보 메시지는 코드 변경 없이 유지했습니다. 시뮬레이션 스크립트 생성 성공은 전체 테스트 PASS와 다릅니다.
