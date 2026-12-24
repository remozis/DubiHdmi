vlib modelsim_lib/work
vlib modelsim_lib/msim

vlib modelsim_lib/msim/xilinx_vip
vlib modelsim_lib/msim/axi_infrastructure_v1_2_0
vlib modelsim_lib/msim/axi_vip_v1_1_24
vlib modelsim_lib/msim/processing_system7_vip_v1_0_26
vlib modelsim_lib/msim/xil_defaultlib

vmap xilinx_vip modelsim_lib/msim/xilinx_vip
vmap axi_infrastructure_v1_2_0 modelsim_lib/msim/axi_infrastructure_v1_2_0
vmap axi_vip_v1_1_24 modelsim_lib/msim/axi_vip_v1_1_24
vmap processing_system7_vip_v1_0_26 modelsim_lib/msim/processing_system7_vip_v1_0_26
vmap xil_defaultlib modelsim_lib/msim/xil_defaultlib

vlog -work xilinx_vip  -incr -mfcu  -sv -L axi_vip_v1_1_24 -L processing_system7_vip_v1_0_26 -L xilinx_vip "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_axi4streampc.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_axi4pc.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/xil_common_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_pkg.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi4stream_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/axi_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/clk_vip_if.sv" \
"C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/hdl/rst_vip_if.sv" \

vlog -work axi_infrastructure_v1_2_0  -incr -mfcu  "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl/axi_infrastructure_v1_2_rfs.v" \

vlog -work axi_vip_v1_1_24  -incr -mfcu  -sv -L axi_vip_v1_1_24 -L processing_system7_vip_v1_0_26 -L xilinx_vip "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/b82d/hdl/axi_vip_v1_1_sim_rfs.sv" \

vlog -work processing_system7_vip_v1_0_26  -incr -mfcu  -sv -L axi_vip_v1_1_24 -L processing_system7_vip_v1_0_26 -L xilinx_vip "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" \
"../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl/processing_system7_vip_v1_0_sim_rfs.sv" \

vlog -work xil_defaultlib  -incr -mfcu  "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/c730/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/ac2f/hdl" "+incdir+../../../../zturn_display.gen/sources_1/bd/zturn_ps/ipshared/7629" "+incdir+../../../../../../AMDDesignTools/2026.2/Vivado/data/rsb/busdef" "+incdir+C:/AMDDesignTools/2026.2/Vivado/data/xilinx_vip/include" \
"../../../bd/zturn_ps/ip/zturn_ps_processing_system7_0_0/sim/zturn_ps_processing_system7_0_0.v" \
"../../../bd/zturn_ps/ip/zturn_ps_clk_wiz_0_1/zturn_ps_clk_wiz_0_1_clk_wiz.v" \
"../../../bd/zturn_ps/ip/zturn_ps_clk_wiz_0_1/zturn_ps_clk_wiz_0_1.v" \
"../../../bd/zturn_ps/sim/rtl/zturn_ps.v" \

vlog -work xil_defaultlib \
"glbl.v"

