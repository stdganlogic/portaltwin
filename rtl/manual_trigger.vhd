library ieee;
use ieee.std_logic_1164.all;

entity manual_trigger is
  generic (DB_CLKS: positive := 2_000_000);
  port (clk:     in  std_logic;
        rst:     in  std_logic;
        btn:     in  std_logic;
        trigger: out std_logic);
end manual_trigger;

architecture fpga of manual_trigger is
  signal level: std_logic;
begin
  u_db: entity work.debounce
    generic map (DB_CLKS => DB_CLKS)
    port map (clk => clk, rst => rst, btn => btn, db_out => level);

  u_op: entity work.one_pulser
    port map (clk => clk, rst => rst, pulse_in => level, pulse_out => trigger);
end fpga;
