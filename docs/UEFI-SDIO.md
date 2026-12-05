# UEFI v1.53: roteamento e clock do SDIO

Análise estática de 2026-12-05. Fontes do edk2-platforms fixadas pelo submódulo da versão PFTF v1.53: `c8295e076affae5cf04fd4234db13a0e025f44e1`. Não é leitura dos registradores da placa do usuário.

## Roteamento no Pi 4

Em `ConfigDxe.c`, o ramo `mModelFamily == 4` usa `PcdSdIsArasan`:

| Valor | Cartão SD | GPIO 34–39 / Wi-Fi |
| --- | --- | --- |
| 1 | Arasan | Pinos em INPUT; comentário explícito `WiFi disabled` |
| 0 | eMMC2 | Pinos em ALT3; Arasan conectado ao Wi-Fi; liga alimentação SDHCI e clocks EMMC/EMMC2 |

O menu chama-se **SD/MMC Configuration → uSD/eMMC Routing**. As opções são **Arasan SDHCI** (1) e **eMMC2 SDHCI** (0). O diagnóstico recebido mostra o cartão no controlador BRCME88C/eMMC2 e o BCM2847 sem driver (código 28). Isso é consistente com a separação necessária; não justifica mudar o roteamento nem substituir o controlador do cartão de boot.

Não presumir a configuração ativa a partir da palavra “padrão”: o formulário VFR marca Arasan como DEFAULT para Pi 4, enquanto RPi4.dsc declara 0 como valor da variável dinâmica. Variáveis persistentes, restauração dos padrões e overrides do WoR precisam ser considerados.

## Frequência

`ArasanMmcHostDxe.c::CalculateClockFrequencyDivisor` consulta o firmware por `GetClockRate`:

- Arasan: `RPI_MBOX_CLOCK_RATE_EMMC`.
- eMMC2: `RPI_MBOX_CLOCK_RATE_EMMC2`.

O firmware descreve o Arasan como SDHCI 3.0, com divisor par. O miniport Windows ainda presume **250 MHz** e tem um TODO para integrar a consulta via RPIQ. Não substituir esse número por outra constante sem evidência.

`Sdhc.asl` fornece `sdhci-caps = 0x0120fa81`, cujo campo de clock-base declara 250 MHz, mas o comentário diz que são capacidades mínimas substitutas porque os registradores parecem retornar zero. Essa declaração não é medição da frequência ativa e o miniport atual não consome essa propriedade ACPI.

## Pendências para execução

1. Obter a frequência EMMC pelo caminho de firmware disponível no Windows, avaliando a interface RPIQ e o contexto permitido para a consulta.
2. Confirmar o estado ativo de roteamento/alimentação antes de validar o controlador.
3. Gerar catálogo/assinatura e plano de recuperação antes de testes de carregamento.
4. Validar enumeração das funções SDIO no BCM2847. Só então há evidência do alvo do cliente WLAN; não inventar IDs PnP.

Nenhuma alteração de UEFI, GPIO, clock, alimentação ou driver instalado foi executada na placa. A correção do seletor de divisor não resolve a ausência de uma consulta da frequência-base.

## Fontes fixadas

- [Roteamento e alimentação em ConfigDxe.c](https://github.com/tianocore/edk2-platforms/blob/c8295e076affae5cf04fd4234db13a0e025f44e1/Platform/RaspberryPi/Drivers/ConfigDxe/ConfigDxe.c#L583)
- [Consulta de clock em ArasanMmcHostDxe.c](https://github.com/tianocore/edk2-platforms/blob/c8295e076affae5cf04fd4234db13a0e025f44e1/Platform/RaspberryPi/Drivers/ArasanMmcHostDxe/ArasanMmcHostDxe.c#L243)
- [Capacidades ACPI em Sdhc.asl](https://github.com/tianocore/edk2-platforms/blob/c8295e076affae5cf04fd4234db13a0e025f44e1/Platform/RaspberryPi/AcpiTables/Sdhc.asl)
- [Opções do formulário](https://github.com/tianocore/edk2-platforms/blob/c8295e076affae5cf04fd4234db13a0e025f44e1/Platform/RaspberryPi/Drivers/ConfigDxe/ConfigDxeHii.vfr#L261)
- [Variável dinâmica do Pi 4](https://github.com/tianocore/edk2-platforms/blob/c8295e076affae5cf04fd4234db13a0e025f44e1/Platform/RaspberryPi/RPi4/RPi4.dsc#L472)
