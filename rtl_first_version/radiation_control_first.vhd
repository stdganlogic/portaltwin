library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity radiation_control_first is
  port(
        clk               : in  std_logic;
        rst               : in  std_logic;
        background_CPS    : in  std_logic_vector(31 downto 0);
        T                 : out std_logic_vector(31 downto 0)
        );
end radiation_control_first;

architecture fpga of radiation_control_first is
  constant          MAX_LFSR : unsigned(31 downto 0) := x"FFFFFFFF";
  constant          MAX_CPS  : unsigned(31 downto 0) := to_unsigned(100_000_000,32);
  signal      rate_complement: unsigned(26 downto 0);
  signal            product  : unsigned(58 downto 0);
  signal           quotient  : unsigned(58 downto 0);

begin
  rate_complement <= to_unsigned(100_000_000, 27)-resize(unsigned(background_CPS),27)
                                                                       when unsigned(background_CPS) <= MAX_CPS
                                                                       else (others=>'0');
  product <= MAX_LFSR * rate_complement;
  quotient <= product / to_unsigned(100_000_000,32);

  T <= std_logic_vector(resize(quotient,32)) when unsigned(background_CPS) <= MAX_CPS else x"00000000";
end fpga;
