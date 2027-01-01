library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity tb_repeat is end;
architecture sim of tb_repeat is
  constant N: natural := 200_000;
  type mem is array (0 to N-1) of std_logic_vector(13 downto 0);
  signal clk: std_logic := '0'; signal rstn: std_logic := '0'; signal stop: boolean := false;
  signal sw: std_logic_vector(15 downto 0) := std_logic_vector(to_unsigned(50000,16));
  signal led: std_logic_vector(3 downto 0); signal dac: std_logic_vector(9 downto 0);
begin
  clk <= not clk after 5 ns when not stop;
  uut: entity work.twin_top port map (clk, rstn, '0', sw, led, dac);
  process
    alias ev is << signal uut.event: std_logic >>;
    alias tr is << signal uut.accepted: std_logic >>;
    alias lo is << signal uut.trig_lost: std_logic >>;
    alias po is << signal uut.pulse_out: std_logic_vector(11 downto 0) >>;
    variable m: mem; variable a: std_logic_vector(13 downto 0); variable bad, e, l, diffrun: natural := 0;
  begin
    for r in 0 to 2 loop
      if r = 2 then sw <= std_logic_vector(to_unsigned(40000,16)); end if;
      rstn <= '0'; wait for 100 ns + r * 1230 ns; wait until falling_edge(clk); rstn <= '1'; bad := 0; e := 0; l := 0;
      for i in 0 to N-1 loop
        wait until falling_edge(clk); a := ev & lo & po;
        if ev = '1' then e := e+1; end if; if lo = '1' then l := l+1; end if;
        if r = 0 then m(i) := a; elsif a /= m(i) then bad := bad+1; end if;
      end loop;
      report "tb_repeat: run " & integer'image(r) & " events " & integer'image(e) & " lost " & integer'image(l) & " clocks that differ from run 0: " & integer'image(bad);
      assert (r = 2) = (bad > 0) report "tb_repeat: wrong result" severity failure;
      wait for 34567 ns;
    end loop;
    stop <= true; wait;
  end process;
end;
