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
  (cd "$WORK" && NX_HOST=test NX_SKIP_VALIDATE=1 "$WORK/scripts/nx" "$@")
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

if command -v nix-instantiate >/dev/null 2>&1; then
  nix-instantiate --parse "$APPS_FILE" >/dev/null || fail "apps.nix gerado tem sintaxe inválida"
  pass "apps.nix gerado é sintaticamente válido"
fi

printf '\n✅ Testes do nx concluídos.\n'
