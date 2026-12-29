# 디렉터리 정리 기록

RTL·테스트벤치·C·ROM·XDC는 내용 변경 없이 이동했습니다. Vivado 생성 스크립트와 활성 문서의 경로를 변경했습니다. 이전 프로젝트 파일과 중복 ROM 복사본은 커밋에서 제외하고 build/에서 재생성하도록 했습니다. Git 이력에서 이전 구조를 확인할 수 있습니다.

| 이전 프로젝트 상대 경로 | 새 경로 |
|---|---|
| `docs/architecture.md` | `docs/architecture.md` |
| `docs/diagrams/rv32i_soc.drawio` | `docs/diagrams/rv32i_soc.drawio` |
| `docs/images/slide-17-1.png` | `docs/images/slide-17-1.png` |
| `docs/images/slide-17-2.png` | `docs/images/slide-17-2.png` |
| `docs/images/slide-30-1.png` | `docs/images/slide-30-1.png` |
| `docs/images/slide-31-1.png` | `docs/images/slide-31-1.png` |
| `docs/images/slide-31-2.png` | `docs/images/slide-31-2.png` |
| `docs/peripherals.md` | `docs/peripherals.md` |
| `docs/presentation-notes.md` | `docs/presentation-notes.md` |
| `docs/source-manifest.json` | `docs/source-manifest.json` |
| `docs/verification.md` | `docs/verification.md` |
| `hardware/README.md` | `docs/reference/original-README.md` |
| `hardware/docs/BRAM_GUIDE.md` | `docs/reference/BRAM_GUIDE.md` |
| `hardware/docs/BRAM_REFERENCE.md` | `docs/reference/BRAM_REFERENCE.md` |
| `hardware/docs/CHANGES.md` | `docs/reference/CHANGES.md` |
| `hardware/docs/DATASHEET.md` | `docs/reference/DATASHEET.md` |
| `hardware/docs/LECTURE_DIFF.md` | `docs/reference/LECTURE_DIFF.md` |
| `hardware/rv32i_project.srcs/constrs_1/imports/JH/Basys-3-Master.xdc` | `constraints/basys3.xdc` |
| `hardware/rv32i_project.srcs/sim_1/imports/tb/tb_rv32i.sv` | `tb/tb_rv32i.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_data_mem.sv` | `src/memory/apb_data_mem.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_data_mem_bram.sv` | `src/memory/apb_data_mem_bram.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_fnd.sv` | `src/peripherals/fnd/apb_fnd.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_gpi.sv` | `src/peripherals/gpio/apb_gpi.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_gpio.sv` | `src/peripherals/gpio/apb_gpio.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_gpo.sv` | `src/peripherals/gpio/apb_gpo.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_requester.sv` | `src/apb/apb_requester.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/apb_uart.sv` | `src/peripherals/uart/apb_uart.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/baud_tick_gen.sv` | `src/peripherals/uart/baud_tick_gen.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/fifo.sv` | `src/peripherals/uart/fifo.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/fnd_controller.sv` | `src/peripherals/fnd/fnd_controller.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/instruction_mem.sv` | `src/memory/instruction_mem.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/instruction_memory.mem` | `mem/board/instruction_memory.mem` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/pkg/rv32i_pkg.sv` | `src/pkg/rv32i_pkg.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/rv32i_control_unit.sv` | `src/cpu/rv32i_control_unit.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/rv32i_cpu.sv` | `src/cpu/rv32i_cpu.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/rv32i_datapath.sv` | `src/cpu/rv32i_datapath.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/rv32i_top.sv` | `src/top/rv32i_top.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/uart_rx.sv` | `src/peripherals/uart/uart_rx.sv` |
| `hardware/rv32i_project.srcs/sources_1/imports/rtl/uart_tx.sv` | `src/peripherals/uart/uart_tx.sv` |
| `hardware/sim/check_cpu.py` | `scripts/check_cpu.py` |
| `hardware/sim/cpu_test.mem` | `mem/tests/cpu_test.mem` |
| `hardware/sim/data_memory.sv` | `tb/support/data_memory.sv` |
| `hardware/sim/run.bat` | `docs/reference/original-run.bat.txt` |
| `hardware/sim/soc_test.mem` | `mem/tests/soc_test.mem` |
| `hardware/sim/tb_bram.sv` | `tb/tb_bram.sv` |
| `hardware/sim/tb_cpu.sv` | `tb/tb_cpu.sv` |
| `hardware/sim/tb_soc.sv` | `tb/tb_soc.sv` |
| `hardware/sw/main.c` | `sw/main.c` |

## 참고 문서

docs/reference는 업로드 원본의 설명을 보관한 기록입니다. 그 안의 예전 경로·명령은 현재 실행용 안내가 아닙니다. 현재 실행 방법은 프로젝트 README와 scripts/가 기준입니다.

다른 팀 저장소는 폴더 구성 참고에만 사용했습니다. 타 팀 소스의 신호명·주소·클록 설정으로 바꾸지 않았습니다.