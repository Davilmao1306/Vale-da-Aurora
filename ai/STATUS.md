# Status — rotina diária

Atualizado em 24/11/2026. Godot 4.7.2 / GL Compatibility. Site existente mantido; acesso não alterado nesta entrega.

## Implementado e validado

- Relógio 06:00–02:00 em blocos de dez minutos a cada sete segundos; menus pausam. Escurecimento ao anoitecer.
- Energia, bloqueio de trabalho por cansaço, caminhada mais lenta, rapadura consumível e recuperação ao dormir.
- Casa como ponto de descanso. Sono tardio reduz recuperação; desmaio às 02:00 com resgate limitado e retorno à casa.
- Bolsa de sementes/produção/comida, diário e caixa de expedição interativa. Envio/retirada de itens, pagamento noturno único e resumo discriminado.
- Feira local com proximidade e horário 08:00–18:00, incluindo espera pela abertura e compra de comida.
- Crescimento em dias irrigados: feijão 4 dias + rebrota em 2, mandioca 8, milho 6. Contagem de crescimento e rebrota persistidas.
- Experiência por colheita, cinco níveis de cultivo e economia de energia a partir do terceiro nível.
- Amizade diária com Dona Lúcia, diálogo por dia e encomenda de três feijões com recompensa única.
- Salvamento compatível com a edição anterior; hora, energia, produção, expedição, missão e amizade persistidas.
- Interface contextual, menus roláveis, foco de controle que ignora botões desabilitados e resposta breve das ferramentas.
- 41 verificações passam, incluindo campanha concluída com recursos iniciais, clima, economia e migração. Capturas nativas verificadas: fazenda, bolsa, caixa, resumo, Lúcia e ajuda. Exportação Web validada. Preview de navegador indisponível nesta sessão.

## Decisões e pendências

Mecânicas preservam a identidade baiana. Água vem diretamente da cisterna ao regar; não há reservatório separado no regador. Sem estações agrícolas, pesca ou mineração nesta entrega. A taxa de resgate integra os custos; recompensa comunitária não é receita de venda. Dois consumíveis iniciais evitam travamento por exaustão. Ações inválidas e colheita não consomem energia. Menus pausam, inclusive a feira. Custos e tempos são simplificações de jogo.

Novo salvamento mantém versão/caminho 1 e adiciona campos opcionais; legado restaura os dados antigos e inicializa a rotina. Cenário gerado, culturas/ícones/caixa procedurais (Placeholder de Arte); áudio original sintetizado integrado. Fonte e sprites preservados. Nenhuma alteração enviada ao GitHub original; fonte atualizada no download do Site.

## Áudio e distribuição — 24/11/2026

Implementados: GerenciadorAudio com dois canais de música em transição, ambiente por clima/horário, oito vozes de efeitos, passos e menu de ajustes persistentes. Duas composições originais em loop (83,5s e 60s), três ambientes (24s) e 14 efeitos; fonte de síntese incluída. Navegador aguarda gesto do jogador; desktop toca no início. Encerramento desktop salva e finaliza reprodução antes de sair.

41 testes de jogo e 15 de áudio passam. O mixer produz sinal não silencioso sem saturação no cenário testado. Menu de áudio conferido em captura nativa. Linux com pacote incorporado executado; Windows PE x64 exportado e inspecionado estaticamente, sem teste em um sistema Windows. Pacotes reconstituídos e validados por SHA-256 na página de download, com partes menores para hospedagem estática. Acesso do Site preservado. QA de navegador continua indisponível.

Preferência de distribuição confirmada pelo usuário: somente Windows x64. Pacote Linux removido da página/manifesto e da publicação; o teste nativo em Linux permanece apenas como evidência interna.

## Edição educativa — 24/11/2026

Interface: fonte Atkinson Hyperlegible regular/negrito, mínimo 13px no viewport 640×360, antialiasing e alto contraste. Avisos temporários abaixo do cabeçalho. Feira reorganizada em seções; título só Feira. Caderno Q ou menu com lições, fontes públicas da Embrapa e desafio com feedback sem punição. Quatro aprendizados persistidos. Legibilidade das telas foi inspecionada em capturas nativas.

Rotina adiciona CISTERNA, CAPACIDADE_REGADOR=12, agua_regador, estoque_adubos, adubo_selecionado e aprendizados. encher_regador valida proximidade e transfere min(capacidade livre, reserva), sem consumo hídrico; Jogo.consumir_agua agora retira do regador e registra uso. Chuva/compra continuam na reserva. Campos ausentes no legado iniciam o regador vazio e os produtos em zero, preservando fazenda, saldo, clima e sementes.

DadosFertilizante/Composto.tres/Mineral.tres contêm preço, descrição e efeitos simbólicos. Canteiro guarda tipo, noites irrigadas, bonus e retencao por célula, com marcadores verde/azul. Uma dose por ciclo em solo preparado, sem sobreposição nem gasto em ações inválidas. O composto conserva um ciclo de umidade e concede bônus após duas noites irrigadas; mineral concede bônus na primeira, sem retenção. Sem água não cresce. Efeitos usados persistem e se encerram na colheita. Categoria de adubo não determina, na vida real, todos os efeitos representados; o caderno explica a simplificação.

ObjetoMovel.gd é RigidBody2D top-down: massa 1,2, gravidade zero, amortecimento 7, rotação travada e velocidade limitada. Aurora captura a direção antes de move_and_slide e aplica força ao colidir. Cercas físicas deixam abertura central. Objetos usam integração de forças para teleporte/limites; posições são serializadas por Jogo. Organizar caixas móveis reinicia posições. Ordenação Y adicionada à cena para profundidade de objetos/personagem. Áudio existente preservado.

Verificação: 41 testes de regressão + 15 de áudio + 35 novos testes educativos passam. Os novos testes incluem fonte/acentos, reserva/regador, dose repetida, dois comportamentos de adubação, persistência, crescimento sem rega, forças/colisões reais, desaceleração, cercas, migração e quiz. Os testes com --fixed-fps aguardam tempo real ao encerrar o mixer. Nenhum teste de execução foi feito em Windows; distribuição permanece somente Windows x64 e Web.

O caderno não usa Start diretamente, para preservar Start como inventário; ele é acessível por Q ou pelo menu no controle. Teste verifica a ausência de conflito.

## Preparação para GitHub — 01/12/2026

Código da edição educativa preservado. Relatório SBC incluído em docs/relatorio-sbc, em PDF, Word e LaTeX com figuras. A autoria acadêmica permanece para preenchimento. A nova cópia Git contém código e documentação, sem caches, executáveis ou credenciais. Os testes citados no relatório são os registros históricos acima; nenhuma nova execução é afirmada nesta etapa de publicação.
