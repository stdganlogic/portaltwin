library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_event_sources is
  generic (N: positive := 2_000_000);
end tb_event_sources;

architecture sim of tb_event_sources is
  constant RATE: positive := 100_000;
  constant FCLK: real := 100.0e6;
  constant DEAD_TIME: real := 2.56e-6;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal T: std_logic_vector(31 downto 0);
  signal ev, lost: std_logic_vector(0 to 1);
begin
  u_rate: entity work.radiation_control
    port map (clk => clk, rst => rst,
              background_CPS => std_logic_vector(to_unsigned(RATE, 32)),
              T => T, valid => open);
  u_first: entity work.presented_radiation_first
    port map (clk => clk, rst => rst, T => T, event => ev(0));
  u_new: entity work.presented_radiation
    port map (clk => clk, rst => rst, T => T, event => ev(1));
  g_addr: for i in 0 to 1 generate
    u_addr: entity work.addr_generator
      port map (clk => clk, rst => rst, trigger => ev(i), addr => open,
                max_tick => open, trig_lost => lost(i));
  end generate;
  clk <= not clk after 5 ns;

  process
    type cnt_t is array (0 to 1) of natural;
    type real_t is array (0 to 1) of real;
    variable events, groups, pulses: cnt_t := (0, 0);
    variable prev: std_logic_vector(0 to 1) := "00";
    variable size, part: real_t;
    variable expected, limit: real;
    variable errors: natural := 0;
    function show(x: real) return string is
      constant k: natural := integer(x * 100.0);
    begin
      return integer'image(k / 100) & "." & integer'image((k / 10) mod 10) &
             integer'image(k mod 10);
    end function;
  begin
    wait for 22 ns;
    rst <= '0';
    for k in 1 to 100 loop wait until rising_edge(clk); end loop;
    for k in 1 to N loop
      wait until rising_edge(clk);
      wait for 1 ns;
      for i in 0 to 1 loop
        if ev(i) = '1' then
          events(i) := events(i) + 1;
          if prev(i) = '0' then groups(i) := groups(i) + 1; end if;
          if lost(i) = '0' then pulses(i) := pulses(i) + 1; end if;
        end if;
      end loop;
      prev := ev;
    end loop;

    expected := real(RATE) * real(N) / FCLK;
    limit := 1.0 / (1.0 + real(RATE) * DEAD_TIME);
    for i in 0 to 1 loop
      size(i) := real(events(i)) / real(groups(i));
      part(i) := real(pulses(i)) / expected;
      report "tb_event_sources: " & integer'image(i + 1) &
             ". " & integer'image(events(i)) & " events (expected " &
             integer'image(integer(expected)) & "), mean group size " & show(size(i)) &
             ", pulses " & show(part(i)) & " of the rate (dead-time limit " &
             show(limit) & ")" severity note;
    end loop;
    if size(0) < 1.8 or size(0) > 2.2 or part(0) > 0.6 * limit + 0.02 then
      errors := errors + 1;
    end if;
    if size(1) > 1.02 or abs(part(1) - limit) > 0.05 then errors := errors + 1; end if;
    report "tb_event_sources: 1 = first version (LFSR), 2 = present version (xorshift128), " &
           integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_event_sources failed" severity failure;
    std.env.finish;
  end process;
end sim;
