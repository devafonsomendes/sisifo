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

**`Dados/ExerciciosIniciais.swift`** lê `exercicios.json` em cada arranque e acrescenta os exercícios que faltarem, sem tocar nos teus. Correr duas vezes dá o mesmo que correr uma (é idempotente). Reconhece cada exercício pelo `id` do JSON, por isso nunca mudes um `id`. `Decodable` faz o Swift converter o JSON em structs sem escreveres o parser.

**`Dados/ExerciseKind.swift`** diz como se regista cada exercício: peso e repetições, peso do corpo ou tempo. Nos de tempo, a série usa `durationSeconds` e `reps` fica a 0. Na base de dados guarda-se o texto (`kindRaw`) e o código usa o enum (`kind`).

**`Dados/Peso.swift`** converte entre kg e lb. Os pesos ficam sempre guardados em kg e a conversão só acontece ao mostrar.

## Treinar

**`Treinar/GestorTreino.swift`** tem as regras: iniciar, preencher, marcar, terminar. Não sabe nada de ecrãs, e é por isso que dá para testar. É o ficheiro mais importante para perceberes bem. Repara em `ultimasSeries(de:)`: "o que fiz da última vez" é uma consulta, não um campo guardado, para nunca haver dois valores a discordar. Percorre os treinos do mais recente para o mais antigo, O(n) no número de treinos, o que chega bem para anos de uso pessoal.

**`Treinar/TreinarView.swift`** é o ecrã inicial. Um treino a decorrer é simplesmente um `Workout` com `endedAt == nil`. Como já está na base de dados, fechar a app a meio não perde nada.

**`Treinar/TreinoAtivoView.swift`** é o ecrã principal. Quatro decisões para reparares:

1. `CampoNumero` converte o texto a cada tecla. O `TextField` numérico da Apple só atualiza o valor quando o teclado fecha, e tocar logo em ✓ podia registar o peso antigo.
2. `DescansoBarra` guarda a hora a que o descanso acaba, não os segundos que faltam. Assim a contagem continua certa se saíres da app.
3. Ao terminar ou descartar, os dados só mudam em `onDisappear`, depois de o ecrã fechar. Apagar objetos que ainda estão a ser desenhados pode fazer a app ir abaixo.
4. `Campo` dá a cada campo um valor só seu para o foco do teclado. Com um `Bool` partilhado por todos, o teclado nem chegava a abrir.

**`Treinar/EscolherExercicioView.swift`** é a pesquisa de exercícios. Recebe uma função, `aoEscolher`, e por isso serve tanto para as rotinas como para o treino.

## Rotinas e Histórico

**`Rotinas/RotinasView.swift`** lista, cria e apaga. **`Rotinas/EditarRotinaView.swift`** edita. Depois de mover ou apagar, `renumerar` volta a escrever os `order` de 0 em diante.

**`Historico/HistoricoView.swift`** agrupa os treinos por mês com `Dictionary(grouping:)` e mostra o detalhe de cada um.

## Arranque

**`SisifoApp.swift`** abre a base de dados (`ModelContainer`) e entrega-a a todos os ecrãs. Se não conseguir, mostra `ErroArranqueView` em vez de ir abaixo. **`AlertaErro.swift`** é o alerta de erro partilhado pelos ecrãs. **`ContentView.swift`** são os três separadores.

**`Tema.swift`** junta as cores, medidas e tipos de letra, para não estarem espalhados pelos ecrãs. A cor de destaque vem de `AccentColor`, em `Assets.xcassets`.

## Testes

**`SisifoTests/GestorTreinoTests.swift`** testa as regras do treino e verifica que o modelo cumpre as regras do iCloud. **`SisifoTests/ExerciciosIniciaisTests.swift`** testa o catálogo. Correm com ⌘U no Xcode, e cada teste usa uma base de dados só em memória.

## Para praticares

1. Fácil: acrescenta um exercício a `exercicios.json`. Porque é que aparece mesmo com a app já instalada, e o que acontece se depois lhe mudares o `id`? (Pista: `sincronizar`.)
2. Médio: mostra no Histórico quantos exercícios diferentes teve cada treino.
3. Difícil: escreve um teste para `adicionarSerie`.
