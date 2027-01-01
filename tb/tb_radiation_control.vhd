library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_radiation_control is
end tb_radiation_control;

architecture test of tb_radiation_control is

    constant CLK_PERIOD : time := 10 ns;

    constant MAX_CPS : unsigned(31 downto 0) :=
        to_unsigned(100000000, 32);

    constant MAX_LFSR : unsigned(31 downto 0) :=
        x"FFFFFFFF";

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal background_CPS : std_logic_vector(31 downto 0)
        := (others => '0');

    signal T : std_logic_vector(31 downto 0);
    signal valid : std_logic;

    function to_hex(v : std_logic_vector) return string is

        variable result : string(1 to v'length / 4);
        variable p      : integer := 1;

    begin

        for i in v'left downto v'right loop

            if ((v'left - i) mod 4) = 0 then

                case v(i downto i-3) is

                    when "0000" => result(p) := '0';
                    when "0001" => result(p) := '1';
                    when "0010" => result(p) := '2';
                    when "0011" => result(p) := '3';
                    when "0100" => result(p) := '4';
                    when "0101" => result(p) := '5';
                    when "0110" => result(p) := '6';
                    when "0111" => result(p) := '7';
                    when "1000" => result(p) := '8';
                    when "1001" => result(p) := '9';
                    when "1010" => result(p) := 'A';
                    when "1011" => result(p) := 'B';
                    when "1100" => result(p) := 'C';
                    when "1101" => result(p) := 'D';
                    when "1110" => result(p) := 'E';
                    when "1111" => result(p) := 'F';

                    when others => result(p) := 'X';

                end case;

                p := p + 1;

            end if;

        end loop;

        return result;

    end function;

    function expected_T(
        rate : std_logic_vector(31 downto 0)
    ) return std_logic_vector is

        variable rate_u   : unsigned(31 downto 0);
        variable product  : unsigned(63 downto 0);
        variable numerator: unsigned(63 downto 0);
        variable count_u  : unsigned(63 downto 0);
        variable result_u : unsigned(31 downto 0);

    begin

        rate_u := unsigned(rate);

        if rate_u > MAX_CPS then

            result_u := (others => '0');

        else

            product :=
                MAX_LFSR * rate_u;

            numerator :=
                product + to_unsigned(99999999, 64);

            count_u :=
                numerator / to_unsigned(100000000, 64);

            result_u :=
                MAX_LFSR - resize(count_u, 32);

        end if;

        return std_logic_vector(result_u);

    end function;

begin

    clk <= not clk after CLK_PERIOD / 2;

    DUT : entity work.radiation_control(fpga)

        port map (
            clk            => clk,
            rst            => rst,
            background_CPS => background_CPS,
            T              => T,
            valid          => valid
        );

    stimulus : process

        variable test_count : integer := 0;
        variable err_count  : integer := 0;
        variable expected   : std_logic_vector(31 downto 0);
        variable random_v   : std_logic_vector(31 downto 0);

        procedure check_rate(
            rate : std_logic_vector(31 downto 0)
        ) is

        begin

            background_CPS <= rate;

            wait for 1 ns;
            while valid /= '1' loop
                wait until rising_edge(clk);
                wait for 1 ns;
            end loop;

            expected := expected_T(rate);

            assert T = expected

                report
                    "FAIL: background_CPS=0x" &
                    to_hex(rate) &
                    ", expected T=0x" &
                    to_hex(expected) &
                    ", actual T=0x" &
                    to_hex(T)

                severity error;

            if T /= expected then
                err_count := err_count + 1;
            end if;
            test_count := test_count + 1;

        end procedure;

    begin

        rst <= '1';
        wait for 20 ns;
        rst <= '0';
        wait for 1 ns;

        report "TEST GROUP 1: Representative background rates";

        check_rate(x"00000000");
        check_rate(x"00000001");
        check_rate(x"00000002");
        check_rate(x"0000000A");
        check_rate(x"00000064");
        check_rate(x"0000014A");
        check_rate(x"000005F6");
        check_rate(x"00005F5E");
        check_rate(x"0005F5E1");
        check_rate(x"000F4240");
        check_rate(x"00989680");
        check_rate(x"02FAF080");
        check_rate(x"05F5E100");

        report "TEST GROUP 2: Lower boundary";

        check_rate(x"00000000");
        check_rate(x"00000001");
        check_rate(x"00000002");
        check_rate(x"00000003");
        check_rate(x"00000004");

        report "TEST GROUP 3: Upper valid-rate boundary";

        check_rate(x"05F5E0F6");
        check_rate(x"05F5E0F7");
        check_rate(x"05F5E0F8");
        check_rate(x"05F5E0F9");
        check_rate(x"05F5E0FA");
        check_rate(x"05F5E0FB");
        check_rate(x"05F5E0FC");
        check_rate(x"05F5E0FD");
        check_rate(x"05F5E0FE");
        check_rate(x"05F5E0FF");
        check_rate(x"05F5E100");

        report "TEST GROUP 4: Out-of-range rates";

        check_rate(x"05F5E101");
        check_rate(x"05F5E102");
        check_rate(x"08000000");
        check_rate(x"40000000");
        check_rate(x"7FFFFFFF");
        check_rate(x"80000000");
        check_rate(x"FFFFFFFF");

        report "TEST GROUP 5: Local rate sweeps";

        for i in 320 to 340 loop
            check_rate(std_logic_vector(to_unsigned(i, 32)));
        end loop;

        for i in 1516 to 1536 loop
            check_rate(std_logic_vector(to_unsigned(i, 32)));
        end loop;

        for i in 24404 to 24424 loop
            check_rate(std_logic_vector(to_unsigned(i, 32)));
        end loop;

        for i in 390615 to 390635 loop
            check_rate(std_logic_vector(to_unsigned(i, 32)));
        end loop;

        for i in 99999990 to 100000010 loop
            check_rate(std_logic_vector(to_unsigned(i, 32)));
        end loop;

        report "TEST GROUP 6: 500 pseudo-random input values";

        random_v := x"13579BDF";

        for i in 1 to 500 loop

            check_rate(random_v);

            random_v :=
                (random_v(31) xor
                 random_v(21) xor
                 random_v(1)  xor
                 random_v(0)) &
                 random_v(31 downto 1);

        end loop;

        if err_count = 0 then
            report "ALL TESTS PASSED. Total tests: " &
                integer'image(test_count) severity note;
        else
            report "TESTS FAILED: " & integer'image(err_count) &
                " of " & integer'image(test_count) severity failure;
        end if;
        std.env.finish;

    end process;

end test;
