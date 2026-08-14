namespace ProjetoBiblioteca.Models
{
    public class EmprestimoResumo
    {
        public int Id { get; set; }
        public string Status { get; set; } = "";
        public string Leitor { get; set; } = "";
        public string EmailLeitor { get; set; } = "";
        public string Serie { get; set; } = "";
        public int IdLeitor { get; set; }
        public string Administrador { get; set; } = "";
        public string ResponsavelNome { get; set; } = "";
        public string ResponsavelIdentificacao { get; set; } = "";
        public string TipoOcorrencia { get; set; } = "";
        public string Observacao { get; set; } = "";
        public string RegistradoPor { get; set; } = "";
        public string Livros { get; set; } = "";
        public DateTime DataEmprestimo { get; set; }
        public DateTime DataPrevistaDevolucao { get; set; }
        public DateTime? DataDevolucao { get; set; }
    }
}
