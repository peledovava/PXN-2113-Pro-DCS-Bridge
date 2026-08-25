# PXN-2113 Pro DCS Bridge

**Versão 1.0 Experimental RC**

[English](README.md) | [Português Brasileiro](README-PT-BR.md)

Uma ponte de vibração não oficial que utiliza a telemetria do DCS World para controlar o motor integrado do PXN-2113 Pro e sincronizá-lo com acontecimentos da aeronave do próprio jogador.

> [!WARNING]
> Este é um software comunitário e experimental. Ele não possui vínculo com a PXN ou com a Eagle Dynamics e pode apresentar falhas ou incompatibilidades após atualizações do DCS, Windows ou aplicativo PXN.

## Recursos

- Vibração de G positivo graduada entre 4 G e 9 G.
- Sensação do relevo da pista durante táxi, decolagem e pouso.
- Pulsos curtos para touchdown e impactos na aeronave.
- Vibração do canhão confirmada pelo consumo real da munição.
- Master Volume configurável entre 0% e 100%.
- Parada automática ao sair da missão ou perder a telemetria.
- Compatibilidade multiplayer quando o servidor permite `Allow Player Export`.
- Instalador e desinstalador que preservam outras integrações do `Export.lua`.

Prioridade dos efeitos:

```text
canhão > impacto/pista > G positivo > silêncio
```

Este projeto controla somente motores de vibração. Ele não fornece nem substitui force feedback verdadeiro.

## Requisitos

- Windows 10 ou Windows 11.
- DCS World.
- PXN-2113 Pro (`VID 11FF / PID 0837`).
- Aplicativo/driver oficial PXNJoystick instalado.

## Importante: desative a DLL que causa o crash do DCS

Feche o DCS e abra:

```text
C:\Program Files\PXNJoystick
```

Ative a exibição das extensões no Explorador de Arquivos e renomeie:

```text
EZFRD64.dll
```

para:

```text
EZFRD64.dll.bak
```

Não apague o arquivo e **não renomeie `EZFRD.dll`**, pois ela é a DLL separada de 32 bits utilizada pelo aplicativo oficial. Confirme também que o nome final não ficou como `EZFRD64.dll.bak.dll`.

Caso uma atualização do aplicativo PXN recrie `EZFRD64.dll`, repita o procedimento antes de abrir o DCS com o Bridge instalado.

## Instalação

1. Baixe e extraia o ZIP mais recente em [Releases](../../releases).
2. Feche o DCS.
3. Execute `INSTALAR.bat`.
4. Se solicitado, selecione a pasta `Saved Games\DCS...` realmente utilizada.
5. Execute `CONFIGURAR.bat` e escolha o Master Volume entre 0 e 100.
6. Execute `INICIAR-PONTE.bat`.
7. Abra o DCS e entre em uma missão.

O instalador cria um backup do `Export.lua`, remove o hook antigo da v9 quando presente e adiciona um bloco protegido sem apagar Tacview, SRS, DCS-BIOS ou outras integrações.

O módulo de telemetria deve ser instalado com o DCS fechado. Depois da instalação, o `INICIAR-PONTE.bat` pode ser aberto antes do DCS, no menu principal ou durante uma missão.

## Configuração da vibração

Altere a intensidade somente pelo `CONFIGURAR.bat`. Reinicie a ponte depois de mudar o valor.

> [!CAUTION]
> Não altere a vibração pelo aplicativo oficial da PXN enquanto o Bridge estiver funcionando. Os dois programas podem enviar comandos ao motor simultaneamente e produzir uma vibração imprevisível.

Caso a vibração fique contínua ou apresente comportamento inesperado, saia da missão e pressione `Ctrl+C` na janela da ponte. Reconecte o joystick caso o motor não pare.

## Multiplayer

O Bridge funciona integralmente no single-player. No multiplayer, o funcionamento depende do servidor:

- `Allow Player Export` habilitado: o Bridge deve funcionar normalmente.
- Telemetria da própria aeronave desabilitada: os pacotes podem chegar, mas os efeitos ficam indisponíveis.
- Scripts de exportação do cliente proibidos: o servidor pode impedir o spawn ou reprovar sua política de integridade.

Quando a telemetria útil estiver indisponível, a ponte informará:

```text
TELEMETRIA INDISPONIVEL OU BLOQUEADA PELO SERVIDOR.
```

O Bridge respeita as restrições do servidor e não tenta contorná-las. Consulte as regras antes de utilizar ferramentas externas em eventos competitivos.

## Desinstalação

1. Feche o DCS e a ponte.
2. Execute `DESINSTALAR.bat`.
3. Selecione a mesma pasta DCS utilizada durante a instalação.

O desinstalador cria um backup, remove somente o bloco marcado do PXN no `Export.lua` e apaga `Scripts\PXN-DCS`. As outras integrações são preservadas.

Para restaurar a integração original da PXN, feche o DCS e renomeie manualmente `EZFRD64.dll.bak` de volta para `EZFRD64.dll`.

## Aeronaves testadas

- MiG-29A
- Su-27
- A-10A

Outras aeronaves podem funcionar quando o DCS disponibiliza a telemetria necessária.

## Limitações conhecidas

- Não oferece force feedback verdadeiro nem resistência física nos eixos.
- Não possui efeito de estol porque o sinal testado no DCS não foi confiável.
- O multiplayer depende das permissões de exportação do servidor.
- Somente o PXN-2113 Pro possui suporte oficial nesta versão.

## Apoie o projeto

O apoio é opcional e pode ajudar no desenvolvimento de novas versões, testes com outras aeronaves, uma interface gráfica e um executável mais simples.

**Forma de apoio via PIX: 178cbc31-9630-4757-8bec-66cb4378b40e**

Relatos de bugs, testes em outras aeronaves e sugestões da comunidade também ajudam o projeto.

## Licença e autoria

Copyright © 2026 **Matheus Souza Pinheiro**.

Distribuído sob a [Licença MIT](LICENSE.txt).

