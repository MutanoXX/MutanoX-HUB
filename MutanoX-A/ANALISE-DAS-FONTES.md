# Análise das fontes · MutanoX-A

Consulta realizada em 14/12/2026. Os sete pontos de entrada responderam HTTP 200. Nenhum script foi executado no Roblox ou com acesso a uma conta/sessão de jogo. Nesta revisão, o Tora foi rastreado em uma simulação simbólica isolada, sem HTTP e sem executar bibliotecas baixadas; o prefixo decodificador do SONGHUB também foi avaliado localmente. Não foi demonstrada a confiabilidade ou o funcionamento completo dos hubs.

| Fonte | Evidência observada | Uso no MutanoX-A |
| --- | --- | --- |
| Tora IsMe | Arquivo de 109.461 bytes com tabelas codificadas e fluxo virtualizado. Não foi desofuscado integralmente. O rastreamento simbólico recuperou chamadas de packs e upgrades. | Place, Open e Equip Best foram reimplementados a partir desses contratos; não validados no servidor real. |
| Auto Steal / 2x Train / Rebirth | Arquivo de 291.185 bytes com ofuscação semelhante. | Não foi usado como biblioteca nem executado. |
| Spiritual Gaming | Arquivo de 80.347 bytes, MoonVeil 2.1.1. Foram decodificadas 691 ocorrências de strings (148 valores distintos) e mapeadas 69 entradas da tabela ofuscada para seus nomes. | Permitiu reconstruir contratos de rebirth, sorte, venda, Boost e a estrutura dos packs. A implementação entregue é própria. |
| School Hub | Loader de 363 bytes aponta para bootstrap no commit `28a5426be4fb82e5eb1714c9637a8cb333613e5d`. A amostra inicial do bootstrap menciona BloxStrike e ausência de factory de gameplay nativa. Leitura do bootstrap limitada a 2.000.000 bytes; não é análise completa. | Não foi encontrada evidência suficiente de suporte ao jogo alvo na parte examinada. |
| SONGHUB | Arquivo de 168.320 bytes identificado como Protected Loader, com decodificação própria e controle ofuscado. | Decodificadas 1.621 ocorrências de chamadas de strings; o loader identifica o arquivo robar_un_paquete_de_anime.luau, que não está entre os três arquivos da árvore pública consultada. A versão de gameplay não foi recuperada; não foi integrado. |
| Gist TGGGG401 | Loader de 673 bytes escolhe um de dois gists conforme posse do asset `97721199873696`. Ambos os destinos foram lidos: 5.232 e 5.049 bytes, ferramentas TAS de gravar/reproduzir movimentos. | Referência não pertinente às funções de Anime Pack. |
| 9178qwe128/9178qazwsx | Listagem de 12 arquivos. Lidos README, AnFeng.lua (106.645 bytes) e ppy.lua (205.519 bytes). O primeiro identifica NinjaLegends; o segundo carrega bibliotecas externas. Não foi analisado todo o repositório. | Não foi demonstrada pertinência ao jogo alvo. |

## Achados concretos da fonte Spiritual

A interface interna contém o título `STEAL AN ANIME PACK`. A fonte também contém entrada de key, leitura/escrita de `GamingSpirit_AnimePack_Key.txt`, busca em Pastebin e link de obtenção de key. A lista recebida não mencionava esse requisito para essa fonte. O fluxo de key não foi executado nem incorporado.

Contratos recuperados:

- `ReplicatedStorage.Shared.Modules.Remotes` é um ModuleScript requerido pelo cliente.
- `Shared.Configs.RebirthConfig.Remote.Namespace` e `.Request` selecionam um wrapper com método `Invoke`.
- `Remotes.LuckMachine.Upgrade` recebe `"One"` por `InvokeServer`.
- `Remotes.Economy.SellItems` recebe uma lista de PackIds em forma de string.
- `Remotes.Get("Treadmill", "Boost")` fornece `Connect` e `Fire`. O código de referência reenvia o payload recebido; isso, isoladamente, não comprova treino em dobro.
- `Workspace.Game.Packs.Stage1` até `Stage10` contêm `SpawnedPacks`. O código de referência usa teleporte local e teclado E; o MutanoX-A usa `fireproximityprompt`, que é uma adaptação para toque **ainda não validada no jogo**.

## Identificação do jogo

Após recuperar o título nas strings, a consulta à API pública de busca Roblox retornou **Steal an Anime Pack**, criador **Anime Tuff Games**, UniverseId `10701622575`, rootPlaceId `133151378618377`.

Fonte: `https://apis.roblox.com/search-api/omni-search`, consulta `Steal an Anime Pack`, tipo Games. O script restringe a ativação a esse UniverseId; a estrutura atual dos objetos ainda precisa ser confirmada na sessão real.

## Datas

Histórico consultado via API GitHub:

- Tora, caminho `StealanAnimePack`: commit mais recente retornado `22e810c09e409dc51f5699dca8b37541a43afa00`, em **26/11/2026 09:24:02 UTC**.
- Script de progressão: `bcc740e003fdc24cc6438ab57eca6c51c4d775c2`, em **12/11/2026 18:19:05 UTC**.
- Gist TGGGG401: `updated_at` retornado **26/10/2025 14:34:57 UTC**.

Essas datas diferem de parte das datas informadas. Não foram verificadas as datas dos anúncios em ScriptBlox.

## URLs e hashes dos pontos de entrada

Os hashes identificam os bytes recebidos nesta consulta; não são atestados de segurança.

### Tora

- URL: https://raw.githubusercontent.com/gumanba/Scripts/main/StealanAnimePack
- Bytes: 109461
- SHA-256: `2a17200fedf1a012cccab98ce3862f00d17c11c19148c56571d648ae7c96d263`

### Progressão

- URL: https://raw.githubusercontent.com/StapleArmorerAxe15/combine-presets/main/auto-steal-2x-train-auto-rebirth-upgrade.lua
- Bytes: 291185
- SHA-256: `1832569278829a8123cbca92823e178ce8f97a39a380c991e2889f53ab751269`

### Spiritual

- URL: https://gist.githubusercontent.com/spiritualgaming1123-beep/46e7e6efac10479361faa7017cd4d7b3/raw/f12905852264db9d657cac6c941bcb9e65427fc9/StealAnAnimePack
- Bytes: 80347
- SHA-256: `822b581c4f3d62187b9ffc869fbf129cf5f6fa90858ea666a1de98fca9c4c562`

### School

- URL: https://raw.githubusercontent.com/suzukir987/School-Hub/main/loader.lua
- Bytes: 363
- SHA-256: `1a1fd356903eacb3de50f5f9a4c9db28db38721829314a1677e56369ced169b2`

### Song

- URL: https://raw.githubusercontent.com/songsarmseeha-commits/Song-Hub/main/Universal_Loader.luau
- Bytes: 168320
- SHA-256: `f9e759e12d7357eeb88be9dfa9fff60ea11f25526d634d11b3ff922869c775d4`

### API Gist TGGGG401

- URL: https://api.github.com/gists/80e89c9f90bdc469d5c224b56f5fe662
- Bytes: 4002
- SHA-256: `f072438f6333ee83324282328c85646de31d6f2f94ceb14128747e4a9312a790`

### API listagem genérica

- URL: https://api.github.com/repos/9178qwe128/9178qazwsx/contents/
- Bytes: 9747
- SHA-256: `da6bc9cd9994b0dade69d4eca6501d24aa81bef8472cdca904c54a85e0835deb`


## Contratos adicionais recuperados no Tora · v0.2

Um executor simbólico substituiu objetos Roblox por proxies locais e bloqueou HTTP/código baixado. A tabela `_G` e o ambiente global foram mantidos separados na simulação corrigida. Uma suspeita inicial de colisão de nomes resultou da simplificação anterior do simulador e **não é um defeito confirmado do Tora**.

Os traços corrigidos registraram:

```lua
ReplicatedStorage.Remotes.Packs.PlaceOwned:InvokeServer({PackId = id, Position = worldPosition})
ReplicatedStorage.Remotes.Packs.OpenOwned:InvokeServer(id)
ReplicatedStorage.Remotes.Packs.EquipBest:InvokeServer({})
ReplicatedStorage.Remotes.Treadmill.Upgrade:InvokeServer({})
ReplicatedStorage.Remotes.BaseUpgrade.Purchase:InvokeServer({})
ReplicatedStorage.Remotes.LuckMachine.Upgrade:InvokeServer("One")
```

Também foram recuperados `Workspace.Plots`, modelos com nome `PlotModel`, atributo `PlotOwnerUserId`, parte `Ground1`, pasta `PlacedPacks` e atributos `CardIsPack`, `PackId`, `IsHatchery` e `PackHomeCFrame`.

A colocação usa `Ground1.CFrame:PointToWorldSpace(...)`; a posição enviada é Vector3. A abertura da referência seleciona `IsHatchery=true`. Esses são formatos observados em código de referência, não comprovação de aceitação pelo servidor atual.

## Limites dos loaders adicionais

A árvore pública de SONGHUB consultada contém README, Universal_Loader.luau e loader.luau. Os dois últimos têm o mesmo tamanho. O loader decodificado identifica o jogo, mas seu arquivo de gameplay não está nessa árvore pública e o carregamento usa serviço de licença. Esse serviço não foi usado para obter código de gameplay.

School-Hub tem sete entradas na árvore consultada, com um bootstrap de aproximadamente 10,9 MB e diagnósticos de outro jogo. A amostra inicial e as entradas públicas não recuperaram as chamadas de Dungeon/Index para Anime Pack. A análise não afirma que o bootstrap inteiro não tenha essas funções.

Portanto, os recursos anunciados de Dungeon/Index/Instant/Bypass permanecem não confirmados nesta implementação. O exportador de mapa do MutanoX-A prepara a investigação na sessão de teste.
