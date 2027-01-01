using System.Security.Cryptography;

namespace EduErp.Sis.Documents;

/// <summary>رمز الوثيقة: 100 بت عشوائية بحروف لا يختلط شكلها (Crockford)، فلا يُخمَّن ولا يدل على غيره.</summary>
internal static class VerifyCode
{
    private const string Alphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
    private const int Length = 20;

    public static string New() => RandomNumberGenerator.GetString(Alphabet, Length);

    public static string Show(string code) => string.Join('-', code.Chunk(5).Select(c => new string(c)));

    /// <summary>كما كُتب باليد: بشرطات أو مسافات، وO صفر، وI وL واحد. فارغ إن لم يكن رمزًا.</summary>
    public static string? Clean(string? typed)
    {
        var code = string.Concat((typed ?? "").ToUpperInvariant().Where(c => c is not ('-' or ' ')).Select(c => c switch { 'O' => '0', 'I' or 'L' => '1', _ => c }));
        return code.Length == Length && code.All(Alphabet.Contains) ? code : null;
    }
}
