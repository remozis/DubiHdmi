-- Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
-- Copyright 2022-2026 Advanced Micro Devices, Inc. All Rights Reserved.
-- -------------------------------------------------------------------------------
-- This file contains confidential and proprietary information
-- of AMD and is protected under U.S. and international copyright
-- and other intellectual property laws.
--
-- DISCLAIMER
-- This disclaimer is not a license and does not grant any
-- rights to the materials distributed herewith. Except as
-- otherwise provided in a valid license issued to you by
-- AMD, and to the maximum extent permitted by applicable
-- law: (1) THESE MATERIALS ARE MADE AVAILABLE "AS IS" AND
-- WITH ALL FAULTS, AND AMD HEREBY DISCLAIMS ALL WARRANTIES
-- AND CONDITIONS, EXPRESS, IMPLIED, OR STATUTORY, INCLUDING
-- BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY, NON-
-- INFRINGEMENT, OR FITNESS FOR ANY PARTICULAR PURPOSE; and
-- (2) AMD shall not be liable (whether in contract or tort,
-- including negligence, or under any other theory of
-- liability) for any loss or damage of any kind or nature
-- related to, arising under or in connection with these
-- materials, including for any direct, or any indirect,
-- special, incidental, or consequential loss or damage
-- (including loss of data, profits, goodwill, or any type of
-- loss or damage suffered as a result of any action brought
-- by a third party) even if such damage or loss was
-- reasonably foreseeable or AMD had been advised of the
-- possibility of the same.
--
-- CRITICAL APPLICATIONS
-- AMD products are not designed or intended to be fail-
-- safe, or for use in any application requiring fail-safe
-- performance, such as life-support or safety devices or
-- systems, Class III medical devices, nuclear facilities,
-- applications related to the deployment of airbags, or any
-- other applications that could lead to death, personal
-- injury, or severe property or environmental damage
-- (individually and collectively, "Critical
-- Applications"). Customer assumes the sole risk and
-- liability of any use of AMD products in Critical
-- Applications, subject only to applicable laws and
-- regulations governing limitations on product liability.
--
-- THIS COPYRIGHT NOTICE AND DISCLAIMER MUST BE RETAINED AS
-- PART OF THIS FILE AT ALL TIMES.
--
-- DO NOT MODIFY THIS FILE.

-- MODULE VLNV: amd.com:blockdesign:zturn_ps:1.0

-- The following code must appear in the VHDL architecture header.

-- COMP_TAG     ------ Begin cut for COMPONENT Declaration ------
COMPONENT zturn_ps
  PORT (
    FIXED_IO_0_mio : INOUT STD_LOGIC_VECTOR(53 DOWNTO 0);
    FIXED_IO_0_ps_clk : INOUT STD_LOGIC;
    FIXED_IO_0_ps_porb : INOUT STD_LOGIC;
    FIXED_IO_0_ps_srstb : INOUT STD_LOGIC;
    pixel_clk : OUT STD_LOGIC;
    pixel_locked : OUT STD_LOGIC;
    IIC_0_0_scl_i : IN STD_LOGIC;
    IIC_0_0_scl_o : OUT STD_LOGIC;
    IIC_0_0_scl_t : OUT STD_LOGIC;
    IIC_0_0_sda_i : IN STD_LOGIC;
    IIC_0_0_sda_o : OUT STD_LOGIC;
    IIC_0_0_sda_t : OUT STD_LOGIC
  );
END COMPONENT;
-- COMP_TAG_END ------  End cut for COMPONENT Declaration  ------

-- The following code must appear in the VHDL architecture
-- body. Substitute your own instance name and net names.

-- INST_TAG     ------ Begin cut for INSTANTIATION Template ------
your_instance_name : zturn_ps
  PORT MAP (
    FIXED_IO_0_mio => FIXED_IO_0_mio,
    FIXED_IO_0_ps_clk => FIXED_IO_0_ps_clk,
    FIXED_IO_0_ps_porb => FIXED_IO_0_ps_porb,
    FIXED_IO_0_ps_srstb => FIXED_IO_0_ps_srstb,
    pixel_clk => pixel_clk,
    pixel_locked => pixel_locked,
    IIC_0_0_scl_i => IIC_0_0_scl_i,
    IIC_0_0_scl_o => IIC_0_0_scl_o,
    IIC_0_0_scl_t => IIC_0_0_scl_t,
    IIC_0_0_sda_i => IIC_0_0_sda_i,
    IIC_0_0_sda_o => IIC_0_0_sda_o,
    IIC_0_0_sda_t => IIC_0_0_sda_t
  );
-- INST_TAG_END ------  End cut for INSTANTIATION Template  ------

-- You must compile the wrapper file zturn_ps.vhd when simulating
-- the module, zturn_ps. When compiling the wrapper file, be sure to
-- reference the VHDL simulation library.
