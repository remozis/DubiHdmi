transcript off
onbreak {quit -force}
onerror {quit -force}
transcript on

vlib work
vlib activehdl/xilinx_vip
vlib activehdl/axi_infrastructure_v1_2_0
vlib activehdl/axi_vip_v1_1_24
vlib activehdl/processing_system7_vip_v1_0_26
vlib activehdl/xil_defaultlib

vmap xilinx_vip activehdl/xilinx_vip
vmap axi_infrastructure_v1_2_0 activehdl/axi_infrastructure_v1_2_0
vmap axi_vip_v1_1_24 activehdl/axi_vip_v1_1_24
vmap processing_system7_vip_v1_0_26 activehdl/processing_system7_vip_v1_0_26
vmap xil_defaultlib activehdl/xil_defaultlib

vlog -work xilinx_vip   -sv2k12 "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l axi_infrastructure_v1_2_0 -l axi_vip_v1_1_24 -l processing_system7_vip_v1_0_26 -l xil_defaultlib \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_axi4streampc.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_axi4pc.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/xil_common_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/clk_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/rst_vip_if.sv" \

vlog -work axi_infrastructure_v1_2_0   -v2k5 "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l axi_infrastructure_v1_2_0 -l axi_vip_v1_1_24 -l processing_system7_vip_v1_0_26 -l xil_defaultlib \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl/axi_infrastructure_v1_2_rfs.v" \

vlog -work axi_vip_v1_1_24   -sv2k12 "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l axi_infrastructure_v1_2_0 -l axi_vip_v1_1_24 -l processing_system7_vip_v1_0_26 -l xil_defaultlib \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/b82d/hdl/axi_vip_v1_1_sim_rfs.sv" \

vlog -work processing_system7_vip_v1_0_26   -sv2k12 "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l axi_infrastructure_v1_2_0 -l axi_vip_v1_1_24 -l processing_system7_vip_v1_0_26 -l xil_defaultlib \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl/processing_system7_vip_v1_0_sim_rfs.sv" \

vlog -work xil_defaultlib   -v2k5 "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" -l xilinx_vip -l axi_infrastructure_v1_2_0 -l axi_vip_v1_1_24 -l processing_system7_vip_v1_0_26 -l xil_defaultlib \
"../../../bd/zturn_ps/ip/zturn_ps_processing_system7_0_0/sim/zturn_ps_processing_system7_0_0.v" \
"../../../bd/zturn_ps/ip/zturn_ps_clk_wiz_0_1/zturn_ps_clk_wiz_0_1_clk_wiz.v" \
"../../../bd/zturn_ps/ip/zturn_ps_clk_wiz_0_1/zturn_ps_clk_wiz_0_1.v" \
"../../../bd/zturn_ps/sim/rtl/zturn_ps.v" \

vlog -work xil_defaultlib \
"glbl.v"

