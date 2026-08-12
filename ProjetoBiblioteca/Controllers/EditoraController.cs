using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    public class EditoraController : Controller
    {
        private readonly Database db = new Database();

        public IActionResult Index()
        {
            var lista = new List<Editora>();

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_editora_listar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            using var rd = cmd.ExecuteReader();

            while (rd.Read())
            {
                lista.Add(new Editora
                {
                    Id = rd.GetInt32("id"),
                    nome = rd.GetString("nome")
                });
            }

            return View(lista);
        }

        [HttpGet]
        public IActionResult CriarEditora()
        {
            return View();
        }

        [HttpPost]
        public IActionResult CriarEditora(Editora editora)
        {
            if (editora == null || string.IsNullOrWhiteSpace(editora.nome))
            {
                ModelState.AddModelError("", "Informe o nome da editora.");
                return View(editora);
            }

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_editora_criar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            cmd.Parameters.AddWithValue("p_nome", editora.nome);

            cmd.ExecuteNonQuery();

            return RedirectToAction("Index");
        }
    }
}