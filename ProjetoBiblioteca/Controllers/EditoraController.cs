using Microsoft.AspNetCore.Mvc;
using MySql.Data.MySqlClient;
using ProjetoBiblioteca.Data;
using ProjetoBiblioteca.Models;
using ProjetoBiblioteca.Autenticacao;
using System.Data;

namespace ProjetoBiblioteca.Controllers
{
    [SessionAuthorize(RoleAnyOf = "Admin")]
    public class EditoraController : Controller
    {
        private readonly Database db = new Database();
        public IActionResult Index()
        { var lista = new List<Editora>(); using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_editora_listar", conn) { CommandType = CommandType.StoredProcedure }; using var rd = cmd.ExecuteReader(); while (rd.Read()) lista.Add(new Editora { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); return View(lista); }
        [HttpGet] public IActionResult CriarEditora() => View();
        [HttpPost, ValidateAntiForgeryToken] public IActionResult CriarEditora(Editora editora)
        { if (string.IsNullOrWhiteSpace(editora.nome)) { ModelState.AddModelError("nome", "Informe o nome da editora."); return View(editora); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_editora_criar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_nome", editora.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Editora criada."; return RedirectToAction(nameof(Index)); }
        [HttpGet] public IActionResult Editar(int id)
        { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_editora_obter", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); using var rd = cmd.ExecuteReader(); if (!rd.Read()) return NotFound(); return View(new Editora { Id = rd.GetInt32("id"), nome = rd.GetString("nome") }); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Editar(Editora editora)
        { if (string.IsNullOrWhiteSpace(editora.nome)) { ModelState.AddModelError("nome", "Informe o nome da editora."); return View(editora); } using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_editora_atualizar", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", editora.Id); cmd.Parameters.AddWithValue("p_nome", editora.nome.Trim()); cmd.ExecuteNonQuery(); TempData["ok"] = "Editora atualizada."; return RedirectToAction(nameof(Index)); }
        [HttpPost, ValidateAntiForgeryToken] public IActionResult Excluir(int id)
        { try { using var conn = db.GetConnection(); using var cmd = new MySqlCommand("sp_editora_excluir", conn) { CommandType = CommandType.StoredProcedure }; cmd.Parameters.AddWithValue("p_id", id); cmd.ExecuteNonQuery(); TempData["ok"] = "Editora excluída."; } catch (MySqlException) { TempData["ok"] = "Não é possível excluir uma editora usada por livros."; } return RedirectToAction(nameof(Index)); }
    }
}
