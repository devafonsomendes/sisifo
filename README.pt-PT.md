<img src="docs/icone.png" width="96" alt="Ícone do Sísifo: uma pista em forma de sorriso com uma pedra a rolar">

# Sísifo

*"Temos de imaginar Sísifo feliz."* (Camus)

**Registo de treino num toque, para iPhone.** Cada série já vem preenchida com o que levantaste da última vez. Fizeste o mesmo? Um toque em ✓ e está registado.

[English](README.md)

<p>
  <img src="docs/inicio.png" width="200" alt="Ecrã inicial com a rotina sugerida">
  <img src="docs/treino.png" width="200" alt="Treino ativo, com uma série feita e o descanso a contar">
  <img src="docs/rotina.png" width="200" alt="Editar uma rotina">
  <img src="docs/historico.png" width="200" alt="Histórico de treinos">
</p>

## Porquê

Queria um registo de treino que não atrapalhasse. As apps conhecidas são boas, mas fecham rotinas e exercícios próprios atrás de uma subscrição e pedem vários toques por série. O nome é a piada: como Sísifo, voltas a empurrar o mesmo peso todas as semanas. O Sísifo faz a troca ao contrário: sem conta, sem subscrição, sem nuvem, e registar uma série igual à da semana passada é um toque.

É também como estou a aprender desenvolvimento iOS nativo, por isso o código prefere clareza a esperteza e cada ficheiro está explicado no [guia do código](GUIA-DO-CODIGO.md).

## O que faz

- **Séries pré-preenchidas** com o peso e as repetições do último treino terminado desse exercício, ou com os alvos da rotina se não houver.
- **152 exercícios incluídos**, com pesquisa em português ou inglês e filtro por músculo, e criação de exercícios próprios. Cada exercício incluído tem o seu pictograma.
- **O dia num relance.** O ecrã inicial sugere a rotina feita há mais tempo e mostra a semana, o volume do mês e as semanas seguidas.
- **Rotinas** com ordem, séries e repetições alvo.
- **Séries por tempo** em exercícios como a prancha, registadas em segundos.
- **Treinos que não se perdem.** Um treino a decorrer está na base de dados desde o primeiro segundo; fechar a app a meio não perde nada.
- **Temporizador de descanso** que continua certo em segundo plano.
- **Histórico** por mês, com duração e volume total.
- **kg ou lb**, guardado sempre em kg.

## Tecnologia

SwiftUI e SwiftData, sem dependências externas, iPhone com iOS 17 ou mais recente. Testes com Swift Testing sobre uma base de dados em memória.

## Decisões técnicas

- **Plano separado do que aconteceu.** Um treino copia o que precisa da rotina, por isso editar a rotina não altera o histórico.
- **Regras fora dos ecrãs.** A lógica do treino está em `GestorTreino`, que não sabe nada de SwiftUI e por isso é testável.
- **"Da última vez" é uma consulta, não um campo.** Nunca há duas cópias dos dados a discordar.
- **Campos `order` explícitos**, porque as relações do SwiftData não mantêm a ordem.
- **Modelo pronto para iCloud.** O esquema cumpre as restrições do CloudKit, e um teste garante que continua a cumprir.

## Testes

16 testes que cobrem as regras que, se falhassem, estragavam dados sem ninguém reparar: pré-preenchimento, séries por fazer descartadas, editar a rotina sem mudar o histórico, apagar em cascata, séries por tempo, catálogo de exercícios atualizado sem duplicar, pictogramas de todos os exercícios, conversão kg/lb e compatibilidade com o CloudKit.

## Correr

Precisa de Xcode 26 ou mais recente (usa Liquid Glass onde existe, e continua a correr no iOS 17). Abre `Sisifo.xcodeproj` e carrega em ⌘R; os testes correm com ⌘U. Para instalar num iPhone, vê [INSTALAR.md](INSTALAR.md).

## A seguir

- [x] Exercícios, rotinas, treino ativo com séries preenchidas, histórico
- [ ] Progressão automática por exercício
- [ ] Gráficos de evolução e recordes
- [ ] Exportar para CSV
- [ ] Live Activity do descanso e widget do próximo treino
- [ ] Sincronização iCloud

## Licença

[MIT](LICENSE) © Afonso Mendes
