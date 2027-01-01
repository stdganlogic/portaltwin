library ieee;
use ieee.std_logic_1164.all;
entity tb_xorshift_zero is
end tb_xorshift_zero;
architecture sim of tb_xorshift_zero is
  signal clk, rst: std_logic := '0';
  signal u: std_logic_vector(31 downto 0);
begin
  uut: entity work.xorshift128
    generic map (SEED_X => x"00000000", SEED_Y => x"00000000",
                 SEED_Z => x"00000000", SEED_W => x"00000000")
    port map (clk => clk, rst => rst, u => u);
end sim;
