# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: [CHOOSE: Web / Godot 4 / Unity / Unreal Engine 5]
- **Language**: [CHOOSE: TypeScript / GDScript / C# / C++ / Blueprint]
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Project Structure

@.claude/docs/directory-structure.md

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line under this comment is engine-specific,
     and there is none until an engine is set. /setup-engine, the grow's record
     step and /project-settings (engine.name) write
     @docs/engine-reference/<engine>/VERSION.md here for the chosen engine. Skills
     that need the pinned version read that file on demand either way. -->


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Coordination Rules

@.claude/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Economia de tokens

**SISTEMA DE ECONOMIA INTELIGENTE DE TOKENS** — Otimizar obrigatoriamente o consumo
de tokens durante todo o desenvolvimento.

1. Não repetir informações que já foram apresentadas.
2. Não explicar novamente códigos que já foram compreendidos.
3. Não reescrever arquivos inteiros quando apenas algumas linhas precisam ser corrigidas.
4. Modificar somente os arquivos necessários.
5. Antes de desenvolver, analisar a estrutura existente do projeto.
6. Evitar análises repetidas de modelos 3D, texturas e imagens.
7. Não gerar relatórios enormes. Apresentar apenas resultados importantes.
8. Dividir tarefas grandes em etapas independentes.
9. Reutilizar componentes, scripts, sistemas e recursos existentes.
10. Não fazer perguntas desnecessárias.
11. Evitar gerar código duplicado.
12. Não reconstruir sistemas que já funcionam.
13. Manter um arquivo `PROJECT_CONTEXT.md` com o resumo atualizado do projeto,
    decisões, sistemas implementados e tarefas pendentes.

**REGRA PRINCIPAL:** Economizar tokens sem sacrificar qualidade visual, modelagem 3D,
animações, efeitos, jogabilidade ou acabamento profissional. Priorizar alterações
precisas e entregas funcionais.

Onde fica o arquivo de contexto: `roblox-porto-solaris-novo/PROJECT_CONTEXT.md` no
Porto Solaris; cada pasta de jogo mantém o seu próprio.

## Coding Standards

@.claude/docs/coding-standards.md

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)
