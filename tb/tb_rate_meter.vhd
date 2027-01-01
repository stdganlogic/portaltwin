library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_rate_meter is
end tb_rate_meter;

architecture sim of tb_rate_meter is
  constant G: positive := 1000;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal ev, pu, lo, step: std_logic := '0';
  signal sel: std_logic_vector(1 downto 0);
  signal digits: std_logic_vector(27 downto 0);
  signal flag: std_logic;
begin
  uut: entity work.rate_meter
    generic map (GATE_CLKS => G)
    port map (clk => clk, rst => rst, event => ev, pulse => pu, lost => lo,
              step => step, sel => sel, digits => digits, flag => flag);
  clk <= not clk after 5 ns;

  process
    alias he is << signal .tb_rate_meter.uut.he_reg : unsigned(31 downto 0) >>;
    alias hp is << signal .tb_rate_meter.uut.hp_reg : unsigned(31 downto 0) >>;
    alias hl is << signal .tb_rate_meter.uut.hl_reg : unsigned(31 downto 0) >>;
    variable x: unsigned(31 downto 0) := x"1234ABCD";
    variable ce, cp, cl: natural := 0;
    variable ee, ep, el: natural := 0;
    variable s, fl: natural := 0;
    variable errors, gates, dchecks: natural := 0;
    variable n: natural := 0;
    variable shown: natural;
    procedure err(msg: string) is
    begin
      errors := errors + 1;
      report msg & " at clock " & integer'image(n) severity warning;
    end procedure;
    function dec(d: std_logic_vector(27 downto 0)) return natural is
      variable v: natural := 0;
    begin
      for i in 6 downto 0 loop
        v := v * 10 + to_integer(unsigned(d(4 * i + 3 downto 4 * i)));
      end loop;
      return v;
    end function;
  begin
    wait until rising_edge(clk);
    wait for 1 ns;
    rst <= '0';
    for k in 0 to 20 * G + 50 loop
      x := x xor shift_left(x, 13); x := x xor shift_right(x, 17); x := x xor shift_left(x, 5);
      ev <= x(0) and x(1);
      pu <= x(2) and x(3) and x(4);
      lo <= x(5) and x(6) and x(7) and x(8);
      step <= '0';
      if n mod G = 500 and (n / G) mod 3 /= 2 then step <= '1'; end if;
      wait for 0 ns;
      if ev = '1' then ce := ce + 1; end if;
      if pu = '1' then cp := cp + 1; end if;
      if lo = '1' then cl := cl + 1; end if;
      wait until rising_edge(clk);
      wait for 1 ns;
      if step = '1' then s := (s + 1) mod 3; end if;
      if n mod G = G - 1 then
        ee := ce; ep := cp; el := cl; ce := 0; cp := 0; cl := 0;
        fl := 1 - fl; gates := gates + 1;
        if to_integer(he) /= ee or to_integer(hp) /= ep or to_integer(hl) /= el then
          err("hold values");
        end if;
        if (flag = '1') /= (fl = 1) then err("flag"); end if;
      end if;
      if to_integer(unsigned(sel)) /= s then err("selection"); end if;
      n := n + 1;
      if n > G and (n mod G = 40 or n mod G = 540) then
        if s = 0 then shown := ee; elsif s = 1 then shown := ep; else shown := el; end if;
        if dec(digits) /= shown then err("digits"); end if;
        dchecks := dchecks + 1;
      end if;
    end loop;
    report "tb_rate_meter: " & integer'image(gates) & " gates, " &
           integer'image(dchecks) & " display checks, " &
           integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_rate_meter failed" severity failure;
    std.env.finish;
  end process;
end sim;
