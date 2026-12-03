# Attic — cache binário self-hosted

Cache binário privado do homelab (`10.10.10.66`), usado por **todas as máquinas
deste repositório** para duas coisas:

- **pull**: substituir builds por downloads quando o caminho já está no cache;
- **push**: publicar automaticamente o que foi construído localmente, para as
  outras máquinas não recompilarem.

Vale para **Home Manager standalone** (Debian/Fedora) e para **NixOS**: os dois
usam a mesma fila no estado do usuário. No NixOS, o hook do daemon é definido
pelo sistema; no standalone, por `scripts/attic-hook.sh`.

O servidor roda em LXC com Podman Compose no `transpeed-8k618-t`. A cache é
`attic:homelab` e o endpoint é `http://10.10.10.66:4561/homelab`.

> [!note] Publicação futura
> O plano é expor o Attic em um subdomínio. Enquanto isso, o endpoint é o IP da
> LAN. Ao trocar a URL, atualize `modules/home-manager/default.nix` e
> `modules/nixos/default.nix` (substituter) e o alias do cliente Attic.

## Arquitetura do push

```text
build local
   └─► daemon Lix/Nix executa post-build-hook (root)
          └─► setpriv → dono da fila (usuário)
                 └─► attic-push-enqueue  (queue + GC root)
                        └─► attic-push-worker (systemd --user)
                               └─► attic push attic:homelab <path>
                                      └─► filtro upstream (cache.nixos.org)
```

O `post-build-hook` só roda para builds locais (não para substitutos), é
síncrono e, se falhar, impede as builds seguintes do lote. Por isso o hook só
enfileira e nunca falha.

## Pull (substituter)

Já declarado no repositório para todas as máquinas:

| Módulo | O que faz |
|---|---|
| `modules/home-manager/default.nix` | `nix.settings.substituters` + `trusted-public-keys` (HM standalone) |
| `modules/nixos/default.nix` | idem para hosts NixOS |

Chave pública da cache (a que assina os NARs):

```text
homelab:j4Isq2m7uXSwLr0hZon1uFg7yml10VDXsyEsji735H0=
```

Se a cache for recriada, **atualize essa chave nos dois módulos**; caso
contrário todo download do cache falha na verificação de assinatura.

> [!warning] Cache privada e autenticação do pull
> Testado em 02/12/2026: o pull **funciona** em `nitro` (HM standalone) e
> `rocinante` (NixOS) com a cache privada. O daemon baixa do cache porque o
> usuário tem `netrc-file` em `~/.config/nix/nix.conf` (o módulo HM define) e é
> `trusted-user`; o daemon (root) lê o netrc `600` do usuário.
>
> A exceção são builds disparados **como root** (ex.: `sudo nixos-rebuild
> switch`): o cliente root não usa o netrc do usuário, recebe `401` e constrói
> localmente. Para cobrir esse caso, escolha um:
>
> 1. cache pública — `attic cache configure --public attic:homelab`; ou
> 2. credencial de sistema — `/etc/nix/netrc` (`600`, root) e
>    `netrc-file = /etc/nix/netrc` no `/etc/nix/nix.conf`.

## Servidor (rebuild do zero)

O servidor **não** vive neste repositório: é uma stack Podman Compose em
`services/attic/` do repositório `MyRepos/services`, rodando no LXC
`almadocker` (AlmaLinux 9.9, `10.0.3.114`) do `transpeed-8k618-t`
(`10.10.10.66`).

| Item | Valor |
|---|---|
| Orquestração | Podman 5.8.2 + podman-compose 1.5.0 (rootful) |
| Imagem | `ghcr.io/zhaofengli/attic:latest` (`aarch64`) |
| Banco | PostgreSQL 17 Alpine (`attic-db`), dados em `./data/postgres` |
| Storage | `/mnt/hd1/data/attic` (exFAT) → `/var/lib/attic` |
| Porta | `4561` no LXC; DNAT no Transpeed via `lxc-portforward.service` |
| Boot | `restart: unless-stopped` + `podman-restart.service` |

Passo a passo completo: `services/attic/README.md` (seções 4, 7 e 9) e a nota
`Attic — Servidor (Rebuild com Podman Compose)` no Obsidian.

Verificado em 02/12/2026: containers `healthy`, `attic-server 0.1.0`, cache
`attic:homelab` (prioridade 41, upstream `cache.nixos.org-1`), push do nitro e
do rocinante publicados (fila zerada) e pull do daemon funcionando nas duas
máquinas. **Exceção**: builds disparados como root (`sudo nixos-rebuild`) não
usam o netrc do usuário — ver o aviso acima.

## Push em máquina nova (Home Manager standalone)

Pré-requisitos: a máquina usa este repositório e tem `attic-client`.

1. **No servidor**, crie um token para a máquina (o token é secreto):

   ```bash
   sudo podman exec attic atticadm \
     -f /etc/attic/server.toml \
     make-token \
     --sub "<host>" \
     --validity "1y" \
     --pull "homelab" \
     --push "homelab"
   ```

2. **No host**, grave o token no netrc (modo `600`), no mesmo formato do netrc
   atual:

   ```bash
   install -m 600 /dev/null ~/.config/nix/netrc
   ```

   ```text
   machine 10.10.10.66
     login <token>
     password <token>
   ```

3. **No host**, cadastre o servidor e o alias no cliente Attic
   (`~/.config/attic/config.toml`), com o mesmo token:

   ```toml
   [servers.attic]
   endpoint = "http://10.10.10.66:4561/"

   [caches.attic:homelab]
   server = "attic"
   token = "<token>"
   ```

   O alias `attic:homelab` é o padrão usado pelo worker (`ATTIC_PUSH_CACHE`).

4. **No host**, aplique o Home Manager e instale o hook do daemon:

   ```bash
   home-manager switch --flake .#juca@<host>
   sudo ./scripts/attic-hook.sh install
   sudo ./scripts/attic-hook.sh test
   ```

   O `install` aponta o `post-build-hook` para um caminho imutável do Nix Store
   e cria a GC root `/nix/var/nix/gcroots/attic-push-hook`. Rode de novo depois
   de cada switch que reconstrua o pacote `attic-push`.

5. **Valide** com uma build local e acompanhe a fila:

   ```bash
   nix build .#attic-push --rebuild
   journalctl --user -u attic-push -f
   ```

O enfileiramento automático da geração do Home Manager só acontece onde
`~/.config/attic/config.toml` existe; nos demais hosts a fila fica vazia.

## Push em NixOS

`modules/nixos/attic-push.nix` é importado automaticamente por
`modules/nixos/default.nix` (via `lib.my.importDir`). Ele não tem estado próprio:

- `nix.settings.post-build-hook` aponta para `attic-push-hook-daemon`, que reduz
  privilégios para o usuário antes de enfileirar;
- a fila e o worker são os **mesmos** do Home Manager
  (`modules/home-manager/attic-push.nix`), no estado do usuário;
- `users.users.<user>.linger = true` mantém o gerenciador de usuário ativo para
  o worker drenar a fila mesmo sem login;
- uma regra `R /var/lib/attic-push` remove o estado root das versões antigas
  (libera as GC roots órfãs).

Ou seja: no NixOS basta o token estar no `~/.config/attic/config.toml` do
usuário (mesmo passo a passo da seção anterior). Não existe token de root.

## Operação

```bash
# estado da fila (sem modificar nada)
STATE="$HOME/.local/state/attic-push"
for dir in queue processing roots; do
  printf '%-12s ' "$dir:"
  find "$STATE/$dir" -mindepth 1 -maxdepth 1 \( -type f -o -type l \) 2>/dev/null | wc -l
done

# serviços (escopo de usuário)
systemctl --user status attic-push.service attic-push.path attic-push.timer
journalctl --user -u attic-push -f

# hook do daemon
sudo ./scripts/attic-hook.sh status
nix config show --store daemon | grep '^post-build-hook'
```

Estados da fila: `queue` (aguardando), `processing` (em andamento ou falhou) e
`roots` (GC roots que impedem o GC de apagar antes do upload). Um item em
`processing` é recuperado automaticamente na próxima execução; **não apague à
mão**.

### Semear o cache com o que já está construído

O hook só enxerga builds **novos**. Para publicar o que foi compilado antes do
hook existir (ex.: a geração atual de um host), enfileire o caminho:

```bash
export ATTIC_PUSH_STATE_DIR="$HOME/.local/state/attic-push"

# /run/current-system é symlink: o enqueue exige o caminho real de /nix/store
attic-push-enqueue "$(readlink -f /run/current-system)"

# NixOS com useUserPackages: o perfil do usuário é outro closure
attic-push-enqueue "$(readlink -e /etc/profiles/per-user/$USER)"
```

> [!note] Symlinks são ignorados
> `attic-push-enqueue` só aceita caminhos que começam com `/nix/store/`.
> Sempre passe `readlink -f`/`readlink -e`.

O worker faz o resto: percorre o closure, pula o que tem assinatura de upstream
e envia só o que é local. Em `rocinante` (2.901 paths no sistema) o processo
levou ~12 min, ~2,8 GB de RAM e publicou 715 objetos.

> [!warning] `nix path-info` mente por até 1 h
> Se você consultou um caminho no cache **antes** de publicá-lo, o Nix guarda o
> 404 em `narinfo-cache-negative-ttl` (padrão 1 h). Depois do push ele continua
> dizendo "does not exist in the store". Confira com:
>
> ```bash
> nix path-info --store http://10.10.10.66:4561/homelab \
>   --option narinfo-cache-negative-ttl 0 /nix/store/<path>
> ```
>
> `nix path-info /run/current-system` também não resolve o symlink contra um
> store remoto — passe sempre o caminho real.

## Filtro upstream

O worker usa o filtro padrão do Attic: caminhos assinados por uma chave
upstream são ignorados. A cache `homelab` hoje considera só
`cache.nixos.org-1`. Para também pular o que vem do `nix-community`, rode no
servidor (token com `configure_cache`):

```bash
attic cache configure attic:homelab \
  --upstream-cache-key-name cache.nixos.org-1 \
  --upstream-cache-key-name nix-community.cachix.org-1
```

Estar em `substituters` no cliente **não** configura o filtro do servidor.

## Segurança

- Tokens nunca vão para o git, para notas ou para logs. Ficam em
  `~/.config/nix/netrc` (`600`) e `~/.config/attic/config.toml`.
- O daemon executa o hook como root. Nunca aponte `post-build-hook` para
  `~/.nix-profile/bin/...`; use `scripts/attic-hook.sh`, que usa um caminho
  imutável do Nix Store protegido por GC root.
- O hook reduz privilégios com `setpriv` antes de tocar na fila; o daemon nunca
  lê o token do Attic.

## Solução de problemas

| Sintoma | Causa provável |
|---|---|
| `401 Unauthorized` ao puxar/enviar | netrc ausente, token expirado ou alias errado |
| `signature verification failed` ao puxar | chave pública desatualizada nos módulos |
| Hook não dispara | `post-build-hook` vazio ou caminho antigo; rode `scripts/attic-hook.sh install` (fora do NixOS) |
| Fila não drena no NixOS sem login | confirme `users.users.<user>.linger = true` |
| Disco cheio em `/var/lib/attic-push` | estado root de versões antigas; o módulo NixOS remove no próximo boot |
| Worker sempre falhando | item preso em `processing` sem rede/token; veja `journalctl --user -u attic-push` |
| Nada é publicado | caminho já assinado por upstream (comportamento esperado) ou fila vazia |

## Testes

```bash
nix build .#attic-push-tests
```

Cobrem hook com múltiplos `OUT_PATHS`, filtro upstream ativo, falha preservando
a fila, recuperação de `processing`, worker concorrente, entradas inválidas e
cache vazio. Também rodam no `nix flake check`.
