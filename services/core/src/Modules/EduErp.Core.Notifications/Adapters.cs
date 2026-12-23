using System.Collections.Concurrent;
using EduErp.Core.Contracts;
using MailKit;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Options;
using MimeKit;

namespace EduErp.Core.Notifications;

/// <summary>رسالة بعد عرض القالب، جاهزة لمحوّل القناة.</summary>
internal sealed record RenderedMessage(Guid Id, string Channel, string To, string? Subject, string Body, string Locale);

/// <summary>محوّل قناة: يسلّم الرسالة لمزوّدها ويعيد مرجع المزوّد.</summary>
internal interface IChannelAdapter
{
    string Channel { get; }

    Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken);
}

/// <summary>البريد عبر SMTP. في التطوير والاختبار يصل إلى mailpit.</summary>
internal sealed class SmtpEmailAdapter(IOptions<NotificationOptions> options) : IChannelAdapter
{
    public string Channel => "email";

    public async Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken)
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
        return string.IsNullOrEmpty(response.ResponseText) ? mime.MessageId : response.ResponseText;
    }
}

/// <summary>
/// محوّل وهمي للرسائل القصيرة والإشعارات الفورية: لا يرسل شيئًا ويعيد مرجعًا وهميًا.
/// يُستبدل بمزوّد فعلي (رسائل قصيرة سعودي، وFCM/APNs) عند التعاقد.
/// </summary>
internal sealed class FakeAdapter(string channel) : IChannelAdapter
{
    private static readonly ConcurrentDictionary<string, int> Counts = new();

    public string Channel => channel;

    public Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken)
    {
        Counts.AddOrUpdate(channel, 1, (_, n) => n + 1);
        return Task.FromResult($"fake-{channel}-{message.Id:N}");
    }
}

/// <summary>رسالة داخل التطبيق: سجل الإرسال نفسه هو صندوقها، فلا مزوّد يُستدعى.</summary>
internal sealed class InAppAdapter : IChannelAdapter
{
    public string Channel => MessageChannels.InApp;

    public Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken) => Task.FromResult("inbox");
}
