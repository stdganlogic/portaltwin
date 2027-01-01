library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rate_meter is
  generic (GATE_CLKS: positive := 1_000_000_000);
  port (clk, rst: in  std_logic;
        event:    in  std_logic;
        pulse:    in  std_logic;
        lost:     in  std_logic;
        step:     in  std_logic;
        sel:      out std_logic_vector(1 downto 0);
        digits:   out std_logic_vector(27 downto 0);
        flag:     out std_logic);
end rate_meter;

architecture fpga of rate_meter is
  signal gate_reg, gate_next: natural range 0 to GATE_CLKS - 1;
  signal ce_reg, ce_next, cp_reg, cp_next, cl_reg, cl_next: unsigned(31 downto 0);
  signal he_reg, he_next, hp_reg, hp_next, hl_reg, hl_next: unsigned(31 downto 0);
  signal sel_reg, sel_next: unsigned(1 downto 0);
  signal flag_reg, flag_next: std_logic;
  signal start_reg, start_next: std_logic;
  signal gate_end: std_logic;
  signal value: std_logic_vector(31 downto 0);
begin
  process (clk, rst) begin
    if (rst = '1') then
      gate_reg  <= 0;
      ce_reg    <= (others => '0');
      cp_reg    <= (others => '0');
      cl_reg    <= (others => '0');
      he_reg    <= (others => '0');
      hp_reg    <= (others => '0');
      hl_reg    <= (others => '0');
      sel_reg   <= (others => '0');
      flag_reg  <= '0';
      start_reg <= '0';
    elsif (clk'event and clk = '1') then
      gate_reg  <= gate_next;
      ce_reg    <= ce_next;
      cp_reg    <= cp_next;
      cl_reg    <= cl_next;
      he_reg    <= he_next;
      hp_reg    <= hp_next;
      hl_reg    <= hl_next;
      sel_reg   <= sel_next;
      flag_reg  <= flag_next;
      start_reg <= start_next;
    end if;
  end process;

  gate_end  <= '1' when gate_reg = GATE_CLKS - 1 else '0';
  gate_next <= 0 when gate_reg = GATE_CLKS - 1 else gate_reg + 1;

  ce_next <= (others => '0') when gate_end = '1' else
             ce_reg + 1      when event = '1'    else
             ce_reg;
  cp_next <= (others => '0') when gate_end = '1' else
             cp_reg + 1      when pulse = '1'    else
             cp_reg;
  cl_next <= (others => '0') when gate_end = '1' else
             cl_reg + 1      when lost = '1'     else
             cl_reg;

  he_next <= ce_reg + 1 when gate_end = '1' and event = '1' else
             ce_reg     when gate_end = '1'                 else
             he_reg;
  hp_next <= cp_reg + 1 when gate_end = '1' and pulse = '1' else
             cp_reg     when gate_end = '1'                 else
             hp_reg;
  hl_next <= cl_reg + 1 when gate_end = '1' and lost = '1'  else
             cl_reg     when gate_end = '1'                 else
             hl_reg;

  sel_next <= "00"        when step = '1' and sel_reg = "10" else
              sel_reg + 1 when step = '1'                    else
              sel_reg;

  flag_next  <= not flag_reg when gate_end = '1' else flag_reg;
  start_next <= gate_end or step;

  with sel_reg select
    value <= std_logic_vector(he_reg) when "00",
             std_logic_vector(hp_reg) when "01",
             std_logic_vector(hl_reg) when others;

  u_bcd: entity work.bin2bcd
    generic map (W => 32, DIGITS => 7)
    port map (clk => clk, rst => rst, start => start_reg, bin => value,
              bcd => digits, done => open);

  sel  <= std_logic_vector(sel_reg);
  flag <= flag_reg;
end fpga;
