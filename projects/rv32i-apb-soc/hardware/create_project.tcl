# Run in Vivado Tcl Console: source {C:/work/RV32I_Vivado_2020_2/create_project.tcl}
set root [file dirname [file normalize [info script]]]
create_project rv32i_vivado [file join $root vivado] -part xc7a35tcpg236-1 -force
set_property source_mgmt_mode None [current_project]
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]
set rtl [file join $root rv32i_project.srcs sources_1 imports rtl]
add_files -norecurse [file join $rtl pkg rv32i_pkg.sv]
add_files -norecurse [lsort [glob -directory $rtl *.sv]]
add_files -norecurse [file join $rtl instruction_memory.mem]
set_property file_type {Memory Initialization Files} [get_files instruction_memory.mem]
add_files -fileset constrs_1 -norecurse [file join $root rv32i_project.srcs constrs_1 imports JH Basys-3-Master.xdc]
add_files -fileset sim_1 -norecurse [file join $root rv32i_project.srcs sim_1 imports tb tb_rv32i.sv]
set_property file_type SystemVerilog [get_files -all *.sv]
set_property top rv32i_top [get_filesets sources_1]
set_property top tb_rv32i [get_filesets sim_1]
set_property xsim.simulate.runtime 100us [get_filesets sim_1]
# Independent simulation sets; each ROM has the expected readmemh basename.
set_property used_in_simulation false [get_files -of_objects [get_filesets sources_1] *instruction_memory.mem]
add_files -fileset sim_1 -norecurse [file join $rtl instruction_memory.mem]
foreach mode {cpu soc bram} {
    set fs sim_$mode
    create_fileset -simset $fs
    add_files -fileset $fs -norecurse [file join $root sim tb_$mode.sv]
    if {$mode eq "cpu"} {
        add_files -fileset $fs -norecurse [file join $root sim data_memory.sv]
    }
    set md [file join $root sim rom_$mode]
    file mkdir $md
    if {$mode eq "cpu"} {
        file copy -force [file join $root sim cpu_test.mem] [file join $md instruction_memory.mem]
    } elseif {$mode eq "bram"} {
        file copy -force [file join $root sim soc_test.mem] [file join $md instruction_memory.mem]
    } else {
        file copy -force [file join $rtl instruction_memory.mem] [file join $md instruction_memory.mem]
    }
    add_files -fileset $fs -norecurse [file join $md instruction_memory.mem]
    set_property top tb_$mode [get_filesets $fs]
    set_property xsim.simulate.runtime all [get_filesets $fs]
}
set_property file_type SystemVerilog [get_files -all *.sv]
current_fileset -simset [get_filesets sim_1]
puts {READY: vivado/rv32i_vivado.xpr; simulation sets: sim_1, sim_cpu, sim_soc, sim_bram}
