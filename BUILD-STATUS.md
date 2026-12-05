# Estado da compilação

A [execução 47514988012](https://github.com/loigi27/windows_rpi4_driver_wifi/actions/runs/47514988012) terminou com sucesso em 5 de dezembro de 2026: zero erros e um aviso.

- Compilação Debug ARM64 do miniport SDIO `bcm2836sdhc` upstream.
- Base Windows NI explicitamente selecionada: `TargetVersion=Windows10` e `_NT_TARGET_VERSION=0x0A00000C`. O log confirma `NTDDI_VERSION=0xA00000C`. Essa base corresponde ao Windows 11 22H2 e evita a seleção automática de uma base posterior ao Windows 11 23H2 (22631) pretendido.
- MSBuild e ferramentas de host configurados para x64.
- Diretiva obsoleta `BasicDriverOk` removida do INF antes da compilação; validações do WDK permanecem ativas.
- Workflow verifica a assinatura de formato PE (não assinatura digital) e o tipo de máquina ARM64 (`0xAA64`) do SYS produzido.
- Um aviso sobre `BootCritical` permanece. Logs e artefatos experimentais disponíveis na execução por 7 dias.

**Não é um driver Wi-Fi funcional nem um pacote pronto para instalar.** Ainda faltam catálogo/assinatura, verificação dos imports e teste do controlador no Pi 4. Definir a base de compilação não comprova compatibilidade de execução com Windows 22631. O cliente WLAN CYW43455 não foi implementado.

O código original documenta Pi 2/3 e usa clock-base fixo de 250 MHz. A compilação não resolve nem valida essas hipóteses de hardware para Pi 4. O controlador eMMC2 do cartão de boot deve permanecer separado deste trabalho.

## Critério de conclusão

Somente considerar o objetivo concluído com pacote compilado, instalação validada no Raspberry Pi 4 e descoberta de redes e conexão Wi-Fi verificadas no hardware. Ferramentas de diagnóstico e o miniport SDIO isolado não satisfazem esse critério.

## Inspeção do binário em 5 de dezembro de 2026

A [execução 47515295419](https://github.com/loigi27/windows_rpi4_driver_wifi/actions/runs/47515295419) também passou, incluindo a nova etapa de inspeção com dumpbin. Os relatórios foram baixados e lidos.

- PE32+, máquina ARM64 (`AA64`), subsistema Native.
- SHA256 do SYS: `4AFA519D7CC67F700FD201E950C79433DA618E2EA6D6B6A5F116EF97AC99F5FE`.
- `Get-AuthenticodeSignature`: `NotSigned`; diretório de certificados do PE vazio.
- Imports estáticos:
  - `ntoskrnl.exe`: IoWMIRegistrationControl, RtlInitUnicodeString, ZwQueryValueKey, MmGetSystemRoutineAddress, ZwClose, ZwOpenKey.
  - `HAL.dll`: KeGetCurrentIrql.
  - `sdport.sys`: SdPortWriteRegisterUlong, SdPortInitialize, SdPortWait, SdPortReadRegisterUlong, SdPortCompleteRequest.
  - `WppRecorder.sys`: imp_WppRecorderConfigure, WppAutoLogTrace, imp_WppRecorderReplay, WppAutoLogStart, WppAutoLogStop.

O inventário não comprova que os exports correspondentes existam no Windows ARM64 do usuário, nem cobre funções resolvidas dinamicamente por MmGetSystemRoutineAddress. Essa comparação e a validação em hardware continuam pendentes. Os relatórios ficam no artefato `sdio-build-logs`: driver-imports.txt, driver-headers.txt, driver-signature.txt e driver-sha256.txt.
