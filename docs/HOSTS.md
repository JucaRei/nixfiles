# 🖥️ Máquinas (hosts) do Nixfiles

Cada computador tem um **nome de host** e uma pasta própria de configuração. O registro central fica em [`hosts.nix`](../hosts.nix).

Descubra a máquina atual com:

```bash
./scripts/nx status
# ou
hostname
```

---

## Máquinas Home Manager standalone

Rodam em uma distro tradicional (Fedora, Debian etc.) e gerenciam apenas o ambiente do usuário.

| Host | Distro | Desktop | Saída do flake | Pasta de configuração |
|---|---|---|---|---|
| `fedora` | Fedora | BSPWM (X11) | `homeConfigurations."juca@fedora"` | `home-manager/hosts/fedora/` |
| `anubis` | Fedora | MangoWM + Noctalia (Wayland) | `homeConfigurations."juca@anubis"` | `home-manager/hosts/anubis/` |
| `nitro` | Debian | BSPWM (X11) | `homeConfigurations."juca@nitro"` | `home-manager/hosts/nitro/` |
| `virtual` | Debian (VM) | BSPWM (X11) | `homeConfigurations."juca@virtual"` | `home-manager/hosts/virtual/` |
| `virtualvm` | VM | DWM (X11) | `homeConfigurations."juca@virtualvm"` | `home-manager/hosts/virtualvm/` |
| `anubisvm` | Fedora (VM) | BSPWM (X11) | `homeConfigurations."juca@anubisvm"` | `home-manager/hosts/anubisvm/` |

### Particularidades

- **`anubis`**: máquina com pouca RAM. Mantenha `system.programs.browsers.psd.enable = false;` para evitar falhas de espaço em `/run/user/1000`. MangoWM usa sintaxe `snake_case` (`border_px`, `exec_once`, `window_rule`).
- **`nitro`**: GPU híbrida Intel + NVIDIA. O `nixGLType = "intel";` é obrigatório porque a Intel gerencia o display. **Nunca** ative `nvidia-drm.modeset=1` nesta máquina. Para o Wi-Fi (Intel 9560) e a memória, rode `sudo ./scripts/nitro-tune.sh --apply` e reinicie — veja [ERROS-COMUNS.md](ERROS-COMUNS.md#17-o-wi-fi-cai-sozinho-ou-fica-lento).
- **`virtual`**, **`virtualvm`** e **`anubisvm`**: VMs. Evitam compositor pesado e usam perfis de vídeo mais leves.
- **`fedora`**: instalação standalone clássica com BSPWM.

---

## Máquinas NixOS

Gerenciam o sistema operacional completo e o Home Manager integrado.

| Host | Desktop | Saída do flake | Pasta de configuração |
|---|---|---|---|
| `rocinante` | DWM-Titus + Quickshell | `nixosConfigurations.rocinante` | `nixos/hosts/rocinante/` |
| `rocinante-vm` | BSPWM | `nixosConfigurations.rocinante-vm` | `nixos/hosts/rocinante-vm/` |
| `rocinante-hyperv` | BSPWM | `nixosConfigurations.rocinante-hyperv` | `nixos/hosts/rocinante-hyperv/` |
| `iso-rocinante` | XFCE4 | `nixosConfigurations.iso-rocinante` | `nixos/hosts/iso-rocinante/` |

### Particularidades

- **`rocinante`**: MacBook Pro com NVIDIA 340 legada. Exige boot CSM/legacy (`bootType = "legacy"`), usa `boot.extraModulePackages` + `services.xserver.drivers` e **não** usa `hardware.nvidia`. O hardware fica em `hardware-macbook.nix`.
- **`rocinante-vm`**: VM KVM/QEMU com BSPWM e picom desativado para reduzir CPU.
- **`rocinante-hyperv`**: VM Hyper-V com picom em `xrender`.
- **`iso-rocinante`**: imagem live de recuperação.

As configurações de usuário (Home Manager integrado) dessas máquinas ficam na própria pasta do host, em `nixos/hosts/<host>/home.nix` (`rocinante`, `rocinante-vm` e `rocinante-hyperv`), ao lado de `settings.nix`, `apps.nix` e `avancado.nix`.

---

## ISOs

O `hosts.nix` também declara imagens live em `isos = [ ... ]`:

- `iso-xfce4`
- `iso-gnome`
- `iso-mate`
- `iso-pantheon`
- `iso-bspwm`
- `iso-dwm`
- `iso-console` (sem interface gráfica)
- `iso-rocinante` (dedicada ao MacBook Pro 4,1)

Para gerar uma ISO:

```bash
./scripts/nx iso            # lista
./scripts/nx iso xfce4      # gera iso-xfce4
./scripts/nx iso rocinante  # gera iso-rocinante
```

Ou direto:

```bash
nix build .#nixosConfigurations.iso-xfce4.config.system.build.isoImage
```

O arquivo `.iso` fica em `./result/iso/`.

---

## Pastas compartilhadas

Nem toda pasta em `nixos/hosts/` é um host:

- `nixos/hosts/iso/` — configuração comum das ISOs genéricas (`iso-xfce4`, `iso-gnome`, etc.);
- `nixos/hosts/_shared/` — configuração compartilhada entre hosts (ex.: convidados de VM).

Essas pastas não têm saída própria no flake.

---

## Como aplicar mudanças

O jeito mais simples:

```bash
./scripts/nx apply
```

O assistente detecta se a máquina é NixOS ou standalone e executa o switch dentro do `nix-capped` (limite de CPU, RAM e swap).

### Home Manager standalone

```bash
home-manager switch --flake .#juca@<host>
```

No primeiro switch, use backup:

```bash
home-manager switch --flake .#juca@<host> -b backup
```

### NixOS

```bash
sudo nixos-rebuild switch --flake .#<host>
```

Testar sem tornar padrão no boot:

```bash
sudo nixos-rebuild test --flake .#<host>
```

---

## Como criar uma máquina nova

```bash
./scripts/nx new-host nome-da-maquina
```

O assistente:

1. pergunta se é Home Manager standalone ou NixOS;
2. pergunta o desktop (BSPWM, DWM ou MangoWM);
3. pergunta o tema inicial;
4. copia `templates/host/{default,settings,apps}.nix`;
5. registra a máquina em `hosts.nix`.

### Depois de criar

- **Home Manager:** confira se o nome em `hosts.nix` está em `home = { ... }` e rode `./scripts/nx apply`.
- **NixOS:** copie o `hardware-configuration.nix` gerado na máquina para a pasta do host e importe-o no `default.nix`. Veja [INSTALACAO.md](INSTALACAO.md).

---

## Estrutura de uma pasta de host

```
home-manager/hosts/<host>/     # ou nixos/hosts/<host>/
├── default.nix    # importa os arquivos abaixo
├── settings.nix   # tema, cor, wallpaper, monitores, opções simples
├── apps.nix       # programas CLI e GUI
└── avancado.nix   # ajustes específicos e avançados (quando existir)
```

Máquinas NixOS também podem ter:

- `hardware-configuration.nix` (ou `hardware-macbook.nix`);
- arquivos `.md` com detalhes da máquina.

---

## Documentação específica

- [`home-manager/hosts/anubis/AGENTS.md`](../home-manager/hosts/anubis/AGENTS.md)
- [`home-manager/hosts/nitro/AGENTS.md`](../home-manager/hosts/nitro/AGENTS.md)
- [`home-manager/hosts/virtual/AGENTS.md`](../home-manager/hosts/virtual/AGENTS.md)
- [`home-manager/hosts/virtualvm/AGENTS.md`](../home-manager/hosts/virtualvm/AGENTS.md)
- [`nixos/hosts/rocinante/AGENTS.md`](../nixos/hosts/rocinante/AGENTS.md)
- [`nixos/hosts/rocinante/ROCINANTE.md`](../nixos/hosts/rocinante/ROCINANTE.md)
- [`nixos/hosts/rocinante-vm/ROCINANTE_VM.md`](../nixos/hosts/rocinante-vm/ROCINANTE_VM.md)
- [`nixos/hosts/rocinante-hyperv/ROCINANTE_HYPERV.md`](../nixos/hosts/rocinante-hyperv/ROCINANTE_HYPERV.md)
