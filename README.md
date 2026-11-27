# SPI Master на VHDL

Лабораторна робота №3 «Розробка та верифікація послідовних комунікаційних протоколів на ПЛІС».

| | |
|---|---|
| Виконала | Четвертуха Д. Р., КІ-404 |
| Варіант | 27 — протокол **SPI**, мова **VHDL** |

## Структура

```
src/spi_master_tx.vhd   передавач: FSM, дільник SCLK, MOSI, SS_n, строб вибірки
src/spi_master_rx.vhd   приймач: зсувний регістр MISO
src/spi_master.vhd      верхній рівень (Tx + Rx)
tb/tb_spi_mode.vhd      тест одного режиму: DUT + модель SPI Slave + перевірки
tb/tb_spi_master.vhd    верхній тестбенч: режими 0, 1, 2, 3
quartus/spi_master.sdc  часові обмеження (clk = 50 МГц)
```

## Параметри

| Generic | За замовчуванням | Опис |
|---|---|---|
| `DATA_WIDTH` | 8 | розрядність слова |
| `CLK_DIV` | 4 | F_sclk = F_clk / (2·CLK_DIV), 50 МГц → 6.25 МГц |
| `CPOL`, `CPHA` | '0', '0' | режим SPI (0…3) |

## Симуляція

Порядок компіляції: `spi_master_tx` → `spi_master_rx` → `spi_master` → `tb_spi_mode` → `tb_spi_master`.
Верхній модуль симуляції: `tb_spi_master`. Очікуване повідомлення: `ALL TESTS PASSED`.

GHDL:
```
ghdl -a src/spi_master_tx.vhd src/spi_master_rx.vhd src/spi_master.vhd tb/tb_spi_mode.vhd tb/tb_spi_master.vhd
ghdl -e tb_spi_master
ghdl -r tb_spi_master --vcd=wave.vcd
```

## Синтез

Quartus Prime Lite, верхній модуль `spi_master`, обмеження `quartus/spi_master.sdc`.
