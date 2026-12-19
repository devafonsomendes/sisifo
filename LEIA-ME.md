# MinhaApp: projeto base iOS (SwiftUI)

Está em `~/projects/MinhaApp`. É um esqueleto genérico: um ecrã com um botão e um contador. Serve para confirmares que consegues compilar e pôr uma app no teu iPhone. Quando escolheres a ideia, trocas o ecrã.

## 1. Abrir no Xcode
1. No Finder, vai a `projects/MinhaApp` e faz duplo clique em `MinhaApp.xcodeproj`.
2. Do lado esquerdo vês a pasta `MinhaApp` com os ficheiros `.swift`. O ecrã está em `ContentView.swift`.
3. Abre `ContentView.swift` e, à direita, aparece a pré-visualização (Canvas). Se não aparecer: menu Editor > Canvas.

## 2. Conta Apple (não precisas de pagar para começar)
- **Grátis (Apple ID normal):** dá para correr a app no TEU iPhone. Limites: a app deixa de abrir ao fim de 7 dias (voltas a carregar no Run e fica boa outra vez), e não podes publicar na App Store.
- **Apple Developer Program (99 €/ano):** só precisas quando quiseres pôr a app na App Store ou no TestFlight para amigos testarem. Não pagues já.

Para ligar a conta: Xcode > Settings (⌘,) > Accounts > botão **+** > Apple ID > entra com o teu.

## 3. Assinatura (o passo onde toda a gente tropeça)
1. Clica no projeto azul **MinhaApp** no topo da barra esquerda.
2. Em TARGETS escolhe **MinhaApp**, separador **Signing & Capabilities**.
3. Deixa ligado "Automatically manage signing" e em **Team** escolhe o teu nome (Personal Team).
4. Se der erro de "bundle identifier" já usado, muda o **Bundle Identifier** para algo único, por exemplo `com.teunome.minhaapp2`.

## 4. Correr no simulador (mais fácil, sem cabos)
No topo da janela, ao lado do botão ▶, escolhe um iPhone (ex.: "iPhone 16") e carrega em ▶ (ou ⌘R).

## 5. Correr no teu iPhone
1. Liga o iPhone ao Mac por cabo (da primeira vez convém cabo; depois pode ser por Wi‑Fi). Desbloqueia-o e aceita "Confiar neste computador".
2. No iPhone: Definições > Privacidade e segurança > **Modo de programador** > ligar. O iPhone reinicia e pede para confirmar. (Esta opção só aparece depois de ligares o iPhone ao Xcode uma vez.)
3. No Xcode, no topo, escolhe o teu iPhone em vez do simulador e carrega em ▶.
4. Da primeira vez o iPhone vai recusar abrir a app. Vai a Definições > Geral > **VPN e gestão de dispositivos**, toca no teu Apple ID e em **Confiar**. Volta a carregar em ▶.

## 6. Quando tiveres a ideia: mudar o nome
- **Nome que aparece debaixo do ícone:** TARGETS > MinhaApp > Build Settings > procura "Display Name" e muda "Minha App".
- **Título dentro da app:** `AppConfig.swift`.
- **Nome do projeto inteiro:** clica no nome "MinhaApp" na barra esquerda (projeto azul), carrega Enter, escreve o nome novo e aceita o que o Xcode propõe renomear.
- **Ícone:** arrasta uma imagem 1024×1024 PNG para `Assets.xcassets` > AppIcon.

## Problemas comuns
- *"Untrusted Developer"* no iPhone: passo 5.4.
- *"Failed to register bundle identifier"*: muda o Bundle Identifier (passo 3.4).
- *"Developer Mode disabled"*: passo 5.2.
- A app deixou de abrir passados uns dias: normal com conta grátis, volta a correr pelo Xcode.
