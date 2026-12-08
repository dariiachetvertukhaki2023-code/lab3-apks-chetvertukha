--------------------------------------------------------------------------------
-- spi_master.vhd
-- SPI Master (верхній рівень): з'єднує передавач і приймач.
-- Лабораторна робота №3, варіант 27 (SPI, VHDL). Четвертуха Д. Р., КІ-404.
--
-- Повнодуплексна транзакція: за один запуск (start) передається tx_data
-- через MOSI і одночасно приймається слово з MISO в rx_data.
--
--          +-----------------+  sclk, mosi, ss_n
--  start ->|  spi_master_tx  |--------------------> до веденого (Slave)
-- tx_data->|  (FSM + дільник)|
--          +-----------------+
--               | sample_en, done
--               v
--          +-----------------+            miso
-- rx_data<-|  spi_master_rx  |<-------------------- від веденого
--rx_valid<-|  (зсувний рег.) |
--          +-----------------+
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity spi_master is
  generic (
    DATA_WIDTH : positive  := 8;    -- кількість біт у слові
    CLK_DIV    : positive  := 4;    -- F_sclk = F_clk / (2*CLK_DIV)
    CPOL       : std_logic := '0';  -- режим SPI 0 за замовчуванням
    CPHA       : std_logic := '0'
  );
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    start    : in  std_logic;
    tx_data  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
    rx_data  : out std_logic_vector(DATA_WIDTH-1 downto 0);
    rx_valid : out std_logic;
    busy     : out std_logic;
    sclk     : out std_logic;
    mosi     : out std_logic;
    miso     : in  std_logic;
    ss_n     : out std_logic
  );
end entity spi_master;

architecture rtl of spi_master is
  signal sample_en : std_logic;  -- строб вибірки Tx -> Rx
  signal done      : std_logic;  -- кінець транзакції Tx -> Rx
begin

  u_tx : entity work.spi_master_tx
    generic map (
      DATA_WIDTH => DATA_WIDTH,
      CLK_DIV    => CLK_DIV,
      CPOL       => CPOL,
      CPHA       => CPHA)
    port map (
      clk       => clk,
      rst       => rst,
      start     => start,
      tx_data   => tx_data,
      busy      => busy,
      done      => done,
      sample_en => sample_en,
      sclk      => sclk,
      mosi      => mosi,
      ss_n      => ss_n);

  u_rx : entity work.spi_master_rx
    generic map (
      DATA_WIDTH => DATA_WIDTH)
    port map (
      clk       => clk,
      rst       => rst,
      sample_en => sample_en,
      done      => done,
      miso      => miso,
      rx_data   => rx_data,
      rx_valid  => rx_valid);

end architecture rtl;
