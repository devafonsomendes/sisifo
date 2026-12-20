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

**`Dados/ExportarCSV.swift`** transforma os treinos em texto CSV, uma linha por série feita. É uma função pura: recebe treinos e devolve texto, sem tocar em ecrãs nem em ficheiros, e por isso testa-se numa linha. Os textos com vírgulas ou aspas vão entre aspas, como manda o formato.

## Treinar

**`Treinar/GestorTreino.swift`** tem as regras: iniciar, preencher, marcar, terminar. Não sabe nada de ecrãs, e é por isso que dá para testar. É o ficheiro mais importante para perceberes bem. Repara em `ultimasSeries(de:)`: "o que fiz da última vez" é uma consulta, não um campo guardado, para nunca haver dois valores a discordar. Percorre os treinos do mais recente para o mais antigo, O(n) no número de treinos, o que chega bem para anos de uso pessoal.

**`Treinar/TreinarView.swift`** é o ecrã inicial. Sugere a rotina feita há mais tempo e mostra a semana, três números do mês e os três últimos treinos. Nada disto é guardado: é tudo calculado a partir dos treinos que o `@Query` devolve. A ligação entre treino e rotina faz-se pelo nome, por isso mudar o nome a uma rotina faz a app esquecer quando a fizeste pela última vez. Um treino a decorrer é simplesmente um `Workout` com `endedAt == nil`. Como já está na base de dados, fechar a app a meio não perde nada. Daqui abrem-se dois ecrãs diferentes para o mesmo tipo (`Workout`): o treino a decorrer e o detalhe de um treino antigo. Uma `NavigationStack` só aceita um destino por tipo, por isso o treino antigo vai embrulhado numa struct, `TreinoAntigo`, e o caminho passa a ser um `NavigationPath`, que aceita tipos misturados.

**`Treinar/TreinoAtivoView.swift`** é o ecrã principal. Quatro decisões para reparares:

1. `CampoNumero` converte o texto a cada tecla. O `TextField` numérico da Apple só atualiza o valor quando o teclado fecha, e tocar logo em ✓ podia registar o peso antigo.
2. `DescansoBarra` guarda a hora a que o descanso acaba, não os segundos que faltam. Assim a contagem continua certa se saíres da app.
3. Ao terminar ou descartar, os dados só mudam em `onDisappear`, depois de o ecrã fechar. Apagar objetos que ainda estão a ser desenhados pode fazer a app ir abaixo.
4. `Campo` dá a cada campo um valor só seu para o foco do teclado. Com um `Bool` partilhado por todos, o teclado nem chegava a abrir.

**`Treinar/EscolherExercicioView.swift`** é a pesquisa de exercícios. Recebe uma função, `aoEscolher`, e por isso serve tanto para as rotinas como para o treino.

## Rotinas e Histórico

**`Rotinas/RotinasView.swift`** lista, cria e apaga. **`Rotinas/EditarRotinaView.swift`** edita. Depois de mover ou apagar, `renumerar` volta a escrever os `order` de 0 em diante.

**`Historico/HistoricoView.swift`** agrupa os treinos por mês com `Dictionary(grouping:)` e mostra o detalhe de cada um. `LinhaTreino` é a linha de cada treino, usada também no ecrã inicial.

## Arranque

**`SisifoApp.swift`** abre a base de dados (`ModelContainer`) e entrega-a a todos os ecrãs. Se não conseguir, mostra `ErroArranqueView` em vez de ir abaixo. **`AlertaErro.swift`** é o alerta de erro partilhado pelos ecrãs. **`ContentView.swift`** são os três separadores, com a aparência escolhida nas Definições (`.preferredColorScheme`) e, no arranque, o ecrã de abertura por cima.

**`Abertura/AberturaView.swift`** é esse ecrã: o logo e uma barra que enche em 0,55 s. Não atrasa nada, porque os separadores carregam por baixo ao mesmo tempo. Antes dele, o iOS mostra o ecrã de arranque, definido em `Sisifo-Info.plist` (a cor `FundoAbertura` e a imagem `Logo`); a abertura desenha o mesmo logo no mesmo sítio. O logo é só o desenho do Sorriso, sem o quadrado do ícone, com uma versão preta para o modo claro e uma branca para o escuro, e a passagem não se vê. Com "Reduzir movimento" ligado no iPhone, a barra não anda. Se mudares o logo e o simulador continuar a mostrar o antigo ao abrir, é a cache do ecrã de arranque: o iOS guarda uma fotografia dele.

**`Definicoes/DefinicoesView.swift`** é uma `Form`, o componente da Apple para ecrãs de definições. Cada controlo está ligado a um `@AppStorage`, por isso mudar um valor guarda-o logo e atualiza os outros ecrãs que o leem. O botão de exportar usa `ShareLink` com `FicheiroCSV`, que segue o protocolo `Transferable`: o ficheiro só é escrito quando escolhes para onde o mandar.

## Aspeto

**`Tema.swift`** é o sistema de design da app num só sítio: cores, medidas, tipos de letra e peças reutilizáveis. Se um valor aparece em dois ecrãs, vem daqui. A cor de destaque (azul Egeu) vem de `AccentColor`, em `Assets.xcassets`. Três coisas para reparares:

1. `.fundoSobrio()`, `.rotulo()` e `.vidroCapsula()` são funções numa `extension View`. É assim que em SwiftUI se dá um nome a um conjunto de modificadores que se repete.
2. `.vidroCapsula()` usa `if #available(iOS 26, *)`: Liquid Glass nos iPhones com iOS 26, um material desfocado nos mais antigos. O vidro fica só nos controlos que flutuam; o conteúdo é plano.
3. `Pictograma` empilha duas imagens em modo *template*, ou seja, sem cor própria: o corpo fica com a cor do texto e o equipamento com a cor de destaque. O modo escuro funciona sem imagens extra.

**`Pictogramas.xcassets`** tem os desenhos dos 189 exercícios. O nome de cada imagem é o `id` do exercício em `exercicios.json` (`prancha`), mais `-equip` para o equipamento. Não se desenham à mão: saem de `ferramentas/pictogramas/`, um gerador em Python. Cada pose é uma função em `poses.py` que monta a figura com ângulos das articulações (`figura.py` faz as contas de trigonometria). Para acrescentar um exercício: escreve-o no JSON, cria a pose com o mesmo `id` e corre `python3 ferramentas/pictogramas/exportar.py`. Os desenhos antigos saem iguais byte a byte, por isso o git só mostra os novos. Os exercícios criados por ti mostram um haltere.

## Testes

**`SisifoTests/GestorTreinoTests.swift`** testa as regras do treino e verifica que o modelo cumpre as regras do iCloud. **`SisifoTests/ExerciciosIniciaisTests.swift`** testa o catálogo, a pesquisa por sinónimos e confirma que todos os exercícios têm pictograma. **`SisifoTests/ExportarCSVTests.swift`** confirma que o CSV só leva as séries feitas e respeita as regras do formato. Correm com ⌘U no Xcode, e cada teste usa uma base de dados só em memória.

## Para praticares

1. Fácil: acrescenta um exercício a `exercicios.json`. Porque é que aparece mesmo com a app já instalada, e o que acontece se depois lhe mudares o `id`? (Pista: `sincronizar`.)
2. Médio: mostra no Histórico quantos exercícios diferentes teve cada treino.
3. Difícil: escreve um teste para `adicionarSerie`.
