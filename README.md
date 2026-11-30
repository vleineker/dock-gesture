# dock-gesture

Mostra a Dock escondida do macOS com um gesto no trackpad: por padrão, um
toque duplo com um dedo, sem clicar. Também há dois dedos da borda
esquerda para o centro, espelhando o gesto da borda direita que abre a
Central de Notificações.

Um agente em Swift, sem Dock nem ícone, para macOS 14 ou superior. Dois
arquivos de código, sem dependências, e compila direto com `swiftc`, sem
Xcode.

## Uso

- Com a Dock em ocultamento automático, toque duas vezes no trackpad com
  um dedo, sem clicar. A Dock aparece sem selecionar nenhum ícone.
- Ela some quando o cursor sai dela, ou depois de 4 segundos se você não
  for até ela.
- Com mais de uma tela, a Dock aparece na tela onde está o cursor.
- Com um app em tela cheia, a Dock também aparece, mas com o Finder
  selecionado (veja Limitações).

Gestos, escolhidos no `./install.sh` (por exemplo, `./install.sh edge2`):

- `dtap1` (padrão): toque duplo com um dedo, sem clique físico. Pensado
  para "Tocar para clicar" desligado; com ele ligado, todo clique duplo
  por toque também mostra a Dock.
- `edge2`: dois dedos da borda esquerda para o centro.
- `tap3`: toque rápido com três dedos.
- `swipe4up`: quatro dedos para cima (conflita com o Mission Control).

## Instalar

Precisa do Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/vleineker/dock-gesture.git
cd dock-gesture
./make-signing-cert.sh   # opcional, uma vez só
./install.sh
```

O `install.sh` compila, instala o agente para abrir no login e o inicia.
Depois, libere `build/dock-gesture` em **Ajustes do Sistema > Privacidade e
Segurança > Acessibilidade** e reinicie o agente:

```bash
launchctl kickstart -k gui/$(id -u)/com.vleineker.dock-gesture
```

A permissão fica presa à assinatura do binário. O `make-signing-cert.sh`
cria um certificado local nas Chaves de login, e com ele a permissão
sobrevive a cada `./build.sh`. Sem o certificado, o binário é assinado
ad-hoc, e cada build exige liberar a permissão de novo.

Desinstalar: `./uninstall.sh`.

## Testar

```bash
./build.sh
build/dock-gesture --debug
```

O `--debug` imprime `dock!` a cada gesto reconhecido. Para testar outro
gesto, passe o modo: `build/dock-gesture edge2 --debug`. O agente instalado
grava em `/tmp/dock-gesture.log`, inclusive cada vez que muda a Dock de
tela. Para alargar a faixa que conta como borda esquerda (padrão: 12% da
largura do trackpad), use `EDGE_LIMIT=0.18`.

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
- **Tela cheia:** ali o macOS ignora o ocultamento desligado. Se a Dock
  não aparecer em meio segundo, o agente usa `Ctrl+F3` ("Mover o foco
  para a Dock").

## Limitações

- Em tela cheia, a Dock aparece com o Finder selecionado, porque o
  `Ctrl+F3` foca o primeiro ícone.
- No modo `edge2`, deslizar dois dedos na horizontal também é o gesto de
  voltar página no Safari e no Finder. Desligue "Deslizar entre páginas"
  nos ajustes do Trackpad se a volta de página atrapalhar.
- Ao mudar a Dock de tela, o cursor dá um pulo rápido até a borda.
- Funções privadas da Apple podem mudar numa atualização do macOS.
- Testado com a Dock embaixo; Dock na lateral não foi testada.

## Contribuir e licença

Como compilar e mandar mudanças: [`CONTRIBUTING.md`](CONTRIBUTING.md).
Código sob a licença MIT ([`LICENSE`](LICENSE)).
