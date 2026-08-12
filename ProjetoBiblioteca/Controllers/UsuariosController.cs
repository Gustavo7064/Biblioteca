using Microsoft.AspNetCore.Mvc;
using ProjetoBiblioteca.Models;
using ProjetoBiblioteca.Data;
using MySql.Data.MySqlClient;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    public class UsuariosController : Controller
    {
        private readonly Database db = new Database();
        public IActionResult Index()
        {
            var lista = new List<Usuarios>();

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_usuario_listar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            using var rd = cmd.ExecuteReader();

            while (rd.Read())
            {
                lista.Add(new Usuarios
                {
                    id = rd.GetInt32("id"),
                    nome = rd.GetString("nome"),
                    email = rd.GetString("email"),
                    role = rd.GetString("role"),
                    ativo = Convert.ToInt32(rd["ativo"]),

                    criado_em = rd["criado_Em"] == DBNull.Value
                        ? ""
                        : Convert.ToDateTime(rd["criado_Em"]).ToString("dd/MM/yyyy HH:mm")
                });
            }

            return View(lista);
        }
        
            
       

        public IActionResult CriarUsuario()
        {
            return View();
        }

        [HttpPost]
        public IActionResult CriarUsuario(Usuarios vm)
        {
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_usuario_criar", conn);
            cmd.CommandType = System.Data.CommandType.StoredProcedure;

            cmd.Parameters.AddWithValue("p_nome", vm.nome);
            cmd.Parameters.AddWithValue("p_email", vm.email);
            cmd.Parameters.AddWithValue("p_senha_hash", vm.senha_hash);
            cmd.Parameters.AddWithValue("p_role", vm.ativo);
            cmd.ExecuteNonQuery();


            return RedirectToAction("CriarUsuario");
        }
    }
}
