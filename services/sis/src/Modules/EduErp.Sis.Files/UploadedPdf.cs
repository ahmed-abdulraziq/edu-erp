using System.IO.Compression;
using System.Text;

namespace EduErp.Sis.Files;

/// <summary>
/// ملف PDF من خارج المدرسة: يُقبل إن خلا مما يعمل وحده أو يحمل ملفًا آخر، ولم يكن مقفلًا فلا يُفحص. أسماء هذه العناصر تُبحث في الملف
/// وفي ما ضُغط منه، بعد فك ترميزها. ليس محللًا كاملًا: هو طبقة فوق فحص البرمجيات الخبيثة، والمتصفح يفتحه في عزله.
/// </summary>
internal static class UploadedPdf
{
    private static readonly string[] Active = ["/JavaScript", "/JS", "/Launch", "/EmbeddedFile", "/RichMedia", "/XFA", "/Encrypt", "/SubmitForm", "/ImportData"];
    private const int MaxInflated = 40 * 1024 * 1024;

    public static bool IsPlain(byte[] file)
    {
        if (HasActive(Outside(file)))
        {
            return false;
        }

        var left = MaxInflated;
        foreach (var stream in ObjectStreams(file))
        {
            if (Inflate(stream, ref left) is not { } text || HasActive(text))
            {
                return false;
            }
        }

        return true;
    }

    /// <summary>الاسم كاملًا لا بادئة لغيره (‎/JSX ليست ‎/JS)، وبعد فك ‎#4A.</summary>
    private static bool HasActive(string text)
    {
        var plain = text.Contains('#', StringComparison.Ordinal) ? Unescape(text) : text;
        return Active.Any(name =>
        {
            for (var i = plain.IndexOf(name, StringComparison.Ordinal); i >= 0; i = plain.IndexOf(name, i + 1, StringComparison.Ordinal))
            {
                var next = i + name.Length;
                if (next >= plain.Length || !char.IsAsciiLetterOrDigit(plain[next]))
                {
                    return true;
                }
            }

            return false;
        });
    }

    private static string Unescape(string text)
    {
        var result = new StringBuilder(text.Length);
        for (var i = 0; i < text.Length; i++)
        {
            if (text[i] == '#' && i + 2 < text.Length && char.IsAsciiHexDigit(text[i + 1]) && char.IsAsciiHexDigit(text[i + 2]))
            {
                result.Append((char)Convert.ToByte(text.Substring(i + 1, 2), 16));
                i += 2;
            }
            else
            {
                result.Append(text[i]);
            }
        }

        return result.ToString();
    }

    /// <summary>ما خارج المحتوى المضغوط: بنية الملف. بايتات صورة مضغوطة قد تشبه اسمًا مصادفة.</summary>
    private static string Outside(byte[] file)
    {
        var text = new StringBuilder();
        var from = 0;
        foreach (var (start, end) in Streams(file))
        {
            text.Append(Encoding.Latin1.GetString(file, from, start - from));
            from = end;
        }

        return text.Append(Encoding.Latin1.GetString(file, from, file.Length - from)).ToString();
    }

    private static List<(int Start, int End)> Streams(byte[] file)
    {
        var found = new List<(int, int)>();
        for (var at = 0; ;)
        {
            var open = file.AsSpan(at).IndexOf("stream"u8);
            if (open < 0)
            {
                return found;
            }

            var start = at + open + 6;
            var close = file.AsSpan(start).IndexOf("endstream"u8);
            if (close < 0)
            {
                return found;
            }

            found.Add((start, start + close));
            at = start + close + 9;
        }
    }

    /// <summary>العناصر قد تُجمع مضغوطة (‎/ObjStm)، فيُخفى فيها ما لا يُرى في البنية.</summary>
    private static IEnumerable<ArraySegment<byte>> ObjectStreams(byte[] file)
    {
        foreach (var (start, end) in Streams(file))
        {
            var before = Encoding.Latin1.GetString(file, Math.Max(0, start - 400), Math.Min(400, start));
            var dictionary = before[(before.LastIndexOf(" obj", StringComparison.Ordinal) is var i and >= 0 ? i : 0)..];
            if (Unescape(dictionary).Contains("/ObjStm", StringComparison.Ordinal))
            {
                var from = start;
                while (from < end && file[from] is (byte)'\r' or (byte)'\n')
                {
                    from++;
                }

                yield return new ArraySegment<byte>(file, from, end - from);
            }
        }
    }

    private static string? Inflate(ArraySegment<byte> stream, ref int left)
    {
        try
        {
            using var zlib = new ZLibStream(new MemoryStream(stream.Array!, stream.Offset, stream.Count), CompressionMode.Decompress);
            var text = new MemoryStream();
            var buffer = new byte[16 * 1024];
            for (int n; (n = zlib.Read(buffer)) > 0;)
            {
                if ((left -= n) < 0)
                {
                    return null;
                }

                text.Write(buffer, 0, n);
            }

            return Encoding.Latin1.GetString(text.GetBuffer(), 0, (int)text.Length);
        }
        catch (InvalidDataException)
        {
            return null; // عناصر بضغط لا نعرفه: لا نعرف ما فيها
        }
    }
}
