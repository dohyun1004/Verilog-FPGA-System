# Batch: vivado -mode batch -source scripts/run_sim.tcl -tclargs cpu|soc|bram|default
set test soc
if {[llength $argv] > 0} { set test [lindex $argv 0] }
if {[lsearch -exact {cpu soc bram default} $test] < 0} {
    error {Usage: -tclargs cpu|soc|bram|default}
}
if {[llength [get_projects -quiet]] > 0} {
    error {Close the current project before running this script.}
}
set script_dir [file dirname [file normalize [info script]]]
source [file join $script_dir create_project.tcl]
set fs sim_$test
if {$test eq "default"} { set fs sim_1 }
current_fileset -simset [get_filesets $fs]
launch_simulation -simset $fs
run all
close_sim
close_project
