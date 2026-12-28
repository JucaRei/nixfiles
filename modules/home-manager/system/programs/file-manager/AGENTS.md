# Gerenciador de Arquivos Agnóstico (`system.programs.file-manager`) — guia do módulo

Camada unificada para seleção e padronização do gerenciador de arquivos gráfico.

## Contexto

Localizado em `modules/home-manager/system/programs/file-manager/`.
Suporta `thunar`, `nautilus`, `nemo`, `pcmanfm` ou detecção automática (`auto`).

## Decisões em vigor

- **Interface Universal**:
  - `activeCommand`: comando padrão de execução.
  - `activeName`: nome de exibição.
  - `activeDesktopFile`: arquivo `.desktop` correspondente.
  - CLI utilitário `file-manager` disponível no PATH do usuário.
- **Thunar**:
  - Envolvido com módulos GVfs (`GIO_EXTRA_MODULES`) para suporte a shares de rede, lixeira e MTP.
  - Sem `pkgs.polkit` em `home.packages` em standalone (o Polkit exige helpers setuid do host).
  - Acesso de administrador via protocolo `admin://`.
- **SMB/DNS-SD em hosts standalone (`!isNixOS`)**:
  - O `gvfsd` e seus filhos (incluindo `gvfsd-smb-browse`/`gvfsd-smb`) são iniciados com um wrapper que adiciona `${pkgs.nssmdns}/lib` ao `LD_LIBRARY_PATH`.
  - Motivo: em Debian/Fedora sem `libnss-mdns` do host, o backend DNS-SD do GVfs escolhe o literal IPv6 anunciado pelo Avahi; se o servidor só aceitar SMB em IPv4, o clique em `network:///` falha com `Connection refused`. Com `libnss_mdns4` disponível, o GVfs usa o hostname `.local` e o Samba resolve o IPv4.
  - A unidade `gvfs-daemon.service` e o serviço D-Bus `org.gtk.vfs.Daemon` do usuário são sobrescritos para apontar ao wrapper; em NixOS o NSS do sistema já é configurado por `services.avahi.nssmdns4` e nada é alterado.
  - Se um nome `.local` já tiver sido cacheado com IP errado em `/var/lock/samba/gencache.tdb`, limpe esse cache após aplicar a correção (o cache antigo pode fixar o IP do domínio curinga).
- **Nautilus**: Wrappers GVfs, Sushi (preview), extensões e scripts contextuais.

## Como prosseguir

- Atalhos em WMs devem referenciar `config.system.programs.file-manager.activeCommand`.

## Validação

```bash
nix-instantiate --parse modules/home-manager/system/programs/file-manager/default.nix
nix build .#homeConfigurations."juca@nitro".activationPackage --dry-run
```
