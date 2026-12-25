# Host `nitro` — guia do host

Configuração Home Manager standalone para o Acer Nitro 5 rodando Debian.

## Contexto

- **Hardware**: Acer Nitro 5 (Intel Core i5-8300H, Intel UHD 630 + NVIDIA GeForce GTX 1050 Mobile).
- **Ambiente**: X11 (BSPWM + Polybar).
- **Saída do flake**: `homeConfigurations."juca@nitro"`.
- **Entrada**: `home-manager/hosts/nitro/default.nix`.

## Decisões em vigor

- **nixGL em Optimus**: Definir `nixGLType = "intel"` no `mkHome`. A Intel gerencia o display do Xorg. O `nixGLIntel` é usado para todas as aplicações gráficas do usuário.
- **NVIDIA Modeset (Gotcha Crítico)**: **NUNCA** ativar `nvidia-drm.modeset=1` no kernel/GRUB/modprobe do Debian. Quando o KMS é ativado na NVIDIA no Debian, o Xorg carrega o `libglxserver_nvidia` que quebra o GLX do Mesa/Intel com o erro `failed to find suitable GL configuration`. Manter `modeset=0`.
- **ai-memory (Podman)**: O container `ai-memory` (Akita on Rails) é gerenciado por `systemd.user.services.podman-ai-memory` em `avancado.nix`, não por `services.podman.containers`/Quadlet — o Quadlet usa `--rm` e `ExecStop=podman rm`, então o container some ao parar. O serviço publica `127.0.0.1:49375:49374` (o OpenCode Desktop ocupa `49374` com o serviço de background) e mantém os dados em `~/.local/share/akita-ai-memory`. O MCP do OpenCode/Antigravity deve apontar para `http://127.0.0.1:49375/mcp`; `AI_MEMORY_SERVER_URL` e `AI_MEMORY_DATA_DIR` ficam definidos em `home.sessionVariables`.
- **Wi-Fi**: Chipset Intel AC 9560 configurado com backend `iwd` no NetworkManager.
- **BSPWM Multi-Monitor**: Workspaces ímpares (1, 3, 5, 7, 9) na tela primária, pares (2, 4, 6, 8, 0) na secundária.
- **Bluetooth e Diálogos**: Auto-trust no startup do BSPWM para dispositivos pareados, `org/blueman/general.notification-daemon = true` para enviar avisos de conexão/desconexão ao Dunst (evitando janelas GTK presas na tela) com fallback automático caso sejam necessárias ações interativas.

## Estabilidade (Wi-Fi e memória)

Diagnóstico de 2026-12-01 (logs do próprio host):

- O firmware do **Intel Wireless-AC 9560** quebrou com `Microcode SW error detected` + `FW error in SYNC CMD STATISTICS_CMD` logo após uma rajada de falhas de alocação de memória (`kswapd0: page allocation failure`, `Write-error on swap-device` no zram e `iwlwifi: Failed to alloc_pages`). A conexão ficou morta até um reset automático (~18 min).
- O `zswap` estava ativo junto com o `zram`, comprimindo as mesmas páginas duas vezes.
- O script `polybar-bluetooth` levava ~3,2 s por execução (cada `bluetoothctl` espera ~1 s por "Waiting to connect to bluetoothd...") e rodava a cada 3 s — quase um núcleo inteiro queimado o tempo todo.

Correções em vigor:

- `scripts/nitro-tune.sh` aplica os ajustes de sistema no Debian (precisa de `sudo`):
  - `options iwlmvm power_scheme=1` e `options iwlwifi power_save=0`;
  - `WIFI_PWR_ON_AC=0` / `WIFI_PWR_ON_BAT=0` no TLP e `wifi.powersave 2` no NetworkManager;
  - `zswap.enabled=0` no GRUB (o `zram` já comprime);
  - `vm.min_free_kbytes=262144` e `earlyoom` com `-m 7 -s 5`.
- `sudo ./scripts/nitro-tune.sh --refresh` regenera initramfs + GRUB sem mexer nos arquivos. O host usa **dracut** (Debian 13), não `update-initramfs`; `update-grub`/`grub-mkconfig` ficam em `/usr/sbin`, fora do `PATH` padrão. O script detecta as três variantes (`update-initramfs`, `dracut --force --regenerate-all`, `mkinitcpio -P`) e já adiciona `/usr/sbin` ao `PATH`.
- `polybar-bluetooth` agora consulta o BlueZ por D-Bus (`busctl`): ~0,19 s por execução, sem processos `bluetoothctl` a cada 3 s.
- **Builds do Nix usam `/var/tmp` (disco), não `/tmp`**: o `/tmp` é tmpfs de 7,8 GiB e o build do `opencode-desktop` (Rust, ~41 min) estoura esse limite sozinho no `cp` pós-build (`No space left on device` ao copiar para `release-tmp`), mesmo com `--max-jobs 1`. O daemon usa o `TMPDIR` do **processo dele**: está configurado um drop-in em `/etc/systemd/system/nix-daemon.service.d/tmpdir.conf` com `Environment=TMPDIR=/var/tmp` (`/var/tmp` é o subvolume btrfs `@tmp`). A opção `temp-dir` no `nix.conf` **não funciona** (o Nix avisa `unknown setting 'temp-dir'` e ignora; `TMPDIR`/`--option temp-dir` no cliente também são ignorados pelo daemon). Para recriar do zero: criar o drop-in acima, `sudo systemctl daemon-reload && sudo systemctl restart nix-daemon`, e validar que `/proc/<builder>/mountinfo` mostra `/build` sobre `btrfs`.

> [!warning] `nvidia-drm.modeset=1`
> A linha de comando do kernel atual tem `nvidia-drm.modeset=1 nvidia-drm.fbdev=1`, embora a decisão registrada acima diga para nunca ativar. Se o GLX da Intel quebrar ou houver travamento ao alternar VT/suspender, esses parâmetros são os primeiros suspeitos.

## Attic (cache binário self-hosted)

O procedimento geral (servidor, onboarding de máquinas, operação e troubleshooting)
está em [`docs/ATTIC.md`](../../../docs/ATTIC.md). Pontos específicos do Nitro:

- É Debian com **Lix** e Home Manager standalone: o hook do daemon é instalado
  com `sudo ./scripts/attic-hook.sh install` **uma única vez** — o `nix.conf`
  passa a apontar para o caminho estável
  `/nix/var/nix/gcroots/per-user/juca/attic-push-hook-daemon/…`, e a ativação
  `attic-push-gcroot` do HM atualiza o alvo do symlink a cada switch, **sem
  sudo** (`scripts/attic-hook.sh status` confere; `status` com saída != 0
  indica GC root desatualizada ou migração pendente).
- O hook roda como root, mas a fila pertence a `juca`; o binário
  `attic-push-hook-daemon` usa `setpriv` para reduzir privilégios. O daemon nunca
  lê o token do Attic.
- Serviço, path e timer são **de usuário** (`systemctl --user`).
- Item em `processing` é recuperado automaticamente; não apagar à mão.

## Como prosseguir

- Alterações em atalhos e layout do BSPWM devem ser feitas nos módulos de `desktop/environments/bspwm/`.

## Validação

```bash
nix eval .#homeConfigurations."juca@nitro".config.home.stateVersion
nix build .#homeConfigurations."juca@nitro".activationPackage --dry-run
```
