--------------------------------------------------------------------------------
-- tb_spi_mode.vhd
-- Тестове оточення для одного режиму SPI (CPOL/CPHA задаються generic).
-- Лабораторна робота №3, варіант 27 (SPI, VHDL). Четвертуха Д. Р., КІ-404.
--
-- Містить:
--   * DUT - spi_master;
--   * поведінкову модель веденого пристрою (SPI Slave), яка
--     - видає на MISO заздалегідь задане слово (перевірка приймача Rx);
--     - збирає біти з MOSI (перевірка передавача Tx);
--   * процес стимулів: подає тестові слова, запускає транзакції і
--     порівнює прийняті дані з очікуваними.
-- Сигнали шини SPI виведені в порти для перегляду на осцилограмі.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_spi_mode is
  generic (
    CPOL    : std_logic := '0';
    CPHA    : std_logic := '0';
    MODE_ID : natural   := 0
  );
  port (
    clk        : in  std_logic;
    rst        : in  std_logic;
    -- спостереження (для осцилограм)
    o_start    : out std_logic;
    o_tx_data  : out std_logic_vector(7 downto 0);
    o_sclk     : out std_logic;
    o_mosi     : out std_logic;
    o_miso     : out std_logic;
    o_ss_n     : out std_logic;
    o_rx_data  : out std_logic_vector(7 downto 0);
    o_rx_valid : out std_logic;
    o_slave_rx : out std_logic_vector(7 downto 0);
    -- результат
    finished   : out std_logic;
    errors     : out natural
  );
end entity tb_spi_mode;

architecture sim of tb_spi_mode is

  subtype byte_t is std_logic_vector(7 downto 0);
  type byte_arr_t is array (natural range <>) of byte_t;

  -- Тестові вектори: слово Master -> Slave (MOSI) і Slave -> Master (MISO)
  constant M_DATA : byte_arr_t := (x"A5", x"FF", x"00", x"3C", x"81");
  constant S_DATA : byte_arr_t := (x"5A", x"00", x"FF", x"C3", x"7E");

  -- Перетворення байта в рядок з двох шістнадцяткових цифр (для звітів)
  function to_hex(v : byte_t) return string is
    constant H : string(1 to 16) := "0123456789ABCDEF";
  begin
    return H(to_integer(unsigned(v(7 downto 4))) + 1) &
           H(to_integer(unsigned(v(3 downto 0))) + 1);
  end function;

  -- Сигнали DUT
  signal start    : std_logic := '0';
  signal tx_data  : byte_t    := (others => '0');
  signal rx_data  : byte_t;
  signal rx_valid : std_logic;
  signal busy     : std_logic;
  signal sclk     : std_logic;
  signal mosi     : std_logic;
  signal miso     : std_logic := '0';
  signal ss_n     : std_logic;

  -- Модель веденого
  signal slave_tx : byte_t := (others => '0');  -- слово, яке Slave відправить
  signal slave_rx : byte_t := (others => '0');  -- слово, яке Slave прийняв

begin

  ----------------------------------------------------------------------------
  -- Пристрій, що перевіряється
  ----------------------------------------------------------------------------
  dut : entity work.spi_master
    generic map (
      DATA_WIDTH => 8,
      CLK_DIV    => 4,
      CPOL       => CPOL,
      CPHA       => CPHA)
    port map (
      clk      => clk,
      rst      => rst,
      start    => start,
      tx_data  => tx_data,
      rx_data  => rx_data,
      rx_valid => rx_valid,
      busy     => busy,
      sclk     => sclk,
      mosi     => mosi,
      miso     => miso,
      ss_n     => ss_n);

  ----------------------------------------------------------------------------
  -- Поведінкова модель SPI Slave (імітує зовнішній пристрій)
  -- Передній фронт SCLK: перехід з рівня CPOL у протилежний.
  ----------------------------------------------------------------------------
  slave_model : process
    variable tx_b : byte_t;
    variable rx_b : byte_t;
  begin
    wait until ss_n = '0';                     -- початок транзакції
    tx_b := slave_tx;
    if CPHA = '0' then
      for i in 7 downto 0 loop
        miso <= tx_b(i);                       -- дані готові до переднього фронту
        wait until sclk = not CPOL;            -- передній фронт: вибірка MOSI
        rx_b(i) := mosi;
        if i /= 0 then
          wait until sclk = CPOL;              -- задній фронт: зміна MISO
        end if;
      end loop;
    else
      for i in 7 downto 0 loop
        wait until sclk = not CPOL;            -- передній фронт: зміна MISO
        miso <= tx_b(i);
        wait until sclk = CPOL;                -- задній фронт: вибірка MOSI
        rx_b(i) := mosi;
      end loop;
    end if;
    wait until ss_n = '1';                     -- кінець транзакції
    slave_rx <= rx_b;
  end process slave_model;

  ----------------------------------------------------------------------------
  -- Стимули та перевірка результатів
  ----------------------------------------------------------------------------
  stimulus : process
    variable err : natural := 0;
  begin
    finished <= '0';
    errors   <= 0;
    wait until rst = '0';
    wait until rising_edge(clk);

    for i in M_DATA'range loop
      -- підготовка даних і запуск транзакції
      slave_tx <= S_DATA(i);
      tx_data  <= M_DATA(i);
      start    <= '1';
      wait until rising_edge(clk);
      start    <= '0';

      -- перевірка приймача (Rx): Master має прийняти слово веденого
      wait until rising_edge(clk) and rx_valid = '1';
      if rx_data = S_DATA(i) then
        report "Mode " & integer'image(MODE_ID) & ": RX OK   master received 0x" & to_hex(rx_data);
      else
        report "Mode " & integer'image(MODE_ID) & ": RX FAIL expected 0x" & to_hex(S_DATA(i)) &
               " got 0x" & to_hex(rx_data) severity error;
        err := err + 1;
      end if;

      -- перевірка передавача (Tx): Slave має прийняти слово Master
      wait for 100 ns;
      if slave_rx = M_DATA(i) then
        report "Mode " & integer'image(MODE_ID) & ": TX OK   slave received  0x" & to_hex(slave_rx);
      else
        report "Mode " & integer'image(MODE_ID) & ": TX FAIL expected 0x" & to_hex(M_DATA(i)) &
               " got 0x" & to_hex(slave_rx) severity error;
        err := err + 1;
      end if;

      wait for 200 ns;  -- пауза між транзакціями
    end loop;

    errors   <= err;
    finished <= '1';
    wait;
  end process stimulus;

  -- виведення сигналів для осцилограм
  o_start    <= start;
  o_tx_data  <= tx_data;
  o_sclk     <= sclk;
  o_mosi     <= mosi;
  o_miso     <= miso;
  o_ss_n     <= ss_n;
  o_rx_data  <= rx_data;
  o_rx_valid <= rx_valid;
  o_slave_rx <= slave_rx;

end architecture sim;
