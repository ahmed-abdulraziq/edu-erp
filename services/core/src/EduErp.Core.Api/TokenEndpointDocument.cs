using System.Text.Json.Nodes;
using Microsoft.OpenApi;

namespace EduErp.Core.Api;

/// <summary>
/// نقطة الرموز يقدمها OpenIddict لا واجهاتنا، فلا تظهر في الوثيقة وحدها. هنا وصفها بالمنح التي نقبلها،
/// ليولَّد لها استدعاء في العملاء كغيرها.
/// </summary>
internal static class TokenEndpointDocument
{
    public static void Describe(OpenApiDocument document)
    {
        static OpenApiSchema Text(string description) => new() { Type = JsonSchemaType.String, Description = description };

        var request = new OpenApiSchema
        {
            Type = JsonSchemaType.Object,
            Required = new HashSet<string> { "grant_type", "client_id" },
            Properties = new Dictionary<string, IOpenApiSchema>
            {
                ["grant_type"] = new OpenApiSchema
                {
                    Type = JsonSchemaType.String,
                    Enum =
                    [
                        JsonValue.Create("urn:edu-erp:grant-type:mfa"), JsonValue.Create("urn:edu-erp:grant-type:otp"), JsonValue.Create("urn:edu-erp:grant-type:student"),
                        JsonValue.Create("refresh_token"), JsonValue.Create("client_credentials"),
                    ],
                },
                ["client_id"] = Text("staff-portal، ops-console، guardian-app، student-portal"),
                ["mfa_token"] = Text("من /auth/password (منحة mfa)"),
                ["code"] = Text("رمز تطبيق المصادقة أو الرسالة (mfa)، أو رمز OTP (otp)، أو رمز أول دخول (student)"),
                ["username"] = Text("اسم دخول الطالب (منحة student)"),
                ["password"] = Text("كلمة مرور الطالب (منحة student)"),
                ["new_password"] = Text("مع رمز أول دخول: كلمة المرور التي يختارها الطالب"),
                ["phone"] = Text("جوال ولي الأمر (منحة otp)"),
                ["refresh_token"] = Text("منحة refresh_token"),
                ["profile_id"] = Text("مع refresh_token: التبديل إلى ملف في مدرسة أخرى"),
                ["client_secret"] = Text("لعملاء الخدمات وحدهم"),
                ["scope"] = Text("لعملاء الخدمات وحدهم"),
            },
        };
        var response = new OpenApiSchema
        {
            Type = JsonSchemaType.Object,
            Required = new HashSet<string> { "access_token", "token_type", "expires_in" },
            Properties = new Dictionary<string, IOpenApiSchema>
            {
                ["access_token"] = Text("JWT، 10 دقائق"),
                ["token_type"] = Text("Bearer"),
                ["expires_in"] = new OpenApiSchema { Type = JsonSchemaType.Integer, Format = "int32" },
                ["refresh_token"] = Text("يتبدّل مع كل استخدام"),
                ["device_token"] = Text("بعد رمز الرسالة: يحفظه العميل ويرسله مع كلمة المرور في الدخول التالي"),
            },
        };
        var error = new OpenApiSchema
        {
            Type = JsonSchemaType.Object,
            Properties = new Dictionary<string, IOpenApiSchema> { ["error"] = Text("OAuth"), ["error_description"] = Text("السبب") },
        };

        document.Components ??= new OpenApiComponents();
        document.Components.Schemas ??= new Dictionary<string, IOpenApiSchema>();
        document.Components.Schemas["TokenRequest"] = request;
        document.Components.Schemas["TokenResponse"] = response;
        document.Components.Schemas["TokenError"] = error;

        document.Paths ??= [];
        document.Paths["/connect/token"] = new OpenApiPathItem
        {
            Operations = new Dictionary<HttpMethod, OpenApiOperation>
            {
                [HttpMethod.Post] = new()
                {
                    OperationId = "token",
                    Summary = "إصدار الرموز (OAuth 2.0)",
                    Tags = new HashSet<OpenApiTagReference> { new("Auth", document) },
                    RequestBody = new OpenApiRequestBody
                    {
                        Required = true,
                        Content = new Dictionary<string, OpenApiMediaType>
                        {
                            ["application/x-www-form-urlencoded"] = new() { Schema = new OpenApiSchemaReference("TokenRequest", document) },
                        },
                    },
                    Responses = new OpenApiResponses
                    {
                        ["200"] = new OpenApiResponse
                        {
                            Description = "الرموز",
                            Content = new Dictionary<string, OpenApiMediaType>
                            {
                                ["application/json"] = new() { Schema = new OpenApiSchemaReference("TokenResponse", document) },
                            },
                        },
                        ["400"] = new OpenApiResponse
                        {
                            Description = "رفض (invalid_grant وغيره)",
                            Content = new Dictionary<string, OpenApiMediaType>
                            {
                                ["application/json"] = new() { Schema = new OpenApiSchemaReference("TokenError", document) },
                            },
                        },
                    },
                },
            },
        };
    }
}
