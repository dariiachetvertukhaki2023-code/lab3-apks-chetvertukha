--------------------------------------------------------------------------------
-- tb_spi_master.vhd
-- Верхній тестбенч: перевірка SPI Master у всіх чотирьох режимах SPI.
-- Лабораторна робота №3, варіант 27 (SPI, VHDL). Четвертуха Д. Р., КІ-404.
--
--   Режим | CPOL | CPHA
--     0   |  0   |  0
--     1   |  0   |  1
--     2   |  1   |  0
--     3   |  1   |  1
--
-- Генерує CLK = 50 МГц (період 20 нс) і RESET, запускає 4 незалежні тести
-- tb_spi_mode і після їх завершення друкує підсумок. Симуляція зупиняється
-- сама (генератор такту вимикається), тривалість ~ 10 мкс.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity tb_spi_master is
end entity tb_spi_master;

architecture sim of tb_spi_master is

  constant CLK_PERIOD : time := 20 ns;

  signal clk      : std_logic := '0';
  signal rst      : std_logic := '1';
  signal sim_done : boolean   := false;

  signal fin  : std_logic_vector(0 to 3);
  signal err0, err1, err2, err3 : natural;

  -- Режим 0 (CPOL=0, CPHA=0) - основні сигнали для осцилограми
  signal m0_start, m0_sclk, m0_mosi, m0_miso, m0_ss_n, m0_rx_valid : std_logic;
  signal m0_tx_data, m0_rx_data, m0_slave_rx : std_logic_vector(7 downto 0);
  -- Режим 1 (CPOL=0, CPHA=1)
  signal m1_start, m1_sclk, m1_mosi, m1_miso, m1_ss_n, m1_rx_valid : std_logic;
  signal m1_tx_data, m1_rx_data, m1_slave_rx : std_logic_vector(7 downto 0);
  -- Режим 2 (CPOL=1, CPHA=0)
  signal m2_start, m2_sclk, m2_mosi, m2_miso, m2_ss_n, m2_rx_valid : std_logic;
  signal m2_tx_data, m2_rx_data, m2_slave_rx : std_logic_vector(7 downto 0);
  -- Режим 3 (CPOL=1, CPHA=1)
  signal m3_start, m3_sclk, m3_mosi, m3_miso, m3_ss_n, m3_rx_valid : std_logic;
  signal m3_tx_data, m3_rx_data, m3_slave_rx : std_logic_vector(7 downto 0);

begin

  -- Генератор системного такту 50 МГц
  clk_gen : process
  begin
    while not sim_done loop
      clk <= '0'; wait for CLK_PERIOD / 2;
      clk <= '1'; wait for CLK_PERIOD / 2;
    end loop;
    wait;
  end process clk_gen;

  -- Скидання: 5 тактів після старту
  rst <= '1', '0' after 5 * CLK_PERIOD;

  t_mode0 : entity work.tb_spi_mode
    generic map (CPOL => '0', CPHA => '0', MODE_ID => 0)
    port map (clk => clk, rst => rst,
              o_start => m0_start, o_tx_data => m0_tx_data, o_sclk => m0_sclk,
              o_mosi => m0_mosi, o_miso => m0_miso, o_ss_n => m0_ss_n,
              o_rx_data => m0_rx_data, o_rx_valid => m0_rx_valid, o_slave_rx => m0_slave_rx,
              finished => fin(0), errors => err0);

  t_mode1 : entity work.tb_spi_mode
    generic map (CPOL => '0', CPHA => '1', MODE_ID => 1)
    port map (clk => clk, rst => rst,
              o_start => m1_start, o_tx_data => m1_tx_data, o_sclk => m1_sclk,
              o_mosi => m1_mosi, o_miso => m1_miso, o_ss_n => m1_ss_n,
              o_rx_data => m1_rx_data, o_rx_valid => m1_rx_valid, o_slave_rx => m1_slave_rx,
              finished => fin(1), errors => err1);

  t_mode2 : entity work.tb_spi_mode
    generic map (CPOL => '1', CPHA => '0', MODE_ID => 2)
    port map (clk => clk, rst => rst,
              o_start => m2_start, o_tx_data => m2_tx_data, o_sclk => m2_sclk,
              o_mosi => m2_mosi, o_miso => m2_miso, o_ss_n => m2_ss_n,
              o_rx_data => m2_rx_data, o_rx_valid => m2_rx_valid, o_slave_rx => m2_slave_rx,
              finished => fin(2), errors => err2);

  t_mode3 : entity work.tb_spi_mode
    generic map (CPOL => '1', CPHA => '1', MODE_ID => 3)
    port map (clk => clk, rst => rst,
              o_start => m3_start, o_tx_data => m3_tx_data, o_sclk => m3_sclk,
              o_mosi => m3_mosi, o_miso => m3_miso, o_ss_n => m3_ss_n,
              o_rx_data => m3_rx_data, o_rx_valid => m3_rx_valid, o_slave_rx => m3_slave_rx,
              finished => fin(3), errors => err3);

  -- Підсумок
  summary : process
    variable total : natural;
  begin
    wait until fin = "1111";
    total := err0 + err1 + err2 + err3;
    if total = 0 then
      report "ALL TESTS PASSED: 4 SPI modes x 5 words, TX and RX correct";
    else
      report "TESTS FAILED: " & integer'image(total) & " error(s)" severity error;
    end if;
    sim_done <= true;
    wait;
  end process summary;

end architecture sim;
