library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_twin_top_display is
  generic (RATE:    natural := 50000;
           N:       natural := 2_150_000;
           PRESSES: natural range 0 to 2 := 0);
end tb_twin_top_display;

architecture sim of tb_twin_top_display is
  constant GATE: positive := 200_000;
  signal clk: std_logic := '0';
  signal resetn: std_logic := '0';
  signal btnc, btnu: std_logic := '0';
  signal sw: std_logic_vector(15 downto 0) := (others => '0');
  signal led: std_logic_vector(3 downto 0);
  signal dac: std_logic_vector(9 downto 0);
  signal an: std_logic_vector(7 downto 0);
  signal seg: std_logic_vector(6 downto 0);
  signal dp: std_logic;

  type seg_table is array (0 to 9) of std_logic_vector(6 downto 0);
  constant SEGS: seg_table := ("1000000", "1111001", "0100100", "0110000", "0011001",
                               "0010010", "0000010", "1111000", "0000000", "0010000");
  type let_table is array (0 to 2) of std_logic_vector(6 downto 0);
  constant LETTERS: let_table := ("0000110", "0001100", "1000111");
begin
  uut: entity work.twin_top_display
    generic map (DB_CLKS => 8, STRETCH_CLKS => 100, DAC_BITS => 10, GATE_CLKS => GATE)
    port map (CLK100MHZ => clk, CPU_RESETN => resetn, BTNC => btnc, BTNU => btnu,
              SW => sw, LED => led, DAC => dac, AN => an, SEG => seg, DP => dp);
  clk <= not clk after 5 ns;

  process
    alias ev     is << signal .tb_twin_top_display.uut.event     : std_logic >>;
    alias acc    is << signal .tb_twin_top_display.uut.accepted  : std_logic >>;
    alias lost   is << signal .tb_twin_top_display.uut.trig_lost : std_logic >>;
    alias valid  is << signal .tb_twin_top_display.uut.valid     : std_logic >>;
    alias gend   is << signal .tb_twin_top_display.uut.u_meter.gate_end : std_logic >>;
    alias he     is << signal .tb_twin_top_display.uut.u_meter.he_reg : unsigned(31 downto 0) >>;
    alias hp     is << signal .tb_twin_top_display.uut.u_meter.hp_reg : unsigned(31 downto 0) >>;
    alias hl     is << signal .tb_twin_top_display.uut.u_meter.hl_reg : unsigned(31 downto 0) >>;
    alias digits is << signal .tb_twin_top_display.uut.digits : std_logic_vector(27 downto 0) >>;
    alias flag   is << signal .tb_twin_top_display.uut.flag   : std_logic >>;
    variable ce, cp, cl, ee, ep, el: natural := 0;
    variable s: natural := 0;
    variable pressed: natural := 0;
    variable errors, gates, segchecks, letters_seen, after_gate: natural := 0;
    variable seen: std_logic_vector(0 to 2) := "000";
    variable act, cnt0: natural;
    variable k: natural := 0;
    variable was_end: boolean := false;
    variable btn_count: integer := -1;
    procedure err(msg: string) is
    begin
      errors := errors + 1;
      if errors < 20 then report msg & " at clock " & integer'image(k) severity warning; end if;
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
    wait for 22 ns;
    resetn <= '1';
    sw <= std_logic_vector(to_unsigned(RATE, 16));
    for i in 1 to N loop
      wait until rising_edge(clk);
      wait for 1 ns;
      k := k + 1;
      if was_end then
        ee := ce; ep := cp; el := cl; ce := 0; cp := 0; cl := 0;
        gates := gates + 1;
        if to_integer(he) /= ee or to_integer(hp) /= ep or to_integer(hl) /= el then
          err("hold values");
        end if;
        after_gate := 0;
      end if;
      after_gate := after_gate + 1;
      if after_gate = 40 and gates > 0 then
        if (s = 0 and dec(digits) /= ee) or (s = 1 and dec(digits) /= ep) or
           (s = 2 and dec(digits) /= el) then
          err("digits");
        end if;
      end if;
      if ev = '1' then ce := ce + 1; end if;
      if acc = '1' then cp := cp + 1; end if;
      if lost = '1' then cl := cl + 1; end if;
      was_end := gend = '1';
      cnt0 := 0; act := 0;
      for j in 0 to 7 loop
        if an(j) = '0' then cnt0 := cnt0 + 1; act := j; end if;
      end loop;
      if cnt0 /= 1 then
        err("anodes");
      elsif act = 7 then
        if seg /= LETTERS(s) then err("letter"); end if;
        seen(s) := '1';
        if dp /= (not flag) then err("decimal point"); end if;
      else
        if seg /= SEGS(to_integer(unsigned(digits(4 * act + 3 downto 4 * act)))) then
          err("segments");
        end if;
        if dp /= '1' then err("decimal point off"); end if;
      end if;
      segchecks := segchecks + 1;
      if (k = 1000 and PRESSES >= 1) or (k = 2000 and PRESSES = 2) then btn_count := 30; end if;
      if btn_count > 0 then
        btnu <= '1'; btn_count := btn_count - 1;
      elsif btn_count = 0 then
        btnu <= '0'; btn_count := -1; pressed := pressed + 1;
      end if;
      if btn_count = -1 and pressed > 0 and (k = 1100 or (k = 2100 and PRESSES = 2)) then
        s := (s + 1) mod 3;
      end if;
    end loop;
    if seen(PRESSES) /= '1' or pressed /= PRESSES then err("letter not seen"); end if;
    report "tb_twin_top_display: " & integer'image(gates) & " gates, last E/P/L = " &
           integer'image(ee) & "/" & integer'image(ep) & "/" & integer'image(el) &
           ", letters seen " & std_logic'image(seen(0)) & std_logic'image(seen(1)) &
           std_logic'image(seen(2)) & ", " & integer'image(segchecks) &
           " display checks, " & integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_twin_top_display failed" severity failure;
    std.env.finish;
  end process;
end sim;
