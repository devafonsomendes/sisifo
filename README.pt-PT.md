<img src="docs/icone.png" width="96" alt="Ícone do Sísifo: uma pista em forma de sorriso com uma pedra a rolar">

# Sísifo

*"Temos de imaginar Sísifo feliz."* (Camus)

**Registo de treino num toque, para iPhone.** Cada série já vem preenchida com o que levantaste da última vez. Fizeste o mesmo? Um toque em ✓ e está registado.

[English](README.md)

<p>
  <img src="docs/inicio.png" width="200" alt="Ecrã inicial: o treino de hoje e uma grelha com os últimos 7 dias, a sequência, o mês e o último treino">
  <img src="docs/treino.png" width="200" alt="Treino ativo: aquecimento e uma série feitos, intervalo 6–10, descanso a contar">
  <img src="docs/rotina.png" width="200" alt="Editor de rotinas: séries, intervalo de repetições, aquecimento e descanso por exercício">
  <img src="docs/exercicio.png" width="200" alt="Ecrã do exercício: recordes e evolução do 1RM estimado">
</p>
<p>
  <img src="docs/historico.png" width="200" alt="Histórico de treinos por mês">
  <img src="docs/definicoes.png" width="200" alt="Definições: descanso, progressão e aspeto">
  <img src="docs/abertura.png" width="200" alt="Ecrã de abertura com o logótipo do Sísifo">
</p>
<p>
  <img src="docs/live-activity.jpg" width="420" alt="Live Activity no ecrã bloqueado: descanso a contar e a próxima série">
</p>

## Porquê

Queria um registo de treino que não atrapalhasse. As apps conhecidas são boas, mas fecham rotinas e exercícios próprios atrás de uma subscrição e pedem vários toques por série. O nome é a piada: como Sísifo, voltas a empurrar o mesmo peso todas as semanas. O Sísifo faz a troca ao contrário: sem conta, sem subscrição, sem nuvem, e registar uma série igual à da semana passada é um toque.

É também como estou a aprender desenvolvimento iOS nativo, por isso o código prefere clareza a esperteza e cada ficheiro está explicado no [guia do código](GUIA-DO-CODIGO.md).

## O que faz

- **Séries pré-preenchidas** com o peso e as repetições do último treino terminado desse exercício, ou com os alvos da rotina se não houver.
- **Dupla progressão com intervalo de repetições.** Cada exercício da rotina tem um intervalo (ex.: 8–12). Quando chegas ao topo em todas as séries, o peso já vem um degrau acima (2,5 kg por defeito, configurável ou desligável) e as repetições voltam ao fundo do intervalo.
- **Editor de rotinas.** Caixas para escrever as séries e o intervalo de repetições (mínimo e máximo, validados), séries de aquecimento, descanso e nota por exercício, e um resumo com séries e tempo estimado.
- **Escolhes qualquer rotina.** O ecrã inicial sugere a rotina feita há mais tempo, mas o título é um seletor e as outras rotinas aparecem logo abaixo do botão Começar.
- **Séries de aquecimento** (toque longo no número da série), que não contam para o volume, os recordes nem o próximo pré-preenchimento.
- **Descanso com o iPhone bloqueado.** Uma notificação avisa quando acaba, e uma Live Activity mostra a contagem e a próxima série no ecrã bloqueado e na Dynamic Island. Cada exercício pode ter o seu descanso.
- **Ecrã por exercício** com recordes, 1RM estimado (Epley), gráfico da evolução (Swift Charts), histórico e notas tuas ("banco no 4"), que aparecem durante o treino.
- **Mexer no treino a meio**: mover, trocar ou remover um exercício inteiro. Calculadora de discos nos exercícios com barra.
- **189 exercícios incluídos**, com máquinas de cardio, pesquisa em português, inglês ou pelos nomes do ginásio ("fly na máquina", "t-bar", "mesa flexora"), filtro por músculo, e criação de exercícios próprios. Cada exercício incluído tem o seu pictograma.
- **O dia num relance.** O ecrã inicial sugere a rotina feita há mais tempo e mostra a semana, os treinos e o volume do mês, as semanas seguidas e os três últimos treinos.
- **Rotinas** com ordem, séries e repetições alvo.
- **Séries por tempo** em exercícios como a prancha, registadas em segundos.
- **Treinos que não se perdem.** Um treino a decorrer está na base de dados desde o primeiro segundo; fechar a app a meio não perde nada.
- **Temporizador de descanso** que continua certo em segundo plano.
- **Histórico** por mês, com duração e volume total. Os treinos terminados editam-se (pesos, repetições, data) e apagar pede confirmação.
- **kg ou lb**, guardado sempre em kg.
- **Definições** para a unidade, a duração do descanso, começar o descanso sozinho, vibração, aparência clara ou escura e a animação de abertura.
- **Cópia de segurança em JSON** com treinos, rotinas, exercícios teus e notas, que se repõe sem duplicar (tudo tem um UUID). E **exportar para CSV**, para folhas de cálculo.
- **Atalho "Começar treino"** para a Siri, o Spotlight e o botão de Ação (App Intents).
- **Exercícios teus** editam-se e apagam-se; o histórico guarda uma cópia do nome.
- **Abertura rápida.** O logo e uma barra fina que enche em cerca de meio segundo, desenhados por cima do ecrã de arranque do iOS para a passagem não se notar.

## Tecnologia

SwiftUI e SwiftData, ActivityKit e WidgetKit (Live Activity), notificações locais, App Intents e Swift Charts, sem dependências externas, iPhone com iOS 17 ou mais recente. Testes com Swift Testing sobre uma base de dados em memória.

## Decisões técnicas

- **Plano separado do que aconteceu.** Um treino copia o que precisa da rotina, por isso editar a rotina não altera o histórico.
- **Regras fora dos ecrãs.** A lógica do treino está em `GestorTreino`, que não sabe nada de SwiftUI e por isso é testável.
- **"Da última vez" é uma consulta, não um campo.** Nunca há duas cópias dos dados a discordar.
- **Dados antigos acertados no arranque.** Campos novos (UUID das rotinas e treinos, nome do exercício copiado para cada série) são preenchidos por `Manutencao` em cada arranque, só onde ainda estão vazios. Os treinos de antes da v0.4 ligam-se à rotina pelo nome, uma vez.
- **Campos `order` explícitos**, porque as relações do SwiftData não mantêm a ordem.
- **Modelo pronto para iCloud.** O esquema cumpre as restrições do CloudKit, e um teste garante que continua a cumprir.

## Testes

56 testes que cobrem as regras que, se falhassem, estragavam dados sem ninguém reparar: pré-preenchimento, dupla progressão pelo intervalo de repetições, aquecimento criado pela rotina, aquecimento fora do volume, mover/trocar/remover exercícios a meio, migração dos dados antigos, cópia de segurança de ida e volta sem duplicar, contas do 1RM e dos discos, séries por fazer descartadas, editar a rotina sem mudar o histórico, apagar em cascata, séries por tempo, catálogo de exercícios atualizado sem duplicar, pictogramas de todos os exercícios, pesquisa por sinónimos, conversão kg/lb, exportação CSV e compatibilidade com o CloudKit.

## Correr

Precisa de Xcode 26 ou mais recente (usa Liquid Glass onde existe, e continua a correr no iOS 17). Abre `Sisifo.xcodeproj` e carrega em ⌘R; os testes correm com ⌘U, e o GitHub corre-os sozinho a cada push. Para instalar num iPhone, vê [INSTALAR.md](INSTALAR.md).

## A seguir

- [x] Exercícios, rotinas, treino ativo com séries preenchidas, histórico
- [x] Progressão (dupla progressão, opcional)
- [x] Gráficos de evolução e recordes
- [x] Exportar para CSV e cópia de segurança JSON
- [x] Live Activity do descanso e atalho "Começar treino"
- [x] Marcar a série e somar 30 s ao descanso a partir da Live Activity
- [ ] App em inglês
- [ ] Sincronização iCloud

## Licença

[MIT](LICENSE) © Afonso Mendes
