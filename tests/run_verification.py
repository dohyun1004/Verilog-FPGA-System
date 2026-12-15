"""Reproduce representative RTL tests using Icarus Verilog.

Original rtl/ files are never modified. A temporary instruction ROM copy is
expanded to 128 words only for the full bubble-sort experiment.
"""
from pathlib import Path
import json
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
OUT = ROOT / 'sim'
OUT.mkdir(exist_ok=True)
IVERILOG = os.environ.get('IVERILOG', 'iverilog')
VVP = os.environ.get('VVP', 'vvp')
LIB = os.environ.get('IVERILOG_LIB')
compile_extra = ['-B', LIB] if LIB else []
run_extra = ['-M', LIB] if LIB else []

subprocess.run([sys.executable, 'tests/generate_directed.py'], check=True)
original = (ROOT/'rtl/instruction_mem.sv').read_text()
needle = 'instr_rom[0:63]'
if original.count(needle) != 1:
    raise SystemExit('Unexpected ROM declaration; review before generating test copy.')
(OUT/'instruction_mem_expanded.sv').write_text(original.replace(needle, 'instr_rom[0:127]'))

def run_case(name, top, rom):
    binary = OUT/(name+'.vvp')
    sources = ['rtl/pkg/rv32i_pkg.sv','rtl/data_men.sv',rom,
               'rtl/rv32i_control_unit.sv','rtl/rv32i_datapath.sv',
               'rtl/rv32i_cpu.sv','rtl/rv32i.sv','tests/'+top+'.sv']
    cmd = [IVERILOG,*compile_extra,'-g2012','-s',top,'-o',str(binary),*sources]
    with (OUT/(name+'-compile.log')).open('w') as f:
        result = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT)
    if result.returncode:
        raise SystemExit('Compilation failed: '+name)
    with (OUT/(name+'-result.log')).open('w') as f:
        result = subprocess.run([VVP,*run_extra,str(binary)],stdout=f,
                                stderr=subprocess.STDOUT,timeout=30)
    return result.returncode, (OUT/(name+'-result.log')).read_text()

dcode,dlog = run_case('directed','tb_directed','rtl/instruction_mem.sv')
ocode,olog = run_case('bubble-original','tb_bubble_sort','rtl/instruction_mem.sv')
bcode,blog = run_case('bubble','tb_bubble_sort','sim/instruction_mem_expanded.sv')
checks = {
    'representative_44_pass_and_1_known_issue': dcode==0 and 'DIRECTED_RESULT pass=44 failures=0 known_issues=1' in dlog,
    'original_64_word_rom_failure_reproduced': ocode!=0 and 'BUBBLE_SORT FAIL' in olog,
    'expanded_128_word_rom_sort_pass': bcode==0 and 'BUBBLE_SORT PASS data=[5,4,3,2,1,0] lui=12345678 cycles=451' in blog,
}
(OUT/'verification-results.json').write_text(json.dumps(checks,indent=2)+'\n')
for name,ok in checks.items(): print(('CONFIRMED ' if ok else 'UNEXPECTED ')+name)
print('Known ROM and JALR limitations remain in the original RTL.')
if not all(checks.values()): raise SystemExit(1)
