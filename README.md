# Biblioteca ASP.NET

> Sistema web para gerenciamento de acervo, usuários e empréstimos de uma biblioteca escolar.

## Sobre o projeto

O **Biblioteca ASP.NET** é uma aplicação web desenvolvida para organizar o catálogo de livros e facilitar o processo de empréstimo em um ambiente escolar. O sistema contempla a jornada completa do usuário: criação de conta, consulta da vitrine, busca e filtragem de livros, seleção de exemplares, solicitação de empréstimo e acompanhamento do histórico.

Para a equipe administrativa, a aplicação oferece recursos de gestão do acervo, usuários, autores, editoras, gêneros, empréstimos e pendências de alunos. O projeto também implementa controle de acesso por perfil, registro da bibliotecária responsável pela aprovação e gerenciamento de livros favoritos.

## Funcionalidades

| Área | Recursos disponíveis |
| --- | --- |
| **Autenticação** | Login, criação de conta, sessão de usuário e controle de acesso por perfil. |
| **Vitrine** | Pesquisa por título, filtro por categoria e autor, além de categorias como “Mais procurados”, “Clássicos”, “Literatura brasileira”, “Infantojuvenil” e “Não ficção”. |
| **Acervo** | Cadastro, edição e exclusão de livros, autores, editoras e gêneros, com suporte a capa e controle de estoque. |
| **Empréstimos** | Carrinho de seleção, solicitação de empréstimo, reserva de exemplares, aprovação, recusa, devolução e histórico do aluno. |
| **Favoritos** | Adição e remoção de livros favoritos vinculados ao usuário autenticado. |
| **Gestão administrativa** | Consulta de solicitações, filtros por aluno, série e status, aprovação ou recusa de empréstimos e registro de ocorrências. |
| **Pendências** | Registro de situações como pendência, inadimplência e observação, com data e responsável administrativo. |
| **Segurança** | Senhas protegidas com BCrypt, validação antifalsificação em formulários e autorização para operações administrativas. |

## Tecnologias utilizadas

| Tecnologia | Aplicação no projeto |
| --- | --- |
| **C#** | Linguagem principal da aplicação. |
| **ASP.NET Core MVC** | Estrutura web baseada no padrão Model-View-Controller. |
| **.NET 8** | Plataforma de execução do projeto. |
| **Razor / HTML / CSS** | Construção das páginas e interfaces da aplicação. |
| **MySQL** | Persistência dos dados do acervo, usuários e empréstimos. |
| **MySql.Data** | Comunicação entre a aplicação e o banco de dados. |
| **BCrypt.Net-Next** | Hash e validação segura de senhas. |

## Arquitetura

O projeto utiliza o padrão **MVC**, separando as responsabilidades da aplicação em três camadas principais:

- **Models:** representam as entidades do sistema, como livros, usuários, autores, editoras, gêneros e empréstimos.

- **Views:** páginas Razor responsáveis pela apresentação e interação com o usuário.

- **Controllers:** concentram as regras de fluxo, validações e chamadas às operações do banco de dados.

A persistência utiliza o MySQL com procedures para operações de consulta, cadastro, atualização, exclusão, empréstimo, devolução, favoritos e gestão de pendências.

## Fluxo principal

1. O visitante acessa a aplicação e realiza login ou cria uma conta de aluno.

1. O usuário consulta a vitrine, aplica filtros e adiciona livros aos favoritos ou ao carrinho.

1. Ao informar a data prevista e a série, o usuário envia uma solicitação de empréstimo.

1. O sistema reserva os exemplares e reduz a quantidade disponível dentro da transação.

1. O administrador analisa a solicitação e pode aprová-la ou recusá-la.

1. Em caso de aprovação, são registrados o administrador, o nome da bibliotecária e sua identificação funcional.

1. Ao finalizar a devolução, os exemplares retornam ao estoque e o aluno acompanha o resultado pelo histórico.

## Pré-requisitos

Antes de executar o projeto, instale e configure:

- .NET SDK 8.0 ou superior;

- MySQL Server;

- uma IDE compatível com .NET, como Visual Studio ou Visual Studio Code;

- Git, caso deseje clonar o repositório.

## Como executar

### 1. Clonar o repositório

```bash
git clone <URL-DO-REPOSITORIO>
cd Biblioteca-ASPNET-main
```

### 2. Criar o banco de dados

Abra o MySQL e execute o script completo disponível em [`BdBiblioteca.sql`](BdBiblioteca.sql):

```sql
SOURCE /caminho/para/BdBiblioteca.sql;
```

O script cria o banco `bdBiblioteca`, suas tabelas, procedures, dados iniciais e usuários necessários para os testes.

### 3. Configurar a conexão

A conexão atual está centralizada em [`ProjetoBiblioteca/Data/Database.cs`](ProjetoBiblioteca/Data/Database.cs). Antes de executar, ajuste servidor, porta, usuário e senha de acordo com o ambiente local:

```csharp
private readonly string connectionString =
    "server=localhost;port=3306;database=BdBiblioteca;user=SEU_USUARIO;password=SUA_SENHA;";
```

> **Importante:** não publique senhas reais no repositório. Em um ambiente de produção, prefira variáveis de ambiente, User Secrets ou um gerenciador de segredos.

### 4. Restaurar dependências e iniciar

```bash
dotnet restore
dotnet run --project ProjetoBiblioteca/ProjetoBiblioteca.csproj
```

Após iniciar, acesse a URL informada no terminal. O perfil configurado no projeto utiliza as portas HTTP `5227` e HTTPS `7268`.

## Perfis de acesso

O sistema trabalha com três perfis principais:

| Perfil | Permissões |
| --- | --- |
| **User** | Acessar a vitrine, pesquisar livros, favoritar, solicitar empréstimos e consultar o histórico. |
| **Bibliotecario** | Perfil preservado no banco para representar a operação da biblioteca. |
| **Admin** | Gerenciar o acervo, usuários, empréstimos, aprovações, devoluções e pendências. |

O cadastro público cria contas com o perfil `User`. O acesso administrativo deve ser realizado com uma conta previamente configurada no banco, conforme descrito em [`INSTRUCOES_BANCO_E_ACESSO.md`](INSTRUCOES_BANCO_E_ACESSO.md).

## Estrutura resumida

```
Biblioteca-ASPNET-main/
├── BdBiblioteca.sql
├── INSTRUCOES_BANCO_E_ACESSO.md
├── ProjetoBiblioteca.sln
├── ProjetoBiblioteca/
│   ├── Autenticacao/
│   ├── Controllers/
│   ├── Data/
│   ├── Models/
│   ├── Views/
│   ├── wwwroot/
│   ├── Program.cs
│   └── ProjetoBiblioteca.csproj
└── README.md
```

## Aprendizados e objetivos técnicos

Este projeto foi desenvolvido para praticar a construção de uma aplicação web completa com **ASP.NET Core MVC**, integração com banco de dados relacional, autenticação baseada em sessão, autorização por perfil, operações transacionais e organização de regras de negócio. Também possibilitou trabalhar com controle de estoque, relacionamentos entre entidades e fluxos administrativos próximos de um cenário real.

## Melhorias futuras

Como próximos passos, o projeto pode evoluir com a migração da string de conexão para configuração externa, criação de testes automatizados, adoção de Entity Framework Core ou de uma camada Repository/Service, inclusão de paginação na vitrine, dashboard administrativo e publicação em ambiente cloud com pipeline de CI/CD.

## Referências do projeto

- [Arquivo de projeto e dependências](ProjetoBiblioteca/ProjetoBiblioteca.csproj)

- [Script de criação e carga do banco](BdBiblioteca.sql)

- [Instruções de banco e fluxos de teste](INSTRUCOES_BANCO_E_ACESSO.md)

## Licença

Este projeto pode ser adaptado conforme a licença definida pelo autor ou pelo repositório de origem. Caso ainda não exista uma licença, recomenda-se adicionar um arquivo `LICENSE` antes da publicação pública.

---

Desenvolvido como projeto de estudo e prática em desenvolvimento web com **C# e ASP.NET Core**.
