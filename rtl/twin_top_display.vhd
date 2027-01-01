library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity twin_top_display is
  generic (FCLK_HZ:      positive := 100_000_000;
           BASELINE:     natural  := 800;
           K1:           positive := 7;
           K2:           natural  := 9;
           S2:           integer range -1 to 1 := 1;
           DB_CLKS:      positive := 2_000_000;
           STRETCH_CLKS: positive := 10_000_000;
           DAC_BITS:     positive := 10;
           GATE_CLKS:    positive := 1_000_000_000);
  port (CLK100MHZ:  in  std_logic;
        CPU_RESETN: in  std_logic;
        BTNC:       in  std_logic;
        BTNU:       in  std_logic;
        SW:         in  std_logic_vector(15 downto 0);
        LED:        out std_logic_vector(3 downto 0);
        DAC:        out std_logic_vector(DAC_BITS - 1 downto 0);
        AN:         out std_logic_vector(7 downto 0);
        SEG:        out std_logic_vector(6 downto 0);
        DP:         out std_logic);
end twin_top_display;

architecture fpga of twin_top_display is
  signal clk, rst: std_logic;
  signal rst1_reg, rst2_reg: std_logic;
  signal sw1_reg, sw2_reg: std_logic_vector(15 downto 0);
  signal rate: std_logic_vector(31 downto 0);
  signal T: std_logic_vector(31 downto 0);
  signal valid, event, man_trig, trig, trig_lost, accepted: std_logic;
  signal pulse_out: std_logic_vector(11 downto 0);
  signal dac_reg, dac_next: std_logic_vector(DAC_BITS - 1 downto 0);
  signal event_cnt_reg, event_cnt_next: unsigned(31 downto 0);
  signal pulse_cnt_reg, pulse_cnt_next: unsigned(31 downto 0);
  signal lost_cnt_reg, lost_cnt_next: unsigned(31 downto 0);
  signal led_ev_reg, led_ev_next: natural range 0 to STRETCH_CLKS;
  signal led_pu_reg, led_pu_next: natural range 0 to STRETCH_CLKS;
  signal led_lo_reg, led_lo_next: natural range 0 to STRETCH_CLKS;
  signal step, flag: std_logic;
  signal sel: std_logic_vector(1 downto 0);
  signal digits: std_logic_vector(27 downto 0);
begin
  clk <= CLK100MHZ;

  process (clk, CPU_RESETN) begin
    if (CPU_RESETN = '0') then
      rst1_reg <= '1';
      rst2_reg <= '1';
    elsif (clk'event and clk = '1') then
      rst1_reg <= '0';
      rst2_reg <= rst1_reg;
    end if;
  end process;
  rst <= rst2_reg;

  process (clk, rst) begin
    if (rst = '1') then
      sw1_reg       <= (others => '0');
      sw2_reg       <= (others => '0');
      event_cnt_reg <= (others => '0');
      pulse_cnt_reg <= (others => '0');
      lost_cnt_reg  <= (others => '0');
      led_ev_reg    <= 0;
      led_pu_reg    <= 0;
      led_lo_reg    <= 0;
      dac_reg       <= (others => '0');
    elsif (clk'event and clk = '1') then
      sw1_reg       <= SW;
      sw2_reg       <= sw1_reg;
      event_cnt_reg <= event_cnt_next;
      pulse_cnt_reg <= pulse_cnt_next;
      lost_cnt_reg  <= lost_cnt_next;
      led_ev_reg    <= led_ev_next;
      led_pu_reg    <= led_pu_next;
      led_lo_reg    <= led_lo_next;
      dac_reg       <= dac_next;
    end if;
  end process;

  rate <= x"0000" & sw2_reg;

  u_rate: entity work.radiation_control
    generic map (FCLK_HZ => FCLK_HZ)
    port map (clk => clk, rst => rst, background_CPS => rate, T => T,
              valid => valid);

  u_event: entity work.presented_radiation
    port map (clk => clk, rst => rst, T => T, event => event);

  u_man: entity work.manual_trigger
    generic map (DB_CLKS => DB_CLKS)
    port map (clk => clk, rst => rst, btn => BTNC, trigger => man_trig);

  trig <= event or man_trig;

  u_pulse: entity work.pulse_generator
    generic map (BASELINE => BASELINE, K1 => K1, K2 => K2, S2 => S2)
    port map (clk => clk, rst => rst, trigger => trig, pulse_out => pulse_out,
              trig_lost => trig_lost);

  accepted <= trig and not trig_lost;

  event_cnt_next <= event_cnt_reg + 1 when event = '1'     else event_cnt_reg;
  pulse_cnt_next <= pulse_cnt_reg + 1 when accepted = '1'  else pulse_cnt_reg;
  lost_cnt_next  <= lost_cnt_reg + 1  when trig_lost = '1' else lost_cnt_reg;

  led_ev_next <= STRETCH_CLKS   when event = '1'     else
                 led_ev_reg - 1 when led_ev_reg > 0  else
                 0;
  led_pu_next <= STRETCH_CLKS   when accepted = '1'  else
                 led_pu_reg - 1 when led_pu_reg > 0  else
                 0;
  led_lo_next <= STRETCH_CLKS   when trig_lost = '1' else
                 led_lo_reg - 1 when led_lo_reg > 0  else
                 0;

  LED(0) <= valid;
  LED(1) <= '1' when led_ev_reg > 0 else '0';
  LED(2) <= '1' when led_pu_reg > 0 else '0';
  LED(3) <= '1' when led_lo_reg > 0 else '0';

  dac_next <= pulse_out(11 downto 12 - DAC_BITS);
  DAC      <= dac_reg;

  u_sel: entity work.manual_trigger
    generic map (DB_CLKS => DB_CLKS)
    port map (clk => clk, rst => rst, btn => BTNU, trigger => step);

  u_meter: entity work.rate_meter
    generic map (GATE_CLKS => GATE_CLKS)
    port map (clk => clk, rst => rst, event => event, pulse => accepted,
              lost => trig_lost, step => step, sel => sel, digits => digits,
              flag => flag);

  u_display: entity work.display_driver
    port map (clk => clk, rst => rst, digits => digits, sel => sel,
              flag => flag, an => AN, seg => SEG, dp => DP);
end fpga;
