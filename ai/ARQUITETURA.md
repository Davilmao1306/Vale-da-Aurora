# Arquitetura — rotina da fazenda

Projeto Godot 4.7.2 em vale-da-aurora/. Viewport 640×360, GL Compatibility, código PT-BR, Resources e sinais.

## Autoloads

1. GerenciadorTempo: dia_atual, minutos, acumulador. `_process` avança 10 minutos a cada 7s enquanto em_jogo e sem pausa. `horario_alterado`, `dia_encerrado`, `dia_passou`. `avancar_dia` encerra cultivo/entrega antes de incrementar dia e reiniciar às 06:00. Não há atalho global para pular o dia. Às 02:00 chama dormir(true) na rotina.
2. GerenciadorClima: clima e chance de chuva, conectado ao dia_passou. Preservado.
3. GerenciadorJogo: água, saldo/economia, objetivos e salvamento JSON. Comprar valida proximidade/horário por GerenciadorRotina. Colher só conta colheitas; receita só aumenta ao liquidar expedição. Preços de sementes vêm dos valores existentes, rapadura do Resource. Mantém o arquivo fazenda_v1.json para migração por campos opcionais.
4. GerenciadorRotina: energia, alimentos, dicionários de produção/expedição, XP, amizade, missão e último resumo. Métodos usar_energia, comer, registrar_colheita, enviar, retirar, dormir, conversar, aceitar_missao, entregar_missao, serializar/restaurar. Sinais resumo_noturno(dados), acao_executada. Liquida expedição no dia_encerrado antes do canteiro e reseta energia/posição no dia_passou. Transação de sono protegida contra reentrada; saldo pago uma vez e expedição limpa antes de salvar. dormir(false) exige casa; dormir(true) aplica resgate/energia reduzida. A experiência não altera valores dos itens, apenas custo de esforço.

## Recursos e entidades

DadosConsumivel.gd + data/items/Rapadura.tres: nome/preço/energia. DadosPlantacao adiciona dias_crescimento e dias_rebrota aos preços/necessidade de água/resistência/texturas existentes. Planta registra dias_crescidos e em_rebrota, calcula fase visual por duração e mantém o comportamento de seca. Canteiro valida ações antes de cobrar energia; adiciona produção à bolsa, reinicia feijão ou remove cultura após colheita. Serialização inclui progresso de crescimento; para o legado calcula dias pela fase antiga.

Aurora mantém CharacterBody2D, quatro direções e mira híbrida. Energia <=10 reduz velocidade; ferramentas têm intervalo de 0,22s, brevemente interrompem movimento e desenham um arco de ação. Colheita não cobra energia. Fazenda.gd preserva cenário gerado, cria colisões incluindo caixa, desenha caixa/expedição e usa CanvasModulate para a noite. Arte em z=-2, canteiro em z=1, Aurora em z=2; UI CanvasLayer não recebe escurecimento.

HUD.gd processa sempre, consumindo entradas de bolsa/descanso/interação antes da personagem. `_contexto` escolhe o ponto mais próximo em 46px: casa, caixa, feira ou Lúcia. `_abrir` pausa árvore e usa ScrollContainer com foco acompanhado; `_fechar` retoma. Mostra relógio, energia, habilidade, objetivos e dica de interação. `_resumo` exibe itens/valores/resgate; vitória durante o sono é mostrada depois do resumo. Persistência aceita hora/rotina ausentes, sem simular dia ao carregar.

## Verificação

Tests/TesteCiclo.tscn (pasta tests minúscula) tem 41 verificações: energia, validade das ações, horários, pausa, crescimento, rebrota, envio/retirada, liquidação sem duplicidade, missão única, amizade diária, salvamento e legado, chuva, noite tardia, desmaio e campanha completa. Executar no perfil de dados isolado. Testes são excluídos do export. Capturas temporárias de QA não são parte do projeto distribuído.

Sem novos serviços ou dados externos em runtime. Hospedagem estática contém build Web e ZIPs; WASM gzip é descomprimido por DecompressionStream antes de carregar. Downloads de fonte e jogo são recompilados a cada publicação. README detalha controles, execução e limites.

## GerenciadorAudio e aplicativos

Autoload posterior à rotina, process_mode ALWAYS. Cria buses Musica/Efeitos/Ambiente, dois AudioStreamPlayer de música com fade, um de ambiente e oito vozes de efeitos. Prefs salvas em user://audio.cfg por ConfigFile, com clamp e mute por canal. inicia no desktop ou no primeiro gesto Web. Métodos iniciar, tocar, definir_volume, definir_silencio, salvar/carregar_preferencias, parar e sair_do_jogo. Sinais preferencias_alteradas e efeito_reproduzido permitem validação.

Canteiro, Rotina e Jogo emitem evento_sonoro após ações bem-sucedidas. HUD liga botões e menu de sliders ao gerenciador; fechar o menu guarda ajustes. Aurora emite escolha de ferramenta. GerenciadorAudio observa movimento para passos e horário/clima para trocar as faixas. sair_do_jogo salva progresso, para streams, espera 0,2s e encerra. No desktop, SceneTree.auto_accept_quit fica falso e Window.close_requested usa esse caminho.

Exports Windows/Linux x64 embutem PCK; tests/* excluído. Modificação de recursos PE/signing está desativada para build portátil com templates oficiais; não há instalador. O site oferece baixar.html e baixar.js; manifesto lista pacotes, tamanhos, hashes e partes. Cliente busca partes, verifica SHA-256 e baixa um único pacote. Recursos de áudio são importados no PCK e o jogo é offline. Arquivos de QA temporários não acompanham a fonte.

Preferência de distribuição confirmada pelo usuário: somente Windows x64. Pacote Linux removido da página/manifesto e da publicação; o teste nativo em Linux permanece apenas como evidência interna.

## Edição educativa — 24/11/2026

Interface: fonte Atkinson Hyperlegible regular/negrito, mínimo 13px no viewport 640×360, antialiasing e alto contraste. Avisos temporários abaixo do cabeçalho. Feira reorganizada em seções; título só Feira. Caderno Q ou menu com lições, fontes públicas da Embrapa e desafio com feedback sem punição. Quatro aprendizados persistidos. Legibilidade das telas foi inspecionada em capturas nativas.

Rotina adiciona CISTERNA, CAPACIDADE_REGADOR=12, agua_regador, estoque_adubos, adubo_selecionado e aprendizados. encher_regador valida proximidade e transfere min(capacidade livre, reserva), sem consumo hídrico; Jogo.consumir_agua agora retira do regador e registra uso. Chuva/compra continuam na reserva. Campos ausentes no legado iniciam o regador vazio e os produtos em zero, preservando fazenda, saldo, clima e sementes.

DadosFertilizante/Composto.tres/Mineral.tres contêm preço, descrição e efeitos simbólicos. Canteiro guarda tipo, noites irrigadas, bonus e retencao por célula, com marcadores verde/azul. Uma dose por ciclo em solo preparado, sem sobreposição nem gasto em ações inválidas. O composto conserva um ciclo de umidade e concede bônus após duas noites irrigadas; mineral concede bônus na primeira, sem retenção. Sem água não cresce. Efeitos usados persistem e se encerram na colheita. Categoria de adubo não determina, na vida real, todos os efeitos representados; o caderno explica a simplificação.

ObjetoMovel.gd é RigidBody2D top-down: massa 1,2, gravidade zero, amortecimento 7, rotação travada e velocidade limitada. Aurora captura a direção antes de move_and_slide e aplica força ao colidir. Cercas físicas deixam abertura central. Objetos usam integração de forças para teleporte/limites; posições são serializadas por Jogo. Organizar caixas móveis reinicia posições. Ordenação Y adicionada à cena para profundidade de objetos/personagem. Áudio existente preservado.

Verificação: 41 testes de regressão + 15 de áudio + 35 novos testes educativos passam. Os novos testes incluem fonte/acentos, reserva/regador, dose repetida, dois comportamentos de adubação, persistência, crescimento sem rega, forças/colisões reais, desaceleração, cercas, migração e quiz. Os testes com --fixed-fps aguardam tempo real ao encerrar o mixer. Nenhum teste de execução foi feito em Windows; distribuição permanece somente Windows x64 e Web.

O caderno não usa Start diretamente, para preservar Start como inventário; ele é acessível por Q ou pelo menu no controle. Teste verifica a ausência de conflito.
