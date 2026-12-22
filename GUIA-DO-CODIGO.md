# Guia do código

Para quem já programa mas é novo em Swift. Lê pela ordem em que está escrito: dos dados para os ecrãs.

## A ideia geral

Em SwiftUI não dizes "muda este texto". Descreves como o ecrã fica para um dado estado, e o sistema volta a desenhá-lo quando o estado muda. Os marcadores que vais ver por todo o lado servem para dizer de onde vem esse estado:

| Marcador | Onde vive o valor | Exemplo na app |
| --- | --- | --- |
| `@State` | Só neste ecrã, em memória | O texto da pesquisa |
| `@Query` | Na base de dados; atualiza-se sozinho | A lista de rotinas |
| `@Bindable` | Num objeto da base de dados que este ecrã edita | O nome da rotina |
| `@AppStorage` | Nas preferências da app | kg ou lb |
| `@Environment` | Dado pelo sistema ou por um ecrã acima | `dismiss`, `modelContext` |

O `$` antes de um nome (`$rotina.name`) passa uma ligação de leitura e escrita, em vez de uma cópia do valor.

## Dados

**`Dados/Modelos.swift`** são as entidades, como num diagrama ER:

```
Routine 1 ── n RoutineItem n ── 1 Exercise 1 ── n WorkoutSet n ── 1 Workout
        (plano)                                      (o que aconteceu)
```

- `Routine` e `Workout` não têm ligação entre si. O treino copia o nome da rotina, por isso editar ou apagar uma rotina nunca muda o histórico.
- `@Relationship(deleteRule: .cascade)` é o `ON DELETE CASCADE` do SQL.
- As listas são opcionais e todos os campos têm valor por defeito porque o CloudKit (iCloud) o exige. Fazer isto agora evita uma migração de dados mais tarde.
- O SwiftData não garante a ordem das listas. Daí os campos `order` e as propriedades como `sortedItems`.

**`Dados/BaseDeDados.swift`** abre a base de dados e dá uma versão ao modelo. Campos novos com valor por defeito não precisam de mais nada: o SwiftData atualiza sozinho os dados já guardados. Para mudanças que ele não adivinha, crias um `EsquemaV2` e um plano de migração.

**`Dados/ExerciciosIniciais.swift`** lê `exercicios.json` em cada arranque e acrescenta os exercícios que faltarem, sem tocar nos teus. Correr duas vezes dá o mesmo que correr uma (é idempotente). O campo `aliases` do JSON guarda outros nomes por que se procura cada exercício ("voador", "fly na máquina"); não vai para a base de dados, e `Sinonimos` lê-o só para a pesquisa. Reconhece cada exercício pelo `id` do JSON, por isso nunca mudes um `id`. `Decodable` faz o Swift converter o JSON em structs sem escreveres o parser.

**`Dados/ExerciseKind.swift`** diz como se regista cada exercício: peso e repetições, peso do corpo ou tempo. Nos de tempo, a série usa `durationSeconds` e `reps` fica a 0. Na base de dados guarda-se o texto (`kindRaw`) e o código usa o enum (`kind`).

**`Dados/Peso.swift`** converte entre kg e lb. Os pesos ficam sempre guardados em kg e a conversão só acontece ao mostrar. Tem também `Preferencias`, os nomes de todas as definições guardadas com `@AppStorage`, para nunca haver duas grafias da mesma chave.

**`Dados/Manutencao.swift`** acerta os dados de versões antigas em cada arranque. Quando acrescentas um campo, o SwiftData dá-lhe o valor por defeito (nil, vazio), mas há valores que só se calculam: um UUID diferente para cada rotina, a ligação de cada treino antigo à sua rotina (pelo nome, uma única vez), o nome do exercício copiado para cada série. Só mexe no que ainda está vazio, por isso correr duas vezes dá o mesmo que uma. É uma migração "à mão", mais simples do que um `SchemaMigrationPlan` quando os campos novos são opcionais.

**`Dados/CopiaSeguranca.swift`** é a cópia de segurança em JSON. As structs `...JSON` seguem `Codable`: o Swift converte-as de e para JSON sozinho. Exportar lê a base de dados e cria um `Ficheiro`; importar faz o contrário, mas salta tudo o que já existe (compara os `uuid`), por isso repor a mesma cópia duas vezes não duplica nada. Um exercício do catálogo é identificado pelo `id` do JSON; um teu pelo nome. Se o `save()` falhar, `rollback()` desfaz tudo: ou entra a cópia inteira, ou nada. A cópia grava-se com `.fileExporter` e um `CopiaDocumento` (`FileDocument`), com os dados lidos antes na thread principal: o SwiftData só se pode usar nessa thread, e um `ShareLink` gerava o ficheiro noutra, por isso o botão não fazia nada.

**`Dados/ExportarCSV.swift`** transforma os treinos em texto CSV, uma linha por série feita. É uma função pura: recebe treinos e devolve texto, sem tocar em ecrãs nem em ficheiros, e por isso testa-se numa linha. Os textos com vírgulas ou aspas vão entre aspas, como manda o formato.

## Treinar

**`Treinar/GestorTreino.swift`** tem as regras: iniciar, preencher, marcar, terminar. Não sabe nada de ecrãs, e é por isso que dá para testar. É o ficheiro mais importante para perceberes bem. Repara em `ultimaVez(de:)`: "o que fiz da última vez" é uma consulta, não um campo guardado, para nunca haver dois valores a discordar. Pede à base de dados só as séries feitas desse exercício (`#Predicate`), em vez de carregar todos os treinos. As séries de aquecimento ficam de fora, para não estragarem o pré-preenchimento. Prefere o último treino da mesma rotina, e se o exercício aparece duas vezes compara cada bloco com o seu (`comparavel` diz se dá para decidir a progressão). `propagarPeso` leva o peso que mudaste às séries seguintes que ainda tinham o antigo, e `trocar` guarda as séries já feitas. A regra de progressão (`Progressao`, `deveSubir`) é simples: cada exercício da rotina tem um intervalo de repetições (`targetReps` a `targetRepsMax`, por exemplo 8–12). Se da última vez todas as séries chegaram ao topo do intervalo, as repetições voltam ao fundo e o peso sobe o incremento das Definições e a série guarda quanto subiu (`progressionKg`), para o ecrã o mostrar. `mover`, `trocar` e `remover` mexem num exercício inteiro durante o treino: como as séries de um exercício partilham o `exerciseOrder`, mover é trocar esse número entre dois grupos. Todas as alterações acabam em `guardar()`, que chama `save()`.

**`Treinar/AvisoDescanso.swift`** agenda a notificação de fim de descanso. Um temporizador dentro da app para quando o iPhone bloqueia; uma notificação local é entregue pelo iOS à hora marcada, com a app suspensa. O identificador é sempre o mesmo, por isso agendar outra substitui a anterior (±30 s, série seguinte). Um modo de Foco cala-a, a não ser que ponhas o Sísifo nas apps permitidas: furar o Foco exige uma conta Apple paga.

**`Treinar/AtividadeTreino.swift`** inicia, atualiza e termina a Live Activity. Os dados que ela mostra estão em `Partilhado/DescansoAtividade.swift`, um ficheiro que pertence a dois alvos: a app e a extensão `SisifoWidgets`, que é quem desenha a atividade (corre noutro processo, sem acesso à base de dados). `Text(timerInterval:)` faz a contagem decrescente sozinho, sem a app acordar. O `staleDate` é o fim do descanso: a essa hora o iOS volta a desenhar a atividade, que passa de 0:00 para "A seguir". `arrumar(emCurso:)` corre ao abrir a app e sempre que ela entra ou sai do ecrã: apaga qualquer atividade que não seja do treino a decorrer, para nunca ficar uma presa na Dynamic Island.

**`Partilhado/BotoesAtividade.swift`** define os dois botões da Live Activity, "Marcar série" e "+30 s". Também pertence aos dois alvos, mas por outra razão: a extensão desenha os botões e a app executa-os. Um `LiveActivityIntent` corre sempre no processo da app; se ela estiver fechada, o iOS arranca-a em segundo plano, sem a mostrar. Por isso a base de dados fica onde estava e não é preciso um App Group (uma pasta partilhada entre a app e a extensão). O ficheiro não conhece o código da app: chama duas funções guardadas em `BotoesAtividade`, que a app preenche ao arrancar.

**`Treinar/AcoesAtividade.swift`** é o que essas funções fazem: marcar a série e começar o descanso, ou somar 30 segundos, e depois acertar a notificação e a Live Activity. Cada botão leva a posição da série que estava escrita no ecrã; se ela já não for a próxima, o toque é ignorado. Sem isso, dois toques seguidos marcavam duas séries. Usa o mesmo `mainContext` dos ecrãs, por isso a app mostra logo a série marcada.

**`Treinar/SerieSeguinte.swift`** responde a "qual é a próxima série?" e "quanto se descansa?". Estava dentro do `TreinoAtivoView`; saiu para o ecrã e os botões usarem a mesma regra.

**`Treinar/Atalhos.swift`** é o atalho "Começar treino" (App Intents), para a Siri, o Spotlight e o botão de Ação. A ação corre antes de a app estar pronta, por isso só deixa um pedido em `UserDefaults`, e o `TreinarView` vê-o e começa a próxima rotina.

**`Treinar/TreinarView.swift`** é o ecrã inicial. Está montado como um painel: uma saudação com a data, um cartão grande com o treino de hoje (a rotina feita há mais tempo, com os exercícios e o tempo estimado) e, por baixo, uma grelha de quatro cartões pequenos (`Mosaico`): os últimos 7 dias, as semanas seguidas, o mês e o último treino. O cartão dos 7 dias usa `SorrisoSemana`, que desenha o arco do logo num `Canvas`, partido em sete troços (azul nos dias com treino) e com a pedra no fim, em hoje. Conta os últimos sete dias e não a semana do calendário, para à segunda-feira o arco não aparecer vazio. Os cartões do mês e do último treino abrem o histórico e o detalhe do treino. Nada disto é guardado: é tudo calculado a partir dos treinos que o `@Query` devolve. A ligação entre treino e rotina faz-se pelo `uuid` da rotina (`routineID`), por isso mudar-lhe o nome não a "esquece". Só carrega os últimos 400 treinos (`fetchLimit`), que chegam para todas as contas do ecrã. Um treino a decorrer é simplesmente um `Workout` com `endedAt == nil`. Como já está na base de dados, fechar a app a meio não perde nada. Daqui abrem-se dois ecrãs diferentes para o mesmo tipo (`Workout`): o treino a decorrer e o detalhe de um treino antigo. Uma `NavigationStack` só aceita um destino por tipo, por isso o treino antigo vai embrulhado numa struct, `TreinoAntigo`, e o caminho passa a ser um `NavigationPath`, que aceita tipos misturados. O título é um `Menu` com um `Picker`: tocas e escolhes qualquer rotina; a escolha fica em `escolhida`. A sugestão (`sugerir`) desempata por ordem alfabética, para não saltar entre rotinas quando nenhuma foi feita. Com um treino a decorrer, o cartão mostra "Continuar treino" e "Descartar e escolher outra rotina": sair do treino com a seta para trás não o termina, e sem esse botão quem começava uma rotina por engano ficava preso nela.

**`Treinar/TreinoAtivoView.swift`** é o ecrã principal. Quatro decisões para reparares:

1. `CampoNumero` converte o texto a cada tecla. O `TextField` numérico da Apple só atualiza o valor quando o teclado fecha, e tocar logo em ✓ podia registar o peso antigo. Um campo vazio não é 0: enquanto não escreves, fica o valor antigo.
2. O fim do descanso fica guardado no próprio treino (`restEndsAt`), como uma hora e não como segundos que faltam. Assim a contagem continua certa se saíres da app ou ela fechar, e a notificação, a Live Activity e a barra dizem todas a mesma hora.
3. Ao terminar ou descartar, os dados só mudam em `onDisappear`, depois de o ecrã fechar. Apagar objetos que ainda estão a ser desenhados pode fazer a app ir abaixo.
4. `Campo` dá a cada campo um valor só seu para o foco do teclado. Com um `Bool` partilhado por todos, o teclado nem chegava a abrir.

O menu ⋯ de cada exercício tem ver recordes, mover, trocar, remover e a calculadora de discos. Um toque longo no número da série passa-a a aquecimento ("A").

**`Treinar/EscolherExercicioView.swift`** é a pesquisa de exercícios. Recebe uma função, `aoEscolher`, e por isso serve tanto para as rotinas como para o treino. Por cima da lista há uma fila de cápsulas com os grupos musculares (`filtroMusculos`), sempre à vista. Os exercícios dos últimos treinos aparecem primeiro, em "Recentes". A pesquisa (`Sinonimos.corresponde`) procura palavra a palavra ("supino halteres") no nome, no nome em inglês, nos sinónimos, no equipamento e também no grupo muscular, com outros nomes para cada grupo (`Sinonimos.grupos`): "biceps", "bíceps" ou "braços" encontram os curls.

## Exercício

**`Exercicio/ExercicioView.swift`** é o ecrã de um exercício: recordes, gráfico (Swift Charts, `LineMark` e `PointMark`), histórico, notas e descanso próprio. Nos exercícios criados por ti, também editas o nome e apagas. Apagar não estraga o histórico: cada série guarda uma cópia do nome (`exerciseName`). Abre pelo menu ⋯ no treino, por "Recordes" no detalhe de um treino, ou deslizando para a direita na lista de exercícios.

**`Exercicio/Recordes.swift`** faz as contas: 1RM estimado pela fórmula de Epley (peso × (1 + reps/30), só até 12 repetições, onde ainda é razoável), peso máximo, melhor série e evolução por treino. São funções puras, sem base de dados, por isso testam-se com números.

**`Exercicio/Discos.swift`** é a calculadora de discos, com um algoritmo guloso: põe sempre o maior disco que ainda cabe. Com os discos normais de um ginásio, isso dá o menor número de discos. **`CalculadoraDiscosView.swift`** desenha-os.

## Rotinas e Histórico

**`Rotinas/RotinasView.swift`** lista, cria e apaga (com confirmação). **`Rotinas/EditarRotinaView.swift`** edita. Cada exercício é um cartão (`ItemRotinaCartao`) com séries, intervalo de repetições, aquecimento, descanso e nota. Os números escrevem-se em caixas (`CaixaNumero`) com o teclado numérico: ao tocar, a caixa esvazia para escreveres logo, e ao sair o valor é acertado aos limites. O mínimo e o máximo das repetições validam-se ao sair da caixa: a que acabaste de escrever manda e a outra acerta-se. Numa `List`, os botões dentro de uma linha precisam de `.buttonStyle(.borderless)`, senão um toque dispara-os todos. Depois de mover ou apagar, `renumerar` volta a escrever os `order` de 0 em diante.

**`Historico/HistoricoView.swift`** agrupa os treinos por mês com `Dictionary(grouping:)` e mostra o detalhe de cada um. Com Editar, corriges a data, os pesos, as repetições e o aquecimento de um treino terminado. Apagar um treino pede sempre confirmação (`confirmarApagarTreino`), porque não tem volta. `LinhaTreino` é a linha de cada treino.

## Arranque

**`SisifoApp.swift`** abre a base de dados (`ModelContainer`) e entrega-a a todos os ecrãs. Se não conseguir, mostra `ErroArranqueView` em vez de ir abaixo. **`AlertaErro.swift`** é o alerta de erro partilhado pelos ecrãs. **`ContentView.swift`** são os três separadores, com a aparência escolhida nas Definições (`.preferredColorScheme`) e, no arranque, o ecrã de abertura por cima.

**`Abertura/AberturaView.swift`** é esse ecrã: o logo e uma barra que enche em 0,55 s. Não atrasa nada, porque os separadores carregam por baixo ao mesmo tempo. Antes dele, o iOS mostra o ecrã de arranque, definido em `Sisifo-Info.plist` (a cor `FundoAbertura` e a imagem `Logo`); a abertura desenha o mesmo logo no mesmo sítio. O logo é só o desenho do Sorriso, sem o quadrado do ícone, com uma versão preta para o modo claro e uma branca para o escuro, e a passagem não se vê. Com "Reduzir movimento" ligado no iPhone, a barra não anda. Se mudares o logo e o simulador continuar a mostrar o antigo ao abrir, é a cache do ecrã de arranque: o iOS guarda uma fotografia dele.

**`Definicoes/DefinicoesView.swift`** é uma `Form`, o componente da Apple para ecrãs de definições. Cada controlo está ligado a um `@AppStorage`, por isso mudar um valor guarda-o logo e atualiza os outros ecrãs que o leem. Os botões de exportar usam `ShareLink` com `FicheiroJSON` e `FicheiroCSV`, que seguem o protocolo `Transferable` e recebem uma função em vez do texto: o ficheiro só é gerado quando escolhes para onde o mandar, e não cada vez que o ecrã se desenha. Repor uma cópia usa `.fileImporter`, que abre o Ficheiros.

## Aspeto

**`Tema.swift`** é o sistema de design da app num só sítio: cores, medidas, tipos de letra e peças reutilizáveis. Se um valor aparece em dois ecrãs, vem daqui. A cor de destaque (azul Egeu) vem de `AccentColor`, em `Assets.xcassets`. Três coisas para reparares:

1. `.fundoSobrio()`, `.rotulo()` e `.vidroCapsula()` são funções numa `extension View`. É assim que em SwiftUI se dá um nome a um conjunto de modificadores que se repete.
2. `.vidroCapsula()` usa `if #available(iOS 26, *)`: Liquid Glass nos iPhones com iOS 26, um material desfocado nos mais antigos. O vidro fica só nos controlos que flutuam; o conteúdo é plano.
3. `Pictograma` empilha duas imagens em modo *template*, ou seja, sem cor própria: o corpo fica com a cor do texto e o equipamento com a cor de destaque. O modo escuro funciona sem imagens extra.

**`Pictogramas.xcassets`** tem os desenhos dos 189 exercícios. O nome de cada imagem é o `id` do exercício em `exercicios.json` (`prancha`), mais `-equip` para o equipamento. Não se desenham à mão: saem de `ferramentas/pictogramas/`, um gerador em Python. Cada pose é uma função em `poses.py` que monta a figura com ângulos das articulações (`figura.py` faz as contas de trigonometria). Para acrescentar um exercício: escreve-o no JSON, cria a pose com o mesmo `id` e corre `python3 ferramentas/pictogramas/exportar.py`. Os desenhos antigos saem iguais byte a byte, por isso o git só mostra os novos. Os exercícios criados por ti mostram um haltere.

## Testes

**`SisifoTests/GestorTreinoTests.swift`** testa as regras do treino e verifica que o modelo cumpre as regras do iCloud. **`SisifoTests/ExerciciosIniciaisTests.swift`** testa o catálogo, a pesquisa por sinónimos e confirma que todos os exercícios têm pictograma. **`SisifoTests/MelhoriasTests.swift`** testa a progressão, o aquecimento, mexer em exercícios a meio, a migração dos dados antigos, a cópia de segurança e as contas do 1RM e dos discos. **`SisifoTests/RevisaoTests.swift`** testa os bugs da revisão da v0.5 (a rotina sugerida no ecrã inicial, a cópia de segurança) e o intervalo de repetições: só sobe no topo, o aquecimento vem da rotina, os dados antigos e a cópia levam o intervalo. **`SisifoTests/ExportarCSVTests.swift`** confirma que o CSV só leva as séries feitas e respeita as regras do formato. Correm com ⌘U no Xcode, e cada teste usa uma base de dados só em memória.

**`.github/workflows/testes.yml`** é a receita que o GitHub segue a cada push: arranca um Mac alugado por minutos, descarrega o código e corre `xcodebuild test` num simulador. Se um teste falhar, o commit fica com um ✗ vermelho no GitHub. Chama-se integração contínua (CI). `CODE_SIGNING_ALLOWED=NO` dispensa a assinatura, porque no simulador não é precisa e esse Mac não tem o teu certificado.

## Letra que cresce

No ecrã inicial, `.letraPesada(34)` é um `ViewModifier` com `@ScaledMetric`: o 34 é o tamanho com a letra normal do iPhone e sobe com ela. `.font(.system(size: 34))` sozinho ficava sempre igual. Com os tamanhos de acessibilidade (`dynamicTypeSize.isAccessibilitySize`), `AnyLayout` troca as filas por colunas, porque letra enorme lado a lado não cabe.

## Para praticares

1. Fácil: acrescenta um exercício a `exercicios.json`. Porque é que aparece mesmo com a app já instalada, e o que acontece se depois lhe mudares o `id`? (Pista: `sincronizar`.)
2. Médio: mostra no Histórico quantos exercícios diferentes teve cada treino.
3. Difícil: escreve um teste para `adicionarSerie`.
