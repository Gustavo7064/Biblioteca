using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using ProjetoBiblioteca.Autenticacao;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    [SessionAuthorize(RoleAnyOf = "Admin")]
    public class UsuariosController : Controller
    {
        private readonly Database db = new Database();

        public IActionResult Index()
        {
            var lista = new List<Usuarios>();
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_usuario_listar", conn) { CommandType = CommandType.StoredProcedure };
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) lista.Add(Mapear(rd));
            return View(lista);
        }

        [HttpGet]
        public IActionResult CriarUsuario() => View(new Usuarios { role = "User", ativo = 1 });

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult CriarUsuario(Usuarios vm)
        {
            if (string.IsNullOrWhiteSpace(vm.nome) || string.IsNullOrWhiteSpace(vm.email) || string.IsNullOrWhiteSpace(vm.senha_hash))
            {
                ViewBag.Error = "Nome, e-mail e senha são obrigatórios.";
                return View(vm);
            }
            try
            {
                using var conn = db.GetConnection();
                using var cmd = new MySqlCommand("sp_usuario_criar", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_nome", vm.nome.Trim());
                cmd.Parameters.AddWithValue("p_email", vm.email.Trim().ToLowerInvariant());
                cmd.Parameters.AddWithValue("p_senha_hash", BCrypt.Net.BCrypt.HashPassword(vm.senha_hash));
                cmd.Parameters.AddWithValue("p_role", vm.role == "Admin" ? "Admin" : "User");
                cmd.ExecuteNonQuery();
                TempData["ok"] = "Usuário criado com sucesso.";
                return RedirectToAction(nameof(Index));
            }
            catch (MySqlException ex) when (ex.Number == 1062)
            {
                ViewBag.Error = "Este e-mail já está cadastrado.";
                return View(vm);
            }
        }

        [HttpGet]
        public IActionResult Editar(int id)
        {
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_usuario_obter", conn) { CommandType = CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("p_id", id);
            using var rd = cmd.ExecuteReader();
            if (!rd.Read()) return NotFound();
            return View(Mapear(rd));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Editar(Usuarios vm, string? novaSenha)
        {
            if (vm.id <= 0 || string.IsNullOrWhiteSpace(vm.nome) || string.IsNullOrWhiteSpace(vm.email))
            {
                ViewBag.Error = "Nome e e-mail são obrigatórios.";
                return View(vm);
            }
            try
            {
                using var conn = db.GetConnection();
                using (var cmd = new MySqlCommand("sp_usuario_atualizar", conn) { CommandType = CommandType.StoredProcedure })
                {
                    cmd.Parameters.AddWithValue("p_id", vm.id);
                    cmd.Parameters.AddWithValue("p_nome", vm.nome.Trim());
                    cmd.Parameters.AddWithValue("p_email", vm.email.Trim().ToLowerInvariant());
                    cmd.Parameters.AddWithValue("p_role", vm.role == "Admin" ? "Admin" : "User");
                    cmd.Parameters.AddWithValue("p_ativo", vm.ativo == 1 ? 1 : 0);
                    cmd.ExecuteNonQuery();
                }
                if (!string.IsNullOrWhiteSpace(novaSenha))
                {
                    using var passwordCmd = new MySqlCommand("sp_usuario_redefinir_senha", conn) { CommandType = CommandType.StoredProcedure };
                    passwordCmd.Parameters.AddWithValue("p_id", vm.id);
                    passwordCmd.Parameters.AddWithValue("p_senha_hash", BCrypt.Net.BCrypt.HashPassword(novaSenha));
                    passwordCmd.ExecuteNonQuery();
                }
                TempData["ok"] = "Usuário atualizado com sucesso.";
                return RedirectToAction(nameof(Index));
            }
            catch (MySqlException ex) when (ex.Number == 1062)
            {
                ViewBag.Error = "Este e-mail já está cadastrado.";
                return View(vm);
            }
        }

        [HttpPost, ValidateAntiForgeryToken]
        public IActionResult Excluir(int id)
        {
            try
            {
                using var conn = db.GetConnection();
                using var cmd = new MySqlCommand("sp_usuario_excluir", conn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("p_id", id);
                cmd.ExecuteNonQuery();
                TempData["ok"] = "Usuário excluído.";
            }
            catch (MySqlException ex) { TempData["ok"] = ex.Message; }
            return RedirectToAction(nameof(Index));
        }

        private static Usuarios Mapear(MySqlDataReader rd) => new Usuarios
        {
            id = rd.GetInt32("id"),
            nome = rd.GetString("nome"),
            email = rd.GetString("email"),
            role = rd.GetString("role"),
            ativo = Convert.ToInt32(rd["ativo"]),
            criado_em = rd["criado_Em"] == DBNull.Value ? "" : Convert.ToDateTime(rd["criado_Em"]).ToString("dd/MM/yyyy HH:mm")
        };
    }
}
