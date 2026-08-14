using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Autenticacao;
using ProjetoBiblioteca.Data;
using System.Data;
using ProjetoBiblioteca.Models;
using System.Diagnostics;

namespace ProjetoBiblioteca.Controllers
{
    public class HomeController : Controller
    {
        private readonly ILogger<HomeController> _logger;
        private readonly Database db = new Database();

        public HomeController(ILogger<HomeController> logger)
        {
            _logger = logger;
        }

        public IActionResult Index()
        {
            if (!HttpContext.Session.GetInt32(SessionKeys.UserId).HasValue)
                return RedirectToAction("Login" , "Auth");

            var favoritos = new HashSet<int>();
            var usuarioId = HttpContext.Session.GetInt32(SessionKeys.UserId) ?? 0;
            using (var conn = db.GetConnection())
            using (var cmd = new MySqlCommand("sp_favorito_listar_ids", conn) { CommandType = CommandType.StoredProcedure })
            {
                cmd.Parameters.AddWithValue("p_usuario", usuarioId);
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) favoritos.Add(rd.GetInt32("id_livro"));
            }
            ViewBag.Favoritos = favoritos;
            return View();
        }

        public IActionResult Privacy()
        {
            return View();
        }

        [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
        public IActionResult Error()
        {
            return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
        }
    }
}
