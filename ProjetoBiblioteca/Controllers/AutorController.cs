using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using ProjetoBiblioteca.Autenticacao;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    [SessionAuthorize(RoleAnyOf = "Admin")]
    public class AutorController : Controller
    {
        private readonly Database db = new Database();
        public IActionResult Index()
        {
            var lista = new List<Autor>(); using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_autor_listar", conn) { CommandType = CommandType.StoredProcedure }; using var rd = cmd.ExecuteReader();
            while (rd.Read()) lista.Add(new Autor { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); return View(lista);
        }
        [HttpGet] public IActionResult CriarAutor() => View();
        [HttpPost, ValidateAntiForgeryToken] public IActionResult CriarAutor(Autor autor)
        { if (string.IsNullOrWhiteSpace(autor.nome)) { ModelState.AddModelError("nome", "Informe o nome do autor."); return View(autor); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_autor_criar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_nome", autor.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Autor criado."; return RedirectToAction(nameof(Index)); }
        [HttpGet] public IActionResult Editar(int id)
        { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_autor_obter", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); using var rd = cmd.ExecuteReader(); if (!rd.Read()) return NotFound(); return View(new Autor { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Editar(Autor autor)
        { if (string.IsNullOrWhiteSpace(autor.nome)) { ModelState.AddModelError("nome", "Informe o nome do autor."); return View(autor); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_autor_atualizar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", autor.Id); cmd.Parameters.AddWithValue("p_nome", autor.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Autor atualizado."; return RedirectToAction(nameof(Index)); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Excluir(int id)
        { try { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_autor_excluir", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); cmd.ExecuteNonQuery(); TempData["ok"] = "Autor excluído."; } catch (MySqlException) { TempData["ok"] = "Não é possível excluir um autor usado por livros."; } return RedirectToAction(nameof(Index)); }
    }
}
