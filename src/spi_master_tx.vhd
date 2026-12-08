--------------------------------------------------------------------------------
-- spi_master_tx.vhd
-- SPI Master: передавач (Tx) і генератор тактів SCLK.
-- Лабораторна робота №3, варіант 27 (SPI, VHDL). Четвертуха Д. Р., КІ-404.
--
-- Модуль керує всією транзакцією SPI:
--   * формує сигнал вибору веденого SS_n (активний '0');
--   * генерує SCLK з системного такту clk (дільник частоти);
--   * видає дані на MOSI старшим бітом уперед (MSB first);
--   * видає строб sample_en для приймача (spi_master_rx) у момент,
--     коли за правилами режиму SPI треба зчитати MISO.
--
-- Частота SCLK: F_sclk = F_clk / (2 * CLK_DIV).
-- Режим SPI задається параметрами CPOL/CPHA:
--   CPOL - рівень SCLK у стані спокою ('0' - низький, '1' - високий);
--   CPHA - фаза: '0' - вибірка на передньому (першому) фронті, зміна даних
--          на задньому; '1' - зміна даних на передньому, вибірка на задньому.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_master_tx is
  generic (
    DATA_WIDTH : positive  := 8;    -- кількість біт у слові
    CLK_DIV    : positive  := 4;    -- тактів clk на половину періоду SCLK (>= 2)
    CPOL       : std_logic := '0';  -- полярність SCLK
    CPHA       : std_logic := '0'   -- фаза SCLK
  );
  port (
    clk       : in  std_logic;                                -- системний такт
    rst       : in  std_logic;                                -- синхронне скидання, активне '1'
    start     : in  std_logic;                                -- імпульс запуску передачі
    tx_data   : in  std_logic_vector(DATA_WIDTH-1 downto 0);  -- слово для передачі
    busy      : out std_logic;                                -- '1' під час транзакції
    done      : out std_logic;                                -- імпульс (1 такт) після завершення
    sample_en : out std_logic;                                -- строб вибірки MISO для приймача
    sclk      : out std_logic;                                -- тактовий сигнал SPI
    mosi      : out std_logic;                                -- дані Master Out Slave In
    ss_n      : out std_logic                                 -- вибір веденого, активний '0'
  );
end entity spi_master_tx;

architecture rtl of spi_master_tx is

  -- Стани скінченного автомата передавача
  --   S_IDLE     - очікування start, SS_n = '1', SCLK = CPOL
  --   S_SETUP    - SS_n = '0', витримка півперіоду SCLK до першого фронту
  --   S_TRANSFER - генерація 2*DATA_WIDTH фронтів SCLK, зсув даних
  --   S_HOLD     - витримка півперіоду після останнього фронту, потім SS_n = '1'
  type state_t is (S_IDLE, S_SETUP, S_TRANSFER, S_HOLD);
  signal state    : state_t := S_IDLE;

  signal div_cnt  : integer range 0 to CLK_DIV-1      := 0;  -- лічильник дільника частоти
  signal edge_cnt : integer range 0 to 2*DATA_WIDTH-1 := 0;  -- номер поточного фронту SCLK
  signal bit_idx  : integer range 0 to DATA_WIDTH-1   := DATA_WIDTH-1;  -- індекс біта на MOSI
  signal tx_reg   : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');  -- копія tx_data

  -- Внутрішні регістри виходів
  signal sclk_r   : std_logic := CPOL;
  signal mosi_r   : std_logic := '0';
  signal ss_n_r   : std_logic := '1';
  signal busy_r   : std_logic := '0';
  signal done_r   : std_logic := '0';
  signal sample_r : std_logic := '0';

begin

  assert CLK_DIV >= 2
    report "spi_master_tx: CLK_DIV must be >= 2"
    severity failure;

  fsm : process (clk)
    variable leading : boolean;  -- поточний фронт SCLK є переднім (першим у періоді)
  begin
    if rising_edge(clk) then
      -- імпульсні сигнали за замовчуванням неактивні
      done_r   <= '0';
      sample_r <= '0';

      if rst = '1' then
        state    <= S_IDLE;
        div_cnt  <= 0;
        edge_cnt <= 0;
        bit_idx  <= DATA_WIDTH-1;
        tx_reg   <= (others => '0');
        sclk_r   <= CPOL;
        mosi_r   <= '0';
        ss_n_r   <= '1';
        busy_r   <= '0';
      else
        case state is

          when S_IDLE =>
            sclk_r <= CPOL;
            ss_n_r <= '1';
            busy_r <= '0';
            if start = '1' then
              tx_reg   <= tx_data;
              bit_idx  <= DATA_WIDTH-1;
              edge_cnt <= 0;
              div_cnt  <= 0;
              mosi_r   <= tx_data(DATA_WIDTH-1);  -- MSB виставляється до першого фронту
              ss_n_r   <= '0';
              busy_r   <= '1';
              state    <= S_SETUP;
            end if;

          when S_SETUP =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              state   <= S_TRANSFER;
            else
              div_cnt <= div_cnt + 1;
            end if;

          when S_TRANSFER =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              sclk_r  <= not sclk_r;               -- черговий фронт SCLK
              leading := (edge_cnt mod 2 = 0);     -- парний номер = передній фронт

              if CPHA = '0' then
                if leading then
                  sample_r <= '1';                 -- вибірка MISO
                elsif bit_idx > 0 then
                  bit_idx <= bit_idx - 1;          -- зміна даних на MOSI
                  mosi_r  <= tx_reg(bit_idx - 1);
                end if;
              else
                if leading then
                  mosi_r <= tx_reg(bit_idx);       -- зміна даних на MOSI
                else
                  sample_r <= '1';                 -- вибірка MISO
                  if bit_idx > 0 then
                    bit_idx <= bit_idx - 1;
                  end if;
                end if;
              end if;

              if edge_cnt = 2*DATA_WIDTH-1 then    -- останній фронт
                edge_cnt <= 0;
                state    <= S_HOLD;
              else
                edge_cnt <= edge_cnt + 1;
              end if;
            else
              div_cnt <= div_cnt + 1;
            end if;

          when S_HOLD =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              ss_n_r  <= '1';
              busy_r  <= '0';
              done_r  <= '1';
              state   <= S_IDLE;
            else
              div_cnt <= div_cnt + 1;
            end if;

        end case;
      end if;
    end if;
  end process fsm;

  sclk      <= sclk_r;
  mosi      <= mosi_r;
  ss_n      <= ss_n_r;
  busy      <= busy_r;
  done      <= done_r;
  sample_en <= sample_r;

end architecture rtl;
