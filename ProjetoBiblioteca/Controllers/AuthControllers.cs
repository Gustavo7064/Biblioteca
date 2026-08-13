using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Autenticacao;
using ProjetoBiblioteca.Data;
using System.Data;

namespace Biblioteca.Controllers
{
    public class AuthController : Controller
    {
        private readonly Database db = new Database();
        private static readonly string[] SeriesValidas = { "6º", "7º", "8º", "9º", "1º EM", "2º EM", "3º EM" };

        private void GarantirLeitor(int idUsuario, string nome, string serie = "6º")
        {
            using var conn = db.GetConnection();
            using var check = new MySqlCommand("sp_leitor_obter_por_usuario", conn) { CommandType = CommandType.StoredProcedure };
            check.Parameters.AddWithValue("p_id_usuario", idUsuario);
            var exists = check.ExecuteScalar();
            if (exists == null || exists == DBNull.Value)
            {
                using var create = new MySqlCommand("sp_leitor_criar_para_usuario", conn) { CommandType = CommandType.StoredProcedure };
                create.Parameters.AddWithValue("p_id_usuario", idUsuario);
                create.Parameters.AddWithValue("p_nome", nome);
                create.Parameters.AddWithValue("p_serie", SeriesValidas.Contains(serie) ? serie : "6º");
                create.ExecuteNonQuery();
            }
        }

        [HttpGet]
        public IActionResult Login(string? returnUrl = null)
        {
            ViewBag.ReturnUrl = returnUrl;
            return View();
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Login(string email, string senha, string? returnUrl = null)
        {
            if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(senha))
            {
                ViewBag.Error = "Informe e-mail e senha.";
                ViewBag.ReturnUrl = returnUrl;
                return View();
            }

            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_usuario_obter_por_email", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_email", email.Trim().ToLowerInvariant());
            using var rd = cmd.ExecuteReader();

            if (!rd.Read())
            {
                ViewBag.Error = "Não encontramos uma conta com este e-mail.";
                ViewBag.ReturnUrl = returnUrl;
                return View();
            }

            var id = rd.GetInt32("id");
            var nome = rd.GetString("nome");
            var role = rd.GetString("role");
            var ativo = Convert.ToBoolean(rd["ativo"]);
            var senhaHash = rd["senha_hash"] as string ?? "";

            if (!ativo)
            {
                ViewBag.Error = "Esta conta está inativa. Fale com o administrador.";
                ViewBag.ReturnUrl = returnUrl;
                return View();
            }

            bool ok;
            try { ok = BCrypt.Net.BCrypt.Verify(senha, senhaHash); }
            catch { ok = false; }

            if (!ok)
            {
                ViewBag.Error = "A senha informada está incorreta.";
                ViewBag.ReturnUrl = returnUrl;
                return View();
            }

            HttpContext.Session.SetInt32(SessionKeys.UserId, id);
            HttpContext.Session.SetString(SessionKeys.UserName, nome);
            HttpContext.Session.SetString(SessionKeys.UserEmail, email.Trim());
            HttpContext.Session.SetString(SessionKeys.UserRole, role);
            if (role == "User") GarantirLeitor(id, nome);

            if (!string.IsNullOrWhiteSpace(returnUrl) && Url.IsLocalUrl(returnUrl))
                return Redirect(returnUrl);

            return RedirectToAction("Index", "Home");
        }

        [HttpGet]
        public IActionResult Cadastro(string? returnUrl = null)
        {
            ViewBag.ReturnUrl = returnUrl;
            return View();
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Cadastro(string nome, string email, string senha, string confirmarSenha, string serie, string? returnUrl = null)
        {
            ViewBag.ReturnUrl = returnUrl;
            nome = nome?.Trim() ?? "";
            email = email?.Trim().ToLowerInvariant() ?? "";

            if (string.IsNullOrWhiteSpace(nome) || string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(senha))
            {
                ViewBag.Error = "Preencha todos os campos para criar sua conta.";
                return View();
            }

            if (senha.Length < 6)
            {
                ViewBag.Error = "A senha precisa ter pelo menos 6 caracteres.";
                return View();
            }

            if (senha != confirmarSenha)
            {
                ViewBag.Error = "As senhas não coincidem.";
                return View();
            }

            if (!SeriesValidas.Contains(serie))
            {
                ViewBag.Error = "Selecione uma série escolar válida.";
                return View();
            }

            try
            {
                using var conn = db.GetConnection();
                using var cmd = new MySqlCommand("sp_usuario_criar", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_nome", nome);
                cmd.Parameters.AddWithValue("p_email", email);
                cmd.Parameters.AddWithValue("p_senha_hash", BCrypt.Net.BCrypt.HashPassword(senha));
                cmd.Parameters.AddWithValue("p_role", "User");
                cmd.ExecuteNonQuery();
            }
            catch (MySqlException ex) when (ex.Number == 1062)
            {
                ViewBag.Error = "Já existe uma conta cadastrada com este e-mail.";
                return View();
            }

            using (var lookupConn = db.GetConnection())
            using (var lookup = new MySqlCommand("SELECT id FROM Usuarios WHERE email = @email LIMIT 1", lookupConn))
            {
                lookup.Parameters.AddWithValue("@email", email);
                var id = Convert.ToInt32(lookup.ExecuteScalar());
                GarantirLeitor(id, nome, serie);
            }
            TempData["ok"] = "Conta criada com sucesso. Entre para continuar.";
            return RedirectToAction(nameof(Login), new { returnUrl });
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Logout()
        {
            HttpContext.Session.Clear();
            return RedirectToAction(nameof(Login));
        }

        [HttpGet]
        public IActionResult AcessoNegado() => View();
    }
}
