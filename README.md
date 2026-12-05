# Windows Raspberry Pi 4 Wi-Fi development

Projeto experimental para Windows 11 ARM64 (build 22631) com PFTF UEFI v1.53.

**Ainda não existe um driver Wi-Fi funcional ou pacote validado para instalação neste repositório.**

A primeira etapa é compilar e avaliar o miniport SDIO `bcm2836sdhc` para o controlador `ACPI\BCM2847`. O driver do chip WLAN CYW43455 é uma etapa separada e ainda não foi implementado.

O workflow usa o código de [raspberrypi/windows-drivers](https://github.com/raspberrypi/windows-drivers) no commit `88ee238c9debecce810d208cac1e5f36add3d2a1`, preservando sua licença. Os artefatos são experimentais, sem assinatura e sem testes no hardware; não são um instalador.

Acompanhe os logs em Actions. Compilar com sucesso não comprova funcionamento no Raspberry Pi 4.
