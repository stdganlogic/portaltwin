library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (DB_CLKS: positive := 2_000_000);
  port (clk:    in  std_logic;
        rst:    in  std_logic;
        btn:    in  std_logic;
        db_out: out std_logic);
end debounce;

architecture fpga of debounce is
  signal s1_reg, s2_reg: std_logic;
  signal db_reg, db_next: std_logic;
  signal cnt_reg, cnt_next: natural range 0 to DB_CLKS - 1;
  signal change, done: std_logic;
begin
  process (clk, rst) begin
    if (rst = '1') then
      s1_reg  <= '0';
      s2_reg  <= '0';
      db_reg  <= '0';
      cnt_reg <= 0;
    elsif (clk'event and clk = '1') then
      s1_reg  <= btn;
      s2_reg  <= s1_reg;
      db_reg  <= db_next;
      cnt_reg <= cnt_next;
    end if;
  end process;

  change <= '1' when s2_reg /= db_reg      else '0';
  done   <= '1' when cnt_reg = DB_CLKS - 1 else '0';

  cnt_next <= 0           when s2_reg = db_reg          else
              0           when cnt_reg = DB_CLKS - 1    else
              cnt_reg + 1;

  db_next  <= s2_reg when change = '1' and done = '1' else db_reg;

  db_out <= db_reg;
end fpga;
