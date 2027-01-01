library ieee;
use ieee.std_logic_1164.all;

entity tb_one_pulser is
end tb_one_pulser;

architecture sim of tb_one_pulser is
  constant DB: positive := 8;
  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal pin, pout, btn, trg: std_logic := '0';
  type len_t is array (0 to 4) of natural;
  constant LENS: len_t := (1, 2, 3, 4, 6);
  constant BTN_PAT: string :=
    "0000" & "1011010" & "11111111111111111111" &
    "0100101" & "00000000000000000000" &
    "111" & "00000000000000000000" &
    "1111111111111111111111111" & "000000000000000000000";
  constant PRESSES: natural := 2;
begin
  u1: entity work.one_pulser
    port map (clk => clk, rst => rst, pulse_in => pin, pulse_out => pout);
  u2: entity work.manual_trigger
    generic map (DB_CLKS => DB)
    port map (clk => clk, rst => rst, btn => btn, trigger => trg);
  clk <= not clk after 5 ns;

  process
    variable n, high, errors: natural := 0;
    procedure tick(expected: std_logic) is
    begin
      wait until rising_edge(clk);
      wait for 1 ns;
      if pout = '1' then n := n + 1; end if;
      if pout /= expected then errors := errors + 1; end if;
    end procedure;
  begin
    wait for 12 ns;
    rst <= '0';
    for k in LENS'range loop
      n := 0;
      pin <= '1';
      for i in 1 to LENS(k) loop
        if i = 1 then tick('1'); else tick('0'); end if;
      end loop;
      pin <= '0';
      for i in 1 to 5 loop tick('0'); end loop;
      if n /= 1 then errors := errors + 1; end if;
    end loop;
    for i in BTN_PAT'range loop
      if BTN_PAT(i) = '1' then btn <= '1'; else btn <= '0'; end if;
      wait until rising_edge(clk);
      wait for 1 ns;
      if trg = '1' then high := high + 1; end if;
    end loop;
    if high /= PRESSES then errors := errors + 1; end if;
    report "tb_one_pulser: " & integer'image(LENS'length) & " pulse lengths, " &
           integer'image(PRESSES) & " presses with bounce, trigger high in " &
           integer'image(high) & " clocks, " & integer'image(errors) & " errors" severity note;
    assert errors = 0 report "tb_one_pulser failed" severity failure;
    std.env.finish;
  end process;
end sim;
