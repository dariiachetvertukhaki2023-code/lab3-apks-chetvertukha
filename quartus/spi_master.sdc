# Часові обмеження для синтезу SPI Master у Quartus Prime (TimeQuest)
# Системний такт 50 МГц (період 20 нс)
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
