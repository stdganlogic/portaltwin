library ieee;
use ieee.std_logic_1164.all;

entity pulse_generator is
  generic (BASELINE: natural := 800;
           K1: positive := 7;
           K2: natural  := 9;
           S2: integer range -1 to 1 := 1);
  port (clk:       in  std_logic;
        rst:       in  std_logic;
        trigger:   in  std_logic;
        pulse_out: out std_logic_vector(11 downto 0);
        trig_lost: out std_logic);
end pulse_generator;

architecture fpga of pulse_generator is
  signal addr: std_logic_vector(7 downto 0);
  signal max_tick: std_logic;
  signal rom_out, iir_out: std_logic_vector(11 downto 0);
  signal d1_reg, d2_reg: std_logic;
  signal run: std_logic;
begin
  u_addr: entity work.addr_generator
    generic map (ADDR_BITS => 8)
    port map (clk => clk, rst => rst, trigger => trigger, addr => addr,
              max_tick => max_tick, trig_lost => trig_lost);

  u_rom: entity work.pulse_shape_ROM
    port map (clk => clk, addr => addr, dout => rom_out);

  u_iir: entity work.iir_pulse_gen
    generic map (BASELINE => BASELINE, F => 12, K1 => K1, K2 => K2, S2 => S2)
    port map (clk => clk, rst => rst, trigger => run,
              init_value => rom_out, pulse_out => iir_out);

  process (clk, rst) begin
    if (rst = '1') then
      d1_reg <= '0';
      d2_reg <= '0';
    elsif (clk'event and clk = '1') then
      d1_reg <= max_tick;
      d2_reg <= d1_reg;
    end if;
  end process;

  run <= d1_reg and d2_reg;

  pulse_out <= rom_out when run = '0' else iir_out;
end fpga;
