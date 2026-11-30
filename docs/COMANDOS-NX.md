# ⌨️ Comandos do `nx`

O `nx` é o assistente do repositório. Ele detecta a máquina atual, encontra o arquivo certo e traduz os erros mais comuns.

Você pode chamá-lo de duas formas:

```bash
./scripts/nx            # menu interativo
./scripts/nx <comando>  # comando direto
```

Dentro de `nix develop` (ou com `direnv` ativo), o comando `nx` também está no `PATH`:

```bash
nx status
```

---

## Comandos principais

### `nx` / `nx menu`

Abre o menu interativo com as tarefas do dia a dia.

```bash
./scripts/nx
```

### `nx start`

Guia os primeiros passos nesta máquina: confere se o host está registrado, se os arquivos existem e se o Home Manager (ou `sudo`) está disponível. No fim, mostra a ordem recomendada de comandos.

```bash
./scripts/nx start
```

### `nx status`

Mostra o computador atual, sistema, usuário, caminhos dos arquivos, tema, cor, monitores e quantidade de programas.

```bash
./scripts/nx status
```

### `nx edit [settings|apps]`

Abre o arquivo simples da máquina no editor (`$EDITOR`, `nano` ou `vi`).

```bash
./scripts/nx edit          # settings.nix
./scripts/nx edit apps     # apps.nix
```

Antes de abrir, cria um backup em `.nx-backups/`. Se a sintaxe ficar inválida, oferece restaurar o backup.

### `nx doctor`

Faz um diagnóstico em português:

- Nix e flakes instalados;
- Home Manager ou `sudo` disponível;
- host registrado em `hosts.nix`;
- arquivos existentes e com sintaxe válida;
- tema e wallpaper existentes;
- espaço em `/nix/store`.

```bash
./scripts/nx doctor
```

### `nx apply [opções]`

Valida, mostra o diff, pede confirmação e aplica. O switch roda dentro do **`nix-capped`**, com limite de CPU, RAM e swap.

```bash
./scripts/nx apply
./scripts/nx apply --dry-run     # só simula (também via nix-capped)
./scripts/nx apply --yes         # não pergunta (use com certeza)
./scripts/nx apply --backup      # Home Manager: renomeia conflitos com -b backup
```

Em máquinas com pouca memória, combine com o modo econômico:

```bash
NX_LOW_MEMORY=1 ./scripts/nx apply
```

Se o `nix-capped` não estiver disponível, o `nx` avisa e executa o comando normalmente.

Logs ficam em `.nx-logs/apply-<data>.log`.

### `nx undo` (ou `rollback`)

Volta para a geração anterior.

```bash
./scripts/nx undo
./scripts/nx rollback   # nome antigo, mantido por compatibilidade
```

### `nx history` (ou `list-generations`)

Lista as gerações salvas.

```bash
./scripts/nx history
./scripts/nx list-generations   # nome antigo
```

### `nx diff [--full]`

Mostra as mudanças pendentes no git.

```bash
./scripts/nx diff
./scripts/nx diff --full
```

### `nx restore [arquivo]`

Restaura o backup mais recente **da máquina atual** (ou um arquivo específico de `.nx-backups/<máquina>/`).

```bash
./scripts/nx restore
```

Os backups ficam separados por máquina em `.nx-backups/<host>/`.

---

## Aparência

### `nx tema [nome]`

Lista as paletas ou troca o tema.

```bash
./scripts/nx tema
./scripts/nx tema dracula
```

### `nx cor [nome]`

Troca a cor de destaque.

```bash
./scripts/nx cor roxo
./scripts/nx cor blue
```

Aceita nomes em português e inglês.

### `nx themes`

Lista apenas as paletas disponíveis, indicando a atual.

```bash
./scripts/nx themes
```

### `nx wallpaper [caminho]`

Troca a pasta ou imagem de papel de parede.

```bash
./scripts/nx wallpaper /home/juca/Pictures/Wallpapers
```

### `nx monitor`

Ajusta o monitor principal de forma guiada.

```bash
./scripts/nx monitor
```

> ⚠️ Substitui a lista inteira por um monitor. Para múltiplos monitores, edite `settings.nix` à mão.

---

## Programas

### `nx apps` / `nx apps list`

Lista os programas do `apps.nix` da máquina, separados em CLI e GUI.

```bash
./scripts/nx apps
./scripts/nx apps list
```

### `nx apps search <termo>`

Busca no catálogo local `data/programas.tsv`.

```bash
./scripts/nx apps search navegador
./scripts/nx apps search notas
```

### `nx apps add <nome> [canal]`

Adiciona um programa ao `apps.nix`.

```bash
./scripts/nx apps add firefox
./scripts/nx apps add opencode-desktop unstable
```

O canal é opcional e usa `stable` por padrão. Canais disponíveis: `stable`, `unstable`, `oldstable` e `older`.

O comando:

1. confere o catálogo local para saber se é CLI ou GUI;
2. se não conhecer, pergunta;
3. define o canal do programa (perguntando no modo interativo);
4. tenta confirmar o nome no Nixpkgs;
5. valida a sintaxe do `apps.nix` depois de salvar.

> ℹ️ `apps add` e `apps remove` regravam o `apps.nix` no formato padrão (com as duas listas). Comentários manuais dentro do arquivo podem ser perdidos; para preservá-los, edite à mão com `./scripts/nx edit apps`.

Para pular a confirmação no Nixpkgs:

```bash
NX_SKIP_VALIDATE=1 ./scripts/nx apps add meu-pacote
```

### `nx apps channel <nome> <canal>`

Muda o canal do Nixpkgs usado por um programa já instalado.

```bash
./scripts/nx apps channel opencode-desktop unstable
```

Para voltar ao canal padrão da máquina (`stable`, salvo se `my.apps.channel` for outro), use o nome desse canal.

### `nx apps remove <nome>`

Remove um programa do `apps.nix`.

```bash
./scripts/nx apps remove firefox
```

---

## Manutenção

### `nx audit [--skip-iso]`

Avalia todas as `homeConfigurations` e `nixosConfigurations` do flake, sem construir nada. Mostra o tempo de cada host e aponta erros de avaliação.

```bash
./scripts/nx audit
./scripts/nx audit --skip-iso   # ignora as imagens ISO (mais rápido)
```

### `nx check`

Roda `nix flake check --no-build` com limite de 50% de CPU, 50% de RAM e até 60% de swap.

```bash
./scripts/nx check
NX_LOW_MEMORY=1 ./scripts/nx check
```

### `nx update`

Atualiza o `flake.lock`.

```bash
./scripts/nx update
```

> Só rode quando quiser atualizar dependências. Não edite `flake.lock` à mão.

### `nx new-host <nome>`

Cria uma máquina nova a partir de `templates/host/` e registra em `hosts.nix`.

```bash
./scripts/nx new-host meu-pc
```

### `nx search <pacote>`

Pesquisa no Nixpkgs.

```bash
./scripts/nx search firefox
```

### `nx docs`

Mostra os caminhos da documentação.

```bash
./scripts/nx docs
```

### `nx version`

Mostra a versão do assistente.

```bash
./scripts/nx version
```

### `nx help`

Mostra a ajuda resumida.

```bash
./scripts/nx help
```

---

## Variáveis de ambiente

| Variável | Efeito |
|---|---|
| `NX_HOST=nome` | Usa outra máquina em vez do `hostname` atual |
| `EDITOR=comando` | Editor usado pelo `nx edit` |
| `NX_LOW_MEMORY=1` | Modo econômico nas verificações (40% CPU / 40% RAM) |
| `NX_SKIP_VALIDATE=1` | Não confere o pacote no Nixpkgs ao adicionar |

Exemplos:

```bash
NX_HOST=nitro ./scripts/nx status
EDITOR=micro ./scripts/nx edit
NX_LOW_MEMORY=1 ./scripts/nx check
```

---

## O que o `nx` altera

| Comando | Arquivo alterado |
|---|---|
| `tema`, `cor`, `wallpaper`, `monitor` | `settings.nix` da máquina |
| `apps add/remove` | `apps.nix` da máquina |
| `new-host` | `hosts.nix` e a nova pasta em `templates/host/` |
| `edit` | O arquivo escolhido (com backup antes) |
| `apply`, `undo`, `history` | Nada no repositório; atuam no sistema/usuário |
| `restore` | Restaura um arquivo a partir de `.nx-backups/` |

Backups e logs são ignorados pelo git (`.nx-backups/`, `.nx-logs/`).
