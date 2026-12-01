# ❄️ Nixfiles

Configuração declarativa com **Nix Flakes** para **NixOS** e **Home Manager** (integrado e standalone).

> 👋 **Primeira vez aqui?** Abra o [**COMECE-AQUI.md**](COMECE-AQUI.md). Ele explica em 3 passos como usar o repositório sem saber Nix.

---

## ⚡ Comece pelo assistente

```bash
./scripts/nx          # menu amigável
./scripts/nx start    # primeiros passos e diagnóstico guiado
./scripts/nx status   # mostra sua máquina e os caminhos
./scripts/nx apply    # valida, mostra o diff e aplica com nix-capped
./scripts/nx undo     # volta para a geração anterior
./scripts/nx backup   # salva um snapshot do repositório
./scripts/nx restore  # volta o snapshot mais recente
```

O `nx` detecta automaticamente se a máquina é **NixOS** ou **Home Manager standalone**.

---

## 🗂️ Onde mexer

| Quero... | Arquivo |
|---|---|
| Trocar tema, cor, wallpaper ou monitor | `<home-manager\|nixos>/hosts/<host>/settings.nix` |
| Instalar ou remover programas | `<home-manager\|nixos>/hosts/<host>/apps.nix` |
| Ajustes avançados de uma máquina | `<home-manager\|nixos>/hosts/<host>/avancado.nix` |
| Registrar uma máquina | `hosts.nix` |
| Criar uma máquina nova | `./scripts/nx new-host <nome>` |

---

## 📚 Documentação

- [COMECE-AQUI.md](COMECE-AQUI.md) — porta de entrada para leigos
- [docs/GUIA-RAPIDO.md](docs/GUIA-RAPIDO.md) — receitas do dia a dia
- [docs/COMANDOS-NX.md](docs/COMANDOS-NX.md) — todos os comandos do assistente
- [docs/INSTALACAO.md](docs/INSTALACAO.md) — instalar do zero
- [docs/HOSTS.md](docs/HOSTS.md) — máquinas e particularidades
- [docs/ERROS-COMUNS.md](docs/ERROS-COMUNS.md) — erros traduzidos e soluções
- [docs/GLOSSARIO.md](docs/GLOSSARIO.md) — termos do Nix sem jargão
- [docs/REFERENCIA/ARQUITETURA.md](docs/REFERENCIA/ARQUITETURA.md) — referência técnica
- [AGENTS.md](AGENTS.md) — regras para agentes de IA

---

## 🧱 Estrutura

```text
flake.nix        # entradas e saídas do flake
hosts.nix        # registro central das máquinas
profiles/        # perfis compartilhados (home/ e nixos/)
lib/             # helpers, opções e auto-importação
nixos/           # configurações do sistema NixOS
home-manager/    # configurações do usuário
modules/         # módulos reutilizáveis
overlays/ pkgs/  # pacotes e modificações locais
scripts/         # utilitários (nx, nix-capped, check-settings)
templates/host/  # modelo para novas máquinas
docs/            # documentação
```

---

## ✅ Antes de aplicar

```bash
./scripts/nx start        # onboarding desta máquina
./scripts/nx doctor       # diagnóstico
./scripts/nx diff         # mudanças pendentes
./scripts/nx audit        # avalia todas as máquinas do flake
./scripts/nx apply --dry-run
```

O `nx apply` sempre pede confirmação. Use `--yes` apenas quando tiver certeza.

> 🔒 Segurança: o agente de IA não roda `switch`, `sudo` nem faz commit sem pedido explícito.

---

## 💿 Instalação e recuperação

```bash
./scripts/nx iso            # lista ou gera uma imagem ISO
./scripts/nx install HOST   # roteiro de instalação/reinstalação
./scripts/nx rescue         # roteiro de recuperação
./scripts/nx backup         # snapshot do repositório
./scripts/nx restore        # volta o snapshot mais recente
```

Detalhes em [docs/INSTALACAO.md](docs/INSTALACAO.md).
