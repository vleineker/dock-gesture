# Contribuindo com o dock-gesture

Obrigado pelo interesse. O dock-gesture é pequeno de propósito: poucos gestos
e poucas ações. Mudança boa é a que deixa os gestos mais confiáveis ou o
código mais simples; gesto ou ação nova vale conversar numa issue antes.

## Preparar a máquina

Precisa de macOS 14 ou superior e do Command Line Tools. Não precisa de
Xcode.

```bash
xcode-select --install
git clone https://github.com/vleineker/dock-gesture.git
cd dock-gesture
./make-signing-cert.sh
```

O certificado local evita liberar a permissão de Acessibilidade a cada
build.

## Compilar e testar

```bash
./build.sh
build/dock-gesture.app/Contents/MacOS/dock-gesture --debug
```

Não há testes automáticos: o app depende do trackpad e da Dock de
verdade. O `--debug` imprime cada gesto reconhecido e é a forma de
conferir uma mudança.

O `./build.sh` só monta `build/dock-gesture.app`; ele não reinicia nem
atualiza o agente instalado. Para testar com o agente de verdade,
instalado para abrir no login, rode `./install.sh`: ele compila, copia o
pacote novo para `~/Applications/dock-gesture.app` e reinicia o agente a
partir de lá.

## Cuidados

- Nada de dependência nova.
- Chamadas a framework privado são carregadas com `dlopen` (toques em
  `Sources/Touch.swift`, Dock em `Sources/Dock.swift` e
  `Sources/Actions.swift`) e saem do jeito que entraram: o ocultamento da
  Dock sempre volta ao estado original, inclusive se o agente for
  encerrado.
- Mudança que move o cursor ou simula teclas precisa dizer, no pull
  request, em qual layout de telas foi testada.
- A janela de ajustes não usa `@State`: o macro não compila só com o
  Command Line Tools. Estado de tela vai num `ObservableObject`.
- Mensagens e documentação são em português do Brasil.

## Mandando uma mudança

1. Abra uma issue descrevendo o problema ou a ideia, se ainda não houver.
2. Crie uma branch a partir da `main`.
3. Commits em inglês, no formato conventional commits (`feat:`, `fix:`,
   `docs:`, `chore:`).
4. Rode `./build.sh` e use o gesto de verdade antes de abrir o pull
   request.
5. No pull request, diga o que mudou para quem usa e como você testou.

Ao contribuir, você concorda em licenciar sua contribuição sob a licença
MIT do projeto (`LICENSE`).
