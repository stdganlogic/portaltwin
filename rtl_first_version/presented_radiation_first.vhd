library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity presented_radiation_first is
  port (clk, rst: in std_logic;
        T:        in std_logic_vector(31 downto 0);
        event:    out std_logic);
end presented_radiation_first;

architecture fpga of presented_radiation_first is
signal lfsr: std_logic_vector(1 to 32);

begin
lfsr_proc: process( clk, rst) begin
  if(rst='1') then
    lfsr<=x"00FA00AB";
  elsif(clk'EVENT and clk='1') then
    lfsr<=(lfsr(32) xor lfsr(22) xor lfsr(2) xor lfsr(1)) & lfsr(1 to 31);
  end if;

end process;

event <= '1' when unsigned(lfsr)>unsigned(T)
         else '0';

end fpga;
