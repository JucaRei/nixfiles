# 📚 Arquitetura e Referência Técnica - Nixfiles

> 🧭 **Documento técnico.** Se você só quer usar o dia a dia, comece por [`../../COMECE-AQUI.md`](../../COMECE-AQUI.md) e pelo [`../GUIA-RAPIDO.md`](../GUIA-RAPIDO.md).
>
> Este arquivo explica a estrutura interna do repositório e comandos avançados do NixOS, Home Manager e Nix.

Bem-vindo à referência técnica do repositório `nixfiles`. Este documento serve como guia completo e detalhado explicando a arquitetura deste repositório e todos os comandos essenciais para gerenciar seu sistema NixOS, ambientes Home Manager e o ecossistema Nix.

---

## 🗂️ 1. Arquitetura do Repositório

```
.
├── flake.nix               # Ponto de entrada com inputs e saídas do flake
├── hosts.nix               # Registro declarativo de todos os hosts (HM, NixOS, ISOs)
├── flake.lock              # Travamento de versões exatas de cada dependência
├── shell.nix               # Shell de desenvolvimento (`nix develop`)
├── profiles/               # Perfis compartilhados (home/ e nixos/)
├── lib/
│   ├── default.nix         # Ponto de entrada das funções utilitárias
│   ├── helpers.nix         # Construtores mkHosts, mkNixos, mkHome e mkChecks
│   ├── import-dir.nix      # Auto-descoberta e importação declarativa de módulos
│   ├── options.nix         # Helpers declarativos de opções (lib.my.*)
│   └── nixgl/              # Wrapper OpenGL para distros não-NixOS
├── nixos/                  # Configurações de sistema operacional NixOS
│   ├── default.nix         # Módulo base do NixOS
│   ├── hosts/              # Configurações específicas de cada computador (hardware/rede)
│   └── users/              # Definição de usuários do NixOS
├── home-manager/           # Configurações de ambiente de usuário e dotfiles
│   ├── default.nix         # Módulo base do Home Manager
│   ├── hosts/              # Ajustes por máquina no Home Manager
│   └── users/              # Perfis e dotfiles do usuário
├── modules/
│   ├── nixos/              # Módulos reutilizáveis do NixOS (boot, hardware, serviços, etc.)
│   └── home-manager/       # Módulos reutilizáveis de usuário (desktop, shell, apps, etc.)
├── overlays/               # Sobrescrita e adição de pacotes ao nixpkgs
└── pkgs/                   # Pacotes locais customizados
```

---

## 🐧 2. Comandos do NixOS (`nixos-rebuild`)

O `nixos-rebuild` é a ferramenta responsável por aplicar as configurações de sistema no NixOS (kernel, serviços, drivers, usuários do sistema).

### 🖥️ Máquinas NixOS Registradas

Conforme declarado em `hosts.nix` sob `nixos`:
- **`rocinante`**: Computador físico principal (DWM-Titus).
- **`rocinante-vm`**: Máquina virtual KVM/QEMU (BSPWM).
- **`rocinante-hyperv`**: Máquina virtual Hyper-V (BSPWM).
- **`iso-rocinante`**: Live ISO gráfica de recuperação (XFCE4).

### 🛠️ Aplicando Configurações

- **`sudo nixos-rebuild switch --flake .#rocinante`**
  Compila a nova configuração, ativa-a imediatamente no sistema em execução e torna-a a opção padrão de boot.

- **`sudo nixos-rebuild test --flake .#rocinante`**
  Testa a nova configuração no sistema atual **sem alterar a opção padrão do boot**. Se você reiniciar o computador, ele voltará para a versão anterior. Excelente para testar modificações arriscadas.

- **`sudo nixos-rebuild boot --flake .#rocinante`**
  Compila e adiciona a nova configuração ao menu de boot (GRUB/Systemd-boot), mas **não altera a sessão atual**. A alteração só entra em vigor no próximo reinício.

- **`sudo nixos-rebuild dry-build --flake .#rocinante`**
  Apenas compila as derivações e mostra o que mudaria no sistema, sem ativar nada.

### 📦 Builds e Imagens ISO

- **`nix build .#nixosConfigurations.rocinante.config.system.build.toplevel`**
  Compila o sistema NixOS completo no `/nix/store` e cria um link simbólico `result` no diretório atual. Utilitário para checar se a compilação do sistema passa sem erros.

- **`nix build .#nixosConfigurations.iso-console.config.system.build.isoImage`**
  Gera uma imagem ISO bootável do NixOS customizada (o arquivo `.iso` estará dentro de `./result/iso/`). Outras ISOs disponíveis em `hosts.nix`: `iso-xfce4`, `iso-bspwm`, `iso-dwm`, `iso-gnome`, `iso-mate`, `iso-pantheon`.

- **`./scripts/nx iso [nome]`**
  Lista as ISOs declaradas ou gera uma delas com limite de recursos. A imagem fica em `./result/iso/`.

### 🌐 Instalação Remota com `nixos-anywhere`

- **`nix run github:numtide/nixos-anywhere -- --flake .#rocinante-vm root@<IP_DA_MAQUINA>`**
  Instala o NixOS remotamente via SSH em qualquer servidor/máquina com suporte a Linux básico.

- **`./scripts/nx install <host>`** e **`./scripts/nx rescue`**
  Mostram, respectivamente, o roteiro de instalação/reinstalação e o de recuperação. O `nx` apenas exibe os comandos; não executa `sudo`, `nixos-anywhere`, `nixos-install` nem `dd`.

---

## 🏠 3. Comandos do Home Manager

O Home Manager gerencia seu ambiente de usuário: dotfiles, configurações de programas (`.config`), pacotes instalados apenas para o seu usuário e serviços do usuário (`systemd --user`).

### 💻 Ambientes Standalone Registrados

Conforme declarado em `hosts.nix` sob `home`:
- **`juca@fedora`**: Fedora (BSPWM).
- **`juca@anubis`**: Fedora (MangoWM + Noctalia Shell).
- **`juca@nitro`**: Debian Laptop com GPU híbrida Intel UHD (BSPWM).
- **`juca@virtual`**: Debian em VM Proxmox (BSPWM).
- **`juca@virtualvm`**: VM de desenvolvimento (DWM).
- **`juca@anubisvm`**: Fedora em VM (BSPWM).

### 🛠️ Aplicando Mudanças

- **`home-manager switch --flake .#juca@fedora`**
  Compila e aplica suas configurações de usuário no sistema atual (para distros Linux tradicionais como Fedora, Debian ou standalone).

- **`home-manager news`**
  Exibe novidades e avisos de depreciação das últimas atualizações do Home Manager.

### 📜 Gerenciando Gerações e Histórico

- **`home-manager generations`**
  Lista todas as gerações anteriores do seu ambiente de usuário com datas e links do nix store.

- **`home-manager expire-generations "-7 days"`**
  Remove as gerações do Home Manager mais antigas que 7 dias para liberar espaço em disco.

- **`./result/activate`**
  Caso tenha rodado `nix build .#homeConfigurations."juca@fedora".activationPackage`, você pode rodar esse script diretamente para aplicar o perfil.

---

## ❄️ 4. Comandos Gerais do Nix e Flakes

### 🧪 Testes e Validação

- **`nix flake check`**
  Executa a suíte de testes declarada no `flake.nix` (`checks`), garantindo que a sintaxe, módulos e pacotes de ativação avaliam sem erros.

- **`nix fmt`**
  Formata todos os arquivos `.nix` do repositório usando a ferramenta padronizada (`nixfmt`).

### 🔄 Atualizações de Dependências

- **`nix flake update`**
  Atualiza todas as dependências declaradas em `inputs` do `flake.nix` e regera o arquivo `flake.lock`.

- **`nix flake lock --update-input nixpkgs`**
  Atualiza **apenas** a entrada `nixpkgs` no `flake.lock`, mantendo o resto das ferramentas inalterado.

### 🔍 Busca e Teste de Pacotes Isolados

- **`nix search nixpkgs <nome-do-pacote>`**
  Busca por pacotes disponíveis nos repositórios do Nix.

- **`nix shell nixpkgs#<pacote1> nixpkgs#<pacote2>`**
  Abre um subshell temporário com os pacotes informados disponíveis no `PATH`. Quando você sai do shell (`exit`), os programas voltam a ficar indisponíveis.

- **`nix run nixpkgs#<pacote> -- <argumentos>`**
  Baixa, executa o comando uma única vez e não instala nada no sistema permanente. Exemplo: `nix run nixpkgs#cowsay -- "Ola Nix!"`.

- **`nix develop`**
  Carrega o ambiente de desenvolvimento definido no arquivo `shell.nix` (ou `.envrc` via direnv).

---

## 🧹 5. Manutenção, Limpeza e Liberação de Espaço

Com o tempo, compilações antigas e versões anteriores do sistema acumulam no `/nix/store`. Para liberar espaço:

- **`nix-collect-garbage -d`**
  Remove todas as gerações antigas do sistema NixOS e perfis do Home Manager, deletando arquivos não utilizados do `/nix/store`.

- **`sudo nix-collect-garbage -d`**
  Executa a coleta de lixo no perfil do sistema `root` / NixOS.

- **`nix-store --optimise`**
  Analisa o `/nix/store` e substitui arquivos idênticos duplicados por *hard links*, reduzindo significativamente o uso de espaço em disco sem deletar nada.

- **`nvd diff /nix/var/nix/profiles/system-X-link /nix/var/nix/profiles/system-Y-link`**
  Compara exatamente quais pacotes e versões mudaram entre duas gerações do NixOS.

---

## ➕ 6. Como Adicionar Novas Configurações

Neste repositório, novos computadores são registrados de forma centralizada em `hosts.nix`. Não é necessário editar `flake.nix`.

### Adicionar uma nova máquina no Home Manager (Standalone)
1. Crie uma pasta `home-manager/hosts/minhamaquina/default.nix`.
2. Adicione a entrada em `hosts.nix` sob `home`:
   ```nix
   minhamaquina = {
     desktop = "bspwm"; # ou mangowm, dwm, hyprland, xfce4
   };
   ```
3. Aplique com `home-manager switch --flake .#juca@minhamaquina`.

### Adicionar uma nova máquina no NixOS
1. Crie uma pasta `nixos/hosts/minhamaquina/` contendo `settings.nix`, `apps.nix` e `hardware-configuration.nix` (o `default.nix` é opcional e auto-carregado).
2. Adicione a entrada em `hosts.nix` sob `nixos`:
   ```nix
   minhamaquina = {
     desktop = "dwm"; # ou bspwm, mangowm, xfce4, etc.
     stateVersion = "26.05";
   };
   ```
3. Aplique com `sudo nixos-rebuild switch --flake .#minhamaquina`.

---

## 🪟 7. Guia de Integração: Tiling Managers e Sincronização com o Home Manager

Este repositório suporta múltiplos gerenciadores de janelas (como **Hyprland** e **MangoWM** para Wayland, e **BSPWM** para X11). A forma como eles sincronizam com o sistema depende se o host roda **NixOS** ou **Home Manager Standalone** (ex: Fedora, Arch, Ubuntu).

### 🔄 Diferença Arquitetural: NixOS vs Standalone

| Aspecto | NixOS Nativo | Standalone (Fedora, Arch, etc.) |
| :--- | :--- | :--- |
| **Escopo de Configuração** | Sistema operacional completo + usuário unificados | Apenas espaço de usuário (`/home/user`) |
| **Display Manager** | Gerenciado via NixOS (`services.displayManager`) | Gerenciado pela distro nativa (`systemd` do host) |
| **Sessões (`.desktop`)** | Injetadas automaticamente em `/run/current-system` | Geradas em `~/.local/share/*-sessions/` |
| **Autenticação PAM** | Declarativa (`security.pam.services.*`) | Requer arquivo em `/etc/pam.d/` no host |
| **Drivers de GPU / Mesa** | NixOS linka em `/run/opengl-driver` | Requer apontar para os drivers Mesa nativos do host |

---

### 📋 Checklist Passo a Passo: Sincronizando Qualquer Tiling Manager

Siga este roteiro sempre que for ativar, trocar ou sincronizar um Tiling Manager via Home Manager:

#### 1️⃣ Declarar o Ambiente em `hosts.nix`
Edite a entrada do seu host em `hosts.nix`:
```nix
# Exemplo para Home Manager Standalone em hosts.nix sob "home":
fedora = {
  desktop = "bspwm"; # ou "mangowm", "hyprland", "dwm"
};
```

#### 2️⃣ Compilar e Aplicar com o Home Manager
No terminal, execute o switch:
```bash
home-manager switch --flake .#juca@<hostname>
```
Isso irá:
- Baixar e compilar o Window Manager e seus utilitários (barra, launcher, notificações, locker).
- Gerar os scripts de inicialização em `~/.local/bin/start-<wm>`.
- Gerar os arquivos de sessão de desktop (`.desktop`).

#### 3️⃣ Garantir o Wrapper de Inicialização (`~/.local/bin/start-<wm>`)
Em distros não-NixOS, o Display Manager (SDDM, LightDM, GDM) **não carrega** o ambiente do Nix por padrão. Por isso, nossos módulos declaram um wrapper que:
1. Carrega `/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh` e `~/.nix-profile/etc/profile.d/nix.sh`.
2. *(Apenas Wayland)* Exporta `GBM_BACKENDS_PATH` e `LIBGL_DRIVERS_PATH` para carregar a aceleração gráfica do Mesa/DRM.
3. Importa o ambiente gráfico no D-Bus e Systemd do usuário:
   ```bash
   dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
   systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
   ```
4. Executa o binário do gerenciador (ex: `exec hyprland "$@"` ou `exec bspwm`).

#### 4️⃣ Registrar a Sessão no Display Manager do Host
O Home Manager gera o arquivo de sessão dentro do seu diretório pessoal:
- **Wayland (Hyprland)**: `~/.local/share/wayland-sessions/hyprland.desktop`
- **X11 (BSPWM)**: `~/.local/share/xsessions/bspwm.desktop`

Se o Display Manager do host (ex: SDDM no Fedora) não listar automaticamente a nova sessão na tela de login, crie o link simbólico para o diretório de sistema:
```bash
# Para sessões Wayland (Hyprland):
sudo ln -sf ~/.local/share/wayland-sessions/hyprland.desktop /usr/share/wayland-sessions/

# Para sessões X11 (BSPWM):
sudo ln -sf ~/.local/share/xsessions/bspwm.desktop /usr/share/xsessions/
```

> 💡 **Ocultar contas de build do Nix (`nixbld1..32`) na tela do SDDM**:
> No Linux multi-usuário, o Nix cria usuários de build com UIDs entre 30001 e 30032. Para que o SDDM exiba apenas os usuários reais do sistema:
> ```bash
> sudo tee /etc/sddm.conf.d/hide-nix-users.conf << 'EOF'
> [Users]
> HideShells=/sbin/nologin,/usr/sbin/nologin,/bin/false,/usr/bin/false
> MaximumUid=29999
> EOF
> ```


#### 5️⃣ Configurar o PAM e Wrappers Setuid (`unix_chkpwd` e `polkit-agent-helper-1`)
Em sistemas standalone (como Fedora), utilitários gráficos do Nixpkgs que realizam autenticação com privilégios de root dependem de helpers setuid em `/run/wrappers/bin/`:
1. **Screen Lockers (`hyprlock`, `swaylock`)**: O `pam_unix.so` busca `/run/wrappers/bin/unix_chkpwd` (no Fedora, fica em `/usr/sbin/unix_chkpwd`).
2. **Agente Polkit (`polkit-gnome`)**: Ao digitar a senha e clicar em "Authenticate", o agente busca `/run/wrappers/bin/polkit-agent-helper-1` (no Fedora, fica em `/usr/lib/polkit-1/polkit-agent-helper-1`).

Execute estes comandos uma única vez no terminal do host (Fedora):

```bash
# 1. Criar os links simbólicos para os helpers setuid:
sudo mkdir -p /run/wrappers/bin
sudo ln -sf /usr/sbin/unix_chkpwd /run/wrappers/bin/unix_chkpwd
sudo ln -sf /usr/lib/polkit-1/polkit-agent-helper-1 /run/wrappers/bin/polkit-agent-helper-1

# 2. Tornar os links persistentes após reinicializações via systemd-tmpfiles:
sudo tee /etc/tmpfiles.d/nix-wrappers.conf << 'EOF'
d /run/wrappers 0755 root root -
d /run/wrappers/bin 0755 root root -
L+ /run/wrappers/bin/unix_chkpwd - - - - /usr/sbin/unix_chkpwd
L+ /run/wrappers/bin/polkit-agent-helper-1 - - - - /usr/lib/polkit-1/polkit-agent-helper-1
EOF

# 3. Criar as regras dedicadas no PAM para hyprlock e i3lock:
sudo tee /etc/pam.d/hyprlock << 'EOF'
#%PAM-1.0
auth        sufficient    pam_unix.so try_first_pass nullok
auth        required      pam_deny.so
account     required      pam_unix.so
EOF

sudo tee /etc/pam.d/i3lock << 'EOF'
#%PAM-1.0
auth        sufficient    pam_unix.so try_first_pass nullok
auth        required      pam_deny.so
account     required      pam_unix.so
EOF
```


#### 6️⃣ Configuração Unificada de Teclado
Para manter consistência em qualquer gerenciador de janelas, configure seu teclado centralmente no `home-manager/default.nix`:
```nix
home.keyboard = {
  layout = "us";
  variant = "intl";
  model = "apple"; # se usar Mac, habilita acentos e dead keys ('c -> ç)
};
```
O módulo do Hyprland e do X11 leem essas opções automaticamente, garantindo que acentos e layouts funcionem de imediato.

#### 7️⃣ Iniciar ou Alternar a Sessão
1. Se estiver em um Tiling Manager e acabou de rodar `home-manager switch`, muitos componentes (Waybar, Dunst, Rofi) recarregam automaticamente ou com atalho de reload (`Super + Shift + R`).
2. Se estiver trocando de ambiente (ex: de BSPWM para Hyprland):
   - Faça logout da sessão atual (`Super + Shift + E` ou pelo Power Menu).
   - Na tela do Display Manager (SDDM/GDM), selecione a nova sessão na lista e faça login.

#### 8️⃣ Documentação dos Ambientes Desktop
Cada ambiente de trabalho possui seu próprio guia de arquitetura, customizações, regras e atalhos detalhados dentro de sua respectiva pasta:
- **MangoWM (Wayland)**: [modules/home-manager/desktop/environments/mangowm/README.md](../../modules/home-manager/desktop/environments/mangowm/README.md)
- **DWM (X11)**: [modules/home-manager/desktop/environments/dwm/README.md](../../modules/home-manager/desktop/environments/dwm/README.md)
- **Hyprland (Wayland)**: [modules/home-manager/desktop/environments/hyprland/README.md](../../modules/home-manager/desktop/environments/hyprland/README.md)
- **BSPWM (X11)**: [modules/home-manager/desktop/environments/bspwm/README.md](../../modules/home-manager/desktop/environments/bspwm/README.md)
- **XFCE4 (X11)**: [modules/home-manager/desktop/environments/xfce4/README.md](../../modules/home-manager/desktop/environments/xfce4/README.md)
