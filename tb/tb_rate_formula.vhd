library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_rate_formula is
  generic (FCLK: positive := 125_000_000);
end tb_rate_formula;

architecture sim of tb_rate_formula is
  constant M: unsigned(31 downto 0) := x"FFFFFFFF";
  constant LATENCY: natural := 34;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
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
    variable v: std_logic_vector(31 downto 0) := x"2468ACE1";
    variable tests, errors, n: natural := 0;
    procedure check is
    begin
      n := 0;
      wait for 1 ns;
      while valid /= '1' and n < 200 loop
        wait until rising_edge(clk);
        wait for 1 ns;
        n := n + 1;
      end loop;
      tests := tests + 1;
      if valid /= '1' or unsigned(t) /= threshold(unsigned(r)) then
        errors := errors + 1;
      end if;
    end procedure;
  begin
    wait for 22 ns;
    rst <= '0';
    wait until rising_edge(clk);
    r <= std_logic_vector(to_unsigned(3000, 32));
    check;
    if n /= LATENCY then errors := errors + 1; end if;

    r <= std_logic_vector(to_unsigned(12345, 32));
    for i in 1 to 10 loop wait until rising_edge(clk); end loop;
    wait for 1 ns;
    r <= std_logic_vector(to_unsigned(777777, 32));
    check;

    for i in 1 to 300 loop
      if i mod 10 = 0 then
        r <= v;
      else
        r <= "00000" & v(26 downto 0);
      end if;
      check;
      v := (v(31) xor v(21) xor v(1) xor v(0)) & v(31 downto 1);
    end loop;
    report "tb_rate_formula: clock " & integer'image(FCLK / 1_000_000) & " MHz, " &
           integer'image(tests) & " values, " & integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_rate_formula failed" severity failure;
    std.env.finish;
  end process;
end sim;
