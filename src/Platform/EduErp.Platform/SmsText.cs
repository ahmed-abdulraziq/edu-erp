namespace EduErp.Platform;

/// <summary>
/// عدد الرسائل النصية التي يُحسب بها نص: 160 حرفًا لاتينيًا أو 70 عربيًا، وإن طال قُسّم أجزاء من 153 أو 67.
/// حرف واحد خارج الأبجدية اللاتينية للجوال يجعل النص كله بالترميز الثاني.
/// </summary>
public static class SmsText
{
    private const string Basic = "@£$¥èéùìòÇ\nØø\rÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ !\"#¤%&'()*+,-./0123456789:;<=>?¡ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÑÜ§¿abcdefghijklmnopqrstuvwxyzäöñüà";
    private const string Extended = "^{}\\[~]|€";

    public static int Parts(string text)
    {
        ArgumentNullException.ThrowIfNull(text);
        var septets = 0;
        foreach (var c in text)
        {
            if (Basic.Contains(c, StringComparison.Ordinal))
            {
                septets++;
            }
            else if (Extended.Contains(c, StringComparison.Ordinal))
            {
                septets += 2;
            }
            else
            {
                return Count(text.Length, 70, 67);
            }
        }

        return Count(septets, 160, 153);
    }

    private static int Count(int length, int whole, int part) => length <= whole ? 1 : (length + part - 1) / part;
}
