<!-- markdownlint-disable MD033 MD041 -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="design/logo-dark.svg">
  <img src="design/logo.svg" alt="dock-gesture" height="40">
</picture>
<!-- markdownlint-enable MD033 -->

Um app [vleineker](https://vleineker.com). Gestos no trackpad que
disparam ações do macOS. O principal é mostrar a Dock escondida com um
toque duplo de um dedo, sem clicar; também dá para ligar Mission Control,
Mostrar a Mesa, Janelas do App e Apps.

**English:** dock-gesture is a macOS menu bar agent that triggers system
actions from trackpad gestures, such as revealing the hidden Dock with a
one-finger double tap. It requires macOS 14 or later and the Command Line
Tools, and it installs by cloning this repository and running
`./install.sh`. The rest of this README is written in Brazilian
Portuguese.

Um agente em Swift para macOS 14 ou superior, com um ícone na barra de
menus e uma janela de ajustes no formato dos Ajustes do Trackpad. Sem
dependências, e compila direto com `swiftc`, sem Xcode.

## Uso

Clique no ícone de mão na barra de menus e escolha **Ajustes de
Gestos…**. Cada linha é uma ação, com um menu para escolher o gesto que a
dispara, como na aba "Mais gestos" dos Ajustes do Trackpad.

Ações:

- **Mostrar a Dock** (padrão: tocar duas vezes com um dedo): revela a
  Dock em ocultamento automático, sem selecionar nenhum ícone, na tela
  onde está o cursor. Ela some quando o cursor sai dela, ou depois de 4
  segundos se você não for até ela.
- **Mission Control**, **Mostrar a Mesa** e **Janelas do App** (padrão:
  desligadas).
- **Apps** (padrão: desligada): abre o Apps no macOS 26 ou superior e o
  Launchpad no macOS 14 e 15.

Gestos:

- **Tocar duas vezes com um dedo**, sem clique físico. Pensado para
  "Tocar para clicar" desligado; com ele ligado, todo clique duplo por
  toque também dispara a ação.
- **Deslizar da borda esquerda com dois dedos** até o centro, espelhando
  o gesto da Central de Notificações na borda direita.
- **Deslizar da borda de baixo ou da borda de cima com dois dedos** até
  o centro.
- **Tocar com três dedos** ou **com quatro dedos.**
- **Tocar duas vezes com três dedos.** Com ele em uso, o toque simples
  com três dedos espera 0,35 s para ver se vem um segundo toque.

Ficaram de fora gestos que já são do macOS: deslizar da borda direita
(Central de Notificações), tocar duas vezes com dois dedos (zoom
inteligente) e deslizar com três ou quatro dedos.

Cada gesto vale para uma ação só. Escolher um gesto já em uso desliga a
outra ação. Os ajustes ficam em
`~/Library/Preferences/com.vleineker.dock-gesture.plist`.

## Instalar

Precisa do Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/vleineker/dock-gesture.git
cd dock-gesture
./make-signing-cert.sh   # opcional, uma vez só
./install.sh
```

O `install.sh` compila, copia o pacote para `~/Applications/dock-gesture.app`,
instala o agente para abrir no login a partir de lá e o inicia. Depois de
instalado, apagar ou mover a pasta do clone não afeta o agente. Libere
`~/Applications/dock-gesture.app` em **Ajustes do Sistema > Privacidade e
Segurança > Acessibilidade** e reinicie o agente:

```bash
launchctl kickstart -k gui/$(id -u)/com.vleineker.dock-gesture
```

A permissão fica presa à assinatura do app. O `make-signing-cert.sh`
cria um certificado local nas Chaves de login, e com ele a permissão
sobrevive a cada `./install.sh`. Sem o certificado, o app é assinado
ad-hoc, e cada instalação exige liberar a permissão de novo.

Vindo da v1.0, que era um binário solto, ou da v1.1/v1.1.1, que
instalavam a partir de `build/dock-gesture.app` dentro do clone: rode
`./install.sh` de novo, libere `~/Applications/dock-gesture.app` em
Acessibilidade e tire a entrada antiga (o binário solto ou
`build/dock-gesture.app`) da lista.

"Sair do dock-gesture", no ícone da barra de menus, encerra o agente até
o próximo login. Desinstalar: `./uninstall.sh`.

## Testar

```bash
./build.sh
build/dock-gesture.app/Contents/MacOS/dock-gesture --debug
```

O `--debug` imprime cada gesto reconhecido e cada ação disparada. Com o
agente já rodando, o mesmo comando com `--settings` só abre os ajustes
dele. O agente instalado grava em `/tmp/dock-gesture.log`, inclusive
cada vez que muda a Dock de tela. Para alargar a faixa que conta como
borda (padrão: 12% do trackpad), use
`EDGE_LIMIT=0.18`.

O `./build.sh` só monta `build/dock-gesture.app`; ele não toca no agente
instalado em `~/Applications`. Para atualizar o agente instalado, rode
`./install.sh`.

## Como funciona

- **Trackpad:** lê os toques pelo framework privado `MultitouchSupport`,
  carregado com `dlopen`.
- **Mostrar a Dock:** desliga por um instante o ocultamento automático
  com a função privada `CoreDockSetAutoHideEnabled` e religa quando o
  cursor chega na Dock. Atalhos de teclado dariam foco à Dock e
  selecionariam o primeiro ícone.
- **Várias telas:** o macOS só muda a Dock de tela quando o cursor
  encosta na borda inferior da outra tela. O agente faz esse toque num
  trecho da borda que não encosta em outra tela e devolve o cursor ao
  lugar.
- **Mission Control, Mesa e Janelas do App:** função privada
  `CoreDockSendNotification`, a mesma que a Dock usa.
- **Tela cheia:** ali o macOS ignora o ocultamento desligado. Se a Dock
  não aparecer em meio segundo, o agente usa `Ctrl+F3` ("Mover o foco
  para a Dock").
- **Aviso de versão nova:** ao abrir o menu ou os ajustes, no máximo uma
  vez a cada 24 horas, o agente consulta a última release em
  `api.github.com`. É o único acesso à rede, e nada é enviado além do
  pedido.

## Limitações

- Em tela cheia, a Dock aparece com o Finder selecionado, porque o
  `Ctrl+F3` foca o primeiro ícone.
- Deslizar da borda esquerda com dois dedos também volta a página no
  Safari e no Finder. Desligue "Deslizar entre páginas" nos ajustes do
  Trackpad se isso atrapalhar. Os gestos da borda de baixo e de cima
  também rolam a página um pouco.
- Ao mudar a Dock de tela, o cursor dá um pulo rápido até a borda.
- Funções privadas da Apple podem mudar numa atualização do macOS.
- Testado com a Dock embaixo; Dock na lateral não foi testada.

## Contribuir e licença

Como compilar e mandar mudanças: [`CONTRIBUTING.md`](CONTRIBUTING.md).
Código sob a licença MIT ([`LICENSE`](LICENSE)).
