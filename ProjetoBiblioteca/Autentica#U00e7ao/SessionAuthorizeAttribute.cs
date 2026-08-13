using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using ProjetoBiblioteca.Autenticacao;

namespace Biblioteca.Filters
{
    public class SessionAuthorizeAttribute : ActionFilterAttribute
    {
        public string? RoleAnyOf { get; set; } // CSV ex: &quot;Adm,Bibliotecario&quot;

        public override void OnActionExecuting(ActionExecutingContext context)
        {
            var http = context.HttpContext;
            var role = http.Session.GetString(SessionKeys.UserRole);
            var userId = http.Session.GetInt32(SessionKeys.UserId);
            if (userId == null)
            {
                var returnUrl = http.Request.PathBase.ToString() + http.Request.Path + http.Request.QueryString;
                context.Result = new RedirectToActionResult("Login", "Auth", new { returnUrl });

                return;
            }

            if (!string.IsNullOrWhiteSpace(RoleAnyOf))
            {
                var allowed = RoleAnyOf.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
              
              
                if (role == null || !allowed.Contains(role))
                {
                    context.Result = new RedirectToActionResult("AcessoNegado", "Auth", null);
                    return;
                }
            }
            base.OnActionExecuting(context);
        }
    }
}
