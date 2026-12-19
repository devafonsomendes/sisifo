# App de registo de treino

App para iPhone que regista treinos de ginásio com o mínimo de toques. Cada série já vem preenchida com o peso e as repetições da última vez: se fizeste o mesmo, um toque em ✓ chega.

Feita em SwiftUI e SwiftData, sem dependências externas. Os dados ficam só no iPhone, sem conta nem subscrição.

<p>
  <img src="docs/treino.png" width="240" alt="Treino ativo, com uma série feita e o descanso a contar">
  <img src="docs/rotina.png" width="240" alt="Editar uma rotina">
  <img src="docs/historico.png" width="240" alt="Histórico de treinos">
</p>

## O que faz

- 42 exercícios incluídos, com pesquisa e filtro por músculo, e criação de exercícios próprios
- Rotinas com ordem, séries e repetições alvo
- Treino a partir de uma rotina ou vazio, que sobrevive a fechar a app a meio
- Temporizador de descanso
- Histórico por mês, com duração e volume total
- Pesos em kg ou lb

## Decisões técnicas

- **Plano separado do que aconteceu.** Um treino copia o que precisa da rotina, por isso editar a rotina não altera o histórico.
- **Regras fora dos ecrãs.** A lógica do treino está em `GestorTreino`, testada com uma base de dados em memória.
- **Modelo pronto para iCloud.** O esquema cumpre as restrições do CloudKit, e um teste garante que continua a cumprir.

O [guia do código](GUIA-DO-CODIGO.md) explica cada ficheiro.

## Correr

Precisa de Xcode 16 ou mais recente e iOS 17 ou mais recente. Abre `MinhaApp.xcodeproj` e carrega em ⌘R; os testes correm com ⌘U. Para instalar num iPhone, vê [INSTALAR.md](INSTALAR.md).

## Licença

[MIT](LICENSE)

## A seguir

- Progressão automática por exercício
- Gráficos de evolução e recordes
- Exportar para CSV
- Live Activity do descanso e sincronização iCloud
