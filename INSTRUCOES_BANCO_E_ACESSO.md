# Atualização do Acervo

## Recriar o banco

O arquivo `BdBiblioteca.sql` agora recria o banco `bdBiblioteca` do zero, cria o papel público `User`, preserva `Bibliotecario` e `Admin`, impede e-mails duplicados e atualiza a procedure da vitrine com filtros por categoria.

Execute o script completo no MySQL, na ordem em que ele está escrito:

```sql
SOURCE /caminho/para/BdBiblioteca.sql;
```

A conexão da aplicação continua sendo lida de `appsettings.json` e `appsettings.Development.json`.

## Fluxos para testar

1. Abra a aplicação sem sessão. A rota inicial encaminha para Login.
2. Clique em **Criar conta grátis**. O cadastro sempre grava o papel `User`; não existe campo público para escolher `Admin`.
3. Depois de entrar como `User`, a vitrine, o carrinho e as categorias ficam disponíveis, mas as telas administrativas retornam para **Acesso negado**.
4. Entre com o administrador já inserido no SQL (`admin@gmail.com`) e a senha configurada para esse hash. O administrador passa a ver os atalhos de Livros, Autores, Editoras, Gêneros e Usuários.
5. Teste os filtros **Mais procurados**, **Literatura brasileira**, **Clássicos**, **Infantojuvenil** e **Não ficção**. Eles usam `sp_vitrine_buscar` e filtram pelo nome do gênero, não por IDs fixos.
6. Adicione Machado de Assis ou Clarice Lispector à seleção e envie a solicitação. Ela ficará com estado `Solicitado` e aparecerá em **Empréstimos** para o admin.
7. Ao aprovar, o estoque é baixado. Ao recusar, o estoque não é alterado. Ao registrar devolução, os exemplares retornam ao acervo. O leitor acompanha tudo em **Histórico**.

## Portas

O perfil atualizado usa HTTP `5227` e HTTPS `7268`, evitando o conflito anterior na porta `7258`.

## Biblioteca escolar: série, reservas e pendências

O cadastro público solicita uma das séries válidas: `6º`, `7º`, `8º`, `9º`, `1º EM`, `2º EM` ou `3º EM`. A reserva também confirma a série antes do envio, garantindo que a busca administrativa possa ser organizada por turma.

Ao enviar uma solicitação, cada exemplar é reservado imediatamente e `quantidade_disponivel` é reduzida dentro da transação. A bibliotecária apenas registra a aprovação e o próprio nome; em caso de recusa, os exemplares retornam ao acervo. Na devolução, retornam novamente ao estoque.

A área administrativa **Pendências** permite filtrar por aluno, e-mail, série e tipo (`Pendente`, `Inadimplente` ou `Observação`). Toda observação grava o texto, data e usuário Admin responsável.

Para testar: crie uma conta de aluno escolhendo a série, adicione um livro, envie a reserva e verifique a quantidade disponível. Em seguida, entre com a conta Admin, use **Empréstimos** para filtrar por série e aprovar, e use **Pendências** para registrar uma observação com o nome da bibliotecária.

## Identificação da bibliotecária e favoritos

Ao aceitar uma solicitação em **Empréstimos**, a bibliotecária deve preencher o nome completo e o número de identificação funcional. O sistema grava ambos na solicitação e exibe o resultado como `Aceito por: Nome — ID: identificação` na gestão administrativa e no histórico do aluno. A conta Admin que realizou a operação também continua registrada em `id_bibliotecario`.

O cabeçalho agora possui a aba **Favoritos**. Ao clicar no coração de um livro, o registro é salvo na tabela `favoritos` vinculado ao usuário autenticado. A seleção permanece disponível em novos acessos e pode ser removida pelo próprio aluno.

Depois de recriar o banco, teste a aprovação deixando os campos de identificação vazios — o sistema deve impedir a operação. Em seguida, informe, por exemplo, `Maria da Silva` e `BIB-024`; a solicitação deve exibir exatamente o nome e o ID registrados.
