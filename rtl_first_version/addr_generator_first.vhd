library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

use IEEE.NUMERIC_STD.ALL;

entity addr_generator_first is
  Port (clk:        in std_logic;
        rst:        in std_logic;
        trigger:    in std_logic;
        addr:       out std_logic_vector(7 downto 0);
        max_tick:   out std_logic
        );
end addr_generator_first;

architecture Behavioral of addr_generator_first is
signal count_reg, count_next: std_logic_vector(7 downto 0);
signal q_reg, q_next: std_logic;
signal en: std_logic;
signal count: std_logic_vector(7 downto 0);
signal max_tick_buff: std_logic;
begin
process(clk, rst) begin
  if rst='1' then
    count_reg<=(others=>'0');
    q_reg<='0';
  elsif(clk'EVENT and clk='1') then
    q_reg<=q_next;
    if(en='1') then
      count_reg<=count_next;
    end if;
  end if;
end process;
q_next<=(not q_reg and trigger) or (not max_tick_buff and q_reg);
en<=q_next;
count<=std_logic_vector(unsigned(count_reg)+1) when max_tick_buff='0' else x"00";
count_next<= count when en='1' else count_reg;
addr<=count_reg;
max_tick_buff<= '1' when count_reg=x"ff" else '0';
max_tick<=max_tick_buff;

end Behavioral;
