library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_xorshift128 is
  generic (N: natural := 100000);
end tb_xorshift128;

architecture sim of tb_xorshift128 is
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal u: std_logic_vector(31 downto 0);
begin
  uut: entity work.xorshift128 port map (clk => clk, rst => rst, u => u);
  clk <= not clk after 5 ns;
  process
    file f: text open write_mode is "xs_out.txt";
    variable l: line;
  begin
    wait for 12 ns;
    rst <= '0';
    wait for 1 ns;
    for k in 0 to N - 1 loop
      write(l, to_integer(unsigned(u(31 downto 16)))); write(l, string'(" "));
      write(l, to_integer(unsigned(u(15 downto 0)))); writeline(f, l);
      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    std.env.finish;
  end process;
end sim;
