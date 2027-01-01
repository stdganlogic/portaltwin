library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity radiation_control is
  generic (FCLK_HZ: positive := 100_000_000);
  port (clk:            in  std_logic;
        rst:            in  std_logic;
        background_CPS: in  std_logic_vector(31 downto 0);
        T:              out std_logic_vector(31 downto 0);
        valid:          out std_logic);
end radiation_control;

architecture fpga of radiation_control is
  function clog2(n: natural) return natural is
    variable r: natural := 0;
  begin
    while 2**r < n loop
      r := r + 1;
    end loop;
    return r;
  end function;

  constant RW: positive := clog2(FCLK_HZ + 1);
  constant DW: positive := 32 + RW;
  constant F_U: unsigned(RW downto 0) := to_unsigned(FCLK_HZ, RW + 1);

  signal rate_reg, rate_next: unsigned(31 downto 0);
  signal cur_reg, cur_next: unsigned(31 downto 0);
  signal rem_reg, rem_next: unsigned(RW downto 0);
  signal low_reg, low_next: unsigned(31 downto 0);
  signal cnt_reg, cnt_next: natural range 0 to 31;
  signal busy_reg, busy_next: std_logic;
  signal t_reg, t_next: unsigned(31 downto 0);

  signal d: unsigned(DW downto 0);
  signal shifted, diff: unsigned(RW downto 0);
  signal quot: unsigned(31 downto 0);
  signal qbit, new_rate, start, sat, last_step: std_logic;
begin
  process (clk, rst) begin
    if (rst = '1') then
      rate_reg <= (others => '0');
      cur_reg  <= (others => '0');
      rem_reg  <= (others => '0');
      low_reg  <= (others => '0');
      cnt_reg  <= 0;
      busy_reg <= '0';
      t_reg    <= (others => '1');
    elsif (clk'event and clk = '1') then
      rate_reg <= rate_next;
      cur_reg  <= cur_next;
      rem_reg  <= rem_next;
      low_reg  <= low_next;
      cnt_reg  <= cnt_next;
      busy_reg <= busy_next;
      t_reg    <= t_next;
    end if;
  end process;

  d <= shift_left(resize(rate_reg, DW + 1), 32) - resize(rate_reg, DW + 1)
       + to_unsigned(FCLK_HZ - 1, DW + 1);

  shifted <= rem_reg(RW - 1 downto 0) & low_reg(31);
  diff    <= shifted - F_U;
  qbit    <= '1' when shifted >= F_U else '0';
  quot    <= low_reg(30 downto 0) & qbit;

  new_rate  <= '1' when busy_reg = '0' and rate_reg /= cur_reg else '0';
  start     <= '1' when new_rate = '1' and rate_reg <= FCLK_HZ else '0';
  sat       <= '1' when new_rate = '1' and rate_reg >  FCLK_HZ else '0';
  last_step <= '1' when busy_reg = '1' and cnt_reg = 31       else '0';

  rate_next <= unsigned(background_CPS);

  cur_next  <= rate_reg when busy_reg = '0' else cur_reg;

  rem_next  <= resize(d(DW - 1 downto 32), RW + 1) when start = '1'                      else
               diff                                when busy_reg = '1' and qbit = '1'    else
               shifted                             when busy_reg = '1'                   else
               rem_reg;

  low_next  <= d(31 downto 0) when start = '1'    else
               quot           when busy_reg = '1' else
               low_reg;

  cnt_next  <= 0           when start = '1'                         else
               cnt_reg + 1 when busy_reg = '1' and cnt_reg /= 31    else
               cnt_reg;

  busy_next <= '1' when start = '1'     else
               '0' when last_step = '1' else
               busy_reg;

  t_next    <= (others => '0') when sat = '1'       else
               not quot        when last_step = '1' else
               t_reg;

  T     <= std_logic_vector(t_reg);
  valid <= '1' when busy_reg = '0' and rate_reg = cur_reg and
                    unsigned(background_CPS) = rate_reg else '0';
end fpga;
