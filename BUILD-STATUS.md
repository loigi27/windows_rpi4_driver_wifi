# Estado da compilação

A [execução 47461636081](https://github.com/loigi27/windows_rpi4_driver_wifi/actions/runs/47461636081) terminou com sucesso.

- Compilação Debug ARM64 do miniport SDIO `bcm2836sdhc` upstream.
- MSBuild e ferramentas de host configurados para x64.
- Diretiva obsoleta `BasicDriverOk` removida do INF antes da compilação; validações do WDK permanecem ativas.
- Workflow verifica a assinatura PE e o tipo de máquina ARM64 (`0xAA64`) do SYS produzido.
- Logs e artefatos experimentais disponíveis na execução por 7 dias.

**Não é um driver Wi-Fi funcional nem um pacote pronto para instalar.** Ainda faltam assinatura/catálogo, análise de compatibilidade com Windows 22631 e teste do controlador no Pi 4. O cliente WLAN CYW43455 não foi implementado.

O código original documenta Pi 2/3 e usa clock-base fixo de 250 MHz. A compilação não resolve nem valida essas hipóteses de hardware para Pi 4. O controlador eMMC2 do cartão de boot deve permanecer separado deste trabalho.
