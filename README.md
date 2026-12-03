# Ecos da História

Aventura 2D top-down feita na Godot, com episódios da história do Brasil ambientados na Unifor. Projeto da disciplina de Computação Gráfica (Unifor).

## Versão da engine

- **Godot 4.7.2** (versão oficial do grupo, não trocar sem combinar)
- Renderer: **Compatibility**
- Linguagem: **GDScript**

## Como abrir o projeto

1. Clone o repositório: `git clone https://github.com/gadelha2005/ecos-da-historia.git`
2. Abra a Godot 4.7.2 e clique em **Importar**.
3. Selecione a pasta clonada, a que contém o `project.godot`.

Não versionamos a pasta `.godot/` (cache da Godot). Ela é recriada sozinha ao abrir o projeto.

## Regras de trabalho

- A branch `main` é protegida: ninguém envia commit direto para ela.
- Cada tarefa tem uma branch `feature/<id>-<nome-curto>`, por exemplo `feature/C1-player`.
- Todo PR precisa de pelo menos **1 revisão** de outro integrante antes do merge.
- Quem revisa deve abrir o projeto na própria máquina e testar a mudança.
- Antes de editar uma cena `.tscn`, confira na tabela abaixo se ninguém está editando a mesma cena.

## Quem está editando cada cena

| Cena | Responsável | Status |
| --- | --- | --- |
| (preencher) | | |

## Estrutura de pastas

```
res://
  scenes/     hub/, fases/, player/, ui/, comum/
  scripts/    autoload/, player/, ui/, comum/
  assets/     sprites/, tiles/, audio/, fontes/
  shaders/
```

Convenções: arquivos em `snake_case`, classes com `class_name` em `PascalCase`, uma cena por arquivo.

## Documentação do projeto

GDD, Narrativa e Storyboard ficam fora deste repositório, na pasta compartilhada do projeto.

## Convenções de código (GDScript)

- Arquivos, variáveis e funções: `snake_case` (`player.gd`, `velocidade`, `trocar_cena`).
- Classes (`class_name`) e nós nas cenas: `PascalCase` (`Player`, `MenuInicial`).
- Constantes: `MAIUSCULO_COM_UNDERLINE`.
- Sinais no passado: `chave_coletada`, `fase_concluida`.
- Use tipos sempre que possível (`var vida: int = 3`).
- Um script por cena, com o mesmo nome (`player.tscn` e `player.gd`).
- Textos do jogo (falas, nomes) ficam em `data/`, não dentro do código.

# Gameplay: https://youtu.be/NlKd7T_RJ4E
