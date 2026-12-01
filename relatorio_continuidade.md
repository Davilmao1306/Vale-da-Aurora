# Relatório de Continuidade de Projeto: Vale da Aurora

## 1. Objetivo e Proposta do Jogo
- **Nome do Projeto:** Vale da Aurora
- **Gênero:** Simulador rural / RPG agrícola 2D (estilo *Stardew Valley*).
- **Tema:** Agricultura familiar no semiárido baiano, ambientado na região de Feira de Santana - BA.
- **Protagonista:** Aurora, uma jovem agricultora aventureira. Visual planejado: mulher negra, pele marrom, cabelo crespo/cacheado volumoso com faixa/laço amarelo, vestindo camiseta branca e jardineira azul.
- **Propósito Social/Educativo:** Ensinar sobre sustentabilidade, desafios reais do clima semiárido e conservação. As mecânicas de jogo (economia, agricultura) devem refletir a gestão rigorosa da água (cisternas, irrigação consciente), resistência das plantas à seca e o cálculo do lucro real versus custo de produção.

## 2. Mecânicas Planejadas e Implementadas
### Implementadas:
- **Movimentação (4 Direções):** A personagem move-se para Cima, Baixo, Esquerda e Direita restrita aos eixos cardeais para manter a estética clássica do gênero.
- **Interação baseada em Grid:** A personagem consegue selecionar células de uma grade (TileMap) com base na direção para a qual está olhando e utilizar ferramentas.
- **Ciclo de Solo:** O solo possui os estados `MATO`, `ARADA` e `MOLHADA`.
- **Mecânica de Ferramentas:**
  - `ENXADA`: Transforma `MATO` em terra `ARADA`.
  - `REGADOR`: Só molha o solo (estado `MOLHADA`) se ele já estiver no estado `ARADA` (mecânica de economia de água).
- **Passagem do Tempo e Clima:** O avanço dos dias afeta a umidade. Solo `MOLHADA` seca no dia seguinte (retorna para `ARADA`). Plantas no solo molhado avançam uma fase de crescimento. O clima simula a realidade do semiárido (baixa chance de chuva e prevalência de sol/seca).

### Planejadas/Em Andamento:
- Plantio e crescimento visual de 3 culturas adaptadas: Feijão-Caupi, Mandioca e Milho.
- Sistema de saldo financeiro/economia (o HUD exibe R$ 0,00, mas a compra/venda real ainda não foi integrada ao ciclo).

## 3. Decisões Técnicas e Justificativas
- **Engine:** Godot 4, 2D Pixel Art.
- **Linguagem:** GDScript 2.0. Todo o código (variáveis, classes, métodos) é redigido rigorosamente em **Português do Brasil** (`dia_atual`, `nivel_agua`, `interagir_com_celula`) para manter consistência semântica com a interface e o contexto regional.
- **Resolução Responsiva:** Resolução base de `640x360` com Stretch Mode definido como `viewport` e Aspect como `expand`. Texturas usam o filtro `Nearest`. Elementos de interface utilizam `Anchor Presets` nativos da Godot para preencher telas maiores sem distorção.
- **Arquitetura de Dados:** Atributos estáticos das culturas e itens são armazenados utilizando `Resource` (arquivos `.tres`), permitindo configuração via editor sem hardcode em scripts.
- **Entradas (Input Map):** Ações genéricas criadas no Input Map (`mover_cima`, `acao_principal`, `abrir_inventario`, `abrir_menu`, etc.) suportando nativamente Teclado/Mouse e gamepads (Xbox e PlayStation).
- **Comunicação Desacoplada:** Uso extensivo de **Sinais (Signals)** para comunicação entre as regras de negócio (Tempo, Clima, Inventário) e a Interface (HUD).
- **Processo de Prototipagem (Greyboxing):** O desenvolvimento até este ponto usou retângulos coloridos (sprites `PlaceholderTexture2D`) para garantir o funcionamento lógico e matemático dos scripts e do RayCast antes do investimento na importação de artes.

## 4. Arquitetura e Organização do Projeto
O projeto está versionado em Git (repositório `vale-da-aurora`) com um `.gitignore` configurado. A IA codificadora seguiu estritamente o arquivo `PROJECT_RULES.md` contido na raiz.

Estrutura de pastas ativa:
- `data/crops/` (Arquivos `.tres` dos recursos de plantas)
- `scenes/player/`, `scenes/farm/`, `scenes/main/`, `scenes/ui/`
- `scripts/player/`, `scripts/farm/`, `scripts/singletons/`, `scripts/ui/`, `scripts/resources/`

## 5. Sistemas Já Desenvolvidos
- **Núcleo de Dados:** `DadosPlantacao.gd`, `DadosItem.gd` e instâncias `FeijaoCaupi.tres`, `Mandioca.tres` e `Milho.tres` (contendo valores específicos para `necessidade_agua` e `resistencia_seca`).
- **Protagonista (`Aurora.tscn` / `Aurora.gd`):** Usa `CharacterBody2D` com colisão em formato de cápsula na base (preparada para `Y-Sort`). Possui um `RayCast2D` (`RaioInteracao`) de 20px que mira dinamicamente e detecta áreas. Enum de `Ferramenta` (ENXADA, REGADOR, SEMENTES) integrado com teclas rápidas (1, 2, 3).
- **Sistema de Solo (`Canteiro.tscn` / `Canteiro.gd`):** Nó `TileMapLayer` no grupo `"canteiros"`. Implementa função `interagir_com_celula` e conversão de espaço `local_to_map`.
- **Crescimento de Cultura (`Planta.tscn` / `Planta.gd`):** Inicializado com variável `@export var dados_da_cultura: DadosPlantacao`.
- **Autoloads/Singletons Temporais:** `GerenciadorTempo.gd` (avança dias e emite `dia_passou`) e `GerenciadorClima.gd` (escuta dias e gera chance de chuva em configuração típica do semiárido).
- **Interface e Integração (`HUD.tscn` / `HUD.gd` / `Fazenda.tscn`):** A cena principal `Fazenda` instancia o Canteiro, a Aurora (com `Camera2D` de zoom 2x) e o HUD. A interface lê passivamente os sinais dos gerenciadores e atualiza Dia, Clima, Saldo de Dinheiro e a Ferramenta Ativa na barra rápida inferior.

## 6. Problemas Encontrados e Soluções Tentadas
- **Erro de Conflito de Autoload:**
  - *Problema:* `Parser Error: Class "GerenciadorTempo" hides an autoload singleton.`
  - *Causa:* O agente gerou o código contendo a declaração `class_name GerenciadorTempo` e o mesmo arquivo foi registrado globalmente no painel de Autoloads do Godot sob o mesmo nome, causando colisão de namespaces.
  - *Solução:* Foi instruído remover manualmente as linhas `class_name` no topo dos arquivos `GerenciadorTempo.gd` e `GerenciadorClima.gd`, deixando `extends Node` como primeira linha. O problema foi sanado com sucesso.

## 7. Tarefas Pendentes e Próximos Passos
- **Implementação Visual (Substituição do Greybox):** Importar a arte já desenhada da protagonista (Aurora) e dividi-la em um SpriteSheet dentro do `AnimatedSprite2D`, preenchendo as animações listadas no script (`andar_cima`, `andar_baixo`, etc.). Substituir os blocos coloridos do TileMapLayer (`Canteiro`) pelas texturas definitivas de mato, terra seca arável e terra molhada.
- **Completar o Ciclo Econômico (Core Loop):** Implementar o inventário funcional para sementes (diminuindo o saldo/a quantidade ao plantar) e a coleta dos itens quando as plantas (Milho, Feijão-Caupi, Mandioca) atingem a última fase de crescimento, possibilitando a venda para conversão no saldo da interface.

## 8. Ideias Discutidas Que Ainda Não Foram Implementadas
- **Fatores Agrícolas Detalhados:** Foi sugerido mapear indicadores de fertilidade do solo, matéria orgânica e uso de cisternas para captação da escassa água da chuva.
- **Sistemas Sociais e Expansões:** Mecânicas de relacionamento comunitário, criação de feira livre para variação de preços da economia local, missões envolvendo outros moradores fictícios.
- **Atividades Futuras (Prioridade Baixa/Fase 3):** Agrofloresta, recuperação ambiental ativa, e eventual criação de animais regionais (caprinos, galinhas).

## 9. Informações Importantes Sobre a Participação da Equipe
- **O Usuário (Sival Leão):** Operou como Produtor/Diretor Técnico e "QA". Foi responsável pela criação do repositório Git, manipulação da engine Godot e VS Code, configuração visual da *engine* (Stretch mode, Input map), mapeamento físico dos controles, realização de testes executáveis (F5) e design da protagonista Aurora (Pixel Art).
- **Google Antigravity (Subagente Integrado via MCP):** Atuou como desenvolvedor *hands-on*. Lendo os prompts gerados, escreveu diretamente na base de código os arquivos `.gd`, estruturou as cenas `.tscn` de forma declarativa e configurou os `.tres` com base no `PROJECT_RULES.md`.
- **Assistente Gemini (Eu):** Operei como o Arquiteto de Software e Mentor, conduzindo o roteiro de desenvolvimento em Fases (1 a 5), elaborando os "prompts perfeitos" para o Antigravity interpretar as intenções do usuário e diagnosticando erros de arquitetura do Godot quando solicitados.