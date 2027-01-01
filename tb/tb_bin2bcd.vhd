library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_bin2bcd is
end tb_bin2bcd;

architecture sim of tb_bin2bcd is
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal start, done: std_logic := '0';
  signal bin: std_logic_vector(31 downto 0) := (others => '0');
  signal bcd: std_logic_vector(27 downto 0);
begin
  uut: entity work.bin2bcd
    generic map (W => 32, DIGITS => 7)
    port map (clk => clk, rst => rst, start => start, bin => bin, bcd => bcd, done => done);
  clk <= not clk after 5 ns;

  process
    variable errors, tests: natural := 0;
    variable x: unsigned(31 downto 0) := x"2545F491";
    procedure check(v: unsigned(31 downto 0)) is
      variable q: unsigned(31 downto 0);
      variable d: unsigned(31 downto 0);
    begin
      bin <= std_logic_vector(v);
      start <= '1';
      wait until rising_edge(clk);
      start <= '0';
      wait until rising_edge(clk) and done = '1';
      wait for 1 ns;
      q := v;
      for i in 0 to 6 loop
        d := q mod 10;
        if unsigned(bcd(4 * i + 3 downto 4 * i)) /= d(3 downto 0) then
          errors := errors + 1;
          report "value " & integer'image(to_integer(v(30 downto 0))) & " digit " &
                 integer'image(i) severity warning;
        end if;
        q := q / 10;
      end loop;
      tests := tests + 1;
    end procedure;
  begin
    wait for 22 ns;
    wait until rising_edge(clk);
    rst <= '0';
    for v in 0 to 19999 loop
      check(to_unsigned(v, 32));
    end loop;
    for k in 1 to 20000 loop
      x := x xor shift_left(x, 13);
      x := x xor shift_right(x, 17);
      x := x xor shift_left(x, 5);
      check(x);
    end loop;
    check(x"FFFFFFFF");
    check(to_unsigned(9_999_999, 32));
    check(to_unsigned(10_000_000, 32));
    check(to_unsigned(655_350, 32));
    bin <= std_logic_vector(to_unsigned(1234567, 32));
    start <= '1'; wait until rising_edge(clk); start <= '0';
    for i in 1 to 10 loop wait until rising_edge(clk); end loop;
    check(to_unsigned(7654321, 32));
    report "tb_bin2bcd: " & integer'image(tests) & " conversions, " &
           integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_bin2bcd failed" severity failure;
    std.env.finish;
  end process;
end sim;
