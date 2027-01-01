library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_iir_pulse_gen is
  generic (Y0:    natural := 618;
           N:     natural := 3000;
           K1:    positive := 7;
           K2:    natural := 9;
           S2:    integer := 1;
           FNAME: string := "iir_out.txt");
end tb_iir_pulse_gen;

architecture sim of tb_iir_pulse_gen is
  signal clk:  std_logic := '0';
  signal rst:  std_logic := '1';
  signal trig: std_logic := '0';
  signal yin:  std_logic_vector(11 downto 0);
  signal y:    std_logic_vector(11 downto 0);
begin
  yin <= std_logic_vector(to_unsigned(Y0, 12));
  uut: entity work.iir_pulse_gen
    generic map (BASELINE => 800, F => 12, K1 => K1, K2 => K2, S2 => S2)
    port map (clk => clk, rst => rst, trigger => trig,
              init_value => yin, pulse_out => y);
  clk <= not clk after 5 ns;
  process
    file f: text open write_mode is FNAME;
    variable l: line;
  begin
    wait for 12 ns;
    rst <= '0';
    for i in 1 to 3 loop
      wait until rising_edge(clk);
    end loop;
    wait for 1 ns;
    write(l, to_integer(unsigned(y)));
    writeline(f, l);
    trig <= '1';
    for i in 1 to N loop
      wait until rising_edge(clk);
      wait for 1 ns;
      write(l, to_integer(unsigned(y)));
      writeline(f, l);
    end loop;
    std.env.finish;
  end process;
end sim;
