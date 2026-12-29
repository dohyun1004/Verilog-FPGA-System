# 검증 범위와 재실행

## 자료에 있는 결과와 이번 작업을 구분

- 발표자료: CPU 37개 명령어 비교, 42 ms 통합 시뮬레이션, FPGA 구현 보고서와 보드 시연.
- 원본 ZIP: tb_cpu / tb_soc / tb_bram, 테스트 ROM, CPU 비교 스크립트 포함.
- 이번 GitHub 정리: 원본 소스 보존, 새 경로의 RTL elaboration, 시뮬레이션 스크립트 4개 생성 및 테스트별 ROM 복사 내용 확인. 기능 테스트를 새로 실행한 결과로 표시하지 않음.
- 이전 패키지 생성 시: 동일 설계의 Vivado 2020.2 RTL elaboration과 ROM 로딩 성공. 합성·배치배선 전체나 ISA 인증과는 다른 범위.

## 시뮬레이션 선택

기본 sim_1은 100 us에 종료하므로 UART 한 프레임이나 전체 통합 동작을 확인하기에 짧습니다. sim_soc을 사용합니다.

```tcl
current_fileset -simset [get_filesets sim_soc]
launch_simulation
run all
```

sim_cpu는 cpu_test.mem, sim_soc은 보드용 instruction_memory.mem, sim_bram은 soc_test.mem을 각각 사용합니다. Vivado 등록용 복사본은 build/rom/cpu·build/rom/soc·build/rom/bram 안에 같은 instruction_memory.mem 이름으로 분리되어 있습니다. 프로젝트 재생성 스크립트가 각 ROM을 다시 복사합니다.

CPU 자동 비교는 시뮬레이션 완료 후 w.txt와 instruction_memory.mem이 있는 xsim 실행 폴더에서 scripts/check_cpu.py를 절대 경로로 실행합니다. 원본 실행 배치는 docs/reference/original-run.bat.txt에 참고용으로 보존했습니다. 현재 경로에 맞는 scripts/run_sim.tcl로 실행합니다.

## 파형에서 볼 것

| 목적 | 신호 |
|---|---|
| CPU 실행 | c_state, ir, instr_addr, rf_we, wb_mux |
| APB | Requester 상태, PADDR, PSELx, PWRITE, PENABLE, PWDATA, PRDATA, PREADY, READY |
| GPIO | GPI, GPO, GPIO, DDR / IDR / ODR |
| FND | control, wdata, digit_sel, fnd_com, fnd_font |
| UART | RX / TX, rx_done / rx_data, FIFO empty / full, RX_DATA / TX_DATA |

37개는 지원 명령어 종류 수이며 실행 테스트 벡터 총수나 전체 ISA 적합성 인증을 의미하지 않습니다. BRAM 비교안의 보드 검증은 발표자료에서도 미완료로 구분합니다. 현재 Top은 기존 apb_data_mem을 사용합니다.

폴더 재구성 후 실제 점검 범위: [layout-check.md](layout-check.md)
