using EduErp.Core.Contracts;
using MailKit;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Options;
using MimeKit;

namespace EduErp.Core.Notifications;

/// <summary>رسالة بعد عرض القالب، جاهزة لمحوّل القناة.</summary>
internal sealed record RenderedMessage(Guid Id, string Channel, string To, string? Subject, string Body, string Locale, string Template, Guid? ProfileId = null);

/// <summary>ما قبله المزوّد: رقم الرسالة عنده، واسمه إن كان للقناة أكثر من مزوّد.</summary>
internal sealed record Delivery(string Reference, string? Provider = null);

/// <summary>محوّل قناة: يسلّم الرسالة لمزوّدها ويعيد مرجع المزوّد.</summary>
internal interface IChannelAdapter
{
    string Channel { get; }

    Task<Delivery> SendAsync(RenderedMessage message, CancellationToken cancellationToken);
}

/// <summary>البريد عبر SMTP. في التطوير والاختبار يصل إلى mailpit.</summary>
internal sealed class SmtpEmailAdapter(IOptions<NotificationOptions> options) : IChannelAdapter
{
    public string Channel => "email";

    public async Task<Delivery> SendAsync(RenderedMessage message, CancellationToken cancellationToken)
    {
        var smtp = options.Value.Smtp;
        if (string.IsNullOrEmpty(smtp.Host))
        {
            throw new InvalidOperationException("Notifications:Smtp:Host is not configured.");
        }

        using var mime = new MimeMessage();
        mime.From.Add(new MailboxAddress(smtp.FromName, smtp.From));
        mime.To.Add(MailboxAddress.Parse(message.To));
        mime.Subject = message.Subject ?? string.Empty;
        mime.MessageId = $"{message.Id:N}@edu-erp";
        mime.Headers.Add("Content-Language", message.Locale);
        mime.Body = new TextPart("plain") { Text = message.Body };

        using var client = new SmtpClient();
        await client.ConnectAsync(smtp.Host, smtp.Port, smtp.UseTls ? SecureSocketOptions.StartTls : SecureSocketOptions.None, cancellationToken);
        if (!string.IsNullOrEmpty(smtp.UserName))
        {
            await client.AuthenticateAsync(smtp.UserName, smtp.Password ?? string.Empty, cancellationToken);
        }

        var response = await client.SendAsync(new SendRequest(mime), cancellationToken);
        await client.DisconnectAsync(true, cancellationToken);
        return new Delivery(string.IsNullOrEmpty(response.ResponseText) ? mime.MessageId : response.ResponseText);
    }
}

/// <summary>رسالة داخل التطبيق: سجل الإرسال نفسه هو صندوقها، فلا مزوّد يُستدعى.</summary>
internal sealed class InAppAdapter : IChannelAdapter
{
    public string Channel => MessageChannels.InApp;

    public Task<Delivery> SendAsync(RenderedMessage message, CancellationToken cancellationToken) => Task.FromResult(new Delivery("inbox"));
}
