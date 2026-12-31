using System.Reflection;
using System.Reflection.Emit;
using System.Runtime.CompilerServices;
using EduErp.Core.Contracts;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;

namespace EduErp.Api.Tests;

/// <summary>
/// كل ما يكتبه موظف أو يمسحه له سطر في سجل التدقيق، وما لا سطر له مذكور هنا بسببه. يُقرأ من الشيفرة المترجمة: من دالة النقطة إلى ما تناديه،
/// حتى كتابة السجل. فنقطة كتابة جديدة بلا سطر تُسقط الاختبار، ولا تنتظر من يتذكرها.
/// </summary>
public sealed class AuditCoverageTests(ApiHost host) : ResultsTestBase(host)
{
    private static readonly string[] WithoutALine =
    [
        // تحسب ولا تحفظ
        "POST /assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/excel",
        "POST /messages/preview",
        "POST /ops/groups/{groupId:guid}/contract/quote",
        "POST /ops/groups/{groupId:guid}/contract/schools/quote",
        "POST /ops/schools/{tenantId:guid}/contract/quote",

        // مسودة: السطر عند التسليم أو الاعتماد
        "DELETE /imports/students/{importId:guid}",
        "POST /imports/students/",
        "PUT /imports/students/{importId:guid}/mapping",
        "PUT /assessment/retakes",
        "PUT /assessment/sheets/{sectionId:guid}/{planId:guid}/{part}",
        "PUT /rollovers/{toYearId:guid}/students",

        // تفتح صفحة الدفع أو رقم سداد: السطر أو الإيصال عند الدفع
        "POST /fees/invoices/{invoiceId:guid}/sadad",
        "POST /my/invoices/{invoiceId:guid}/checkout",
        "POST /my/invoices/{invoiceId:guid}/link",
        "POST /my/invoices/{invoiceId:guid}/sadad",
        "POST /my/payments/{paymentId:guid}/link",
        "POST /subscription/invoices/{id:guid}/card",
        "POST /subscription/order/card",

        // طلب ولي الأمر سجل قائم باسمه ووقته، وإخفاء الدليل يخص صاحبه، والتذكير في سجل الإشعارات
        "POST /my/children/{studentId:guid}/document-requests",
        "POST /my/document-requests/{requestId:guid}/cancel",
        "POST /start-guide/close",
        "POST /attendance/reminders",
    ];

    [Fact]
    public void Every_staff_write_leaves_a_line_or_is_named_here()
    {
        var calls = new Calls();
        var silent = AccessTests.Routes(Host.Core.Services).Concat(AccessTests.Routes(Host.Sis.Services))
            .Where(r => !r.Name.StartsWith("GET ", StringComparison.Ordinal) && !r.Name.StartsWith("ANY ", StringComparison.Ordinal))
            .Where(r => r.Endpoint.Metadata.GetMetadata<PermissionRule>() is not null || r.Endpoint.Metadata.GetMetadata<ForOperators>() is not null)
            .Where(r => !calls.Reach(r.Endpoint.Metadata.GetMetadata<MethodInfo>()!))
            .Select(r => r.Name);
        Assert.Equal(WithoutALine.Order(StringComparer.Ordinal), silent.Order(StringComparer.Ordinal));
    }

    /// <summary>من دالة إلى ما تناديه في مشاريعنا، ومنه ما خلف واجهة أو دالة مجهولة أو <c>async</c>.</summary>
    private sealed class Calls
    {
        private const BindingFlags All = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static | BindingFlags.Instance | BindingFlags.DeclaredOnly;
        private static readonly Dictionary<short, OpCode> Codes = typeof(OpCodes).GetFields(BindingFlags.Public | BindingFlags.Static)
            .Select(f => (OpCode)f.GetValue(null)!).ToDictionary(c => c.Value);
        private static readonly Type[] Ours = [.. AppDomain.CurrentDomain.GetAssemblies().Where(a => a.GetName().Name!.StartsWith("EduErp.", StringComparison.Ordinal)
            && !a.GetName().Name!.EndsWith(".Tests", StringComparison.Ordinal)).SelectMany(a => a.GetTypes())];
        private readonly Dictionary<MethodBase, MethodBase[]> _known = [];

        public bool Reach(MethodBase from)
        {
            var seen = new HashSet<MethodBase>();
            var next = new Stack<MethodBase>([from]);
            while (next.TryPop(out var method))
            {
                if (method.DeclaringType == typeof(AuditTrail) || (method.DeclaringType == typeof(IAuditLog) && method.Name == nameof(IAuditLog.WriteAsync)))
                {
                    return true;
                }

                if (seen.Add(method))
                {
                    foreach (var called in _known.TryGetValue(method, out var known) ? known : _known[method] = [.. From(method)])
                    {
                        next.Push(called);
                    }
                }
            }

            return false;
        }

        private static IEnumerable<MethodBase> From(MethodBase method)
        {
            if (method.DeclaringType is { IsInterface: true } contract)
            {
                foreach (var type in Ours.Where(t => t is { IsInterface: false, ContainsGenericParameters: false } && contract.IsAssignableFrom(t)))
                {
                    var map = type.GetInterfaceMap(contract);
                    if (Array.IndexOf(map.InterfaceMethods, method) is >= 0 and var i)
                    {
                        yield return map.TargetMethods[i];
                    }
                }

                yield break;
            }

            if (method.GetCustomAttribute<AsyncStateMachineAttribute>() is { StateMachineType: var machine })
            {
                yield return machine.GetMethod("MoveNext", All)!;
            }

            if (method.GetMethodBody()?.GetILAsByteArray() is not { } il)
            {
                yield break;
            }

            var generics = (Type: method.DeclaringType is { IsGenericType: true } g ? g.GetGenericArguments() : null, Method: method.IsGenericMethod ? method.GetGenericArguments() : null);
            for (var at = 0; at < il.Length;)
            {
                var code = il[at] == 0xFE ? Codes[(short)(0xFE00 | il[at + 1])] : Codes[il[at]];
                at += code.Size;
                if (code.OperandType == OperandType.InlineMethod && method.Module.ResolveMethod(BitConverter.ToInt32(il, at), generics.Type, generics.Method) is { } called
                    && called.DeclaringType?.Assembly.GetName().Name!.StartsWith("EduErp.", StringComparison.Ordinal) == true)
                {
                    yield return called is MethodInfo { IsGenericMethod: true } made ? made.GetGenericMethodDefinition() : called;
                }

                at += code.OperandType switch
                {
                    OperandType.InlineNone => 0,
                    OperandType.ShortInlineBrTarget or OperandType.ShortInlineI or OperandType.ShortInlineVar => 1,
                    OperandType.InlineVar => 2,
                    OperandType.InlineI8 or OperandType.InlineR => 8,
                    OperandType.InlineSwitch => 4 + (4 * BitConverter.ToInt32(il, at)),
                    _ => 4,
                };
            }
        }
    }
}
