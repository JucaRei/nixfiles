# 🆘 Erros comuns e como resolver

Antes de tudo:

```bash
./scripts/nx doctor
```

O diagnóstico costuma apontar o problema e o caminho do arquivo. Se precisar de mais detalhes, veja o log mais recente:

```bash
ls -t .nx-logs | head
```

---

## 1. `host '...' is not registered` ou `hostname desconhecido`

**O que significa:** o nome do computador não está em `hosts.nix`.

**Como resolver:**

```bash
hostname
./scripts/nx new-host nome-que-apareceu
```

Ou edite `hosts.nix` e adicione a entrada na seção correta:

```nix
home = {
  minha-maquina = {
    desktop = "bspwm";
  };
};
```

Depois:

```bash
./scripts/nx doctor
```

---

## 2. `flake ... does not provide attribute`

**O que significa:** o nome da máquina ou o caminho da configuração não existe no flake.

**Como resolver:**

1. Confira o nome:

   ```bash
   ./scripts/nx status
   ```

2. Confira se a máquina está em `hosts.nix`.
3. Para Home Manager, o alvo é `.#juca@<host>`.
4. Para NixOS, o alvo é `.#<host>`.

---

## 3. `undefined variable`

**O que significa:** alguma palavra no arquivo Nix está errada (nome de opção, variável ou chave).

**Como resolver:**

```bash
./scripts/nx diff
./scripts/nx edit
```

Confira:

- aspas fechadas;
- ponto e vírgula no fim de cada atribuição;
- nome da opção escrito corretamente;
- chaves `{ }` e colchetes `[ ]` balanceados.

Se você acabou de editar, o `nx edit` oferece restaurar o backup automaticamente.

---

## 4. `attribute '...' missing` ou `The option '...' does not exist`

**O que significa:** você usou uma opção que não existe (ou mudou de nome).

**Como resolver:**

```bash
./scripts/nx edit
```

Confira o nome em `docs/OPTIONS.md` ou peça ao `nx` para mostrar o status. As opções simples permitidas nos arquivos `settings.nix` e `apps.nix` estão documentadas em [GUIA-RAPIDO.md](GUIA-RAPIDO.md).

---

## 5. `collision between ...`

**O que significa:** já existe um arquivo seu no mesmo caminho que o Home Manager quer criar.

**Como resolver (Home Manager):**

```bash
./scripts/nx apply --backup
```

ou manualmente:

```bash
home-manager switch --flake .#juca@<host> -b backup
```

O `-b backup` renomeia o arquivo antigo em vez de falhar.

---

## 6. `No space left on device`

**O que significa:** o disco ou o `/nix/store` encheu.

**Como resolver:**

```bash
sudo nix-collect-garbage -d
nix-store --optimise
```

Se o problema for em `/run/user/1000` (comum em máquinas com pouca RAM), reduza o uso de `tmpfs` ou desative recursos que usam muita memória temporária. Em hosts pequenos como `anubis`, mantenha `system.programs.browsers.psd.enable = false;`.

**Build grande falha no fim com `cp: … No space left on device` (sem disco cheio):** builds Rust pesados (ex.: `opencode-desktop`) trabalham em `/tmp/nix-build-*.drv-0/`; se o `/tmp` for tmpfs pequeno (7,8 GiB no `nitro`), o build estoura o tmpfs — nem `--max-jobs 1` salva, o build sozinho não cabe. A correção é fazer o **daemon** usar disco: drop-in do systemd com `Environment=TMPDIR=/var/tmp` em `/etc/systemd/system/nix-daemon.service.d/tmpdir.conf` + `daemon-reload`/`restart` (detalhes no `AGENTS.md` do host `nitro`). Não adianta `TMPDIR=…` nem `--option temp-dir` no cliente, e `temp-dir` no `nix.conf` é opção inexistente (`unknown setting`).

---

## 7. `experimental Nix feature 'flakes' is disabled`

**O que significa:** os flakes não estão habilitados.

**Como resolver:** edite `~/.config/nix/nix.conf`:

```conf
experimental-features = nix-command flakes
```

Depois abra um terminal novo e confira:

```bash
./scripts/nx doctor
```

---

## 8. `home-manager: command not found`

**O que significa:** o Home Manager não está no `PATH`.

**Como resolver:**

```bash
nix develop
```

Dentro do ambiente, o `home-manager` fica disponível. Alternativa:

```bash
nix profile install nixpkgs#home-manager
```

---

## 9. `hash mismatch`, `unable to download` ou erro de rede

**O que significa:** o download de um pacote falhou ou o cache está indisponível.

**Como resolver:**

1. Confira a internet.
2. Tente novamente:

   ```bash
   ./scripts/nx apply
   ```

3. Se persistir, atualize as dependências com cuidado:

   ```bash
   ./scripts/nx update
   ```

> Não edite `flake.lock` à mão.

---

## 10. O editor deixou o arquivo inválido

O `nx edit` valida a sintaxe ao sair. Se ficou inválido, ele pergunta se deve restaurar o backup. Aceite com `s`.

Se você já fechou o editor, restaure manualmente:

```bash
./scripts/nx restore
```

---

## 11. Não consigo desbloquear a tela (i3lock/hyprlock)

**O que significa:** faltam os helpers PAM no sistema standalone.

**Como resolver:** siga a seção **PAM e wrappers setuid** em [REFERENCIA/ARQUITETURA.md](REFERENCIA/ARQUITETURA.md). Os arquivos necessários são:

- `/etc/pam.d/i3lock` (ou `hyprlock`);
- `/run/wrappers/bin/unix_chkpwd`;
- `/run/wrappers/bin/polkit-agent-helper-1`.

---

## 12. Programa gráfico lento, sem OpenGL ou com erro de GLX

**O que significa:** o programa do Nix não encontrou a aceleração gráfica da distro.

**Como resolver:**

1. Confira se o programa está em `my.apps.gui` (e não em `my.apps.cli`).
2. Confira o `nixGLType` da máquina em `hosts.nix`:
   - `nitro`: `"intel"`;
   - outras máquinas: `null` ou `"auto"`, conforme o caso.
3. Rode:

   ```bash
   ./scripts/nx doctor
   ./scripts/nx apply
   ```

Em Home Manager standalone, programas GUI declarados em `apps.nix` recebem o wrapper automaticamente.

---

## 13. Pacote não encontrado no Nixpkgs

**O que significa:** o nome usado em `apps.nix` não existe.

**Como resolver:**

```bash
./scripts/nx search nome-aproximado
```

ou consulte [search.nixos.org](https://search.nixos.org/packages).

Depois ajuste o nome em `apps.nix` ou use:

```bash
./scripts/nx apps remove nome-errado
./scripts/nx apps add nome-certo
```

---

## 14. Pacote existe, mas é unfree/insecure

**O que significa:** o pacote tem licença ou versão bloqueada pelo Nixpkgs.

**Como resolver:** não libere tudo globalmente. Prefira a lista explícita em `permittedInsecurePackages` ou `allowUnfreePredicate` no ponto correto do repositório. Peça ajuda antes de mudar isso.

---

## 15. A verificação travou ou o computador ficou sem memória

**O que significa:** o `nix flake check` ou o `nx apply` consumiu muita RAM.

**Como resolver:**

```bash
NX_LOW_MEMORY=1 ./scripts/nx check
NX_LOW_MEMORY=1 ./scripts/nx apply
```

Tanto o `check` quanto o `apply` rodam dentro do `nix-capped`.

Feche navegador e outros programas pesados. Em máquinas de 2 GB, evite rodar a verificação completa com frequência; valide só os arquivos alterados com `nix-instantiate --parse`.

---

## 16. Duas opções definidas ao mesmo tempo

**O que significa:** o mesmo ajuste aparece em dois lugares (por exemplo, `settings.nix` e `avancado.nix`).

**Como resolver:** escolha um lugar só. Opções simples ficam em `settings.nix`; ajustes específicos ficam em `avancado.nix`.

---

## 17. O Wi-Fi cai sozinho ou fica lento

**O que significa:** no `nitro` (Intel Wireless-AC 9560), o firmware pode quebrar quando o sistema fica sob pressão de memória. Confira no log:

```bash
journalctl -k -b | grep -iE 'iwlwifi.*(Microcode SW error|Failed to alloc_pages)'
```

Mensagens como `Microcode SW error detected`, `FW error in SYNC CMD STATISTICS_CMD` e `Failed to alloc_pages` indicam que o firmware travou; a conexão só volta num reset automático (pode levar minutos).

**Como resolver:**

```bash
./scripts/nitro-tune.sh               # mostra o que está diferente (sem root)
sudo ./scripts/nitro-tune.sh --apply  # grava os arquivos
sudo ./scripts/nitro-tune.sh --refresh # regenera initramfs + GRUB (dracut/update-grub)
```

O `--apply` já chama o `--refresh` no fim. No Debian 13 (trixie) o host usa **dracut**, não `update-initramfs`: o script detecta `update-initramfs`, `dracut --force --regenerate-all` ou `mkinitcpio -P`, e `update-grub`/`grub-mkconfig` (que ficam em `/usr/sbin`).

O script desliga o power save do Wi-Fi (NetworkManager e TLP), fixa `iwlmvm power_scheme=1`, desativa o `zswap` (que comprimia duas vezes junto com o `zram`) e reserva memória livre para evitar novas falhas de alocação. Depois de aplicar, **reinicie** para o `zswap.enabled=0` e os parâmetros do `iwlwifi` valerem.

---

## 18. O sistema trava ou fica lento sob carga

**O que significa:** pressão de memória (Electron, navegador, builds) somada a `zram` + `zswap`; o `kswapd0` passa a disputar CPU e o sistema engasga.

Sinais no log:

```bash
journalctl -k -b | grep -iE 'page allocation failure|Write-error on swap-device|oom-kill'
```

**Como resolver:**

1. Rode `sudo ./scripts/nitro-tune.sh --apply` (desativa o zswap e antecipa o `earlyoom`).
2. Confira o `earlyoom`: `systemctl status earlyoom`.
3. Rode builds com `./scripts/nx check`/`nx apply`, que já limitam CPU e RAM.

---

## 19. O sistema não inicia ou preciso recuperar

O roteiro completo está em:

```bash
./scripts/nx rescue
```

Resumo:

1. No GRUB, escolha uma geração anterior.
2. Se o sistema inicia: `sudo nixos-rebuild --rollback switch`.
3. Se não inicia: gere uma ISO (`./scripts/nx iso rocinante`), grave no pendrive, monte o sistema e entre com `sudo nixos-enter --root /mnt`.

---

## 20. Apaguei ou mudei algo e quero voltar

**O que significa:** você editou um arquivo, apagou uma pasta ou aplicou uma configuração que não gostou.

**Como resolver:**

Se o problema é no **sistema** (programas, tema aplicado, serviços), volte uma geração:

```bash
./scripts/nx undo
```

Se o problema é nos **arquivos do repositório**, use um snapshot:

```bash
./scripts/nx backup --list     # vê o que existe
./scripts/nx restore           # volta o mais recente
./scripts/nx restore <data>    # volta um específico
```

O `nx apply` cria um snapshot automático antes de aplicar, então quase sempre existe um estado bom para voltar.

---

## 21. Ainda não resolveu?

Reúna estas informações e peça ajuda:

```bash
./scripts/nx status
./scripts/nx doctor
./scripts/nx diff
ls -t .nx-logs | head -1
```

O log mais recente mostra o comando exato que falhou. Evite colar conteúdo de `secrets/` ou chaves SSH.
