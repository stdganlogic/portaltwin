library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity addr_generator is
  generic (ADDR_BITS: positive := 8);
  port (clk:       in  std_logic;
        rst:       in  std_logic;
        trigger:   in  std_logic;
        addr:      out std_logic_vector(ADDR_BITS - 1 downto 0);
        max_tick:  out std_logic;
        trig_lost: out std_logic);
end addr_generator;

architecture fpga of addr_generator is
  constant LAST_ADDR: unsigned(ADDR_BITS - 1 downto 0) := (others => '1');
  signal count_reg, count_next: unsigned(ADDR_BITS - 1 downto 0);
  signal q_reg, q_next: std_logic;
  signal start, last: std_logic;
begin
  process (clk, rst) begin
    if (rst = '1') then
      count_reg <= (others => '0');
      q_reg     <= '0';
    elsif (clk'event and clk = '1') then
      count_reg <= count_next;
      q_reg     <= q_next;
    end if;
  end process;

  last  <= '1' when count_reg = LAST_ADDR else '0';
  start <= trigger and not q_reg;

  q_next <= start or (q_reg and not last);

  count_next <= (others => '0') when start = '1' else
                count_reg + 1   when (q_reg and not last) = '1' else
                count_reg;

  addr      <= std_logic_vector(count_reg);
  max_tick  <= last;
  trig_lost <= trigger and q_reg;
end fpga;
