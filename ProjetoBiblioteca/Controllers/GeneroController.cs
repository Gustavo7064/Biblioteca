using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    public class GeneroController : Controller
    {
        private readonly Database db = new Database();

        public IActionResult Index()
        {
            var lista = new List<Genero>();

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_genero_listar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            using var rd = cmd.ExecuteReader();

            while (rd.Read())
            {
                lista.Add(new Genero
                {
                    Id = rd.GetInt32("id"),
                    nome = rd.GetString("nome")
                });
            }

            return View(lista);
        }

        [HttpGet]
        public IActionResult CriarGenero()
        {
            return View();
        }

        [HttpPost]
        public IActionResult CriarGenero(Genero genero)
        {
            if (genero == null || string.IsNullOrWhiteSpace(genero.nome))
            {
                ModelState.AddModelError("", "Informe o nome do gênero.");
                return View(genero);
            }

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_genero_criar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            cmd.Parameters.AddWithValue("p_nome", genero.nome);

            cmd.ExecuteNonQuery();

            return RedirectToAction("Index");
        }
    }
}