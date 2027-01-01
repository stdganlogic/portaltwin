library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity tb_twin_top is
  generic (RATE: natural := 50000; N: natural := 1000000);
end tb_twin_top;

architecture sim of tb_twin_top is
  constant DEAD: positive := 256;
  constant FCLK: real := 100.0e6;
  signal clk: std_logic := '0';
  signal resetn: std_logic := '0';
  signal btn: std_logic := '0';
  signal sw: std_logic_vector(15 downto 0) := (others => '0');
  signal led: std_logic_vector(3 downto 0);
  signal dac: std_logic_vector(9 downto 0);
  constant BTN_PAT: string := "1011010" & "111111111111111111111111111111" & "0100101";
begin
  uut: entity work.twin_top
    generic map (DB_CLKS => 8, STRETCH_CLKS => 100, DAC_BITS => 10)
    port map (CLK100MHZ => clk, CPU_RESETN => resetn, BTNC => btn, SW => sw,
              LED => led, DAC => dac);
  clk <= not clk after 5 ns;

  process
    alias ev    is << signal .tb_twin_top.uut.event     : std_logic >>;
    alias acc   is << signal .tb_twin_top.uut.accepted  : std_logic >>;
    alias lost  is << signal .tb_twin_top.uut.trig_lost : std_logic >>;
    alias valid is << signal .tb_twin_top.uut.valid     : std_logic >>;
    alias pout  is << signal .tb_twin_top.uut.pulse_out : std_logic_vector(11 downto 0) >>;
    alias ecnt  is << signal .tb_twin_top.uut.event_cnt_reg : unsigned(31 downto 0) >>;
    alias pcnt  is << signal .tb_twin_top.uut.pulse_cnt_reg : unsigned(31 downto 0) >>;
    alias lcnt  is << signal .tb_twin_top.uut.lost_cnt_reg  : unsigned(31 downto 0) >>;
    alias rst_i is << signal .tb_twin_top.uut.rst : std_logic >>;
    alias thr   is << signal .tb_twin_top.uut.T : std_logic_vector(31 downto 0) >>;
    variable x: unsigned(31 downto 0) := to_unsigned(123456789, 32);
    variable y: unsigned(31 downto 0) := to_unsigned(362436069, 32);
    variable z: unsigned(31 downto 0) := to_unsigned(521288629, 32);
    variable w: unsigned(31 downto 0) := to_unsigned(88675123, 32);
    variable s, prev_thr: unsigned(31 downto 0);
    variable exp_ev: std_logic;
    variable prev: std_logic_vector(9 downto 0) := (others => '0');
    variable prev_rst: std_logic := '1';
    variable k, ne, np, nl, errors: natural := 0;
    variable last: integer := -DEAD - 1;
    variable mean: real;

    procedure err(msg: string) is
    begin
      errors := errors + 1;
      if errors < 20 then report msg & " at clock " & integer'image(k) severity warning; end if;
    end procedure;

    procedure tick is
    begin
      wait until rising_edge(clk);
      wait for 1 ns;
      k := k + 1;
      if prev_rst = '0' and dac /= prev then err("output register"); end if;
      if rst_i = '0' and (to_integer(ecnt) /= ne or to_integer(pcnt) /= np or
                          to_integer(lcnt) /= nl) then
        err("counters");
      end if;
      if prev_rst = '0' then
        exp_ev := '1' when w > prev_thr else '0';
        if ev /= exp_ev then err("event differs from the model"); end if;
        s := x xor shift_left(x, 11);
        x := y; y := z; z := w;
        w := w xor shift_right(w, 19) xor s xor shift_right(s, 8);
      end if;
      prev_thr := unsigned(thr);
      prev := pout(11 downto 2);
      prev_rst := rst_i;
      if acc = '1' and k - last <= DEAD then err("pulse in the dead time"); end if;
      if lost = '1' and k - last > DEAD then err("event lost outside the dead time"); end if;
      if acc = '1' then last := k; end if;
      if ev = '1'   then ne := ne + 1; end if;
      if acc = '1'  then np := np + 1; end if;
      if lost = '1' then nl := nl + 1; end if;
    end procedure;
  begin
    wait for 22 ns;
    resetn <= '1';
    for i in 1 to 20 loop tick; end loop;
    for i in BTN_PAT'range loop
      if BTN_PAT(i) = '1' then btn <= '1'; else btn <= '0'; end if;
      tick;
    end loop;
    btn <= '0';
    for i in 1 to 1500 loop tick; end loop;
    if ne /= 0 or np /= 1 or nl /= 0 then err("one press must give one pulse"); end if;

    sw <= std_logic_vector(to_unsigned(RATE, 16));
    while valid = '1' loop tick; end loop;
    while valid /= '1' loop tick; end loop;
    for i in 1 to N loop tick; end loop;
    mean := real(RATE) * real(N) / FCLK;
    if abs(real(ne) - mean) > 5.0 * sqrt(mean) then err("number of events"); end if;

    report "tb_twin_top: " & integer'image(ne) & " events (expected " &
           integer'image(integer(mean)) & "), " & integer'image(np - 1) &
           " pulses and " & integer'image(nl) & " lost, 1 pulse from the button, model compared in every clock, " &
           integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_twin_top failed" severity failure;
    std.env.finish;
  end process;
end sim;
