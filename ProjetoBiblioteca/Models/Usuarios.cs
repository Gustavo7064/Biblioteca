namespace ProjetoBiblioteca.Models
{
    public class Usuarios
    {
        public int id { get; set; }
        public string nome { get; set; } = "";
        public string email { get; set; } = "";
        public string senha_hash { get; set; } = "";
        public string role { get; set; } = "User";
        public int ativo { get; set; } = 1;
        public string criado_em { get; set; } = "";
    }
}
