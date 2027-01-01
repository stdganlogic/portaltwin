library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_rate_versions is
  generic (N: positive := 20_000);
end tb_rate_versions;

architecture sim of tb_rate_versions is
  constant F: natural := 100_000_000;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal r, t_first, t_new: std_logic_vector(31 downto 0) := (others => '0');
  signal valid: std_logic;
begin
  u_first: entity work.radiation_control_first
    port map (clk => clk, rst => rst, background_CPS => r, T => t_first);
  u_new: entity work.radiation_control
    port map (clk => clk, rst => rst, background_CPS => r, T => t_new,
              valid => valid);
  clk <= not clk after 5 ns;

  process
    variable v: std_logic_vector(31 downto 0) := x"2468ACE1";
    variable tests, in_range, errors, k: natural := 0;
    procedure check(rate: std_logic_vector(31 downto 0)) is
    begin
      r <= rate;
      k := 0;
      wait for 1 ns;
      while valid /= '1' and k < 200 loop
        wait until rising_edge(clk);
        wait for 1 ns;
        k := k + 1;
      end loop;
      tests := tests + 1;
      if unsigned(rate) <= F then in_range := in_range + 1; end if;
      if valid /= '1' or t_first /= t_new then errors := errors + 1; end if;
    end procedure;
  begin
    wait for 22 ns;
    rst <= '0';
    wait until rising_edge(clk);
    for i in 0 to 1000 loop
      check(std_logic_vector(to_unsigned(i, 32)));
      check(std_logic_vector(to_unsigned(F - 500 + i, 32)));
    end loop;
    for i in 1 to N loop
      if i mod 10 = 0 then
        check(v);
      else
        check("00000" & v(26 downto 0));
      end if;
      v := (v(31) xor v(21) xor v(1) xor v(0)) & v(31 downto 1);
    end loop;
    report "tb_rate_versions: first and present version, " & integer'image(tests) &
           " rates, " & integer'image(in_range) & " of them up to 100 MHz, " &
           integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_rate_versions failed" severity failure;
    std.env.finish;
  end process;
end sim;
