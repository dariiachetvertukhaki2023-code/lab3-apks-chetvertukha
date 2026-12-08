--------------------------------------------------------------------------------
-- spi_master_rx.vhd
-- SPI Master: приймач (Rx).
-- Лабораторна робота №3, варіант 27 (SPI, VHDL). Четвертуха Д. Р., КІ-404.
--
-- Приймач не генерує тактів сам: момент вибірки задає передавач
-- (spi_master_tx) стробом sample_en відповідно до режиму CPOL/CPHA.
--   * за кожним sample_en біт MISO вдвигається у зсувний регістр
--     (MSB first - перший прийнятий біт стає старшим);
--   * за імпульсом done (кінець транзакції) слово переноситься в rx_data
--     і на один такт виставляється rx_valid.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity spi_master_rx is
  generic (
    DATA_WIDTH : positive := 8                               -- кількість біт у слові
  );
  port (
    clk       : in  std_logic;                               -- системний такт
    rst       : in  std_logic;                               -- синхронне скидання, активне '1'
    sample_en : in  std_logic;                               -- строб вибірки від передавача
    done      : in  std_logic;                               -- кінець транзакції від передавача
    miso      : in  std_logic;                               -- дані Master In Slave Out
    rx_data   : out std_logic_vector(DATA_WIDTH-1 downto 0); -- прийняте слово
    rx_valid  : out std_logic                                -- імпульс (1 такт): rx_data дійсне
  );
end entity spi_master_rx;

architecture rtl of spi_master_rx is
  signal shift_reg  : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0'); -- зсувний регістр
  signal rx_data_r  : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0'); -- вихідний регістр
  signal rx_valid_r : std_logic := '0';
begin

  receive : process (clk)
  begin
    if rising_edge(clk) then
      rx_valid_r <= '0';
      if rst = '1' then
        shift_reg <= (others => '0');
        rx_data_r <= (others => '0');
      else
        if sample_en = '1' then
          shift_reg <= shift_reg(DATA_WIDTH-2 downto 0) & miso;  -- зсув уліво, новий біт у LSB
        end if;
        if done = '1' then
          rx_data_r  <= shift_reg;
          rx_valid_r <= '1';
        end if;
      end if;
    end if;
  end process receive;

  rx_data  <= rx_data_r;
  rx_valid <= rx_valid_r;

end architecture rtl;
