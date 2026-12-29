# Vivado 2020.2 / Basys3. Generated files stay under build/.
set root [file normalize [file join [file dirname [info script]] ..]]
set build [file join $root build]
create_project rv32i_soc [file join $build vivado] -part xc7a35tcpg236-1 -force
set_property source_mgmt_mode None [current_project]
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]

# Package first, then hardware groups. No original Vivado import paths needed.
set rtl_files [list [file join $root src pkg rv32i_pkg.sv]]
foreach group {cpu apb memory peripherals/gpio peripherals/fnd peripherals/uart top} {
    foreach f [lsort [glob -directory [file join $root src $group] *.sv]] {
        lappend rtl_files $f
    }
}
add_files -norecurse $rtl_files
set board_rom [file join $root mem board instruction_memory.mem]
add_files -norecurse $board_rom
set_property used_in_simulation false [get_files -of_objects [get_filesets sources_1] *instruction_memory.mem]
add_files -fileset constrs_1 -norecurse [file join $root constraints basys3.xdc]
set_property top rv32i_top [get_filesets sources_1]

foreach mode {default cpu soc bram} {
    if {$mode eq "default"} {
        set fs sim_1
        set top tb_rv32i
        set runtime 100us
    } else {
        set fs sim_$mode
        create_fileset -simset $fs
        set top tb_$mode
        set runtime all
    }
    add_files -fileset $fs -norecurse [file join $root tb $top.sv]
    if {$mode eq "cpu"} {
        add_files -fileset $fs -norecurse [file join $root tb support data_memory.sv]
        set rom [file join $root mem tests cpu_test.mem]
    } elseif {$mode eq "bram"} {
        set rom [file join $root mem tests soc_test.mem]
    } else {
        set rom $board_rom
    }
    # readmemh expects this basename. Keep test copies outside source folders.
    set rom_dir [file join $build rom $mode]
    file mkdir $rom_dir
    file copy -force $rom [file join $rom_dir instruction_memory.mem]
    add_files -fileset $fs -norecurse [file join $rom_dir instruction_memory.mem]
    set_property top $top [get_filesets $fs]
    set_property xsim.simulate.runtime $runtime [get_filesets $fs]
}
set_property file_type SystemVerilog [get_files -all *.sv]
set_property file_type {Memory Initialization Files} [get_files -all *.mem]
current_fileset -simset [get_filesets sim_1]
puts "PROJECT_READY: [file join $build vivado rv32i_soc.xpr]"
