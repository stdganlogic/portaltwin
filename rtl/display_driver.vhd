library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity display_driver is
  generic (SCAN_BITS: positive := 18);
  port (clk:    in  std_logic;
        rst:    in  std_logic;
        digits: in  std_logic_vector(27 downto 0);
        sel:    in  std_logic_vector(1 downto 0);
        flag:   in  std_logic;
        an:     out std_logic_vector(7 downto 0);
        seg:    out std_logic_vector(6 downto 0);
        dp:     out std_logic);
end display_driver;

architecture fpga of display_driver is
  signal scan_reg, scan_next: unsigned(SCAN_BITS + 2 downto 0);
  signal pos: unsigned(2 downto 0);
  signal bcd: std_logic_vector(3 downto 0);
  signal digit_seg, letter_seg: std_logic_vector(6 downto 0);
begin
  process (clk, rst) begin
    if (rst = '1') then
      scan_reg <= (others => '0');
    elsif (clk'event and clk = '1') then
      scan_reg <= scan_next;
    end if;
  end process;

  scan_next <= scan_reg + 1;
  pos       <= scan_reg(SCAN_BITS + 2 downto SCAN_BITS);

  g_an: for i in 0 to 7 generate
    an(i) <= '0' when pos = i else '1';
  end generate;

  with pos select
    bcd <= digits(3 downto 0)   when "000",
           digits(7 downto 4)   when "001",
           digits(11 downto 8)  when "010",
           digits(15 downto 12) when "011",
           digits(19 downto 16) when "100",
           digits(23 downto 20) when "101",
           digits(27 downto 24) when others;

  with bcd select
    digit_seg <= "1000000" when "0000",
                 "1111001" when "0001",
                 "0100100" when "0010",
                 "0110000" when "0011",
                 "0011001" when "0100",
                 "0010010" when "0101",
                 "0000010" when "0110",
                 "1111000" when "0111",
                 "0000000" when "1000",
                 "0010000" when "1001",
                 "1111111" when others;

  with sel select
    letter_seg <= "0000110" when "00",
                  "0001100" when "01",
                  "1000111" when others;

  seg <= letter_seg when pos = 7 else digit_seg;
  dp  <= not flag   when pos = 7 else '1';
end fpga;
