#!/usr/bin/env bash
# nx-smoke.sh — testes herméticos dos comandos principais do nx.
#
# Uso:
#   ./scripts/tests/nx-smoke.sh [caminho-do-repositorio]
#
# O script copia o nx, o catálogo e um apps.nix de exemplo para um diretório
# temporário e nunca altera o repositório real.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="${1:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
NX_SOURCE="$REPO_ROOT/scripts/nx"
CATALOG_SOURCE="$REPO_ROOT/data/programas.tsv"

fail() {
  printf '❌ %s\n' "$*" >&2
  exit 1
}

pass() {
  printf '✅ %s\n' "$*"
}

[ -x "$NX_SOURCE" ] || fail "nx não encontrado ou sem permissão: $NX_SOURCE"
[ -f "$CATALOG_SOURCE" ] || fail "catálogo não encontrado: $CATALOG_SOURCE"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/nx-smoke.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/scripts" "$WORK/data" "$WORK/home-manager/hosts/test"
cp "$NX_SOURCE" "$WORK/scripts/nx"
chmod +x "$WORK/scripts/nx"
cp "$CATALOG_SOURCE" "$WORK/data/programas.tsv"

cat > "$WORK/hosts.nix" <<'EOF'
{
  home = {
    test = {
      desktop = "bspwm";
    };
  };

  nixos = {
    iso-rocinante = {
      desktop = "xfce4";
      isISO = true;
    };
  };

  isos = [
    "xfce4"
    null
  ];
}
EOF

cat > "$WORK/home-manager/hosts/test/settings.nix" <<'EOF'
{
  theme.name = "catppuccin-mocha";
}
EOF

mkdir -p "$WORK/bin"
cat > "$WORK/bin/home-manager" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORK/bin/home-manager"
export PATH="$WORK/bin:$PATH"

cat > "$WORK/home-manager/hosts/test/apps.nix" <<'EOF'
{
  my.apps = {
    channel = "stable";

    channels = {
      opencode-desktop = "unstable";
    };

    cli = [
      "htop"
    ];

    gui = [
      "opencode-desktop"
    ];
  };
}
EOF

run_nx() {
  # Invoca via bash: dentro do sandbox do Nix não existe /usr/bin/env, então
  # executar o script pelo shebang falharia mesmo com o bash no PATH.
  (cd "$WORK" && NX_HOST=test NX_SKIP_VALIDATE=1 bash "$WORK/scripts/nx" "$@")
}

APPS_FILE="$WORK/home-manager/hosts/test/apps.nix"

OUTPUT="$(run_nx apps list)"
printf '%s\n' "$OUTPUT" | grep -q 'Canal padrão: stable' || fail "apps list não mostrou o canal padrão"
printf '%s\n' "$OUTPUT" | grep -q 'opencode-desktop.*\[unstable\]' || fail "apps list não mostrou o canal por programa"
pass "apps list lê canais"

run_nx apps add ripgrep >/dev/null
grep -q 'opencode-desktop = "unstable";' "$APPS_FILE" || fail "apps add removeu o canal existente"
grep -q '"ripgrep"' "$APPS_FILE" || fail "apps add não gravou o programa CLI"
pass "apps add preserva canais"

run_nx apps add jq unstable >/dev/null
grep -q 'jq = "unstable";' "$APPS_FILE" || fail "apps add não gravou o canal do programa"
pass "apps add aceita canal opcional"

run_nx apps channel opencode-desktop stable >/dev/null
if grep -q 'opencode-desktop = "unstable";' "$APPS_FILE"; then
  fail "apps channel não removeu a sobreposição ao voltar para o padrão"
fi
grep -q '"opencode-desktop"' "$APPS_FILE" || fail "apps channel removeu o programa da lista"
pass "apps channel volta ao canal padrão"

run_nx apps remove jq >/dev/null
if grep -q '"jq"' "$APPS_FILE"; then
  fail "apps remove não removeu o programa"
fi
if grep -q 'jq = "unstable";' "$APPS_FILE"; then
  fail "apps remove não removeu o canal do programa"
fi
pass "apps remove limpa programa e canal"

run_nx apps help | grep -q 'apps channel' || fail "apps help não documenta o comando channel"
pass "apps help documenta canais"

run_nx start >/dev/null
pass "start reconhece máquina configurada"

(cd /tmp && NX_REPO="$WORK" NX_HOST=test NX_SKIP_VALIDATE=1 bash "$WORK/scripts/nx" start >/dev/null)
pass "nx funciona fora da raiz do repositório via NX_REPO"

OUTPUT="$(run_nx iso list)"
printf '%s\n' "$OUTPUT" | grep -q 'iso-xfce4' || fail "iso list não mostrou a ISO genérica"
printf '%s\n' "$OUTPUT" | grep -q 'iso-console' || fail "iso list não mostrou a ISO console (null)"
printf '%s\n' "$OUTPUT" | grep -q 'iso-rocinante' || fail "iso list não mostrou a ISO dedicada"
pass "iso list lê hosts.nix"

if run_nx iso nao-existe >/dev/null 2>&1; then
  fail "iso aceitou um nome inexistente"
fi
pass "iso recusa nome inexistente"

OUTPUT="$(run_nx install rocinante-vm)"
printf '%s\n' "$OUTPUT" | grep -q 'nixos-anywhere' || fail "install não mostrou nixos-anywhere"
printf '%s\n' "$OUTPUT" | grep -q 'nixos-rebuild switch' || fail "install não mostrou o switch do NixOS"
pass "install mostra o roteiro"

if run_nx install iso-rocinante >/dev/null 2>&1; then
  fail "install aceitou uma ISO como host"
fi
pass "install recusa ISO"

OUTPUT="$(run_nx rescue)"
printf '%s\n' "$OUTPUT" | grep -q 'nixos-enter' || fail "rescue não mostrou nixos-enter"
printf '%s\n' "$OUTPUT" | grep -q 'nixos-rebuild --rollback' || fail "rescue não mostrou o rollback"
pass "rescue mostra o roteiro"

OUTPUT="$(run_nx backup --list)"
printf '%s\n' "$OUTPUT" | grep -q 'Nenhum snapshot' || fail "backup --list deveria começar vazio"
pass "backup --list sem snapshots"

run_nx backup >/dev/null
SNAPSHOT_DIR="$WORK/.nx-backups/snapshots"
[ -d "$SNAPSHOT_DIR" ] || fail "backup não criou o diretório de snapshots"
SNAPSHOT="$(find "$SNAPSHOT_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
[ -n "$SNAPSHOT" ] || fail "backup não criou nenhum snapshot"
[ -f "$SNAPSHOT/config.tar.gz" ] || fail "snapshot sem config.tar.gz"
[ -f "$SNAPSHOT/manifest.txt" ] || fail "snapshot sem manifest.txt"
grep -q '^host=test$' "$SNAPSHOT/manifest.txt" || fail "manifest não registrou o host"
tar -tzf "$SNAPSHOT/config.tar.gz" | grep -q './home-manager/hosts/test/settings.nix' \
  || fail "snapshot não incluiu settings.nix"
pass "backup cria snapshot completo"

OUTPUT="$(run_nx backup --list)"
printf '%s\n' "$OUTPUT" | grep -q "$(basename "$SNAPSHOT")" || fail "backup --list não mostrou o snapshot"
pass "backup --list mostra snapshots"

printf '{\n  theme.name = "outro-tema";\n}\n' > "$WORK/home-manager/hosts/test/settings.nix"
run_nx restore --yes >/dev/null
grep -q 'catppuccin-mocha' "$WORK/home-manager/hosts/test/settings.nix" \
  || fail "restore não devolveu o settings.nix do snapshot"
pass "restore volta o snapshot mais recente"

run_nx backup >/dev/null
run_nx backup --keep 1 >/dev/null
SNAPSHOT_COUNT="$(find "$SNAPSHOT_DIR" -mindepth 1 -maxdepth 1 -type d | wc -l)"
[ "$SNAPSHOT_COUNT" -eq 1 ] || fail "backup --keep 1 manteve $SNAPSHOT_COUNT snapshots"
pass "backup --keep limita snapshots"

if run_nx restore snapshot-inexistente --yes >/dev/null 2>&1; then
  fail "restore aceitou um snapshot inexistente"
fi
pass "restore recusa snapshot inexistente"

if command -v nix-instantiate >/dev/null 2>&1; then
  # Em sandbox (nix flake check) o Nix não pode escrever em /nix/var/nix.
  # O store dummy permite apenas avaliar/parsear, sem tocar no store real.
  nix-instantiate --parse --store dummy:// "$APPS_FILE" >/dev/null \
    || fail "apps.nix gerado tem sintaxe inválida"
  pass "apps.nix gerado é sintaticamente válido"
fi

printf '\n✅ Testes do nx concluídos.\n'
