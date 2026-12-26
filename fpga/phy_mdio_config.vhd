--
-- phy_mdio_config - forces both AES50 PHYs of the X32 to 100BASE-TX full duplex (no auto-negotiation)
--
-- Both PHYs share one MDIO bus. The board version is detected by the address of the second PHY:
--
--                  first PHY (strap to GND)    second PHY (strap to VCC)
--   LAN8720A       address 0  (PHYAD0)         address 1
--   KSZ8081RNA/RND address 0  (CRS_DV, pin 15) address 3  (the strap sets PHYAD[1:0])
--
-- Address 0 is also the broadcast address of the KSZ8081: after a reset the second KSZ8081 answers there
-- too. It is therefore handled first and gets "broadcast off" (register 16h bit 9) before address 0 is
-- accessed. Scan order: 3, 1 (only if 3 does not answer), 0.
--
-- A PHY that is not yet forced gets BMCR = 0x2100. The scan repeats every G_RESCAN_MS, so a PHY that lost
-- its registers is configured again. A configured PHY is never written, a running link is not disturbed.
-- Auto-MDIX is left at its reset default (enabled).
--
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity phy_mdio_config is
	generic (
		G_CLKS_PER_MS	: positive := 50000;	-- 50 MHz
		G_MDC_HALF		: positive := 20;		-- MDC half period in clocks: 50 MHz / 40 = 1.25 MHz (max. 2.5 MHz)
		G_WAIT_MS		: positive := 10;		-- pause between PHY reset and first access
		G_RESCAN_MS		: positive := 1000
	);
	port (
		clk				: in    std_logic;
		i_phy_rst_n		: in    std_logic;		-- same signal as the reset pin of the PHYs
		o_mdc			: out   std_logic;
		io_mdio			: inout std_logic;		-- needs a pull-up
		-- status: index 0 = first PHY (strap to GND), index 1 = second PHY (strap to VCC)
		o_present		: out   std_logic_vector(1 downto 0);	-- PHY answers
		o_forced		: out   std_logic_vector(1 downto 0);	-- BMCR read back as 100/full, no auto-negotiation
		o_link			: out   std_logic_vector(1 downto 0);	-- BMSR link status
		o_is_ksz		: out   std_logic						-- '1' KSZ8081 board, '0' LAN8720A board
	);
end entity;

architecture rtl of phy_mdio_config is
	constant C_BMCR		: std_logic_vector(15 downto 0) := x"2100";	-- bit 13: 100 Mbit/s, bit 12 = 0: no AN, bit 8: full duplex
	constant C_ID1_KSZ	: std_logic_vector(15 downto 0) := x"0022";	-- PHY identifier 1 of Micrel / Microchip KSZ

	type t_state is (s_wait, s_start, s_low, s_high, s_eval);
	type t_step is (st_id, st_bcast_rd, st_bcast_wr, st_check, st_write, st_verify, st_link);

	signal state		: t_state := s_wait;
	signal step			: t_step := st_id;
	signal clk_cnt		: natural range 0 to G_CLKS_PER_MS - 1 := 0;
	signal ms_cnt		: natural range 0 to G_RESCAN_MS + G_WAIT_MS := G_WAIT_MS;
	signal div_cnt		: natural range 0 to G_MDC_HALF - 1 := 0;
	signal bit_cnt		: natural range 0 to 63 := 0;
	signal addr			: natural range 0 to 3 := 3;
	signal port_nr		: natural range 0 to 1 := 1;		-- 0: first PHY, 1: second PHY
	signal is_ksz		: std_logic := '0';
	signal bcast_reg	: std_logic_vector(15 downto 0) := (others => '0');	-- new value of register 16h
	signal is_read		: std_logic := '1';
	signal tx_sr		: std_logic_vector(63 downto 0) := (others => '1');
	signal rx_sr		: std_logic_vector(16 downto 0) := (others => '1');	-- turnaround bit & 16 data bits
	signal mdc			: std_logic := '0';
	signal mdio_out		: std_logic := '1';
	signal mdio_oe		: std_logic := '0';
	signal mdio_sync	: std_logic_vector(1 downto 0) := "11";
	signal rst_sync		: std_logic_vector(1 downto 0) := "00";
	signal present		: std_logic_vector(1 downto 0) := (others => '0');
	signal forced		: std_logic_vector(1 downto 0) := (others => '0');
	signal link			: std_logic_vector(1 downto 0) := (others => '0');
begin
	o_mdc		<= mdc;
	io_mdio		<= mdio_out when mdio_oe = '1' else 'Z';
	o_present	<= present;
	o_forced	<= forced;
	o_link		<= link;
	o_is_ksz	<= is_ksz;

	process (clk)
	begin
		if rising_edge(clk) then
			mdio_sync <= mdio_sync(0) & io_mdio;
			rst_sync <= rst_sync(0) & i_phy_rst_n;

			if rst_sync(1) = '0' then
				state <= s_wait;
				step <= st_id;
				clk_cnt <= 0;
				ms_cnt <= G_WAIT_MS;
				addr <= 3;
				port_nr <= 1;
				is_ksz <= '0';
				mdc <= '0';
				mdio_oe <= '0';
				present <= (others => '0');
				forced <= (others => '0');
				link <= (others => '0');
			else
				case state is
					when s_wait =>
						if clk_cnt < G_CLKS_PER_MS - 1 then
							clk_cnt <= clk_cnt + 1;
						else
							clk_cnt <= 0;
							if ms_cnt > 0 then
								ms_cnt <= ms_cnt - 1;
							else
								state <= s_start;
							end if;
						end if;

					when s_start =>
						-- preamble (32 x 1), start 01, opcode, PHY address, register, turnaround, data
						if step = st_id then
							is_read <= '1';
							tx_sr <= x"FFFFFFFF" & "0110" & std_logic_vector(to_unsigned(addr, 5)) & "00010" & "11" & x"FFFF";
						elsif step = st_bcast_rd then
							is_read <= '1';
							tx_sr <= x"FFFFFFFF" & "0110" & std_logic_vector(to_unsigned(addr, 5)) & "10110" & "11" & x"FFFF";
						elsif step = st_bcast_wr then
							is_read <= '0';
							tx_sr <= x"FFFFFFFF" & "0101" & std_logic_vector(to_unsigned(addr, 5)) & "10110" & "10" & bcast_reg;
						elsif step = st_write then
							is_read <= '0';
							tx_sr <= x"FFFFFFFF" & "0101" & std_logic_vector(to_unsigned(addr, 5)) & "00000" & "10" & C_BMCR;
						elsif step = st_link then
							is_read <= '1';
							tx_sr <= x"FFFFFFFF" & "0110" & std_logic_vector(to_unsigned(addr, 5)) & "00001" & "11" & x"FFFF";
						else
							is_read <= '1';
							tx_sr <= x"FFFFFFFF" & "0110" & std_logic_vector(to_unsigned(addr, 5)) & "00000" & "11" & x"FFFF";
						end if;
						bit_cnt <= 0;
						div_cnt <= 0;
						state <= s_low;

					when s_low =>
						-- MDC low: set up the next bit, the PHY samples it on the rising edge
						mdc <= '0';
						mdio_out <= tx_sr(63);
						if is_read = '1' and bit_cnt >= 46 then
							mdio_oe <= '0';
						else
							mdio_oe <= '1';
						end if;
						if div_cnt < G_MDC_HALF - 1 then
							div_cnt <= div_cnt + 1;
						else
							-- a PHY bit was launched by the previous rising edge: sample just before the next one
							div_cnt <= 0;
							rx_sr <= rx_sr(15 downto 0) & mdio_sync(1);
							state <= s_high;
						end if;

					when s_high =>
						mdc <= '1';
						if div_cnt < G_MDC_HALF - 1 then
							div_cnt <= div_cnt + 1;
						else
							div_cnt <= 0;
							tx_sr <= tx_sr(62 downto 0) & '1';
							if bit_cnt < 63 then
								bit_cnt <= bit_cnt + 1;
								state <= s_low;
							else
								state <= s_eval;
							end if;
						end if;

					when s_eval =>
						mdc <= '0';
						mdio_oe <= '0';
						state <= s_start;
						if step = st_id and rx_sr(16) = '0' then
							present(port_nr) <= '1';
							if port_nr = 1 then
								if rx_sr(15 downto 0) = C_ID1_KSZ then
									is_ksz <= '1';
									step <= st_bcast_rd;
								else
									is_ksz <= '0';
									step <= st_check;
								end if;
							else
								step <= st_check;
							end if;
						elsif step = st_id then
							-- nobody answers at this address
							if addr = 3 then
								addr <= 1;
							else
								present(port_nr) <= '0';
								forced(port_nr) <= '0';
								link(port_nr) <= '0';
								if addr = 1 then
									addr <= 0;
									port_nr <= 0;
								else
									addr <= 3;
									port_nr <= 1;
									ms_cnt <= G_RESCAN_MS;
									state <= s_wait;
								end if;
							end if;
						elsif step = st_bcast_rd then
							-- set bit 9, keep the reserved bits; bit 15 (factory mode) must be written as 0
							bcast_reg <= "0" & rx_sr(14 downto 10) & "1" & rx_sr(8 downto 0);
							if rx_sr(16) = '0' and rx_sr(9) = '0' then
								step <= st_bcast_wr;
							else
								step <= st_check;
							end if;
						elsif step = st_bcast_wr then
							step <= st_check;
						elsif step = st_check then
							if rx_sr(16) = '0' and rx_sr(13 downto 12) = "10" and rx_sr(8) = '1' then
								forced(port_nr) <= '1';
								step <= st_link;
							else
								forced(port_nr) <= '0';
								step <= st_write;
							end if;
						elsif step = st_write then
							step <= st_verify;
						elsif step = st_verify then
							if rx_sr(16) = '0' and rx_sr(13 downto 12) = "10" and rx_sr(8) = '1' then
								forced(port_nr) <= '1';
							end if;
							step <= st_link;
						else
							-- link status read: next PHY, or pause after the first PHY (address 0)
							link(port_nr) <= rx_sr(2) and not rx_sr(16);
							step <= st_id;
							if port_nr = 1 then
								addr <= 0;
								port_nr <= 0;
							else
								addr <= 3;
								port_nr <= 1;
								ms_cnt <= G_RESCAN_MS;
								state <= s_wait;
							end if;
						end if;
				end case;
			end if;
		end if;
	end process;
end architecture;
