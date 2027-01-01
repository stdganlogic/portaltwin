library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_presented_radiation is
  generic (N: natural := 1000000; T_HI: natural := 65535; T_LO: natural := 0);
end tb_presented_radiation;

architecture sim of tb_presented_radiation is
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal T: std_logic_vector(31 downto 0);
  signal ev: std_logic;
begin
  T <= std_logic_vector(to_unsigned(T_HI, 16)) & std_logic_vector(to_unsigned(T_LO, 16));
  uut: entity work.presented_radiation port map (clk => clk, rst => rst, T => T, event => ev);
  clk <= not clk after 5 ns;
  process
    file f: text open write_mode is "pr_events.txt";
    variable l: line;
  begin
    wait for 12 ns;
    rst <= '0';
    wait for 1 ns;
    for k in 0 to N - 1 loop
      if ev = '1' then write(l, k); writeline(f, l); end if;
      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    std.env.finish;
  end process;
end sim;
