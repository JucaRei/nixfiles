# ❄️ Comece aqui

Este repositório guarda **todas as configurações dos seus computadores**: aparência, programas, atalhos, monitores e ajustes do sistema.

Você **não precisa saber Nix** para as tarefas do dia a dia. O assistente `nx` mostra o caminho e faz o trabalho pesado.

---

## 🚀 Em 3 passos

> 🌟 Primeira vez nesta máquina? Rode `./scripts/nx start` para um diagnóstico guiado.

Abra um terminal na pasta do repositório:

```bash
cd ~/Documents/workspace/lab/nixfiles   # use a pasta onde você clonou
```

### 1. Veja o menu

```bash
./scripts/nx
```

O menu mostra tudo o que dá para fazer, sem decorar comandos.

### 2. Veja o seu computador

```bash
./scripts/nx status
```

Ele mostra o nome da máquina, o tema atual, os monitores e o caminho exato dos arquivos que você pode editar.

### 3. Aplique as mudanças

Depois de alterar algo:

```bash
./scripts/nx apply
```

O `apply` valida os arquivos, mostra o que mudou, **pede confirmação** e compila dentro do `nix-capped` (limite de CPU, RAM e swap) antes de aplicar.

> 💡 Se algo der errado, volte para a versão anterior com:
>
> ```bash
> ./scripts/nx undo
> ```

---

## 🗂️ Onde fica cada coisa

| O que você quer mudar | Arquivo | Comando amigável |
|---|---|---|
| Tema, cor, wallpaper, monitor, teclado | `home-manager/hosts/<máquina>/settings.nix` ou `nixos/hosts/<máquina>/settings.nix` | `./scripts/nx edit` |
| Programas instalados | `.../hosts/<máquina>/apps.nix` | `./scripts/nx apps` |
| Ajustes avançados de uma máquina | `.../hosts/<máquina>/avancado.nix` | editar manualmente |
| Registrar uma máquina nova | `hosts.nix` | `./scripts/nx new-host <nome>` |
| Ver todas as opções disponíveis | `docs/OPTIONS.md` | gerado por `nix build .#options-doc` |

Não sabe o nome da sua máquina? Rode `./scripts/nx status` ou `hostname`.

---

## 🛠️ Receitas de 1 minuto

### Trocar o tema

```bash
./scripts/nx tema
```

Escolha pelo número. Depois aplique com `./scripts/nx apply`.

### Trocar a cor de destaque

```bash
./scripts/nx cor roxo
```

Cores aceitas: `red`, `orange`, `yellow`, `green`, `teal`, `cyan`, `blue`, `purple`, `pink` (ou em português: vermelho, laranja, amarelo, verde, turquesa, ciano, azul, roxo, rosa).

### Trocar o papel de parede

```bash
./scripts/nx wallpaper /caminho/da/pasta/ou/imagem
```

### Ajustar o monitor

```bash
./scripts/nx monitor
```

O assistente pergunta nome, largura, altura e taxa de atualização.

### Instalar um programa

```bash
./scripts/nx apps add firefox
```

Para procurar o nome certo:

```bash
./scripts/nx apps search navegador
```

Para remover:

```bash
./scripts/nx apps remove firefox
```

### Ver o que mudou antes de aplicar

```bash
./scripts/nx diff
./scripts/nx apply --dry-run
```

---

## 🧭 Se algo deu errado

```bash
./scripts/nx doctor
```

O diagnóstico explica o problema em português e diz o que fazer. Se precisar, veja também:

- [Erros comuns e como resolver](docs/ERROS-COMUNS.md)
- [Comandos do nx](docs/COMANDOS-NX.md)
- [Guia rápido](docs/GUIA-RAPIDO.md)

Se o sistema não inicia mais, o roteiro de recuperação está em:

```bash
./scripts/nx rescue
```

Os logs de cada aplicação ficam em `.nx-logs/`. Os backups automáticos ficam em `.nx-backups/`.

---

## 📚 Documentação

| Documento | Para quê |
|---|---|
| [docs/GUIA-RAPIDO.md](docs/GUIA-RAPIDO.md) | Receitas passo a passo para o dia a dia |
| [docs/COMANDOS-NX.md](docs/COMANDOS-NX.md) | Todos os comandos do assistente |
| [docs/INSTALACAO.md](docs/INSTALACAO.md) | Instalar o Nix, Home Manager ou NixOS do zero |
| [docs/HOSTS.md](docs/HOSTS.md) | Lista de máquinas e particularidades de cada uma |
| [docs/ERROS-COMUNS.md](docs/ERROS-COMUNS.md) | Mensagens de erro traduzidas e soluções |
| [docs/GLOSSARIO.md](docs/GLOSSARIO.md) | Palavras do mundo Nix explicadas sem jargão |
| [docs/REFERENCIA/ARQUITETURA.md](docs/REFERENCIA/ARQUITETURA.md) | Referência técnica para quem quer entender o interior |
| [AGENTS.md](AGENTS.md) | Regras para agentes de IA que mexem no repositório |

---

## ✅ Regras de segurança

- O `nx apply` **sempre pede confirmação** (use `--yes` só quando tiver certeza).
- Use `--dry-run` para simular sem aplicar nada.
- Use `./scripts/nx undo` para voltar à geração anterior.
- O agente de IA **não** roda `switch`, `sudo` nem faz commit sem pedido explícito.
- Nunca edite `flake.lock` à mão.

Pronto. Se estiver perdido, rode `./scripts/nx` e escolha uma opção do menu. 🙂
