library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_addr_generator is
end tb_addr_generator;

architecture sim of tb_addr_generator is
  constant DEAD: positive := 256;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal trig, mt1, mt2, lost: std_logic := '0';
  signal a1, a2: std_logic_vector(7 downto 0);
  type t_arr is array (0 to 6) of natural;
  constant TRIG_AT: t_arr := (5, 100, 400, 656, 657, 1000, 1001);
begin
  u1: entity work.addr_generator_first
    port map (clk => clk, rst => rst, trigger => trig, addr => a1,
              max_tick => mt1);
  u2: entity work.addr_generator
    generic map (ADDR_BITS => 8)
    port map (clk => clk, rst => rst, trigger => trig, addr => a2,
              max_tick => mt2, trig_lost => lost);
  clk <= not clk after 5 ns;

  process
    variable hit, busy: boolean;
    variable start: integer := -1;
    variable accepted, lost_n, errors, addr: natural := 0;
    variable exp_tick, exp_lost: std_logic;
  begin
    wait for 12 ns;
    rst <= '0';
    for k in 0 to 1400 loop
      hit := false;
      for j in TRIG_AT'range loop
        if TRIG_AT(j) = k then hit := true; end if;
      end loop;
      if hit then trig <= '1'; else trig <= '0'; end if;
      wait for 1 ns;

      busy := start >= 0 and k - start <= DEAD;
      if start < 0 then addr := 0;
      elsif busy and k > start then addr := k - start - 1;
      else addr := 255;
      end if;
      exp_tick := '1' when addr = 255 else '0';
      exp_lost := '1' when hit and busy else '0';
      if to_integer(unsigned(a2)) /= addr or mt2 /= exp_tick or lost /= exp_lost then
        errors := errors + 1;
      end if;
      if accepted >= 2 and (a1 /= a2 or mt1 /= mt2) then errors := errors + 1; end if;
      if hit and busy then lost_n := lost_n + 1; end if;
      if hit and not busy then
        start := k;
        accepted := accepted + 1;
      end if;

      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    report "tb_addr_generator: " & integer'image(accepted) & " accepted and " &
           integer'image(lost_n) & " lost triggers, dead time " & integer'image(DEAD) &
           " clocks, " & integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_addr_generator failed" severity failure;
    std.env.finish;
  end process;
end sim;
