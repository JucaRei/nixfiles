# 💻 Instalação

Este guia cobre três situações:

1. você já usa Linux e quer só o **Home Manager standalone**;
2. você quer instalar o **NixOS** do zero;
3. você só quer **entrar no ambiente de desenvolvimento** deste repositório.

> ⚠️ Os comandos com `sudo` e `switch` são executados **por você**. O agente de IA não aplica mudanças no sistema sem pedido explícito.

---

## 1. Pré-requisitos

- Linux x86_64 (as configurações atuais são para `x86_64-linux`).
- Acesso à internet na primeira execução (para baixar o Nix e os pacotes).
- O repositório clonado:

```bash
git clone <url-do-repositorio> nixfiles
cd nixfiles
```

---

## 2. Instalar o Nix

### Opção A — Instalador oficial (multi-usuário)

```bash
sh <(curl -L https://nixos.org/nix/install) --daemon
```

Depois de instalar, feche e abra o terminal.

### Opção B — Determinate Nix (já vem com flakes)

```bash
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
```

### Conferir se funcionou

```bash
nix --version
```

---

## 3. Habilitar flakes e o comando `nix`

Crie ou edite `~/.config/nix/nix.conf`:

```conf
experimental-features = nix-command flakes
```

Confira:

```bash
nix show-config | grep experimental-features
```

O `./scripts/nx doctor` também avisa se os flakes não estiverem habilitados.

---

## 4. Entrar no ambiente do repositório

O repositório tem um shell de desenvolvimento com `nx`, `home-manager`, `shellcheck`, `statix`, `deadnix` e outras ferramentas:

```bash
nix develop
```

Se estiver com `direnv` instalado, basta rodar uma vez:

```bash
direnv allow
```

A partir daí, todo terminal dentro da pasta carrega o ambiente automaticamente.

---

## 5. Home Manager standalone (Fedora, Debian, Ubuntu, Arch…)

### 5.1. Descobrir o nome da máquina

```bash
hostname
```

O nome precisa estar registrado em `hosts.nix` na seção `home = { ... }`. Exemplos atuais:

- `anubis`
- `nitro`
- `virtual`
- `virtualvm`
- `fedora`
- `anubisvm`

Se a máquina for nova:

```bash
./scripts/nx new-host nome-da-maquina
```

### 5.2. Primeiro switch

Dentro de `nix develop`:

```bash
home-manager switch --flake .#juca@nome-da-maquina -b backup
```

O `-b backup` renomeia arquivos que já existiam em `$HOME` em vez de falhar por conflito. Use-o no primeiro switch.

Depois, os próximos switches podem ser feitos pelo assistente:

```bash
./scripts/nx apply
```

### 5.3. Verificar

```bash
./scripts/nx doctor
./scripts/nx status
```

---

## 6. NixOS completo

> Esta seção é um roteiro resumido. Para detalhes de partição, boot e hardware, consulte a documentação oficial do NixOS.

### 6.1. Antes de instalar

1. Registre a máquina em `hosts.nix` na seção `nixos = { ... }` (ou use `./scripts/nx new-host`).
2. Tenha em mãos o `hardware-configuration.nix` gerado na máquina de destino.
3. Copie esse arquivo para `nixos/hosts/<maquina>/hardware-configuration.nix`.
4. Importe-o no `default.nix` da máquina:

```nix
{
  imports = [
    ./settings.nix
    ./apps.nix
    ./hardware-configuration.nix
    ./avancado.nix
  ];
}
```

### 6.2. Instalar

No ambiente live do NixOS:

```bash
nixos-generate-config --root /mnt
# copie /mnt/etc/nixos/hardware-configuration.nix para o repositório

nixos-install --flake .#nome-da-maquina
```

### 6.3. Aplicar mudanças depois

```bash
./scripts/nx apply
```

ou, manualmente:

```bash
sudo nixos-rebuild switch --flake .#nome-da-maquina
```

### 6.4. Testar sem ativar no boot

```bash
sudo nixos-rebuild test --flake .#nome-da-maquina
sudo nixos-rebuild dry-build --flake .#nome-da-maquina
```

---

## 7. Imagens ISO e recuperação

### 7.1. Gerar uma ISO

O `hosts.nix` declara ISOs genéricas (`isos = [ ... ]`) e ISOs dedicadas (ex.: `iso-rocinante`).

```bash
./scripts/nx iso            # lista as ISOs disponíveis
./scripts/nx iso xfce4      # gera iso-xfce4
./scripts/nx iso rocinante  # gera iso-rocinante
```

A imagem final fica em `./result/iso/`. Também é possível construir direto:

```bash
nix build .#nixosConfigurations.iso-xfce4.config.system.build.isoImage
```

### 7.2. Gravar em pendrive

> ⚠️ Confira o dispositivo com `lsblk` antes. O `dd` apaga tudo no destino.

```bash
sudo dd if=result/iso/ARQUIVO.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

### 7.3. Instalar em outra máquina com `nixos-anywhere`

Com a máquina de destino acessível por SSH (live ISO ou sistema existente):

```bash
nixos-anywhere --flake .#nome-da-maquina root@IP-DA-MAQUINA
```

### 7.4. Recuperar um NixOS que não inicia

1. No GRUB, escolha uma geração anterior.
2. Se o sistema inicia, volte com `sudo nixos-rebuild --rollback switch`.
3. Se não inicia, use uma ISO de recuperação, monte o sistema e entre com `nixos-enter`:

```bash
sudo mount /dev/sda2 /mnt
sudo mount /dev/sda1 /mnt/boot
sudo nixos-enter --root /mnt
```

O roteiro completo também aparece em `./scripts/nx rescue`.

> O `nx` mostra os comandos, mas **não executa** `sudo`, `nixos-anywhere`, `nixos-install` nem `dd`.

---

## 8. Casos especiais

### Máquina com pouca RAM

Use o modo econômico nas verificações:

```bash
NX_LOW_MEMORY=1 ./scripts/nx check
```

### VM ou host com GPU híbrida

- `nitro` (Intel + NVIDIA otimizado): mantenha `nixGLType = "intel";` em `hosts.nix`.
- `rocinante` (MacBook com NVIDIA legada): usa boot legado/CSM e driver 340. Não troque para `hardware.nvidia`.
- Em Home Manager standalone, programas GUI passam pelo `nixGLWrapper` automaticamente quando declarados em `apps.nix`.

### Bloqueio de tela em distro standalone

O bloqueador (i3lock/hyprlock) precisa de helpers PAM em `/run/wrappers/bin/`. O roteiro completo está na seção **PAM e wrappers setuid** de [REFERENCIA/ARQUITETURA.md](REFERENCIA/ARQUITETURA.md).

---

## 9. Problemas na instalação

| Problema | Solução |
|---|---|
| `experimental Nix feature 'flakes' is disabled` | Adicione `experimental-features = nix-command flakes` em `~/.config/nix/nix.conf` |
| `home-manager: command not found` | Entre com `nix develop` ou instale com `nix profile install nixpkgs#home-manager` |
| `host '...' is not registered` | Registre a máquina em `hosts.nix` ou rode `./scripts/nx new-host` |
| Conflito de arquivos (`collision`) | Use `home-manager switch ... -b backup` no primeiro switch |
| Falta de espaço em `/nix/store` | Rode `sudo nix-collect-garbage -d` |
| GPU/OpenGL quebrado em distro standalone | Confira `nixGLType` em `hosts.nix` e veja [HOSTS.md](HOSTS.md) |

Mais mensagens em [ERROS-COMUNS.md](ERROS-COMUNS.md).
