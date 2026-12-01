# Instruções para Agentes de IA - Vale da Aurora

Este documento estabelece o protocolo operacional obrigatório para qualquer modelo de inteligência artificial (Gemini, Claude, ChatGPT, Antigravity, etc.) ou desenvolvedor que atue no repositório **Vale da Aurora**.

---

## 1. Protocolo de Pré-Execução (Leitura Obrigatória)

Antes de gerar, alterar ou sugerir qualquer linha de código:

1. **Localização do Projeto:**
   - A raiz do repositório Git é `/`.
   - O projeto Godot 4 executável (`project.godot`) localiza-se na subpasta `/vale-da-aurora/`.
   - Todos os caminhos de cena (`res://scenes/...`), scripts (`res://scripts/...`) e dados (`res://data/...`) referem-se a essa subpasta.

2. **Hierarquia de Documentos:**
   - **`PROJECT_RULES.md` (Raiz):** Lei máxima do projeto. Define regras de design, escopo educativo, convenções linguísticas, entradas e resolução. **NUNCA modifique ou reescreva este arquivo.**
   - **`ai/ARQUITETURA.md`:** Mapa técnico do código que realmente existe.
   - **`ai/STATUS.md`:** Estado atual de implementação, backlog e dúvidas abertas.

3. **Inspeção de Código Real:**
   - Sempre consulte os arquivos `.gd`, `.tscn` e `.tres` reais antes de assumir a existência de métodos ou nós. Não confie apenas em lembranças de conversas anteriores.

---

## 2. Regras de Desenvolvimento e Código

- **Idioma Único (PT-BR):**
  - Todo o código GDScript (nomes de variáveis, funções, classes, nós, enums e sinais) DEVE ser escrito em Português do Brasil.
  - Exceção exclusiva: palavras-chave e métodos nativos da Godot Engine (ex: `CharacterBody2D`, `_physics_process`, `move_and_slide`).
- **Autoloads vs. `class_name`:**
  - **Atenção Crítica no Godot 4:** Scripts registrados como Autoload/Singleton no `project.godot` (ex: `GerenciadorTempo.gd`, `GerenciadorClima.gd`) **NÃO** devem possuir a linha `class_name` no topo, pois isso causa colisão de namespace (`Parser Error: hides an autoload singleton`).
- **Comunicação por Sinais (Signals):**
  - Mantenha sistemas desacoplados. Lógicas de negócio emitem sinais; interfaces e entidades receptoras se conectam a eles.
  - Evite acoplamento direto via caminhos rígidos (`$../../Node`), priorizando grupos (`get_tree().get_first_node_in_group()`) ou nós únicos (`%NomeDoNo`).
- **Placeholders Claros:**
  - Recursos de arte, áudio e valores temporários devem conter o comentário explícito `# Placeholder de Arte` ou `# Placeholder de Audio`.

---

## 3. Manutenção da Documentação da Pasta `ai/`

Qualquer IA que realizar alterações no projeto é **estritamente obrigada** a manter a pasta `ai/` sincronizada ao final da tarefa:

1. **Alterou ou criou scripts/cenas/recursos?**
   - Atualize `ai/ARQUITETURA.md` refletindo a nova estrutura, sinais ou métodos públicos adicionados.
2. **Concluiu ou iniciou uma funcionalidade?**
   - Mova o item de "Em Andamento" para "Implementado e Validado" em `ai/STATUS.md`.
3. **Identificou ambiguidades ou tomou decisões técnicas temporárias?**
   - Registre na seção **"Dúvidas e Confirmações"** de `ai/STATUS.md` para revisão dos desenvolvedores humanos.
