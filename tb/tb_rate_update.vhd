library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_rate_update is
end tb_rate_update;

architecture sim of tb_rate_update is
  constant FCLK: positive := 100_000_000;
  constant M: unsigned(31 downto 0) := x"FFFFFFFF";
  constant LATENCY: natural := 34;
  constant MAX_LATENCY: natural := 66;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal done: boolean := false;
  signal r, t: std_logic_vector(31 downto 0) := (others => '0');
  signal valid: std_logic;

  function threshold(rate: unsigned(31 downto 0)) return unsigned is
    variable q: unsigned(63 downto 0);
  begin
    if rate >= FCLK then return x"00000000"; end if;
    q := (rate * M + to_unsigned(FCLK - 1, 64)) / to_unsigned(FCLK, 64);
    return M - q(31 downto 0);
  end function;
begin
  uut: entity work.radiation_control
    generic map (FCLK_HZ => FCLK)
    port map (clk => clk, rst => rst, background_CPS => r, T => t,
              valid => valid);
  clk <= not clk after 5 ns;

  process
    procedure hold(rate: unsigned(31 downto 0); clocks: positive) is
    begin
      r <= std_logic_vector(rate);
      for i in 1 to clocks loop wait until rising_edge(clk); end loop;
      wait for 1 ns;
    end procedure;
    procedure hold(rate: natural; clocks: positive) is
    begin
      hold(to_unsigned(rate, 32), clocks);
    end procedure;
  begin
    wait until rising_edge(clk);
    wait for 1 ns;
    rst <= '0';
    hold(0, 100);
    hold(1000, 100);
    hold(0, 100);
    for d in 1 to 70 loop
      hold(1000, 100);
      hold(2000, d);
      hold(3000 + d, 100);
    end loop;
    for i in 1 to 2000 loop hold(400 + 7 * i, 1); end loop;
    hold(14400, 100);
    for i in 1 to 300 loop hold(65535 - 200 * i, 1 + (i * 37) mod 50); end loop;
    hold(5000, 100);
    hold(99_999_999, 100);
    hold(100_000_000, 100);
    hold(100_000_001, 100);
    hold(M, 100);
    hold(0, 100);
    for d in 1 to 40 loop
      hold(1000, 100);
      hold(2000, d);
      hold(200_000_000, 60);
      hold(2000, d);
      hold(0, 100);
    end loop;
    done <= true;
    wait;
  end process;

  process
    type history_t is array (0 to 127) of unsigned(31 downto 0);
    variable history: history_t := (others => M);
    variable wanted, prev_t: unsigned(31 downto 0) := M;
    variable prev_r: std_logic_vector(31 downto 0) := (others => '0');
    variable k, start, quiet, changes, longest, errors: natural := 0;
    variable idle, waiting, found: boolean := false;
  begin
    wait until falling_edge(clk);
    if done then
      report "tb_rate_update: " & integer'image(changes) &
             " changes of the rate, new threshold after " & integer'image(LATENCY) &
             " clocks, after at most " & integer'image(longest) &
             " if the rate changes during a division, " & integer'image(errors) &
             " errors" severity note;
      assert errors = 0 and changes > 2000 and longest = MAX_LATENCY
        report "tb_rate_update failed" severity failure;
      std.env.finish;
    elsif rst = '0' then
      if r /= prev_r then
        changes := changes + 1;
        wanted := threshold(unsigned(r));
        start := k;
        idle := quiet >= 5 and unsigned(r) /= 0 and unsigned(r) <= FCLK;
        waiting := true;
      end if;
      if unsigned(t) /= prev_t then
        found := false;
        for i in 1 to 70 loop
          if k >= i and history((k - i) mod 128) = unsigned(t) then found := true; end if;
        end loop;
        if not found then errors := errors + 1; end if;
      end if;
      if valid = '1' and unsigned(t) /= wanted then errors := errors + 1; end if;
      if waiting and valid = '1' then
        waiting := false;
        if idle and k - start /= LATENCY then errors := errors + 1; end if;
        if k - start > longest then longest := k - start; end if;
      end if;
      if valid = '1' then quiet := quiet + 1; else quiet := 0; end if;
      history(k mod 128) := wanted;
      prev_r := r;
      prev_t := unsigned(t);
      k := k + 1;
    end if;
  end process;
end sim;
