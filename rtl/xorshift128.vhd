library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity xorshift128 is
  generic (SEED_X: std_logic_vector(31 downto 0) := x"075BCD15";
           SEED_Y: std_logic_vector(31 downto 0) := x"159A55E5";
           SEED_Z: std_logic_vector(31 downto 0) := x"1F123BB5";
           SEED_W: std_logic_vector(31 downto 0) := x"05491333");
  port (clk: in  std_logic;
        rst: in  std_logic;
        u:   out std_logic_vector(31 downto 0));
end xorshift128;

architecture fpga of xorshift128 is
  signal x_reg, y_reg, z_reg, w_reg: unsigned(31 downto 0);
  signal w_next, t: unsigned(31 downto 0);
begin
  assert (SEED_X or SEED_Y or SEED_Z or SEED_W) /= x"00000000"
    report "xorshift128: the four seeds must not all be zero"
    severity failure;

  process (clk, rst) begin
    if (rst = '1') then
      x_reg <= unsigned(SEED_X);
      y_reg <= unsigned(SEED_Y);
      z_reg <= unsigned(SEED_Z);
      w_reg <= unsigned(SEED_W);
    elsif (clk'event and clk = '1') then
      x_reg <= y_reg;
      y_reg <= z_reg;
      z_reg <= w_reg;
      w_reg <= w_next;
    end if;
  end process;

  t      <= x_reg xor shift_left(x_reg, 11);
  w_next <= w_reg xor shift_right(w_reg, 19) xor t xor shift_right(t, 8);

  u <= std_logic_vector(w_reg);
end fpga;
