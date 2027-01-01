library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity presented_radiation is
  generic (SEED_X: std_logic_vector(31 downto 0) := x"075BCD15";
           SEED_Y: std_logic_vector(31 downto 0) := x"159A55E5";
           SEED_Z: std_logic_vector(31 downto 0) := x"1F123BB5";
           SEED_W: std_logic_vector(31 downto 0) := x"05491333");
  port (clk:   in  std_logic;
        rst:   in  std_logic;
        T:     in  std_logic_vector(31 downto 0);
        event: out std_logic);
end presented_radiation;

architecture fpga of presented_radiation is
  signal u: std_logic_vector(31 downto 0);
  signal event_reg, event_next: std_logic;
begin
  u_rng: entity work.xorshift128
    generic map (SEED_X => SEED_X, SEED_Y => SEED_Y,
                 SEED_Z => SEED_Z, SEED_W => SEED_W)
    port map (clk => clk, rst => rst, u => u);

  process (clk, rst) begin
    if (rst = '1') then
      event_reg <= '0';
    elsif (clk'event and clk = '1') then
      event_reg <= event_next;
    end if;
  end process;

  event_next <= '1' when unsigned(u) > unsigned(T) else '0';

  event <= event_reg;
end fpga;
