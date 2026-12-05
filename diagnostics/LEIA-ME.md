# Consulta de clock EMMC no Windows

Esta ferramenta de diagnóstico **não é um driver Wi-Fi**. Consulta somente GET_CLOCK_RATE (clock EMMC, ID 1) pelo RPIQ já instalado. Não instala drivers nem altera clock, GPIO, firmware ou assinatura de drivers.

1. Baixe/extraia o repositório e mantenha os arquivos desta pasta juntos em uma pasta gravável.
2. No Windows do Pi 4, execute `Ler-Clock-SDIO.bat` como administrador.
3. A janela não exibe o diagnóstico: procure `Clock-SDIO-*.txt` nesta mesma pasta. Erros de inicialização do PowerShell ficam em `Execucao-Clock.txt` (sobrescrito a cada execução).
4. Compartilhe os dois TXT. Se houver erro, não substitua a leitura por 250 MHz: precisamos analisar o erro.

O BAT usa o Windows PowerShell e ExecutionPolicy Bypass apenas nesse processo. A consulta exige a interface `\\.\RPIQ`, que pode diferir entre versões do pacote WoR. O diagnóstico anterior indicava serviço rpiq presente e código PnP 0; isso não garante que a interface aceite esta chamada. A consulta síncrona depende do driver RPIQ responder; não foi executada no Pi 4 nesta etapa.

O teste `Read-SdioClock.ps1 -SelfTest` usa mensagens sintéticas, não abre RPIQ e não prova funcionamento no hardware. A validação rejeita respostas truncadas, clock zero, ID incorreto e respostas sem confirmação do firmware.

Referência: [rpiq.h no código upstream fixado](https://github.com/raspberrypi/windows-drivers/blob/88ee238c9debecce810d208cac1e5f36add3d2a1/drivers/mailbox/bcm2836/rpiq.h). O ID 1 é o clock EMMC do Arasan; não é a consulta EMMC2 do cartão de boot e não é uma medição da frequência efetiva nos pinos.
