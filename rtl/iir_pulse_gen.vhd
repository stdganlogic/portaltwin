library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity iir_pulse_gen is
  generic (BASELINE: natural := 800;
           F:  positive := 12;
           K1: positive := 7;
           K2: natural  := 9;
           S2: integer range -1 to 1 := 1);
  port (clk:        in  std_logic;
        rst:        in  std_logic;
        trigger:    in  std_logic;
        init_value: in  std_logic_vector(11 downto 0);
        pulse_out:  out std_logic_vector(11 downto 0));
end iir_pulse_gen;

architecture fpga of iir_pulse_gen is
  constant ZW: positive := 14 + F;
  constant R1: natural  := 2**(K1 - 1);
  constant R2: natural  := (2**K2) / 2;
  constant RF: natural  := 2**(F - 1);
  signal z_reg, z_next, z_init, x: signed(ZW - 1 downto 0);
  signal c1, c2, y: signed(ZW - 1 downto 0);
begin
  process (clk, rst) begin
    if (rst = '1') then
      z_reg <= (others => '0');
    elsif (clk'event and clk = '1') then
      z_reg <= z_next;
    end if;
  end process;

  z_init <= shift_left(resize(signed('0' & init_value), ZW) - BASELINE, F);

  x <= z_init when trigger = '0' else z_reg;

  c1 <= shift_right(x + R1, K1);
  g_two: if (K2 > 0 and S2 /= 0) generate
    c2 <= shift_right(x + R2, K2);
  end generate;
  g_one: if not (K2 > 0 and S2 /= 0) generate
    c2 <= (others => '0');
  end generate;

  z_next <= x - c1 - c2 when S2 >= 0 else
            x - c1 + c2;

  y <= shift_right(z_reg + RF, F) + BASELINE;
  pulse_out <= (others => '0') when y < 0    else
               (others => '1') when y > 4095 else
               std_logic_vector(y(11 downto 0));
end fpga;
