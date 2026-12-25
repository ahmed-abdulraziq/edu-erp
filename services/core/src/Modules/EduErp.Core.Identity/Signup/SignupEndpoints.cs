using EduErp.Core.Identity.Login;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Signup;

/// <summary>ما تعرضه الصفحة قبل أن يكتب الزائر شيئًا، ومعه إثبات العمل لأول طلب.</summary>
internal sealed record SignupPage(ProofChallenge Challenge, string TermsVersion, int TrialDays, int TrialStudents);

internal sealed record StartSignupRequest(
    LocalizedText? SchoolName, string? CommercialRegistration, int? Students, string? AdminName, string? Email, string? Phone, string? Locale, string? TermsVersion, ProofAnswer? Proof);

/// <summary>Token يبقى في المتصفح وحده: به يكمل صاحبه خطواته.</summary>
internal sealed record SignupStarted(string Token, SignupState State);

internal sealed record SignupTokenRequest(string? Token);

internal sealed record SignupCodeRequest(string? Token, string? Code);

/// <summary>Phone فارغ: الرقم نفسه، رمز آخر.</summary>
internal sealed record SignupPhoneRequest(string? Token, string? Phone);

/// <summary>CommercialRegistration لمن كتبه خطأً أول مرة ورُفض.</summary>
internal sealed record CompleteSignupRequest(string? Token, string? Password, string? CommercialRegistration);

/// <summary>Step: email، أو phone، أو password، أو done. CodeSent: أُرسل رمز الآن؛ وإلا بلغ هذا الرقم أو البريد حده.</summary>
internal sealed record SignupState(string Step, string? Email, string? Phone, bool CodeSent);

/// <summary>Login تذكرة تسجيل تطبيق المصادقة: يكمل المسؤول إلى مدرسته بلا دخول ثانٍ.</summary>
internal sealed record SignupCompleted(Guid TenantId, DateOnly TrialEndsOn, PasswordLoginResponse Login);

/// <summary>
/// صفحة التسجيل العامة: مدرسة تبدأ تجربتها وحدها. لا يُنشأ مستأجر ولا شخص قبل توثيق البريد والجوال معًا،
/// ولا يعرف الزائر من أي رد أن بريدًا بعينه له حساب.
/// </summary>
internal static class SignupEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var signup = endpoints.MapGroup("/signup").OpenInEveryState("التسجيل قبل أن تكون هناك مدرسة").AddEndpointFilter(async (context, next) =>
        {
            context.HttpContext.Response.Headers.CacheControl = "no-store";
            return context.HttpContext.RequestServices.GetService(typeof(Signups)) is Signups { Enabled: true } ? await next(context) : ApiProblems.NotFound();
        });
        signup.MapGet("", (Signups signups, CancellationToken ct) => signups.PageAsync(ct)).Returns<SignupPage>("getSignupPage", "Signup");
        signup.MapPost("", (StartSignupRequest request, Signups signups, HttpContext http, CancellationToken ct) => signups.StartAsync(request, PublicLimits.AddressOf(http), ct))
            .Returns<SignupStarted>("startSignup", "Signup", StatusCodes.Status201Created);
        signup.MapPost("/state", (SignupTokenRequest request, Signups signups, CancellationToken ct) => signups.StateAsync(request.Token, ct)).Returns<SignupState>("getSignupState", "Signup");
        signup.MapPost("/email/code", (SignupTokenRequest request, Signups signups, CancellationToken ct) => signups.ResendEmailAsync(request.Token, ct)).Returns<SignupState>("resendSignupEmail", "Signup");
        signup.MapPost("/email", (SignupCodeRequest request, Signups signups, CancellationToken ct) => signups.VerifyEmailAsync(request, ct)).Returns<SignupState>("verifySignupEmail", "Signup");
        signup.MapPost("/phone/code", (SignupPhoneRequest request, Signups signups, CancellationToken ct) => signups.SendPhoneCodeAsync(request, ct)).Returns<SignupState>("sendSignupPhoneCode", "Signup");
        signup.MapPost("/phone", (SignupCodeRequest request, Signups signups, CancellationToken ct) => signups.VerifyPhoneAsync(request, ct)).Returns<SignupState>("verifySignupPhone", "Signup");
        signup.MapPost("/complete", (CompleteSignupRequest request, Signups signups, HttpContext http, CancellationToken ct) => signups.CompleteAsync(request, http.Connection.RemoteIpAddress?.ToString(), ct))
            .Returns<SignupCompleted>("completeSignup", "Signup", StatusCodes.Status201Created);
    }
}
