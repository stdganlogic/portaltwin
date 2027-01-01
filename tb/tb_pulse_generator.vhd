library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_pulse_generator is
  generic (T1: natural := 5; T2: natural := 100; T3: natural := 1500;
           T4: natural := 1900; N: natural := 3000);
end tb_pulse_generator;

architecture sim of tb_pulse_generator is
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal trig, lost: std_logic := '0';
  signal y: std_logic_vector(11 downto 0);
begin
  uut: entity work.pulse_generator
    generic map (BASELINE => 800, K1 => 7, K2 => 9, S2 => 1)
    port map (clk => clk, rst => rst, trigger => trig, pulse_out => y,
              trig_lost => lost);
  clk <= not clk after 5 ns;
  process
    file f: text open write_mode is "pg_out.txt";
    variable l: line;
  begin
    wait for 12 ns;
    rst <= '0';
    for k in 0 to N - 1 loop
      if k = T1 or k = T2 or k = T3 or k = T4 then trig <= '1';
      else trig <= '0'; end if;
      wait for 1 ns;
      write(l, k); write(l, string'(" "));
      write(l, to_integer(unsigned(y))); write(l, string'(" "));
      write(l, std_logic'image(lost));
      writeline(f, l);
      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    std.env.finish;
  end process;
end sim;
