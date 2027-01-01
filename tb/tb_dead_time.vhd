library ieee;
use ieee.std_logic_1164.all;
use ieee.math_real.all;

entity tb_dead_time is
  generic (N: positive := 2_000_000);
end tb_dead_time;

architecture sim of tb_dead_time is
  constant DEAD: positive := 256;
  constant P: real := 0.1;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal trig, lost: std_logic := '0';
begin
  uut: entity work.addr_generator
    port map (clk => clk, rst => rst, trigger => trig, addr => open,
              max_tick => open, trig_lost => lost);
  clk <= not clk after 5 ns;

  process
    variable s1, s2: positive := 1;
    variable u, spacing, expected, sigma: real;
    variable triggers, pulses, errors: natural := 0;
    variable last: integer := -N;
    variable distance: positive := N;
  begin
    wait for 22 ns;
    rst <= '0';
    for k in 1 to N loop
      wait until rising_edge(clk);
      wait for 1 ns;
      uniform(s1, s2, u);
      if u < P then trig <= '1'; else trig <= '0'; end if;
      wait for 1 ns;
      if trig = '1' then
        triggers := triggers + 1;
        if lost = '0' then
          pulses := pulses + 1;
          if k - last < distance then distance := k - last; end if;
          last := k;
        end if;
      end if;
    end loop;

    spacing := real(DEAD) + 1.0 / P;
    expected := real(N) / spacing;
    sigma := sqrt(real(N) * (1.0 - P) / P ** 2 / spacing ** 3);
    if abs(real(pulses) - expected) > 4.0 * sigma then errors := errors + 1; end if;
    if distance /= DEAD + 1 then errors := errors + 1; end if;
    report "tb_dead_time: " & integer'image(triggers) & " random triggers, " &
           integer'image(pulses) & " pulses (expected " & integer'image(integer(expected)) &
           " for a dead time of " & integer'image(DEAD) & " clocks), smallest distance " &
           integer'image(distance) & " clocks, " & integer'image(errors) & " errors"
           severity note;
    assert errors = 0 report "tb_dead_time failed" severity failure;
    std.env.finish;
  end process;
end sim;
