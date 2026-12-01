# Vale da Aurora — edição educativa

Simulador rural em Godot 4.7.2, ambientado no semiárido baiano. Abra `vale-da-aurora/project.godot` no Godot e pressione F5. A versão publicada oferece jogo Web e executável Windows x64; não há download Linux nesta entrega.

## Jogar no Windows

Na página Baixar para Windows, baixe o ZIP, extraia todo o conteúdo e abra `ValeDaAurora.exe`. Requer Windows 10/11 de 64 bits e driver com OpenGL 3.3. Não é necessário instalar Godot ou manter conexão com internet. Recursos, fontes e áudio estão incorporados. O pacote inclui instruções e licenças.

## Controles

- WASD/setas, analógico ou D-pad: andar em quatro direções.
- 1/LB: enxada; 2/RB: regador; 3/Y: sementes. Repita 3 para trocar a cultura.
- 4/L3: adubo; repita para alternar composto orgânico e mineral.
- Clique/C/X do Xbox: usar ferramenta ou colher em um canteiro próximo.
- X do teclado/A do Xbox/botão direito: interagir com cisterna, casa, caixa, Feira ou Lúcia próximas.
- E/Tab/Start: bolsa e diário. Q: Caderno da roça, também acessível pelo menu no controle. T/R3: dormir perto da casa. Esc/Back: pausa/voltar.
- Menus: mouse/teclado ou D-pad/A. Telas longas têm rolagem e foco acompanhado.

## Água e terra

O regador começa vazio e carrega até 12 L. Vá à cisterna à esquerda, use X e escolha Encher regador. A transferência retira da reserva, sem criar água nem contar como consumo. Regar retira somente do regador. Chuva e compras abastecem a cisterna; a chuva também irriga solo preparado. A necessidade varia por cultura: feijão 2 L, mandioca 1 L, milho 4 L. Regas repetidas em terra úmida não gastam água.

Prepare o solo, plante, regue e durma. Feijão cresce em 4 dias irrigados e rebrota em 2; mandioca em 8; milho em 6. Dias secos não contam; seca além da resistência reduz crescimento. Colher guarda a produção na bolsa. Envie-a na caixa fixa ao lado da casa para receber durante a noite. É possível retirar os itens antes de dormir. A meta continua sendo 12 colheitas, R$100 de vendas menos compras/taxas e cisterna ampliada.

## Feira e fertilizantes

A barraca se chama **Feira** e abre das 08:00 às 18:00. As compras exigem proximidade e saldo. Há sementes, água (+40 L por R$5), rapadura (+30 energia por R$8), ampliação da cisterna (240 L por R$40) e dois adubos.

- Composto orgânico: R$5. No modelo do jogo, conserva uma noite de umidade e concede um dia extra de crescimento após duas noites irrigadas.
- Fertilizante mineral: R$7. Representa um produto solúvel; concede o bônus na primeira noite irrigada e não conserva umidade.

Aplique com 4 e clique/C em solo preparado. Uma unidade atende um canteiro e ciclo, custa energia, não pode ser sobreposta e termina na colheita. O marcador verde indica composto; azul indica mineral. Sem água, adubo não gera crescimento. Os efeitos usados são persistidos, para não duplicar ao carregar.

Os números são regras didáticas, não doses/prazos reais. Orgânicos acrescentam matéria orgânica e sua disponibilização de muitos nutrientes depende da decomposição. Minerais têm composição conhecida; existem produtos solúveis e de liberação lenta. Ambos podem ser usados de maneira inadequada. Análise do solo, cultura, produto e orientação técnica fundamentam recomendações reais. Veja `FONTES_EDUCATIVAS.md`.

## Caderno, comunidade e física

O Caderno Q e a Feira explicam natural/mineral, dose, conservação da água e matéria orgânica. Há um desafio com feedback, sem perda de dinheiro/energia. Quatro experiências ficam registradas: buscar água, aplicar adubo, empurrar uma caixa e responder corretamente. As lições são offline; links públicos da Embrapa são leitura opcional na internet.

Dona Lúcia dá amizade na primeira conversa diária e uma encomenda de 3 feijões por R$35, mais amizade, uma única vez. A cada 10 colheitas sobe um nível de cultivo (máximo 5), diminuindo o custo de energia a partir do nível 3.

Duas caixas pequenas usam física real RigidBody2D: massa, forças, resistência ao movimento e colisões. Empurre andando e observe como desaceleram ao soltar. Cercas bloqueiam passagem, com abertura central livre. A caixa de expedição permanece fixa. Esc → Organizar caixas móveis recoloca objetos nas posições iniciais. As posições persistem. A física é uma representação simplificada do plano visto de cima.

## Tempo, energia e áudio

Dia de 06:00 a 02:00, a cada 7 segundos passam 10 minutos. Menus pausam. Anoitece a partir das 18:00. Enxada, sementes, regador e adubo gastam energia; ações inválidas não gastam. Cansada, Aurora anda mais devagar. Coma rapadura na bolsa ou durma em casa. Antes da meia-noite recupera 100; depois, 80. Às 02:00 há desmaio, resgate de 10% do saldo (máx. R$20) e recuperação de 60. Sem perda de inventário.

Som e música, no título ou em Esc, controla trilha/efeitos/ambiente e silêncio, com preferências salvas em `user://audio.cfg`. Duas trilhas originais (dia/noite), três ambientes (campo/noite/chuva) e 14 efeitos sintetizados. Na Web, o áudio começa após o primeiro gesto. No desktop, começa no título. Menus reduzem o fundo e as músicas transitam suavemente. `tools/gerar_audio.py` recria os assets com numpy/scipy/ffmpeg, que não são necessários para jogar.

## Salvamento e compatibilidade

Um espaço local em `user://fazenda_v1.json`, com arquivo temporário antes da troca. Preserva calendário, hora, clima, água/reserva/regador, saldo, energia, comida, inventário, expedição, culturas/rebrota/adubação, experiência, amizade, missão, aprendizados, posição e caixas. Salvamentos anteriores são aceitos; campos novos iniciam vazios sem apagar saldo ou cultivo. Carregar não simula um dia nem duplica entregas ou bônus. Salva ao dormir, comprar, concluir encomenda ou escolher Salvar. Desktop salva também ao fechar normalmente ou escolher Salvar e sair.

O navegador guarda dados localmente e não sincroniza com o executável. Permita armazenamento para continuar. O ZIP Web precisa ser servido: `python3 jogar.py`, depois `http://localhost:3000`. Não abra o HTML via file://. Requer WebGL 2, DecompressionStream e teclado/mouse ou controle; ainda não há controles virtuais de celular.

## Verificar e exportar

- `godot --headless --fixed-fps 60 --path vale-da-aurora res://tests/TesteCiclo.tscn` — 41 verificações de campanha e regressão.
- `godot --headless --path vale-da-aurora res://tests/TesteAudio.tscn` — 15 verificações de áudio/mixer/preferências.
- `godot --headless --fixed-fps 60 --path vale-da-aurora res://tests/TesteEducacao.tscn` — 35 verificações de água, adubação, física, migração, fontes e aprendizagem.

Use perfis separados de dados (XDG_DATA_HOME no Linux) para não substituir sua jornada ao testar. As 91 verificações passam e as telas foram inspecionadas no Godot nativo. Execução Windows e QA de navegador não disponíveis nesta sessão. O formato PE x64, o pacote incorporado, o ZIP e sua reconstrução por download são checados.

Instale os templates oficiais Godot 4.7.2. Exporte pelos presets Windows ou Web para um caminho absoluto. `tests/*` é excluído. O site comprime WASM com gzip e verifica o pacote Windows por SHA-256 antes de entregar um único ZIP.

## Créditos e limites

Cenário original gerado para o projeto, sprites fornecidos de Aurora e áudio original sintetizado. Culturas, ícones e caixas ainda são Placeholder de Arte. Atkinson Hyperlegible e Pixelify Sans sob SIL Open Font License (incluídas); Godot Engine sob MIT, licença incluída. A interface atual usa Atkinson com suavização, corpo mínimo de 13px, títulos em negrito e avisos de alto contraste.

Ainda é uma demonstração de fazenda compacta: sem vila explorável, pesca, mineração, festivais ou estações com mapa próprio. As simulações de solo, nutrientes, água e física não substituem orientação técnica. Nenhum arquivo ou música de Stardew Valley foi utilizado.

## Relatório acadêmico

O [relatório no formato SBC](docs/relatorio-sbc/Relatorio_Vale_da_Aurora_SBC.pdf) está disponível também em [Word](docs/relatorio-sbc/Relatorio_Vale_da_Aurora_SBC.docx) e [LaTeX](docs/relatorio-sbc/relatorio.tex), com capturas da edição educativa. Os campos de autoria e instituição precisam ser preenchidos.
