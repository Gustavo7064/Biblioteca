using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewEngines;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using System.Data;


namespace ProjetoBiblioteca.Controllers
{
    public class AutorController : Controller

    {
        private readonly Database db = new Database();
        public IActionResult Index()
        {
            var lista = new List<Autor>();
            using var conn = db.GetConnection();
            using var cmd = new MySqlCommand("sp_autor_listar", conn) { CommandType = System.Data.CommandType.StoredProcedure };
            using var rd = cmd.ExecuteReader();

            while (rd.Read())
            {
                lista.Add(new Autor
                {
                    Id = rd.GetInt32("id"),
                    nome = rd.GetString("nome"),




                });
            }
            return View(lista);

        }


        [HttpGet]
        public IActionResult CriarAutor()
        {
            return View();
        }

        [HttpPost]
        public IActionResult CriarAutor(Autor autor)
        {
            if (autor == null || string.IsNullOrWhiteSpace(autor.nome))
            {
                ModelState.AddModelError("", "Informe o nome do autor.");
                return View("Criar", autor);
            }

            using var conn = db.GetConnection();

            using var cmd = new MySqlCommand("sp_autor_criar", conn)
            {
                CommandType = CommandType.StoredProcedure
            };

            cmd.Parameters.AddWithValue("p_nome", autor.nome);

            cmd.ExecuteNonQuery();

            return RedirectToAction("Index");
        }
    }
}
    

