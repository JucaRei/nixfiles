# 📖 Glossário em português claro

Palavras do mundo Nix explicadas sem jargão. Os nomes técnicos continuam em inglês, mas a explicação é em português.

---

## Nix

Linguagem e ferramenta que descreve o sistema como **receitas**. Em vez de instalar programas clicando, você escreve o que quer e o Nix monta tudo de forma reproduzível.

> Analogia: é como uma receita de bolo. A mesma receita, com os mesmos ingredientes, dá o mesmo bolo em qualquer cozinha.

## Nixpkgs

O grande catálogo de pacotes do Nix. É de onde vêm `firefox`, `htop`, `vscode` e milhares de outros programas.

## Flake

Arquivo mestre (`flake.nix`) que diz quais versões exatas das dependências usar. O `flake.lock` trava essas versões.

> Analogia: o flake é o índice do livro; o `flake.lock` é a edição exata de cada capítulo, para o livro não mudar sozinho.

## Derivação (derivation)

A receita de como baixar, compilar e montar um pacote. Cada programa instalado no Nix é uma derivação.

## Store (`/nix/store`)

O depósito onde o Nix guarda tudo o que já baixou ou compilou. Cada item tem um caminho único e imutável.

## Geração (generation)

Uma “fotografia” do sistema a cada vez que você aplica uma mudança. Se algo quebrar, você volta para a geração anterior.

```bash
./scripts/nx history
./scripts/nx undo
```

## Switch

O comando que compila e ativa uma nova configuração. No dia a dia, use `./scripts/nx apply`.

## Rollback

Voltar para a geração anterior. No assistente: `./scripts/nx undo` (ou o nome antigo `rollback`).

## Home Manager

Ferramenta que gerencia o **ambiente do usuário**: programas, dotfiles, tema, atalhos. Pode rodar sozinho em Fedora/Debian (standalone) ou junto com o NixOS.

## NixOS

Distribuição Linux inteira baseada em Nix. Gerencia sistema, kernel, drivers, serviços e usuários de forma declarativa.

## Standalone

Home Manager rodando sozinho em uma distro tradicional, sem NixOS. Ele cuida só da sua pasta de usuário.

## Host

O nome único de uma máquina. Exemplos: `anubis`, `nitro`, `rocinante`. Fica registrado em `hosts.nix`.

## Perfil (profile)

Conjunto de configurações compartilhado entre máquinas. Exemplos: `workstation` (desktop), `minimal` (leve), `vm` (máquina virtual).

## Módulo

Bloco reutilizável de configuração. Um módulo pode cuidar do tema, do BSPWM, do Firefox ou de uma opção do sistema.

## Opção (option)

Um ajuste declarativo com nome, tipo e descrição. Exemplo: `desktop.theme.name`, `my.apps.gui`, `desktop.monitors`.

## `settings.nix`

Arquivo simples da máquina, com tema, cor, wallpaper, monitores e opções do dia a dia. É o arquivo que um leigo pode editar.

## `apps.nix`

Arquivo simples da máquina, só com a lista de programas:

- `my.apps.cli`: programas de terminal;
- `my.apps.gui`: programas com janela;
- `my.apps.channel`: canal padrão do Nixpkgs (`stable` por padrão);
- `my.apps.channels`: canal por programa (ex.: `opencode-desktop = "unstable";`).

## `avancado.nix`

Arquivo para ajustes específicos e mais técnicos de uma máquina. Não é necessário para o dia a dia.

## `hosts.nix`

Registro central de todas as máquinas. Diz o nome, o desktop, se é VM, a versão de estado e o tipo de nixGL.

## `flake.lock`

Arquivo que trava as versões exatas das dependências. **Não edite à mão.** Use `./scripts/nx update` quando quiser atualizar.

## Overlay

Uma camada que modifica ou adiciona pacotes ao Nixpkgs sem alterar o catálogo original.

## nixGL

Camada que permite programas gráficos do Nix usarem a aceleração 3D da placa de vídeo em distros que não são NixOS.

No Home Manager standalone, programas em `my.apps.gui` recebem esse wrapper automaticamente.

## ISO

Imagem bootável do NixOS para instalar ou recuperar o sistema.

## VM (máquina virtual)

Computador simulado dentro de outro. Exemplos no repositório: `rocinante-vm`, `virtual`, `anubisvm`.

## `nx`

O assistente deste repositório. Mostra o caminho dos arquivos, troca tema, adiciona programas, aplica e desfaz mudanças.

```bash
./scripts/nx
```

## `nix develop`

Entra no ambiente de desenvolvimento do repositório, com `nx`, `home-manager`, `shellcheck` e outras ferramentas disponíveis.

## `nix flake check`

Valida o repositório inteiro. No dia a dia, use `./scripts/nx check` para rodar com limite de recursos.

## PAM

Sistema de autenticação do Linux. Em distros standalone, o bloqueador de tela precisa de arquivos em `/etc/pam.d/` e helpers em `/run/wrappers/bin/` para aceitar sua senha.

## Setuid

Permissão especial que permite a um programa fazer uma tarefa privilegiada (como validar sua senha) sem rodar tudo como root.

## Unfree

Pacote com licença que o Nixpkgs não distribui por padrão. Exige liberação explícita e consciente.

## Insecure

Pacote marcado como inseguro por ter vulnerabilidades conhecidas. Também exige liberação explícita.

---

Se uma palavra não estiver aqui, procure no [GUIA-RAPIDO.md](GUIA-RAPIDO.md) ou rode `./scripts/nx docs`.
