# 레퍼런스: Basys-3에서 메모리를 Block RAM으로 합성하기

`apb_data_mem`을 Block RAM(BRAM)으로 옮기기 위해 찾은 자료를 정리한 문서입니다. 원문을 옮긴 것이 아니라 필요한 내용만 요약했으므로, 정확한 표현은 링크의 원문을 확인하십시오. 실제로 무엇을 바꿨는지는 [BRAM_GUIDE.md](BRAM_GUIDE.md)에 있습니다.

| 약칭 | 자료 |
| --- | --- |
| UG901 | [Vivado Design Suite User Guide: Synthesis, v2020.2](https://www.xilinx.com/content/dam/xilinx/support/documents/sw_manuals/xilinx2020_2/ug901-vivado-synthesis.pdf) |
| UG473 | [7 Series FPGAs Memory Resources, v1.14](https://www.fdi.ucm.es/profesor/mendias/das/docs/ug473_7Series_Memory_Resources.pdf) (대학 강의 페이지에 있는 사본) |
| UG953 | [7 Series Libraries Guide: RAMB18E1](https://docs.amd.com/r/2024.2-English/ug953-vivado-7series-libraries/RAMB18E1), [RAMB36E1](https://docs.amd.com/r/2024.2-English/ug953-vivado-7series-libraries/RAMB36E1) |
| 템플릿 | Vivado 2020.2 → Tools → Language Templates → Verilog → Synthesis Constructs → Coding Examples → RAM → BlockRAM → Single Port → Byte-wide Write Enable |

쪽 번호는 PDF 기준입니다.

## 1. 보드에 있는 BRAM

- Basys-3의 `xc7a35t`에는 36 Kb 블록이 50개 있습니다 (UG473 p.14). 모두 합치면 1,800 Kb입니다.
- 36 Kb 블록 하나는 독립된 18 Kb 블록 2개로 나눠 쓸 수 있습니다 (UG473 p.11).
- 18 Kb 블록은 한 포트가 읽기, 다른 포트가 쓰기만 하는 구성(simple dual-port)에서 512 x 36까지 넓힐 수 있습니다 (UG473 p.11). 32비트 폭이라면 512워드, 즉 2 KB입니다.

## 2. BRAM으로 합성되기 위한 조건

| 조건 | 내용 | 출처 |
| --- | --- | --- |
| 동기 읽기 | 쓰기는 두 종류 모두 클럭에 맞춰 하지만, 읽기는 분산 RAM(LUT)만 비동기이고 BRAM은 동기입니다. **비동기로 읽는 코드는 BRAM이 될 수 없습니다.** | UG901 p.110~111 |
| 읽기 지연 1클럭 | 주소가 클럭 에지에 저장되고 그 뒤에 데이터가 나옵니다. 출력 레지스터까지 쓰면 1클럭이 더 걸립니다. | UG473 p.17 |
| 바이트 쓰기 | 같은 폭의 열(column)로 나누고 열마다 쓰기 enable을 둡니다. 열 폭은 8, 9, 16, 18비트가 가능합니다. | UG901 p.131 |
| 포트 수 | 블록 하나의 포트는 2개입니다. 한 클럭에 서로 다른 주소 4곳에 쓰는 코드는 맞지 않습니다. | UG473 p.11 |
| 합성 지시 | `(* ram_style = "block" *)`로 BRAM을 지정합니다. 지정하지 않으면 도구가 크기 등을 보고 고릅니다. | UG901 p.60, p.111 |

## 3. 쓰는 동안의 읽기 출력

| 모드 | 같은 포트에서 쓸 때 출력 |
| --- | --- |
| WRITE_FIRST | 새로 쓰는 값 |
| READ_FIRST | 쓰기 전의 값 |
| NO_CHANGE | 바뀌지 않음. 전력이 가장 적음 |

출처: UG473 p.17~19, UG901 p.118. APB는 한 번에 읽기나 쓰기 하나만 하므로 어느 모드든 결과는 같습니다.

## 4. 초기값과 리셋

- 초기값은 HDL의 `initial`이나 외부 파일(`$readmemh`)로 줄 수 있고, 비트스트림에 들어갑니다 (UG901 p.152~153, UG473 p.11).
- BRAM의 리셋 핀은 **출력 래치만** 초기화하고 저장된 내용은 지우지 않습니다 (UG473 p.17, 템플릿 주석).
- 주소의 setup 시간을 어기면 쓰기를 하지 않는 중이라도 내용이 깨질 수 있습니다 (UG473 p.12). 비동기 리셋이 enable을 갑자기 바꾸는 경우도 주의 대상입니다 (UG473 p.13). Vivado는 이런 연결을 DRC `REQP-1840`으로 경고합니다.

## 5. 최신 문서 (2024.2, 웹)

- [Choosing Between Distributed RAM and Dedicated Block RAM](https://docs.amd.com/r/2024.2-English/ug901-vivado-synthesis/Choosing-Between-Distributed-RAM-and-Dedicated-Block-RAM)
- [Byte Write Enable (Block RAM)](https://docs.amd.com/r/2024.2-English/ug901-vivado-synthesis/Byte-Write-Enable-Block-RAM)
- [RAM_STYLE](https://docs.amd.com/r/2024.2-English/ug901-vivado-synthesis/RAM_STYLE)
- [RAM HDL Coding Guidelines](https://docs.amd.com/r/2024.2-English/ug901-vivado-synthesis/RAM-HDL-Coding-Guidelines)
