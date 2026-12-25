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
`attic:homelab` e é servida na LAN via Caddy (`http://attic.home.lan/homelab`) e
publicamente (`https://attic.jucalab.duckdns.org/homelab`).

> [!note] Endpoints: LAN + público (fallback)
> O substituter lista a LAN **primeiro** (rápida em casa) e o público como
> **fallback** (funciona fora de casa): `http://attic.home.lan/homelab` e
> `https://attic.jucalab.duckdns.org/homelab`. O público é servido por Nginx na
> borda OCI → Rathole → `10.10.10.66:4561`. Ambos já estão em
> `modules/home-manager/default.nix` e `modules/nixos/default.nix`
> (substituter), no `scripts/attic-onboard.sh` (endpoint + netrc com os dois
> hosts) e no alias do cliente Attic.

## Arquitetura do push

```text
build local
   └─► daemon Lix/Nix executa post-build-hook (root)
          └─► setpriv → dono da fila (usuário)
                 └─► attic-push-enqueue  (queue + GC root)
                        └─► attic-push-worker (systemd --user)
                               └─► attic push attic:homelab <path>
                                      └─► filtro upstream (cache.nixos.org, nix-community)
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

> [!note] Cache privada e autenticação do pull
> A cache é privada: ler exige token. Quem baixa é o daemon (root), que usa o
> `netrc-file` do `nix.conf` — o arquivo é `600` e pertence ao usuário, mas o
> root consegue lê-lo. Cada contexto usa um `nix.conf` diferente:
>
> | Contexto | Credencial |
> |---|---|
> | build do usuário (HM ou NixOS) | `~/.config/nix/nix.conf` do usuário (definido pelo módulo HM) |
> | `sudo nixos-rebuild switch` | `/etc/nix/nix.conf`; o módulo NixOS aponta para o mesmo `~/.config/nix/netrc` |
> | HM standalone com `sudo` | `/etc/nix/nix.conf`; `scripts/attic-hook.sh install` aponta para o mesmo netrc |
>
> Não é preciso tornar a cache pública nem duplicar o token. Se o arquivo ainda
> não existir (máquina sem onboarding), o Nix apenas segue sem credencial,
> recebe `401` e compila local.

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
`attic:homelab` (prioridade 41, upstream `cache.nixos.org-1` e
`nix-community.cachix.org-1`), push do nitro e do rocinante publicados (fila
zerada) e pull do daemon funcionando nas duas máquinas — inclusive de caminhos
semeados manualmente.

## Tutorial: adicionar uma máquina nova

Vale para **Home Manager standalone** e **NixOS** — muda só o passo do switch.
Pré-requisitos:

- a máquina já está registrada no repositório (`hosts.nix`) e faz `switch`
  normalmente — ver [GUIA-RAPIDO.md](GUIA-RAPIDO.md#10-criar-uma-máquina-nova);
- a máquina tem `attic-client` (vem do módulo `attic-push`).

### O que é criado para cada máquina

| Item | Escopo | Onde vive | Como surge |
|---|---|---|---|
| **token JWT** (a "chave" da máquina) | um por máquina | `~/.config/attic/config.toml` + `~/.config/nix/netrc` | `atticadm make-token` no servidor |
| chave de assinatura dos NARs | **global** | banco (`cache.keypair`) | automática com a cache |
| chave pública `homelab:…=` | **global** | `trusted-public-keys` nos módulos | copiada do `attic cache info` |

Ou seja: ao adicionar um host você cria **um token** para ele. As chaves de
assinatura são da cache e **nunca** são geradas por máquina.

### 1. Criar o token no servidor

O script imprime o comando com o host preenchido:

```bash
./scripts/attic-onboard.sh server-cmd anubis
```

Ou, direto do `almadocker` (`ssh alma-root`):

```bash
podman exec attic atticadm -f /etc/attic/server.toml make-token \
  --sub anubis \
  --validity 1y \
  --pull homelab \
  --push homelab
```

| Flag | Por quê |
|---|---|
| `--sub <host>` | nome da máquina (use o mesmo de `hosts.nix`); aparece na auditoria do servidor |
| `--validity 1y` | renovação anual; use `30d` para tokens temporários |
| `--pull homelab` | ler do cache (substituter) |
| `--push homelab` | publicar builds locais |
| `--delete` / `--configure-cache` | **não** dê a máquinas; são permissões de administração |

A saída é uma linha só, começando com `eyJ`. Ela **é** o segredo: não cole em
nota, chat, commit ou histórico do shell.

Se a máquina nova tiver SSH para o servidor, gere o token direto nela para ele
não tocar em disco intermediário:

```bash
ssh alma-root 'podman exec attic atticadm -f /etc/attic/server.toml \
  make-token --sub anubis --validity 1y --pull homelab --push homelab' \
  > /tmp/token-anubis.txt
chmod 600 /tmp/token-anubis.txt
```

### 2. Gravar o token na máquina

```bash
scripts/attic-onboard.sh install < /tmp/token-anubis.txt
shred -u /tmp/token-anubis.txt
```

O script confere o token no servidor **antes** de gravar (mostra o `sub`),
guarda backup dos arquivos anteriores e cria:

| Arquivo | Conteúdo | Modo |
|---|---|---|
| `~/.config/attic/config.toml` | `default-server = "attic"` + `[servers.attic]` com `endpoint` e `token` | `600` |
| `~/.config/nix/netrc` | `machine attic.home.lan` + `machine attic.jucalab.duckdns.org` (mesmo token nos dois) | `600` |

Conteúdo esperado (troque `<JWT>` pelo token):

```toml
# ~/.config/attic/config.toml
default-server = "attic"

[servers.attic]
endpoint = "https://attic.jucalab.duckdns.org"
token = "<JWT>"
```

```text
# ~/.config/nix/netrc
machine attic.home.lan
  password <JWT>

machine attic.jucalab.duckdns.org
  password <JWT>
```

Para conferir tudo de uma vez:

```bash
scripts/attic-onboard.sh check
```

### 3. Aplicar e verificar

| Tipo | Comando |
|---|---|
| HM standalone | `home-manager switch --flake .#juca@anubis` e, na **primeira vez**, `sudo ./scripts/attic-hook.sh install` |
| NixOS | `sudo nixos-rebuild switch --flake .#anubis` |

No standalone, o `install` (sudo) roda **uma única vez**: ele aponta o
`/etc/nix/nix.conf` para o caminho estável
`/nix/var/nix/gcroots/per-user/<user>/attic-push-hook-daemon/bin/attic-push-hook-daemon`
e cria a GC root. A partir daí, o Home Manager atualiza o alvo do symlink a
cada switch (ativação `attic-push-gcroot`) — **sem sudo**. O `status`
confere hook, GC root, `netrc-file` e a credencial de pull do daemon.

> [!note] Trade-off do caminho estável
> Com o symlink controlado pelo usuário, o usuário pode trocar qual binário
> do Nix Store o daemon executa como root. Em máquinas onde o usuário já é
> admin (tem sudo), o risco não aumenta. Em máquinas multiusuário
> administradas, prefira manter o caminho direto do Store no `nix.conf`
> (sudo a cada rebuild do pacote).

Valide o fluxo com uma build local:

```bash
nix build .#attic-push --rebuild
journalctl --user -u attic-push -f
```

E, de **outra** máquina, confirme que o caminho publicado é baixado:

```bash
nix path-info --store https://attic.jucalab.duckdns.org/homelab \
  --option narinfo-cache-negative-ttl 0 /nix/store/<path>
```

### 4. Renovar e revogar

- **Renovar**: gere outro token para o mesmo `--sub` e rode
  `scripts/attic-onboard.sh install` de novo (sobrescreve com backup).
- **Revogar um token**: JWT é stateless — não existe revogação individual. Para
  cortar todos de uma vez, troque o segredo `ATTIC_SERVER_TOKEN_RS256_SECRET`
  (arquivos `attic-rs256-*.pem`/`.b64` no servidor) e reinicie o container; todos
  os hosts precisam receber tokens novos. Isso **não** muda a chave pública dos
  NARs. Passo a passo em `services/attic/README.md` (rotação RS256).
- **Rotacionar a chave de assinatura dos NARs**
  (`attic cache configure --regenerate-keypair`) é outra coisa: muda a chave
  pública e exige atualizar `trusted-public-keys` nos dois módulos **e** em todos
  os clientes antes de qualquer pull.

### 5. Erros comuns ao adicionar um host

| Sintoma | Causa provável |
|---|---|
| `install` recusa o token | expirado, sem `--pull homelab` ou endpoint inacessível |
| `401` depois de gravar | relógio da máquina fora de hora (claim `nbf`), ou netrc sem `machine attic.home.lan`/`machine attic.jucalab.duckdns.org` |
| Build não aparece na fila | `~/.config/attic/config.toml` ausente (o hook ignora) ou build veio de substituto |
| `cache info` funciona, `nix build` não baixa | cache privada sem `netrc-file` no `nix.conf` do contexto (usuário × root) |
| Fila com item eterno em `processing` | token inválido ou rede; veja `journalctl --user -u attic-push` |

> [!important] Host sem token não enfileira
> O hook do daemon e o hook de activation do Home Manager só enfileiram quando
> `~/.config/attic/config.toml` existe. Sem isso o worker falharia em toda
> tentativa e a entrada ficaria presa em `processing`, segurando uma GC root e
> impedindo o GC de apagar o caminho.

## Push em NixOS

`modules/nixos/attic-push.nix` é importado automaticamente por
`modules/nixos/default.nix` (via `lib.my.importDir`). Ele não tem estado próprio:

- `nix.settings.post-build-hook` aponta para `attic-push-hook-daemon`, que reduz
  privilégios para o usuário antes de enfileirar;
- a fila e o worker são os **mesmos** do Home Manager
  (`modules/home-manager/attic-push.nix`), no estado do usuário;
- `users.users.<user>.linger = true` mantém o gerenciador de usuário ativo para
  o worker drenar a fila mesmo sem login;
- `nix.settings.netrc-file` aponta para o netrc do usuário, para o cliente root
  (`sudo nixos-rebuild switch`) conseguir baixar da cache privada;
- uma regra `R /var/lib/attic-push` remove o estado root das versões antigas
  (libera as GC roots órfãs).

Não existe hook de **activation** no NixOS: o `post-build-hook` já enfileira
cada derivação construída localmente **durante** o build, antes da ativação.
O que vem de substituto não precisa ser publicado.

Ou seja: no NixOS basta o token estar no `~/.config/attic/config.toml` do
usuário (mesmo passo a passo do tutorial acima). Não existe token de root.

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
> nix path-info --store https://attic.jucalab.duckdns.org/homelab \
>   --option narinfo-cache-negative-ttl 0 /nix/store/<path>
> ```
>
> `nix path-info /run/current-system` também não resolve o symlink contra um
> store remoto — passe sempre o caminho real.

## Filtro upstream

O worker usa o filtro padrão do Attic: caminhos assinados por uma chave
upstream são ignorados no push. Em 02/12/2026 a cache `homelab` considera:

```text
cache.nixos.org-1
nix-community.cachix.org-1
```

Para mudar, rode onde houver o cliente `attic` e um token com
`--configure-cache` **e** `--configure-cache-retention` (o `cache configure`
envia as duas configurações e o servidor exige as duas permissões):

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
- O hook reduz privilégios com `setpriv` antes de tocar na fila e **ignora
  builds quando não há token** (`~/.config/attic/config.toml` ausente). Sem
  isso a fila travaria e a GC root da entrada nunca seria liberada.
- O token só é lido pelo daemon como credencial HTTP (`netrc-file`) durante o
  pull; ele nunca é copiado para `/nix/store`, para a fila ou para logs.

## Solução de problemas

| Sintoma | Causa provável |
|---|---|
| `401 Unauthorized` ao puxar/enviar | netrc ausente, token expirado ou alias errado |
| `signature verification failed` ao puxar | chave pública desatualizada nos módulos |
| Hook não dispara | `post-build-hook` vazio ou GC root desatualizada; `scripts/attic-hook.sh status` mostra o que corrigir (no standalone, `sudo install` só na primeira vez) |
| Build não publica em máquina nova | sem token: o hook ignora e avisa `sem token`; rode o onboarding |
| `sudo nixos-rebuild` compila tudo | `netrc-file` ausente no `/etc/nix/nix.conf` (o módulo NixOS aplica no switch) ou netrc sem token |
| Fila não drena no NixOS sem login | confirme `users.users.<user>.linger = true` |
| Disco cheio em `/var/lib/attic-push` | estado root de versões antigas; o módulo NixOS remove no próximo boot |
| Worker sempre falhando | item preso em `processing` sem rede/token; veja `journalctl --user -u attic-push` |
| Nada é publicado | caminho já assinado por upstream (comportamento esperado) ou fila vazia |

## Testes

```bash
nix build .#attic-push-tests
```

Cobrem hook com múltiplos `OUT_PATHS`, filtro upstream ativo, falha preservando
a fila, recuperação de `processing`, worker concorrente, entradas inválidas,
cache vazio e o hook do daemon ignorando hosts sem token. Também rodam no
`nix flake check`.
