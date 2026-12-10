# dock-gesture

> **App congelado** até a consultoria andar (aviso de 10/12/2026): nada novo aqui sem o Vitor pedir.

Agente nativo em Swift para macOS 14+ que dispara ações do sistema com gestos no trackpad; o principal é mostrar a Dock escondida com um toque duplo de um dedo. Ícone na barra de menus e janela de ajustes no formato dos Ajustes do Trackpad. Público, MIT, sem dependências.

## Como roda e testa

```bash
./build.sh                  # gera build/dock-gesture.app, não mexe no app instalado
./install.sh                # compila, copia para ~/Applications e registra o LaunchAgent
./make-signing-cert.sh      # opcional, uma vez: certificado local para a Acessibilidade sobreviver aos builds
./uninstall.sh
```

Não há testes automáticos: valida-se usando o gesto no trackpad. Precisa do Command Line Tools, sem Xcode. Os ajustes ficam em `~/Library/Preferences/com.vleineker.dock-gesture.plist`.

## Notas no vault

`~/vault/Dock gesture.md` (decisões e backlog). O molde de identidade está em `design/identity-handoff.md`.

## Regras deste repo

- Nada de dependência nova.
- Frameworks privados (toques em `Sources/Touch.swift`, Dock em `Sources/Dock.swift` e `Sources/Actions.swift`) entram por `dlopen`, e o ocultamento da Dock sempre volta ao estado original, até se o agente for encerrado: deixar a Dock presa escondida estraga o Mac do usuário.
- A janela de ajustes não usa `@State`, porque o macro não compila só com o Command Line Tools; estado de tela vai num `ObservableObject`.
- Cada gesto vale para uma ação só; escolher um gesto em uso desliga a outra ação.
- Mudança que move o cursor ou simula teclas diz, no pull request, em qual layout de telas foi testada.
- O ícone da barra de menus é desenhado em código (`menuBarIcon()`), sem asset novo.
- Mensagens e docs em PT-BR; commits em inglês, conventional commits.
