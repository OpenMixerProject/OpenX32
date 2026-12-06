library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity audioclk_fix is
	port (
		clk		: in std_logic; -- 24.576 MHz
		bclk		: in std_logic; -- 12.288 MHz
		fs_i		: in std_logic; -- 50% LRCLK
		fs_o		: out std_logic -- LRCLK with length of 1 BCLK
	);
end entity;

architecture behavioral of audioclk_fix is
	signal z_fs	: std_logic_vector(3 downto 0) := "0000";
	signal fs	: std_logic := '0';
begin
	process (clk)
	begin
		if rising_edge(clk) then
			z_fs(3 downto 1) <= z_fs(2 downto 0);
			z_fs(0) <= fs_i;
		
			if ((fs_i = '1') and (z_fs = "0000")) then
				fs <= '1';
			end if;
			
			if ((fs_i = '0') and (z_fs = "1111")) then
				fs <= '0';
			end if;
		end if;
	end process;
	
	-- output the signal
	fs_o <= fs;
end behavioral;