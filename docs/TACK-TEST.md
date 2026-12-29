# Teste de Migração para `tack` (`test/tack`)

Esta branch é uma prova de conceito (PoC) isolada substituindo o gerenciamento de inputs de `flake.nix`/`flake.lock` pelo [`manic-systems/tack`](https://github.com/manic-systems/tack) (`v2.0.0`), mantendo **compatibilidade dupla**:

1. **Modo Nix clássico (sem flakes):** via [default.nix](../default.nix) consumindo `import ./.tack`.
2. **Modo Flake compatível (sem `flake.lock`):** via shim [flake.nix](../flake.nix) com **zero `inputs`**, delegando tudo para `default.nix` + `.tack/`.

> **Escopo:** As branches `main` e `tests2` permanecem intactas usando flakes padrão (`github:`).

---

## O que foi alterado nesta branch

| Arquivo | Mudança |
| :--- | :--- |
| `.tack/pins.toml` | Declara os 15 inputs + `systems` (`[all_follow]`) com `recomposable = true`. |
| `.tack/pins.lock.json` | Lockfile gerado pelo `tack update` (substitui `flake.lock`). |
| `.tack/default.nix` | Resolver auto-gerado pelo `tack 2.0.0`. |
| `default.nix` | Ponto de entrada principal (expõe `inputs`, `nixosConfigurations`, `homeConfigurations`, `packages`, `devShells`, `overlays`, `formatter`, `checks`). |
| `flake.nix` | Shim mínimo de 12 linhas (zero `inputs`, remove `flake.lock`), preservando `nixos-rebuild --flake`, `home-manager --flake`, `nix flake check` e `scripts/nx`. |
| `flake.lock` | Removido (não há mais inputs no `flake.nix`). |
| `statix.toml` | Ignora `.tack/default.nix` (resolver upstream gerenciado pelo `tack`). |
| `scripts/nx` | `cmd_update` detecta `.tack/pins.toml` e chama `tack update` em vez de `nix flake update`. |
| `.forgejo/workflows/check.yml` | Valida tanto `nix-instantiate` (non-flake via `default.nix`) quanto `nix flake check` (shim) + `statix`/`deadnix`. |

---

## Achado técnico importante (`tack 2.0.0` + `mangowm/scenefx`)

Durante a validação de `homeConfigurations."juca@anubis"`, o `tack 2.0.0` apresentou um `stack overflow; max-call-depth exceeded` ao avaliar `mangowm -> scenefx -> flake-utils -> systems`:

- `scenefx` usa `flake-utils.lib.eachDefaultSystem` com `flake-utils.inputs.systems.follows = "systems"` (self-follow para `scenefx/systems`).
- No resolver `.tack/default.nix` (`mkFlakeResult`), `outputs // sourceInfo // { inputs = callerInputs; }` força `outputs` para WHNF ao ler `rootInputs.scenefx.inputs`, gerando recursão infinita.
- **Solução limpa aplicada em `.tack/pins.toml`:** adicionar `[inputs.systems]` (`github:nix-systems/default`) + `[all_follow] systems = "systems"`. Isso resolveu o loop imediatamente e ainda deduplicou 3 cópias redundantes de `systems` (`mangowm/scenefx`, `nixgl`, `nix4vscode`).

---

## Como testar localmente

### 1. Obter a CLI `tack` (opcional — não é necessária para avaliar/buildar!)

```bash
# Opção A: binário pré-compilado oficial v2.0.0
curl -fsSLO https://github.com/manic-systems/tack/releases/download/v2.0.0/tack-linux-amd64
chmod +x tack-linux-amd64

# Opção B: via nix run (usa cache.manic.systems quando disponível)
nix run github:manic-systems/tack -- --version
```

### 2. Comandos de gerenciamento com `tack`

```bash
tack tree                  # Mostra árvore completa de inputs e follows
tack look                  # Verifica atualizações upstream sem alterar o lock
tack update nixpkgs        # Atualiza apenas um input específico
tack freeze home-manager   # Congela um input contra updates em lote
tack undo                  # Desfaz a última alteração no pins.toml / pins.lock.json
```

### 3. Avaliar / Buildar SEM flakes (`default.nix`)

```bash
nix-build --no-out-link -A checks.x86_64-linux.fmt
nix-build --no-out-link -A checks.x86_64-linux.settings
nix-build --no-out-link -A checks.x86_64-linux.shellcheck
nix-build --no-out-link -A checks.x86_64-linux.nx-tests
nix-build --no-out-link -A packages.x86_64-linux.nx
nix-instantiate -A nixosConfigurations.rocinante.config.system.build.toplevel
```

### 4. Avaliar / Aplicar VIA shim `flake.nix` (compatível com `nx`)

```bash
nix flake check --keep-going --no-warn-dirty
./scripts/nx check
nixos-rebuild dry-build --flake .#rocinante
home-manager build --flake .#juca@anubis
```

---

## Notas para eventual adoção definitiva

- `.forgejo/workflows/flake-update.yml` ainda usa `nix flake update` — caso adote o `tack`, substituir por `tack update` (baixando o binário `tack-linux-amd64` verificado via `SHA256SUMS` ou empacotando `tack` em `pkgs/`).
- Se decidir não adotar o `tack`, basta descartar a branch:
  ```bash
  git branch -D test/tack
  git push origin --delete test/tack
  ```
