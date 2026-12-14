# Validação · v0.2.0

Código compilado com **Luau 0.750**. Análise local com APIs Roblox/executor declaradas como `any`; isso não verifica assinaturas reais do Roblox.

**35 cenários simulados passaram.** A simulação modela objetos/sinais Roblox, scheduler, inventário, base, respostas de servidor e eventos de toque. Os contratos modelados são suposições explícitas dos testes; o servidor real não participou.

1. initial state and portrait layout
2. landscape and viewport changes
3. wrong universe does not run calls
4. rebirth uses declared namespace and stops
5. luck sends One and emergency cancels jobs
6. sale requires second tap and deduplicates ids
7. emergency disarms a pending sale
8. training echoes once and resists callback recursion
9. steal returns to captured base on interruption
10. respawn interrupts active routines
11. RPC timeout stops the action and cancels its waiter
12. reinjection destroys the old UI and jobs
13. false result waits for resources without breaking auto
14. sale preserves exactly the confirmed inventory snapshot
15. missing remote stops cleanly without a stuck toggle
16. Auto Place uses own plot and exact payload then restores position
17. another owner's plot is never used
18. Auto Open only opens hatcheries with a PackId
19. Equip Best uses empty-table contract and does not spam
20. Farm observes collection placement and opening in order
21. movement routines replace each other instead of competing
22. combined upgrades use all three recovered contracts
23. combined upgrades and individual luck are mutually exclusive
24. Anti-AFK releases a pressed input on stop
25. automatic sale requires confirmation and stops Farm
26. global stop disarms automatic-sale confirmation
27. hiding the UI retains routines and leaves dock controls
28. dragging MX clamps it and suppresses the generated tap
29. holding MX opens shortcuts without toggling the window
30. quick menu fits short landscape screens
31. map export reports recovered paths without invoking them
32. optional respawn resume restarts a routine once
33. STOP cancels a pending respawn resume
34. compact mode keeps touch button dimensions
35. AFK shortcut starts coordinated Farm and anti-idle

## Loader

Cinco verificações adicionais cobrem resposta Lua válida, falha de rede, resposta HTML, corpo curto e erro de compilação. Execute `luau tests/loader.spec.luau`. Nenhuma acessa a rede.

## Ainda não verificado

Execução/renderização no Roblox/Arceus X, recortes reais de tela e áreas de toque no aparelho, comportamento atual dos remotes, posição e presença dos ProximityPrompts, condições do servidor, ganhos reais, treino 2x e permanência AFK em uma sessão longa.

Uma chamada enviada ao servidor não pode ser desfeita por STOP. O cancelamento interrompe as próximas etapas e esperas locais. O timeout local é de oito segundos.

O mapa exportado lista nomes/classes. Para funções ainda desconhecidas, podem ser necessários também configs e formatos de argumentos obtidos na sessão real.
