# Declarative SXHKD keybindings definition for BSPWM.
{
  lib,
  config,
  cfg,
  pkgs,
  mod,
  ctrlMod,
  fmCmd,
  termCmd,
  browserLaunchCmd,
  desktopRightClickScript,
  desktopFocusScript,
  desktopNodeScript,
  toggleDesktopScript,
  scratchpadScript,
  quickSettings,
  screenshotScript,
  screenshotBindings,
  resizeScript,
  pseudoTileScript,
  colorPickerScript,
  volumeOsd,
  mediaControl,
  brightnessOsd,
  kbdBrightnessOsd,
}:
{
  # =========================================================================
  # CENTRAL DE CONTROLE, PREFERÊNCIAS E AJUDA
  # =========================================================================
  # Clique com botão direito na área de trabalho vazia (Root Window): abre o painel Quick Settings
  "~button3" = "${desktopRightClickScript}";
  # Super + Botão Direito do mouse: abre o painel Quick Settings
  "${mod} + button3" = "${quickSettings}";
  # Super + Vírgula: atalho universal de Preferências e Painel Quick Settings (estilo macOS/GNOME)
  "${mod} + comma" = "${quickSettings}";
  # Super + C: atalho mnemônico para a Central de Controle (Control Center / Quick Settings)
  "${mod} + c" = "${quickSettings}";
  # Super + /: abre o Manual Interativo de Atalhos (Cheat-Sheet via Rofi)
  "${mod} + slash" = "${quickSettings} --manual";
  # Super + F1: Ajuda do sistema e guia de teclas de atalho
  "${mod} + F1" = "${quickSettings} --manual";

  # =========================================================================
  # FERRAMENTAS DE TELA E CORES
  # =========================================================================
  # Super + P: conta-gotas de cor (Colorpicker) - copia código HEX para a área de transferência
  "${mod} + p" = "${colorPickerScript}";
  # Super + Shift + P: menu completo de captura de tela com opções avançadas (ScreenShoTer via Rofi)
  "${mod} + shift + p" = "${screenshotScript} menu";

  # =========================================================================
  # LANÇADORES DE APLICATIVOS (ESTILO SPOTLIGHT / ROFI)
  # =========================================================================
  # Super + Espaço: menu lançador de aplicativos instalados (Rofi drun)
  "${mod} + space" = "${pkgs.rofi}/bin/rofi -show drun";
  # Super + D: atalho clássico para o lançador de aplicativos (Rofi drun)
  "${mod} + d" = "${pkgs.rofi}/bin/rofi -show drun";
  # Super + Shift + D: executor de comandos de terminal e binários no PATH (Rofi run)
  "${mod} + shift + d" = "${pkgs.rofi}/bin/rofi -show run";

  # Super + B: abre o navegador web padrão (Firefox / LibreWolf)
  "${mod} + b" = browserLaunchCmd;
  # Super + Shift + B: menu interativo de gerenciamento e pareamento Bluetooth (rofi-bluetooth)
  "${mod} + shift + b" = "rofi-bluetooth";
  # Super + V: histórico da área de transferência (greenclip via Rofi)
  "${mod} + v" =
    "${pkgs.rofi}/bin/rofi -modi \"clipboard:greenclip print\" -show clipboard -run-command '{cmd}'";
  # Super + Ponto (.): seletor rápido de emojis (rofimoji via Rofi)
  "${mod} + period" = "rofimoji --selector rofi";
  # Super + Shift + A: seletor rápido de saída de áudio (fone / alto-falante / HDMI)
  "${mod} + shift + a" = "rofi-audio-output";
  # Super + Shift + C: alternar Modo Cafeína (inibe bloqueio automático em vídeos/reuniões)
  "${mod} + shift + c" = "caffeine-toggle";
  # Tecla de mudo do microfone com OSD
  "XF86AudioMicMute" = "desktop-mic-toggle";

  # Super + Enter: abre o emulador de terminal principal em $HOME
  "${mod} + Return" = termCmd;
  # Super + Enter do Teclado Numérico: abre o emulador de terminal principal
  "${mod} + KP_Enter" = termCmd;
  # Super + T: atalho alternativo para abrir o terminal
  "${mod} + t" = termCmd;

  # Super + E: abre o gerenciador de arquivos padrão (Thunar) em $HOME
  "${mod} + e" = fmCmd;
  # Super + Shift + E: atalho alternativo para o gerenciador de arquivos
  "${mod} + shift + e" = fmCmd;

  # Super + W: alternador visual de janelas ativas em todos os workspaces (Rofi window)
  "${mod} + w" = "${pkgs.rofi}/bin/rofi -show window";

  # Super + U: abre ou oculta o terminal suspenso flutuante rápido (Scratchpad drop-down)
  "${mod} + u" = "${scratchpadScript}";

  # =========================================================================
  # CONTROLE DE NOTIFICAÇÕES (DUNST)
  # =========================================================================
  # Super + N ou Super + Shift + Espaço: fecha a notificação ativa imediatamente
  "${mod} + n" = "${pkgs.dunst}/bin/dunstctl close";
  "${mod} + shift + space" = "${pkgs.dunst}/bin/dunstctl close";
  # Super + Shift + N: fecha todas as notificações na tela
  "${mod} + shift + n" = "${pkgs.dunst}/bin/dunstctl close-all";
  # Super + Alt + N: reabre a última notificação fechada (histórico)
  "${mod} + alt + n" = "${pkgs.dunst}/bin/dunstctl history-pop";
  # Super + Ctrl + N: menu de contexto/ações da notificação ativa
  "${mod} + ctrl + n" = "${pkgs.dunst}/bin/dunstctl context";

  # =========================================================================
  # GERENCIAMENTO DE JANELAS (FECHAMENTO E ENCERRAMENTO)
  # =========================================================================
  # Super + Q: fecha a janela ativa normalmente (sinal de fechamento suave)
  "${mod} + q" = "bspc node -c";
  # Super + Shift + Q: força o encerramento imediato do processo da janela (kill)
  "${mod} + shift + q" = "bspc node -k";
  # Super + Shift + Escape: atalho de emergência para matar processo de janela travada
  "${mod} + shift + Escape" = "bspc node -k";

  # =========================================================================
  # ESTADOS DE JANELA (FLUTUANTE / TELA CHEIA / PSEUDO-TILED / MONOCLE)
  # =========================================================================
  # Super + F: alterna a janela entre modo flutuante (floating) e modo grade (tiling)
  "${mod} + f" = "bspc node -t '~floating'";
  # Super + S: atalho alternativo para alternar estado flutuante/tiling
  "${mod} + s" = "bspc node -t '~floating'";
  # Super + A: alterna a janela ativa em modo Tela Cheia (Fullscreen)
  "${mod} + a" = "bspc node -t '~fullscreen'";
  # Super + Shift + F: alterna o modo Pseudo-Tiled (janela na grade mas com tamanho natural original)
  "${mod} + shift + f" = "${pseudoTileScript}";
  # Super + Shift + T: atalho alternativo para o modo Pseudo-Tiled
  "${mod} + shift + t" = "${pseudoTileScript}";
  # Super + M: alterna o layout da área de trabalho atual para Monocle (janela maximizada individual)
  "${mod} + m" = "bspc desktop -l next";

  # =========================================================================
  # CAMADAS E SOBREPOSIÇÃO (PIP / SEMPRE NO TOPO)
  # =========================================================================
  # Super + =: coloca a janela focada na camada superior ('above' - sempre sobre as outras / Picture-in-Picture)
  "${mod} + equal" = "bspc node focused -l above";
  # Super + +: atalho alternativo para fixar a janela no topo
  "${mod} + plus" = "bspc node focused -l above";
  # Super + _: retorna a janela focada para a camada normal de sobreposição
  "${mod} + underscore" = "bspc node focused -l normal";

  # =========================================================================
  # MINIMIZAR / ESCONDER JANELAS E MOSTRAR ÁREA DE TRABALHO
  # =========================================================================
  # Super + Y: esconde/minimiza a janela ativa da tela
  "${mod} + y" = "bspc node -g hidden=on";
  # Super + Menos (-): atalho alternativo para minimizar/esconder a janela ativa
  "${mod} + minus" = "bspc node -g hidden=on";

  # Super + Shift + Y: desoculta e restaura o foco da última janela minimizada
  "${mod} + shift + y" = "bspc node any.hidden.local -g hidden=off -f";
  # Super + Shift + Menos (-): atalho alternativo para restaurar a janela minimizada
  "${mod} + shift + minus" = "bspc node any.hidden.local -g hidden=off -f";

  # Super + Shift + M: Mostrar Área de Trabalho (minimiza todas as janelas do workspace ou restaura todas)
  "${mod} + shift + m" = "${toggleDesktopScript}";

  # =========================================================================
  # BLOQUEIO DE SESSÃO E SEGURANÇA
  # =========================================================================
  # Super + Ctrl + Q: bloqueia a sessão do usuário com a tela de bloqueio
  "${mod} + ${ctrlMod} + q" = "bspwm-lock || loginctl lock-session";
  # Super + Shift + X: atalho alternativo para bloquear a tela
  "${mod} + shift + x" = "bspwm-lock || loginctl lock-session";
  # Super + Shift + L: atalho padrão de bloqueio de tela (Lock Screen)
  "${mod} + shift + l" = "bspwm-lock || loginctl lock-session";
  # Tecla de hardware ScreenSaver: aciona o bloqueador de tela
  "XF86ScreenSaver" = "bspwm-lock || loginctl lock-session";

  # =========================================================================
  # NAVEGAÇÃO E FOCO ENTRE JANELAS
  # =========================================================================
  # Super + H/J/K/L: navega o foco direcional entre janelas (Esquerda, Baixo, Cima, Direita - estilo Vim)
  "${mod} + {h,j,k,l}" = "bspc node -f {west,south,north,east}";
  # Super + Setas: navega o foco direcional entre janelas pelas teclas direcionais
  "${mod} + {Left,Down,Up,Right}" = "bspc node -f {west,south,north,east}";
  # Super + Shift + H/J/K/L: move e troca a posição da janela ativa com a janela vizinha (Vim)
  "${mod} + shift + {h,j,k,l}" = "bspc node -s {west,south,north,east}";
  # Super + Shift + Setas: move e troca a posição da janela ativa na direção das setas
  "${mod} + shift + {Left,Down,Up,Right}" = "bspc node -s {west,south,north,east}";

  # Super + Tab: cicla o foco para a próxima janela visível no workspace ativo
  "${mod} + Tab" = "bspc node -f next.local.!hidden.window || bspc node -f next.local.window";
  # Super + Shift + Tab: cicla o foco para a janela anterior no workspace ativo
  "${mod} + shift + Tab" = "bspc node -f prev.local.!hidden.window || bspc node -f prev.local.window";
  # Super + `: cicla o foco para a próxima janela (atalho alternativo estilo macOS)
  "${mod} + grave" = "bspc node -f next.local.!hidden.window || bspc node -f next.local.window";
  # Super + Shift + `: cicla o foco para a janela anterior
  "${mod} + shift + grave" =
    "bspc node -f prev.local.!hidden.window || bspc node -f prev.local.window";
  # Super + \: retorna o foco instantaneamente para a última janela focada anteriormente
  "${mod} + backslash" = "bspc node -f last.local.!hidden.window";

  # Super + Ctrl + Tab: troca a posição física da janela ativa com a próxima janela
  "${mod} + ctrl + Tab" = "bspc node -s next.local.!hidden.window";
  # Super + Ctrl + Shift + Tab: troca a posição física da janela ativa com a janela anterior
  "${mod} + ctrl + shift + Tab" = "bspc node -s prev.local.!hidden.window";
  # Super + Ctrl + `: troca de posição com a próxima janela
  "${mod} + ctrl + grave" = "bspc node -s next.local.!hidden.window";
  # Super + Ctrl + Shift + `: troca de posição com a janela anterior
  "${mod} + ctrl + shift + grave" = "bspc node -s prev.local.!hidden.window";

  # =========================================================================
  # NAVEGAÇÃO AVANÇADA NA ÁRVORE BSP (PAI E IRMÃO)
  # =========================================================================
  # Super + Ctrl + P: move o foco para o nó pai da árvore BSP (@parent)
  "${mod} + ctrl + p" = "bspc node -f @parent";
  # Super + Ctrl + B: move o foco para o nó irmão da árvore BSP (@brother)
  "${mod} + ctrl + b" = "bspc node -f @brother";
  # Super + Ctrl + Shift + P: troca de posição com o nó pai na árvore BSP
  "${mod} + ctrl + shift + p" = "bspc node -s @parent";
  # Super + Ctrl + Shift + B: troca de posição com o nó irmão na árvore BSP
  "${mod} + ctrl + shift + b" = "bspc node -s @brother";

  # =========================================================================
  # GERENCIAMENTO DINÂMICO DE LAYOUTS (BSP-LAYOUT)
  # =========================================================================
  # Super + Ctrl + Espaço: cicla para o próximo layout automático (Tall, Wide, Grid, Even, Monocle)
  "${mod} + ctrl + space" = "bsp-layout-switch next";
  # Super + Ctrl + Shift + Espaço: retorna para o layout anterior
  "${mod} + ctrl + shift + space" = "bsp-layout-switch prev";
  # Super + Ctrl + L: abre menu interativo no Rofi para escolher o layout do workspace
  "${mod} + ctrl + l" = "rofi-bsp-layout";
  # Super + Ctrl + T: aplica diretamente o layout 'Tall' (Master-Stack DWL)
  "${mod} + ctrl + t" = "bsp-layout-switch tall";
  # Super + Ctrl + C: aplica diretamente o layout 'Columns' (Colunas paralelas Niri)
  "${mod} + ctrl + c" = "bsp-layout-switch columns";
  # Super + Ctrl + Z: promove a janela ativa para Master (Zoom estilo DWL/DWM)
  "${mod} + ctrl + z" = "bsp-layout zoom";
  # Super + Ctrl + W: aplica diretamente o layout 'Wide' (linha mestre no topo)
  "${mod} + ctrl + w" = "bsp-layout-switch wide";
  # Super + Ctrl + G: aplica diretamente o layout 'Grid' (grade simétrica balanceada)
  "${mod} + ctrl + g" = "bsp-layout-switch grid";
  # Super + Ctrl + E: aplica diretamente o layout 'Even' (divisão perfeitamente igual)
  "${mod} + ctrl + e" = "bsp-layout-switch even";
  # Super + Ctrl + M: aplica diretamente o layout 'Monocle' (janela cheia)
  "${mod} + ctrl + m" = "bsp-layout-switch monocle";
  # Super + Ctrl + R: reseta a organização do workspace para o layout padrão
  "${mod} + ctrl + r" = "bsp-layout-switch reset";

  # =========================================================================
  # MULTI-MONITORES
  # =========================================================================
  # Super + [: move o foco para o monitor anterior
  "${mod} + bracketleft" = "bspc monitor -f prev";
  # Super + ]: move o foco para o próximo monitor
  "${mod} + bracketright" = "bspc monitor -f next";
  # Super + Shift + [: move a janela ativa para o monitor anterior e acompanha o foco
  "${mod} + shift + bracketleft" = "bspc node -m prev --follow";
  # Super + Shift + ]: move a janela ativa para o próximo monitor e acompanha o foco
  "${mod} + shift + bracketright" = "bspc node -m next --follow";

  # =========================================================================
  # ÁREAS DE TRABALHO / WORKSPACES (1 A 10, ONDE 0 É O WORKSPACE 10)
  # =========================================================================
  # Super + [1-9,0]: muda o foco para a área de trabalho 1 a 10
  "${mod} + {1-9,0}" = "${desktopFocusScript} {1-9,0}";
  # Super + Shift + [1-9,0]: move a janela focada para a área 1 a 10 e muda o foco junto (--follow)
  "${mod} + shift + {1-9,0}" = "${desktopNodeScript} {1-9,0} true";
  # Super + Ctrl + [1-9,0]: move a janela para a área 1 a 10 em segundo plano (sem mudar o foco da tela)
  "${mod} + ctrl + {1-9,0}" = "${desktopNodeScript} {1-9,0} false";

  # =========================================================================
  # REDIMENSIONAMENTO DE JANELAS (EXPANDIR / CONTRAIR)
  # =========================================================================
  # Super + Ctrl + Setas: redimensionamento inteligente (expande ou contrai conforme a posição da janela)
  "${mod} + ctrl + {Left,Down,Up,Right}" = "${resizeScript} {left,down,up,right}";
  # Super + Ctrl + H/J/K/L: redimensionamento inteligente usando as teclas Vim
  "${mod} + ctrl + {h,j,k,l}" = "${resizeScript} {left,down,up,right}";
  # Super + Ctrl + Shift + H/J/K/L: atalho alternativo Vim
  "${mod} + ctrl + shift + {h,j,k,l}" = "${resizeScript} {left,down,up,right}";

  # =========================================================================
  # REINICIALIZAÇÃO DO AMBIENTE
  # =========================================================================
  # Super + Shift + R: recarrega o BSPWM, reinicia o SXHKD e reabre a Polybar
  "${mod} + shift + r" = "bspc wm -r; ${pkgs.procps}/bin/pkill -USR1 -x sxhkd; polybar-launch &";
  # Super + Escape: recarrega o daemon de atalhos SXHKD sem reiniciar a sessão
  "${mod} + Escape" = "${pkgs.procps}/bin/pkill -USR1 -x sxhkd";

  # =========================================================================
  # CONTROLES DE VOLUME E MÍDIA (COM OSD DUNST)
  # =========================================================================
  # Tecla Volume Up: aumenta o volume em 2% com feedback visual OSD
  "XF86AudioRaiseVolume" = "${volumeOsd} up";
  # Tecla Volume Down: diminui o volume em 2% com feedback visual OSD
  "XF86AudioLowerVolume" = "${volumeOsd} down";
  # Tecla Mute: ativa/desativa o mudo com feedback visual OSD
  "XF86AudioMute" = "${volumeOsd} mute";
  # Tecla Play/Pause: alterna reprodução/pausa de áudio/vídeo
  "XF86AudioPlay" = "${mediaControl} play-pause";
  # Tecla Next: avança para a próxima faixa de mídia
  "XF86AudioNext" = "${mediaControl} next";
  # Tecla Previous: retrocede para a faixa de mídia anterior
  "XF86AudioPrev" = "${mediaControl} prev";
  # Tecla Stop: interrompe a reprodução de mídia
  "XF86AudioStop" = "${mediaControl} stop";

  # =========================================================================
  # CONTROLES DE BRILHO DA TELA
  # =========================================================================
  # Tecla Brilho + (F2 / Fn+F2): aumenta o brilho da tela em 2% com OSD
  "XF86MonBrightnessUp" = "${brightnessOsd} up";
  # Tecla Brilho - (F1 / Fn+F1): diminui o brilho da tela em 2% com OSD
  "XF86MonBrightnessDown" = "${brightnessOsd} down";

  # =========================================================================
  # CONTROLES DE ILUMINAÇÃO DO TECLADO (NOTEBOOKS E LOGITECH MX KEYS)
  # =========================================================================
  # Tecla Hardware Iluminação +: aumenta o brilho do teclado
  "XF86KbdBrightnessUp" = "${kbdBrightnessOsd} up";
  # Tecla Hardware Iluminação -: diminui o brilho do teclado
  "XF86KbdBrightnessDown" = "${kbdBrightnessOsd} down";
  # Tecla Hardware Alternar Luz: liga/desliga a luz do teclado
  "XF86KbdLightOnOff" = "${kbdBrightnessOsd} toggle";

  # Super + F6 (ou Fn+F6 em MacBook): aumenta luz do teclado
  "${mod} + F6" = "${kbdBrightnessOsd} up";
  # Super + F5 (ou Fn+F5 em MacBook): diminui luz do teclado
  "${mod} + F5" = "${kbdBrightnessOsd} down";
  # Super + Shift + F5: alterna luz do teclado
  "${mod} + shift + F5" = "${kbdBrightnessOsd} toggle";

  # Super + F4 (Logitech MX Keys / teclados padrão): aumenta luz do teclado
  "${mod} + F4" = "${kbdBrightnessOsd} up";
  # Super + F3 (Logitech MX Keys / teclados padrão): diminui luz do teclado
  "${mod} + F3" = "${kbdBrightnessOsd} down";
  # Super + Shift + F4: alterna luz do teclado (Logitech MX Keys)
  "${mod} + shift + F4" = "${kbdBrightnessOsd} toggle";
}
// screenshotBindings
//
  lib.optionalAttrs (config.desktop.bspwm.polybar.enable && config.desktop.bspwm.polybar.tray.enable)
    {
      # Bandeja do Sistema Stalonetray (oculta/exibe)
      "${mod} + i" = "stalonetray-toggle";
      "${mod} + shift + i" = "stalonetray-toggle";
    }
// lib.optionalAttrs (mod == "super") {
  # Super + Alt + Setas / H,J,K,L: redimensionamento rápido tradicional de janelas
  "super + alt + {Left,Down,Up,Right}" = "${resizeScript} {left,down,up,right}";
  "super + alt + {h,j,k,l}" = "${resizeScript} {left,down,up,right}";
}
// (config.desktop.bspwm.extraKeybindings or { })
// cfg.keybindings
// cfg.extraKeybindings
