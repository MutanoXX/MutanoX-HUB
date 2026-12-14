# MutanoX-A · v0.2.0

Interface nativa para **Arceus X no Android**, destinada a [Steal an Anime Pack](https://www.roblox.com/games/133151378618377/Steal-an-Anime-Pack), da Anime Tuff Games. UniverseId `10701622575`.

**Estado:** código compilado com Luau 0.750 e 35 verificações do controlador e 5 do loader em ambiente simulado. O teste no cliente Roblox/Arceus X e os resultados no servidor estão pendentes. O contador da interface representa chamadas enviadas, não ganhos confirmados.

## Executar

Cole no editor do executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/MutanoXX/MutanoX-HUB/main/MutanoX-A/loader.lua"))()
```

Alternativamente, copie o conteúdo de `MutanoX-A.lua` inteiro. O loader baixa apenas esse arquivo deste repositório. O script não carrega bibliotecas de UI de terceiros nem usa sistema de key.

## Controles de toque

| Controle | Ação |
| --- | --- |
| Toque em **MX** | Abre/recolhe a janela; as rotinas continuam. |
| Arrastar **MX** | Move o painel flutuante MX/STOP. Arrastar não deve gerar um toque de abrir/fechar. |
| Segurar **MX** por 0,6 s | Abre os atalhos rápidos. |
| **⋮** no cabeçalho | Abre os mesmos atalhos. |
| **×** no cabeçalho | Recolhe a janela e mantém MX/STOP acessíveis. |
| **STOP** ou **Parar tudo** | Cancela rotinas, confirmação de venda e retomada pendente. |
| **Encerrar script**, nos atalhos | Para as rotinas, desconecta os eventos e remove toda a interface. |
| Arrastar o cabeçalho | Move a janela. |

As abas rolam horizontalmente e o conteúdo rola verticalmente. Controles têm 44–48 px de altura; a opção **Janela compacta** reduz a janela sem reduzir os alvos de toque. Posições ficam limitadas à área disponível e são ajustadas quando a orientação muda.

## Funções

| Função | Implementação |
| --- | --- |
| Farm completo | Coordena coleta → colocação → abertura → Equip Best. Verifica mudanças observáveis de inventário/base entre fases. Não liga venda nem rebirth. |
| Auto Steal | Procura packs do Stage 1–10, aproxima o personagem e aciona o ProximityPrompt. Requer `fireproximityprompt`. |
| Auto Place | Seleciona Tool com `CardIsPack=true` e PackId; envia `PlaceOwned({PackId, Position})` para a própria base. |
| Auto Open | Seleciona packs da própria base com `IsHatchery=true`; envia `OpenOwned(PackId)`. A disponibilidade para abrir é validada pelo servidor. |
| Equip Best | Envia `EquipBest({})`; intervalo mínimo de 8 segundos quando ligado separadamente. |
| Auto Rebirth | Usa namespace/request de `Shared.Configs.RebirthConfig`; requisitos e resets continuam definidos pelo jogo. |
| Upgrade de sorte | Envia `LuckMachine.Upgrade("One")`; pode gastar moeda do jogo. |
| Upgrades da base | Envia os pedidos recuperados de esteira, base e sorte. Pula caminhos ausentes; não inclui auras. |
| Reforço de treino | Reenvia um payload do evento `Treadmill/Boost`, com limitação de recursão. Exige entrar na esteira manualmente; não comprova multiplicador 2x. |
| Venda manual | Seleção congelada de itens com PackId, sem IDs duplicados, confirmada por segundo toque em até 5 segundos. |
| Venda automática | Dois toques para ligar; vende itens com PackId a cada 5 segundos. Pode incluir unidades da coleção. Interrompe Farm/Place/Open/Equip para não competir pelo inventário. |
| Anti-AFK | Responde a `Player.Idled` com VirtualUser; libera o botão ao parar. Não reconecta após queda da sessão. |
| Modo AFK | Atalho para Farm completo + Anti-AFK + retomada no respawn. Não liga venda nem rebirth. |
| Retomada no respawn | Opcional. Espera até 15 segundos pelo personagem; não retoma venda automática. STOP cancela a espera. |

A base é identificada por `PlotModel.PlotOwnerUserId`. Sem uma base própria identificada, Place/Farm aguardam. Auto Steal usa o ponto marcado manualmente, a posição da base quando disponível ou a posição inicial do personagem. **Ajustes → Marcar ponto de retorno** permite substituir o retorno automático nesta sessão.

Farm completo substitui as rotinas avulsas que coordena. Steal e Place não movimentam o personagem simultaneamente. Upgrades combinados e melhoria de sorte avulsa não compram em paralelo. Reexecutar o loader encerra a instância anterior.

## Primeira execução e mapa do jogo

1. Entre no jogo e aguarde seu personagem/base aparecerem.
2. Execute o loader e abra **Registro → Verificar compatibilidade**.
3. Teste as rotinas individualmente antes de usar o ciclo completo.
4. Para investigar Dungeon/Index, use **Registro → Exportar mapa do jogo** e cole o texto na conversa de desenvolvimento.

O mapa contém nomes/classes de remotes, configs e objetos da própria base. Não chama os remotes listados nem é enviado para terceiros. O texto vai ao clipboard e, quando disponível, a `MutanoX-A.game-map.txt`. Não contém tokens da integração GitHub ou da conta ChatGPT.

## Pendências reais

**Ainda sem implementação recuperada:** Dungeon, Auto Index, início automático do treino, Luck Boost independente, Instant Steal, Instant Rebirth e “Auto Bypass Farm Pack”. O mapa da sessão é necessário para continuar a investigação; seus nomes, isoladamente, não comprovam os argumentos de cada chamada.

A interface não apresenta essas funções como operacionais. Não há promessa de multiplicador 2x nem de superar validações do servidor. Não há reconexão entre servidores.

## Preferências e validação

Quando o executor oferece arquivos, stage, intervalo, tamanho, retomada e posições são salvos em `MutanoX-A.config.json`. Nenhuma rotina é ligada ao injetar. O ponto de retorno manual vale só nesta sessão.

- `ANALISE-DAS-FONTES.md`: evidência recuperada das referências.
- `VALIDACAO.md`: verificações e limites dos testes.
- `tests/controller.spec.luau`: simulação independente com a versão exata do código embutida; execute com `luau tests/controller.spec.luau`.
- `SHA256SUMS.txt`: hashes dos arquivos da entrega.
