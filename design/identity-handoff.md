# Handoff de identidade visual: dock-gesture

Escrito em 2026-12-01 para a sessão de design que vai criar o molde
padronizado de ícones e logos dos quatro apps (dock-gesture, Gota,
BatteryBar e finance-app) a partir do design system do vleineker.com.
Este arquivo cobre o dock-gesture e resume o estado dos outros três.

## O app

O dock-gesture liga gestos do trackpad a ações do macOS. O uso principal
é mostrar a Dock escondida com um toque duplo de um dedo, sem clicar.
Também dispara Mission Control, Mostrar a Mesa, Janelas do App e Apps.

É um agente de barra de menus em Swift, para macOS 14 ou superior, com
cerca de 520 linhas, sem dependências, compilado com `swiftc`. Público no
GitHub sob licença MIT, release v1.0, instalado compilando com
`./install.sh`. Hoje é um binário solto (`build/dock-gesture`), sem
pacote `.app`, sem `Info.plist` e sem nenhum arquivo de imagem.

O app é pequeno de propósito e precisa continuar assim. A identidade
entra sem tela nova, sem dependência e sem peso.

## Onde a identidade aparece

O app tem quatro superfícies, e nenhuma delas é uma tela própria grande:

- **Ícone na barra de menus:** hoje o SF Symbol `hand.tap`, de uma cor
  só, com cerca de 18 pt, no claro e no escuro.
- **Janela de ajustes:** formulário nativo de 580 pt de largura, com
  cinco linhas e o título "dock-gesture", sem barra própria.
- **Lista de Acessibilidade dos Ajustes do Sistema:** hoje mostra o
  ícone genérico de executável, entre 16 e 32 pt.
- **README no GitHub:** só texto, em português, visto no claro e no
  escuro.

A lista de Acessibilidade importa: todo usuário passa por ela na
instalação, e é onde o app hoje parece menos confiável.

## O que o app precisa

1. **Ícone do app** (`AppIcon.icns`, de 16 a 1024 px). Aparece na lista
   de Acessibilidade, no Finder e no aviso de permissão. Precisa ler bem
   a 16 px.
2. **Ícone da barra de menus.** Um desenho de uma cor só, em modelo
   (template), que o macOS pinta de claro ou escuro. Pode continuar o
   `hand.tap` ou virar um desenho próprio no mesmo traço do ícone do app.
3. **Logo do app**, "√dock-gesture", claro e escuro, em SVG. Vai no topo
   do README e no rodapé da janela de ajustes.
4. **Crédito e link.** O texto "um app √vleineker · código aberto", com
   link para o vleineker.com, no rodapé da janela de ajustes. No README,
   a linha "Um app [vleineker](https://vleineker.com)" sob o logo.
5. **Aviso de versão nova.** Uma linha na janela de ajustes e um item no
   menu do ícone, só quando houver release mais nova. Precisa de texto,
   de cor de destaque e de um estado visual discreto.
6. **Cor e tipografia.** O azul da marca como cor de destaque da janela
   (`accent`: `#1d69b5` no claro, `#8ccfff` no escuro) e a Instrument
   Sans, se a sessão de design confirmar que ela cabe num formulário
   nativo do macOS.

## Limites

- Sem telas novas. Tudo cabe na janela de ajustes e no menu que existem.
- A janela continua um formulário nativo (`Form` com `.formStyle(.grouped)`).
  O design não redesenha os controles do sistema.
- A janela de ajustes não pode usar `@State`: o app compila só com o
  Command Line Tools. Nada de animação além de troca de cor.
- Textos em português do Brasil, impessoais, sem exclamação e sem emoji,
  como pede o brand book.
- Arquivos entregues em SVG, mais o `.icns` gerado. Fontes embutidas no
  pacote, nunca de CDN.

## Sugestões da análise

- **Ícone próprio por app, não a gralha.** O brand book aprova a cabeça
  da gralha como ícone "nos apps", mas com ela os quatro apps ficam
  iguais na lista de Acessibilidade e no Finder. A sugestão é um desenho
  por app, todos na mesma construção: mesma grade, mesmo traço, mesmas
  duas cores (`azul` `#1d69b5` e `papel` `#f4f5f7`, ou `ceu` `#7cc4ff`).
  O Gota já tem um par nesse formato (`design/icon/AppIcon-blue-on-white.svg`
  e `AppIcon-white-on-blue.svg`) e serve de ponto de partida.
- **Desenho do dock-gesture:** um toque de dedo sobre a barra da Dock, ou
  só o toque duplo (dois arcos). Precisa sobreviver a 16 px, então no
  máximo duas formas.
- **Raio do ícone:** o design system proíbe raio acima de 8 px e pílula,
  mas o ícone de app do macOS usa o quadrado arredondado do sistema. O
  molde precisa dizer qual regra vale para o `.icns`.
- **Ícone da barra de menus:** o design system proíbe bibliotecas de
  ícones. O SF Symbol é do sistema, não uma biblioteca de terceiros, mas
  a sessão de design decide se ele fica ou se cada app ganha um desenho
  próprio de barra.
- **Logo com hífen:** "√dock-gesture" é o primeiro nome de app com
  hífen e com "d" no começo. O `build-logo.py` confere o primeiro glifo
  contra a borda do braço da raiz, então esse nome precisa ser testado.
- **Aviso de versão:** copiar o comportamento do Gota (`UpdateChecker.swift`,
  60 linhas): consulta a última release no GitHub no máximo uma vez a
  cada 24 horas e fica calado em erro. O molde define o texto e a
  aparência da linha para os quatro apps.
- **Pacote `.app`:** ícone, versão e fontes dependem de o app virar um
  pacote com `Info.plist`, como o Gota e o BatteryBar já são. Isso é
  trabalho de código, fora da sessão de design, mas o design precisa
  saber que hoje não há onde pendurar o ícone.

## Estado dos quatro apps

| Ponto | dock-gesture | Gota | BatteryBar | finance-app |
| --- | --- | --- | --- | --- |
| Crédito e link | falta | falta | falta | previsto, ver nota |
| Ícone do app | falta | tem | falta | só favicon |
| Logo "√nome" | falta | falta | falta | existe no site |
| Aviso de versão | falta | tem | falta | não conferido |
| Cores e tipografia | falta | azul do sistema | falta | ver nota |

Nota do finance-app: o crédito está previsto no brief de redesenho dele,
e a camada de app do design system foi escrita para ele. O código não
foi lido, então nada dessa coluna está confirmado.

## Decisões abertas para a sessão de design

- Ícone próprio por app ou a cabeça da gralha.
- Fundo do ícone: azul sobre papel ou papel sobre azul, e se é o mesmo
  nos quatro.
- Ícone da barra de menus: SF Symbol ou desenho próprio.
- Instrument Sans dentro de formulário nativo do macOS, ou só no logo.
- Texto exato do aviso de versão nova.

## Fontes e premissas

- Código lido em 2026-12-01: `Sources/*.swift`, `build.sh`, `install.sh`
  e `README.md` deste repo.
- Design system: repo `vleineker-site`, pasta `design-system/`
  (`tokens.json` é a fonte dos valores; `brand-book.md`,
  `02-camada-de-app.md`, `components/AppCredit/README.md`,
  `brand/symbol-root.md`, `tools/build-logo.py`). Os valores de cor
  acima vieram de um relatório de agente sobre `tokens.json`, não de
  leitura direta: conferir no arquivo antes de usar.
- A tabela de `02-camada-de-app.md` traz valores mais antigos que
  `tokens.json`, segundo o mesmo relatório.
- Gota e BatteryBar: repos `water-tracker` e `battery-bar`, conferidos
  por listagem de arquivos e busca de texto.
- finance-app: só busca de texto, sem leitura do código.
