# Vivado 2020.2 추가 테스트 포함 버전

1. ZIP 전체를 짧은 영문 경로에 압축 해제합니다.
2. Vivado → Open Project → `vivado/rv32i_vivado.xpr`을 엽니다.
3. 시뮬레이션은 아래 Tcl Console 명령 중 하나를 선택합니다.

| 테스트 | Simulation set | Top | ROM |
|---|---|---|---|
| 기존 기본 테스트 | sim_1 | tb_rv32i | 저장소 instruction_memory.mem |
| CPU 명령어 검증 | sim_cpu | tb_cpu | cpu_test.mem |
| GPIO/FND/UART 통합 | sim_soc | tb_soc | 저장소 instruction_memory.mem |
| 기존 RAM/BRAM 비교 | sim_bram | tb_bram | soc_test.mem |

```tcl
current_fileset -simset [get_filesets sim_cpu]
launch_simulation
run all
```

`sim_cpu`를 `sim_soc` 또는 `sim_bram`으로 바꾸면 다른 테스트를 실행합니다. 먼저 열린 시뮬레이션은 `close_sim`으로 닫습니다.

- CPU 테스트는 `w.txt`에 기록합니다. 완료 후 일반 터미널에서 `python sim/check_cpu.py`를 실행하되, 작업 폴더는 `w.txt`가 생성된 xsim 실행 폴더로 맞춰야 합니다. 스크립트 절대 경로로 실행하는 방법도 가능합니다.
- SoC 테스트는 약 42 ms를 시뮬레이션하므로 실제 PC 실행 시간은 더 걸릴 수 있습니다.
- ROM은 테스트별로 `sim/rom_cpu`, `sim/rom_soc`, `sim/rom_bram`에 나눠 등록했습니다. CPU 테스트 ROM을 보드용 ROM으로 바꾸지 마세요.
- 원본 RTL·테스트벤치·ROM은 변경하지 않았습니다. 원본 `sim/run.bat`도 보존했으며 Vivado에서는 위 simulation set을 사용합니다.
- Basys3 xc7a35tcpg236-1 / 100 MHz / BTNC active-high reset / UART 9600 8N1.
- 현재 저장소 주소는 FND 0x20003000, UART 0x20004000입니다.
- 새 테스트의 기능 PASS/FAIL은 실제 실행 후 로그로 확인해야 합니다.

프로젝트 재생성이 필요하면 아래 명령을 실제 압축 해제 경로에 맞게 실행합니다.

```tcl
source {C:/work/RV32I_Vivado_2020_2_v2/create_project.tcl}
```

재생성 스크립트는 `vivado` 폴더의 프로젝트 설정을 새로 만듭니다. 원본 프로젝트 설정은 `docs/original_repository_project.xpr`에 보관했습니다.
