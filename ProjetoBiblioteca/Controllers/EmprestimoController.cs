using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Autenticacao;
using ProjetoBiblioteca.Autenticacao;

using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
        [SessionAuthorize]
    public class EmprestimoController : Controller

    {
        private readonly Database db = new Database();
        private const string CART_KEY = "Carrinho";

        private string? NormalizarCapa(object? valor)
        {
            var rel = valor == null || valor == DBNull.Value ? null : valor.ToString();
            if (string.IsNullOrWhiteSpace(rel)) return null;
            rel = rel.Replace("\\", "/").TrimStart('/');
            var absolute = Path.Combine(Directory.GetCurrentDirectory(), "wwwroot", rel.Replace('/', Path.DirectorySeparatorChar));
            if (System.IO.File.Exists(absolute)) return rel;
            var ext = Path.GetExtension(rel);
            if (ext.Equals(".jpg", StringComparison.OrdinalIgnoreCase) || ext.Equals(".jpeg", StringComparison.OrdinalIgnoreCase))
            {
                var png = Path.ChangeExtension(absolute, ".png");
                if (System.IO.File.Exists(png)) return Path.ChangeExtension(rel, ".png");
            }
            if (ext.Equals(".png", StringComparison.OrdinalIgnoreCase))
            {
                var jpg = Path.ChangeExtension(absolute, ".jpg");
                if (System.IO.File.Exists(jpg)) return Path.ChangeExtension(rel, ".jpg");
            }
            return rel;
        }

        // ------------------- Vitrine -------------------
        [HttpGet]
        public IActionResult Vitrine(string? q, string? categoria, string? autor)

        {
            var itens = new List<Livros>();
            var titulos = new List<string>();
            using var conn = db.GetConnection();

            // 1) itens filtrados para exibir na grade
            using (var cmd = new MySqlCommand("sp_vitrine_buscar", conn)
            { CommandType = CommandType.StoredProcedure })
            {
                cmd.Parameters.AddWithValue("p_q", q ?? "");
                cmd.Parameters.AddWithValue("p_categoria", categoria ?? "");
                cmd.Parameters.AddWithValue("p_autor", autor ?? "");

                using var rd = cmd.ExecuteReader();
                while (rd.Read())
                {
                    itens.Add(new Livros
                    {
                        Id = rd.GetInt32("id"),
Titulo = rd.GetString("titulo"),
                        Autor = rd["autor_nome"] as string ?? "",
                        Editora = rd["editora_nome"] as string ?? "",
                        Genero = rd["genero_nome"] as string ?? "",
                        CapaArquivo = NormalizarCapa(rd["capa_arquivo"])
                    }); 
                }
            }

            // 2) títulos para o datalist
            using (var cmdAll = new MySqlCommand("sp_vitrine_buscar", conn)
            {
                CommandType = CommandType.StoredProcedure
            })
            {
                cmdAll.Parameters.AddWithValue("p_q", "");
                cmdAll.Parameters.AddWithValue("p_categoria", categoria ?? "");
                cmdAll.Parameters.AddWithValue("p_autor", autor ?? "");
                using var rd2 = cmdAll.ExecuteReader();
                while (rd2.Read())
                {
                    var titulo = rd2.GetString("titulo");
                    if (!string.IsNullOrWhiteSpace(titulo) && !titulos.Contains(titulo))
                        titulos.Add(titulo);
                }
            }

            ViewBag.q = q ?? "";
            ViewBag.Categoria = categoria ?? "";
            ViewBag.Autor = autor ?? "";
            var autores = new List<(int Id, string Nome)>();
            using (var authorCmd = new MySqlCommand("sp_autor_listar", conn) { CommandType = CommandType.StoredProcedure })
            using (var authorRd = authorCmd.ExecuteReader())
                while (authorRd.Read()) autores.Add((authorRd.GetInt32("id"), authorRd.GetString("nome")));
            ViewBag.Autores = autores;

            ViewBag.Titulos = titulos;
            ViewBag.Favoritos = ObterIdsFavoritos(HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0);
            return View(itens);
        }

        private HashSet<int> ObterIdsFavoritos(int usuarioId)
        {
            var ids = new HashSet<int>();
            if (usuarioId <= 0) return ids;
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_favorito_listar_ids", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_usuario", usuarioId);
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) ids.Add(rd.GetInt32("id_livro"));
            return ids;
        }

        [HttpGet]
        public IActionResult Favoritos()
        {
            var usuarioId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            var itens = new List<Livros>();
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_favorito_listar_livros", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_usuario", usuarioId);
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) itens.Add(new Livros { Id = rd.GetInt32("id"), Titulo = rd.GetString("titulo"), Autor = rd["autor_nome"] as string ?? "", Editora = rd["editora_nome"] as string ?? "", Genero = rd["genero_nome"] as string ?? "", CapaArquivo = NormalizarCapa(rd["capa_arquivo"]) });
            return View(itens);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Favoritar(int id, string? origem = null)
        {
            var usuarioId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_favorito_adicionar", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_usuario", usuarioId); cmd.Parameters.AddWithValue("p_livro", id); cmd.ExecuteNonQuery();
            if (Request.Headers["X-Requested-With"] == "XMLHttpRequest") return Json(new { success = true, favorited = true, id });
            if (origem == "home") return RedirectToAction("Index", "Home");
            return Redirect(Request.Headers.Referer.ToString().Contains("Favoritos", StringComparison.OrdinalIgnoreCase) ? Url.Action(nameof(Favoritos))! : Url.Action(nameof(Vitrine))!);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Desfavoritar(int id, string? origem = null)
        {
            var usuarioId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_favorito_remover", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_usuario", usuarioId); cmd.Parameters.AddWithValue("p_livro", id); cmd.ExecuteNonQuery();
            if (Request.Headers["X-Requested-With"] == "XMLHttpRequest") return Json(new { success = true, favorited = false, id });
            return origem == "favoritos" ? RedirectToAction(nameof(Favoritos)) : RedirectToAction(nameof(Vitrine));
        }

        // =================== Helpers simples do carrinho (string CSV ↔ List<int>) ===================
        private List<int> GetCartIds()
        {
            var csv = HttpContext.Session.GetString(CART_KEY);
            var list = new List<int>();
            if (string.IsNullOrWhiteSpace(csv)) return list;
            foreach (var s in csv.Split(',', StringSplitOptions.RemoveEmptyEntries))
                if (int.TryParse(s, out var id) && !list.Contains(id))
                    list.Add(id);
            return list;
        }

        private void SaveCartIds(List<int> ids)
        {
            var csv = string.Join(",", ids);
            if (string.IsNullOrEmpty(csv))
                HttpContext.Session.Remove(CART_KEY);
            else
                HttpContext.Session.SetString(CART_KEY, csv);
        }

        // =================== Solicitação de empréstimo ===================
        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult AdicionarAoCarrinho(int id)
        {
            var ids = GetCartIds();
            if (!ids.Contains(id)) ids.Add(id);
            SaveCartIds(ids);
            TempData["ok"] = "Livro adicionado à sua solicitação.";
            return RedirectToAction(nameof(Vitrine));
        }

        [HttpGet]
        public IActionResult Carrinho()
        {
            var ids = GetCartIds();
            var linhas = new List<Carrinho>();
            if (ids.Count > 0)
            {
                using var conn = db.GetConnection();
                using var cmd = new MySqlCommand("sp_livro_listar_por_ids", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_ids", string.Join(",", ids));
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) linhas.Add(new Carrinho { LivroId = rd.GetInt32("id"), Titulo = rd.GetString("titulo"), CapaArquivo = NormalizarCapa(rd["capa_arquivo"]), Quantidade = 1 });
            }
            return View(linhas.OrderBy(x => x.Titulo).ToList());
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult RemoverDoCarrinho(int id)
        {
            var ids = GetCartIds();
            if (ids.Remove(id)) SaveCartIds(ids);
            return RedirectToAction(nameof(Carrinho));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult SolicitarEmprestimo(DateTime dataPrevista, string serie)
        {
            var ids = GetCartIds();
            var usuarioId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            if (usuarioId == 0) return RedirectToAction("Login", "Auth");
            if (ids.Count == 0) { TempData["ok"] = "Selecione pelo menos um livro."; return RedirectToAction(nameof(Vitrine)); }
            var seriesValidas = new[] { "6º", "7º", "8º", "9º", "1º EM", "2º EM", "3º EM" };
            if (!seriesValidas.Contains(serie)) { TempData["ok"] = "Selecione sua série escolar antes de enviar a solicitação."; return RedirectToAction(nameof(Carrinho)); }
            if (dataPrevista.Date <= DateTime.Today) dataPrevista = DateTime.Today.AddDays(14);

            using var conn = db.GetConnection();
            using var tx = conn.BeginTransaction();
            try
            {
                int leitorId;
                using (var readerCmd = new MySqlCommand("sp_leitor_obter_por_usuario", conn, tx) { CommandType = CommandType.StoredProcedure })
                {
                    readerCmd.Parameters.AddWithValue("p_id_usuario", usuarioId);
                    var scalar = readerCmd.ExecuteScalar();
                    leitorId = scalar == null ? 0 : Convert.ToInt32(scalar);
                }
                if (leitorId == 0) throw new InvalidOperationException("O perfil de leitor não foi encontrado.");

                using (var serieCmd = new MySqlCommand("sp_leitor_atualizar_serie", conn, tx) { CommandType = CommandType.StoredProcedure })
                {
                    serieCmd.Parameters.AddWithValue("p_id_usuario", usuarioId);
                    serieCmd.Parameters.AddWithValue("p_serie", serie);
                    serieCmd.ExecuteNonQuery();
                }

                int idEmp;
                using (var cmd = new MySqlCommand("sp_emprestimo_criar", conn, tx) { CommandType = CommandType.StoredProcedure })
                {
                    cmd.Parameters.AddWithValue("p_id_leitor", leitorId);
                    cmd.Parameters.AddWithValue("p_data_prevista", dataPrevista.Date);
                    var output = new MySqlParameter("p_id_gerado", MySqlDbType.Int32) { Direction = ParameterDirection.Output };
                    cmd.Parameters.Add(output); cmd.ExecuteNonQuery(); idEmp = Convert.ToInt32(output.Value);
                }
                foreach (var livroId in ids)
                {
                    using var item = new MySqlCommand("sp_emprestimo_adicionar_item", conn, tx) { CommandType = CommandType.StoredProcedure };
                    item.Parameters.AddWithValue("p_id_emprestimo", idEmp); item.Parameters.AddWithValue("p_id_livro", livroId); item.Parameters.AddWithValue("p_qtd", 1); item.ExecuteNonQuery();
                }
                tx.Commit(); HttpContext.Session.Remove(CART_KEY); TempData["ok"] = $"Solicitação #{idEmp} enviada à biblioteca para análise.";
            }
            catch (Exception ex) { tx.Rollback(); TempData["ok"] = $"Não foi possível enviar a solicitação: {ex.Message}"; }
            return RedirectToAction(nameof(Historico));
        }

        [HttpGet]
        public IActionResult Historico()
        {
            var lista = new List<EmprestimoResumo>();
            var userId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_emprestimo_listar_por_usuario", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_id_usuario", userId);
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) lista.Add(new EmprestimoResumo { Id = rd.GetInt32("id"), Status = rd.GetString("status"), Serie = rd["serie"] as string ?? "", ResponsavelNome = rd["responsavel_nome"] as string ?? "", ResponsavelIdentificacao = rd["responsavel_identificacao"] as string ?? "", Livros = rd["livros"] as string ?? "", DataEmprestimo = rd.GetDateTime("data_emprestimo"), DataPrevistaDevolucao = rd.GetDateTime("data_prevista_devolucao"), Administrador = rd["administrador"] as string ?? "", DataDevolucao = rd["data_devolucao_geral"] == DBNull.Value ? null : rd.GetDateTime("data_devolucao_geral") });
            return View(lista);
        }

        [HttpGet, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult Gestao(string? q, string? serie, string? status)
        {
            var lista = new List<EmprestimoResumo>();
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_emprestimo_listar", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_q", q ?? ""); cmd.Parameters.AddWithValue("p_serie", serie ?? ""); cmd.Parameters.AddWithValue("p_status", status ?? "");
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) lista.Add(new EmprestimoResumo { Id = rd.GetInt32("id"), Status = rd.GetString("status"), Leitor = rd.GetString("leitor"), Serie = rd["serie"] as string ?? "", ResponsavelNome = rd["responsavel_nome"] as string ?? "", ResponsavelIdentificacao = rd["responsavel_identificacao"] as string ?? "", EmailLeitor = rd["email_leitor"] as string ?? "", Administrador = rd["administrador"] as string ?? "", Livros = rd["livros"] as string ?? "", DataEmprestimo = rd.GetDateTime("data_emprestimo"), DataPrevistaDevolucao = rd.GetDateTime("data_prevista_devolucao") });
            ViewBag.Q = q ?? ""; ViewBag.Serie = serie ?? ""; ViewBag.Status = status ?? "";
            return View(lista);
        }

        [HttpGet, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult Pendencias(string? q, string? serie, string? tipo)
        {
            var lista = new List<EmprestimoResumo>();
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_alunos_pendencias", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_q", q ?? ""); cmd.Parameters.AddWithValue("p_serie", serie ?? ""); cmd.Parameters.AddWithValue("p_tipo", tipo ?? "");
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) lista.Add(new EmprestimoResumo { IdLeitor = rd.GetInt32("id_leitor"), Leitor = rd.GetString("leitor"), Serie = rd.GetString("serie"), EmailLeitor = rd["email_leitor"] as string ?? "", Livros = rd["livros"] as string ?? "", TipoOcorrencia = rd["tipo"] as string ?? "", Observacao = rd["observacao"] as string ?? "", RegistradoPor = rd["registrado_por"] as string ?? "", DataPrevistaDevolucao = rd["vencimento"] == DBNull.Value ? DateTime.Today : rd.GetDateTime("vencimento") });
            ViewBag.Q = q ?? ""; ViewBag.Serie = serie ?? ""; ViewBag.Tipo = tipo ?? "";
            return View(lista);
        }

        [HttpPost, ValidateAntiForgeryToken, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult AdicionarOcorrencia(int idLeitor, int? idEmprestimo, string tipo, string texto)
        {
            if (string.IsNullOrWhiteSpace(texto)) { TempData["ok"] = "Escreva uma observação antes de salvar."; return RedirectToAction(nameof(Pendencias)); }
            try
            {
                using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_ocorrencia_criar", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_id_leitor", idLeitor); cmd.Parameters.AddWithValue("p_id_emprestimo", idEmprestimo ?? 0); cmd.Parameters.AddWithValue("p_tipo", string.IsNullOrWhiteSpace(tipo) ? "Observação" : tipo); cmd.Parameters.AddWithValue("p_texto", texto.Trim()); cmd.Parameters.AddWithValue("p_admin", HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0); cmd.ExecuteNonQuery(); TempData["ok"] = "Registro salvo com o nome da bibliotecária responsável.";
            }
            catch (MySqlException ex) { TempData["ok"] = ex.Message; }
            return RedirectToAction(nameof(Pendencias));
        }

        [HttpPost, ValidateAntiForgeryToken, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult Aprovar(int id, string nomeBibliotecaria, string identificacaoBibliotecaria)
        {
            if (string.IsNullOrWhiteSpace(nomeBibliotecaria) || string.IsNullOrWhiteSpace(identificacaoBibliotecaria))
            {
                TempData["ok"] = "Informe o nome completo e o número de identificação da bibliotecária antes de aprovar.";
                return RedirectToAction(nameof(Gestao));
            }
            try
            {
                var admin = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
                using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_emprestimo_aprovar", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_id", id); cmd.Parameters.AddWithValue("p_admin", admin); cmd.Parameters.AddWithValue("p_nome", nomeBibliotecaria.Trim()); cmd.Parameters.AddWithValue("p_identificacao", identificacaoBibliotecaria.Trim()); cmd.ExecuteNonQuery();
                TempData["ok"] = $"Solicitação aprovada por {nomeBibliotecaria.Trim()} — ID: {identificacaoBibliotecaria.Trim()}.";
            }
            catch (MySqlException ex) { TempData["ok"] = ex.Message; }
            return RedirectToAction(nameof(Gestao));
        }

        [HttpPost, ValidateAntiForgeryToken, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult Recusar(int id) => AlterarEstado(id, "sp_emprestimo_recusar", "Solicitação recusada.");

        [HttpPost, ValidateAntiForgeryToken, SessionAuthorize(RoleAnyOf = "Admin")]
        public IActionResult Finalizar(int id)
        {
            using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_emprestimo_finalizar", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_id", id); cmd.ExecuteNonQuery(); TempData["ok"] = "Empréstimo finalizado e exemplares devolvidos ao acervo."; return RedirectToAction(nameof(Gestao));
        }

        private IActionResult AlterarEstado(int id, string procedure, string mensagem)
        {
            try
            {
                var admin = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0; using var conn = db.GetConnection(); using var cmd = new MySqlCommand(procedure, conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_id", id); cmd.Parameters.AddWithValue("p_admin", admin); cmd.ExecuteNonQuery(); TempData["ok"] = mensagem;
            }
            catch (MySqlException ex) { TempData["ok"] = ex.Message; }
            return RedirectToAction(nameof(Gestao));
        }
    }
}
