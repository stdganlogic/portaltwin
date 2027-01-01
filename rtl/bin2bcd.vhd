library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bin2bcd is
  generic (W:      positive := 32;
           DIGITS: positive := 7);
  port (clk, rst: in  std_logic;
        start:    in  std_logic;
        bin:      in  std_logic_vector(W - 1 downto 0);
        bcd:      out std_logic_vector(4 * DIGITS - 1 downto 0);
        done:     out std_logic);
end bin2bcd;

architecture fpga of bin2bcd is
  signal bin_reg, bin_next: unsigned(W - 1 downto 0);
  signal bcd_reg, bcd_next: unsigned(4 * DIGITS - 1 downto 0);
  signal out_reg, out_next: unsigned(4 * DIGITS - 1 downto 0);
  signal cnt_reg, cnt_next: natural range 0 to W - 1;
  signal busy_reg, busy_next: std_logic;
  signal done_reg, done_next: std_logic;
  signal adj, bcd_shift: unsigned(4 * DIGITS - 1 downto 0);
  signal bin_shift: unsigned(W - 1 downto 0);
  signal last: std_logic;
begin
  process (clk, rst) begin
    if (rst = '1') then
      bin_reg  <= (others => '0');
      bcd_reg  <= (others => '0');
      out_reg  <= (others => '0');
      cnt_reg  <= 0;
      busy_reg <= '0';
      done_reg <= '0';
    elsif (clk'event and clk = '1') then
      bin_reg  <= bin_next;
      bcd_reg  <= bcd_next;
      out_reg  <= out_next;
      cnt_reg  <= cnt_next;
      busy_reg <= busy_next;
      done_reg <= done_next;
    end if;
  end process;

  g_adj: for i in 0 to DIGITS - 1 generate
    adj(4 * i + 3 downto 4 * i) <= bcd_reg(4 * i + 3 downto 4 * i) + 3
                                     when bcd_reg(4 * i + 3 downto 4 * i) > 4 else
                                   bcd_reg(4 * i + 3 downto 4 * i);
  end generate;

  bcd_shift <= adj(4 * DIGITS - 2 downto 0) & bin_reg(W - 1);
  bin_shift <= bin_reg(W - 2 downto 0) & '0';

  last <= '1' when busy_reg = '1' and cnt_reg = W - 1 and start = '0' else '0';

  bin_next  <= unsigned(bin)    when start = '1'    else
               bin_shift        when busy_reg = '1' else
               bin_reg;
  bcd_next  <= (others => '0')  when start = '1'    else
               bcd_shift        when busy_reg = '1' else
               bcd_reg;
  cnt_next  <= 0                when start = '1'    else
               cnt_reg + 1      when busy_reg = '1' and cnt_reg /= W - 1 else
               cnt_reg;
  busy_next <= '1'              when start = '1'    else
               '0'              when last = '1'     else
               busy_reg;
  out_next  <= bcd_shift        when last = '1'     else
               out_reg;
  done_next <= last;

  bcd  <= std_logic_vector(out_reg);
  done <= done_reg;
end fpga;
