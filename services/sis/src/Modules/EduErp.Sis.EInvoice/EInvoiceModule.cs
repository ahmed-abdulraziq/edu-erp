using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.EInvoice;

/// <summary>وحدة الفوترة الإلكترونية (فاتورة). تملك الـ schema «einvoice» وحدها، وكل ما عداها داخلي.</summary>
public static class EInvoiceModule
{
    public const string Schema = "einvoice";

    public static IServiceCollection AddEInvoiceModule(this IServiceCollection services) => services;
}
