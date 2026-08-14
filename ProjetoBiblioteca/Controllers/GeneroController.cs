using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using ProjetoBiblioteca.Autenticacao;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    [SessionAuthorize(RoleAnyOf = "Admin")]
    public class GeneroController : Controller
    {
        private readonly Database db = new Database();
        public IActionResult Index()
        { var lista = new List<Genero>(); using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_genero_listar", conn) { CommandType = CommandType.StoredProcedure }; using var rd = cmd.ExecuteReader(); while (rd.Read()) lista.Add(new Genero { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); return View(lista); }
        [HttpGet] public IActionResult CriarGenero() => View();
        [HttpPost, ValidateAntiForgeryToken] public IActionResult CriarGenero(Genero genero)
        { if (string.IsNullOrWhiteSpace(genero.nome)) { ModelState.AddModelError("nome", "Informe o nome do gênero."); return View(genero); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_genero_criar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_nome", genero.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Gênero criado."; return RedirectToAction(nameof(Index)); }
        [HttpGet] public IActionResult Editar(int id)
        { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_genero_obter", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); using var rd = cmd.ExecuteReader(); if (!rd.Read()) return NotFound(); return View(new Genero { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Editar(Genero genero)
        { if (string.IsNullOrWhiteSpace(genero.nome)) { ModelState.AddModelError("nome", "Informe o nome do gênero."); return View(genero); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_genero_atualizar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", genero.Id); cmd.Parameters.AddWithValue("p_nome", genero.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Gênero atualizado."; return RedirectToAction(nameof(Index)); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Excluir(int id)
        { try { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_genero_excluir", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); cmd.ExecuteNonQuery(); TempData["ok"] = "Gênero excluído."; } catch (MySqlException) { TempData["ok"] = "Não é possível excluir um gênero usado por livros."; } return RedirectToAction(nameof(Index)); }
    }
}
