library ieee;
use ieee.std_logic_1164.all;

entity one_pulser is
  port (clk:       in  std_logic;
        rst:       in  std_logic;
        pulse_in:  in  std_logic;
        pulse_out: out std_logic);
end one_pulser;

architecture fpga of one_pulser is
  signal prev_reg, q_reg, q_next: std_logic;
begin
  process (clk, rst) begin
    if (rst = '1') then
      prev_reg <= '0';
      q_reg    <= '0';
    elsif (clk'event and clk = '1') then
      prev_reg <= pulse_in;
      q_reg    <= q_next;
    end if;
  end process;

  q_next <= pulse_in and not prev_reg;

  pulse_out <= q_reg;
end fpga;
