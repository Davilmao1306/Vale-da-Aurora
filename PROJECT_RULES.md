# Vale da Aurora - Diretrizes de Desenvolvimento

## Visão Geral
- **Engine:** Godot 4 (2D, Pixel Art).
- **Mecânicas Base:** Inspirado em Stardew Valley (grid de plantação, uso de ferramentas, dias/clima).
- **Tema:** Simulador rural educativo no semiárido baiano, Feira de Santana - BA.
- **Protagonista (Aurora):** Jovem agricultora aventureira. Mulher negra, pele marrom, cabelo crespo volumoso com faixa amarela. Veste camiseta branca, jardineira azul e botas marrons.

## Propósito Social e Educativo
- O jogo deve ensinar sobre agricultura familiar, sustentabilidade e os desafios reais do clima semiárido.
- **Reflexo no Código:** Sistemas e variáveis devem focar em conservação do solo, gestão rigorosa do uso da água (cisternas, irrigação consciente), custo de produção e lucro real, além de lidar com períodos de estiagem e escolhas de culturas adequadas (ex: feijão-caupi, mandioca).

## Regras Técnicas
- **Resolução Base:** 640x360 (Stretch mode: viewport, Aspect: expand). A interface deve usar Anchor Presets para ser responsiva e manter os pixels nítidos.
- **Física e Movimento:** Usar `CharacterBody2D` para a protagonista, com movimentação em 4 direções.
- **Arquitetura de Dados:** Usar `Resource` (arquivos .tres) para definir os dados estáticos das sementes, itens, ferramentas e colheitas.
- **Comunicação:** Usar Sinais (Signals) para conectar a interface (UI) aos sistemas do jogo.
- **Padrão de Código e Idioma:** Todo o código GDScript DEVE ser escrito em Português do Brasil (ex: `colher_planta()`, `nivel_agua`). O que a IA não conseguir gerar de arte/som deve ser marcado como `Placeholder`.

## Entradas e Controles (Input Map)
O código deve escutar ações genéricas mapeadas no Input Map do Godot, garantindo suporte a Teclado/Mouse, Xbox e PlayStation:
- `mover_cima`: Tecla W, Seta para Cima, Analógico Esquerdo para Cima, D-pad Cima.
- `mover_baixo`: Tecla S, Seta para Baixo, Analógico Esquerdo para Baixo, D-pad Baixo.
- `mover_esquerda`: Tecla A, Seta Esquerda, Analógico Esquerdo para Esquerda, D-pad Esquerda.
- `mover_direita`: Tecla D, Seta Direita, Analógico Esquerdo para Direita, D-pad Direita.
- `acao_principal` (Usar ferramenta): Botão Esquerdo do Mouse, Tecla C, Joypad Botão X (Xbox) / Quadrado (PS).
- `interagir` (Falar/Pegar): Botão Direito do Mouse, Tecla X, Joypad Botão A (Xbox) / Cruz (PS).
- `abrir_inventario`: Tecla Tab, Tecla e, Joypad Botão Start / Back / View (Xbox) / Share (PS).
- `abrir_menu` (Pausar/Sistema): Tecla Esc, Joypad Botão Select / Menu / Options.