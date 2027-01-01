library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

use IEEE.NUMERIC_STD.ALL;

entity pulse_shape_ROM is
  Port (clk: in std_logic;
        addr: in std_logic_vector(7 downto 0);
        dout: out std_logic_vector(11 downto 0) );
end pulse_shape_ROM;

architecture Behavioral of pulse_shape_ROM is
type rom_type is array (natural range <>) of std_logic_vector(11 downto 0);
constant rom: rom_type (0 to 255):=(
        x"320", x"320", x"320", x"320", x"320", x"320", x"320", x"320",
        x"320", x"320", x"320", x"320", x"320", x"321", x"321", x"322",
        x"323", x"324", x"326", x"328", x"32A", x"32E", x"332", x"338",
        x"33F", x"347", x"352", x"35F", x"370", x"383", x"39B", x"3B7",
        x"3D8", x"3FE", x"42B", x"45F", x"49B", x"4DE", x"529", x"57D",
        x"5DA", x"63F", x"6AD", x"722", x"79F", x"822", x"8AA", x"935",
        x"9C2", x"A4F", x"ADA", x"B61", x"BE2", x"C5A", x"CC7", x"D27",
        x"D79", x"DBA", x"DE9", x"E06", x"E10", x"E06", x"DE9", x"DBA",
        x"D79", x"D27", x"CC7", x"C5A", x"BE2", x"B62", x"ADB", x"A4F",
        x"9C2", x"935", x"8AA", x"822", x"79F", x"722", x"6AD", x"63F",
        x"5DA", x"58F", x"549", x"506", x"4C7", x"48B", x"453", x"41E",
        x"3EB", x"3BC", x"38F", x"365", x"33D", x"318", x"2F4", x"2D3",
        x"2B4", x"296", x"27B", x"261", x"249", x"232", x"21D", x"209",
        x"1F6", x"1E4", x"1D4", x"1C5", x"1B7", x"1AA", x"19E", x"192",
        x"188", x"17E", x"175", x"16D", x"166", x"15F", x"159", x"153",
        x"14E", x"14A", x"146", x"142", x"13F", x"13C", x"13A", x"138",
        x"136", x"135", x"134", x"133", x"133", x"133", x"133", x"133",
        x"134", x"135", x"136", x"137", x"138", x"13A", x"13B", x"13D",
        x"13F", x"141", x"143", x"145", x"148", x"14A", x"14D", x"14F",
        x"152", x"155", x"157", x"15A", x"15D", x"160", x"163", x"166",
        x"169", x"16D", x"170", x"173", x"176", x"179", x"17D", x"180",
        x"183", x"186", x"18A", x"18D", x"190", x"193", x"197", x"19A",
        x"19D", x"1A1", x"1A4", x"1A7", x"1AA", x"1AE", x"1B1", x"1B4",
        x"1B7", x"1BB", x"1BE", x"1C1", x"1C4", x"1C7", x"1CB", x"1CE",
        x"1D1", x"1D4", x"1D7", x"1DA", x"1DD", x"1E0", x"1E3", x"1E6",
        x"1E9", x"1EC", x"1EF", x"1F2", x"1F4", x"1F7", x"1FA", x"1FD",
        x"200", x"202", x"205", x"208", x"20B", x"20D", x"210", x"213",
        x"215", x"218", x"21A", x"21D", x"21F", x"222", x"224", x"227",
        x"229", x"22C", x"22E", x"230", x"233", x"235", x"237", x"23A",
        x"23C", x"23E", x"240", x"242", x"245", x"247", x"249", x"24B",
        x"24D", x"24F", x"251", x"253", x"255", x"257", x"259", x"25B",
        x"25D", x"25F", x"261", x"263", x"265", x"267", x"268", x"26A"
);
begin
process(clk) begin
  if(clk'EVENT and clk='1') then
    dout<=rom(to_integer(unsigned(addr)));
  end if;
end process;

end Behavioral;
