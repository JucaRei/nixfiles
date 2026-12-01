# 🧭 Guia rápido: como mexer no Nixfiles

Este é o guia das tarefas do dia a dia. Você pode fazer tudo pelo assistente `nx` ou editar os arquivos simples da sua máquina.

> 🔒 **Segurança:** as verificações do repositório são limitadas a 50% de CPU, 50% de RAM e até 60% de swap. Em máquinas com pouca memória, use `NX_LOW_MEMORY=1`.

---

## 1. Encontre a sua máquina

```bash
./scripts/nx status
```

O comando mostra:

- nome da máquina;
- se ela roda **NixOS** ou **Home Manager standalone**;
- o caminho do `settings.nix` e do `apps.nix`;
- tema, cor, monitores e contagem de programas.

Se o nome não aparecer em `hosts.nix`, rode:

```bash
./scripts/nx doctor
```

---

## 2. Trocar o tema

**Pelo assistente:**

```bash
./scripts/nx tema
```

**Editando o arquivo:** abra `settings.nix` da sua máquina e mude:

```nix
theme.name = "catppuccin-mocha";
```

Para ver as paletas disponíveis:

```bash
./scripts/nx themes
```

Depois aplique:

```bash
./scripts/nx apply
```

---

## 3. Trocar a cor de destaque

**Pelo assistente:**

```bash
./scripts/nx cor roxo
```

**Editando o arquivo:**

```nix
theme.accent = "purple";
```

Valores aceitos: `red`, `orange`, `yellow`, `green`, `teal`, `cyan`, `blue`, `purple`, `pink`.

---

## 4. Trocar o papel de parede

**Pelo assistente:**

```bash
./scripts/nx wallpaper /home/juca/Pictures/Wallpapers
```

**Editando o arquivo:**

```nix
wallpaper.directory = "/home/juca/Pictures/Wallpapers";
```

O caminho pode ser uma pasta com várias imagens ou um arquivo de imagem específico.

---

## 5. Ajustar o monitor

**Pelo assistente:**

```bash
./scripts/nx monitor
```

**Editando o arquivo:**

```nix
monitors = [
  {
    name = "eDP-1";
    width = 1920;
    height = 1080;
    refresh = 60;
    primary = true;
  }
];
```

> ⚠️ O assistente substitui a lista inteira por **um** monitor. Se você usa dois monitores, edite o arquivo à mão e mantenha os dois blocos.

---

## 6. Instalar um programa

Programas ficam no arquivo `apps.nix` da sua máquina, separados em:

- `my.apps.cli`: programas de terminal;
- `my.apps.gui`: programas com janela (recebem aceleração gráfica automaticamente no Home Manager standalone).

**Pelo assistente:**

```bash
./scripts/nx apps search navegador
./scripts/nx apps add firefox
./scripts/nx apps add opencode-desktop unstable
```

**Editando o arquivo:**

```nix
{
  my.apps = {
    cli = [
      "htop"
      "ripgrep"
    ];

    gui = [
      "firefox"
    ];
  };
}
```

Não sabe o nome oficial do pacote? Use:

```bash
./scripts/nx search firefox
```

**Canal do Nixpkgs:** o padrão é `stable`. Para usar outro canal em todos os programas, mude `my.apps.channel`; para escolher por programa, use `my.apps.channels`:

```nix
{
  my.apps = {
    channel = "stable"; # stable, unstable, oldstable ou older

    channels = {
      opencode-desktop = "unstable";
    };

    gui = [
      "opencode-desktop"
    ];
  };
}
```

---

## 7. Remover um programa

**Pelo assistente:**

```bash
./scripts/nx apps remove firefox
```

**Editando o arquivo:** apague a linha correspondente em `apps.nix`.

---

## 8. Aplicar as mudanças

```bash
./scripts/nx apply
```

O comando:

1. valida a sintaxe dos arquivos;
2. mostra o que mudou;
3. pede confirmação;
4. compila e aplica com limite de CPU, RAM e swap via `nix-capped`;
5. salva um log em `.nx-logs/`.

Para apenas simular, sem aplicar:

```bash
./scripts/nx apply --dry-run
```

Em máquinas pequenas, use `NX_LOW_MEMORY=1 ./scripts/nx apply`.

Para ver as mudanças pendentes:

```bash
./scripts/nx diff
```

---

## 9. Desfazer uma mudança

Se algo quebrar ou não ficar como você queria:

```bash
./scripts/nx undo
```

Isso volta para a geração anterior do sistema/usuário. Para listar as gerações:

```bash
./scripts/nx history
```

### Backup do repositório

`nx undo` volta o sistema, mas **não** os arquivos do repositório. Para isso existe o snapshot:

```bash
./scripts/nx backup    # salva o estado atual em .nx-backups/
./scripts/nx restore   # volta o snapshot mais recente
```

O `nx apply` já cria um snapshot automático antes de compilar. Veja todos com `./scripts/nx backup --list`.

---

## 10. Criar uma máquina nova

```bash
./scripts/nx new-host meu-pc
```

O assistente pergunta:

1. Home Manager standalone ou NixOS completo;
2. ambiente gráfico (BSPWM, DWM ou MangoWM);
3. tema inicial.

Ele cria `settings.nix`, `apps.nix` e `default.nix` a partir de `templates/host/` e registra a máquina em `hosts.nix`.

> Para NixOS ainda é necessário gerar o `hardware-configuration.nix` na máquina. Veja [INSTALACAO.md](INSTALACAO.md).

---

## 11. Editar o arquivo certo sem procurar

```bash
./scripts/nx edit          # abre settings.nix
./scripts/nx edit apps     # abre apps.nix
```

O `nx` faz um backup automático antes de abrir o editor. Se a sintaxe ficar inválida, ele oferece restaurar o backup.

---

## 12. Validar tudo antes de aplicar

```bash
./scripts/nx check
```

Esse comando roda `nix flake check --no-build` com limite de recursos. Em máquinas pequenas:

```bash
NX_LOW_MEMORY=1 ./scripts/nx check
```

Se a verificação for interrompida por falta de memória, aumente o limite ou rode sem ele:

```bash
RAM_PERCENT=70 ./scripts/nx check
CI=true ./scripts/nx check
```

---

## 13. Gerar uma ISO ou recuperar o sistema

```bash
./scripts/nx iso            # lista as imagens ISO disponíveis
./scripts/nx iso xfce4      # gera a iso-xfce4 em ./result/iso/
./scripts/nx install HOST   # roteiro de instalação/reinstalação
./scripts/nx rescue         # roteiro de recuperação
```

O `nx` mostra os comandos, mas não executa `sudo`, `dd`, `nixos-anywhere` nem `nixos-install`.

---

## Arquivos que você pode editar

| Arquivo | Pode mexer? | Para quê |
|---|---|---|
| `settings.nix` | ✅ sim | Tema, cor, wallpaper, monitores, teclado, opções simples |
| `apps.nix` | ✅ sim | Lista de programas CLI e GUI |
| `avancado.nix` | ⚠️ com cuidado | Ajustes específicos e avançados da máquina |
| `default.nix` | ⚠️ normalmente não | Só importa os arquivos acima e o hardware |
| `hosts.nix` | ⚠️ com cuidado | Registro central de todas as máquinas |
| `flake.nix` / `flake.lock` | ❌ não à mão | Entradas e versões travadas do projeto |

---

## Se aparecer um erro

1. Rode `./scripts/nx doctor`.
2. Leia o log mais recente em `.nx-logs/`.
3. Consulte [ERROS-COMUNS.md](ERROS-COMUNS.md).
4. Se nada resolver, use `./scripts/nx undo` para voltar ao estado anterior.

Para entender as palavras do mundo Nix, veja o [GLOSSARIO.md](GLOSSARIO.md).
