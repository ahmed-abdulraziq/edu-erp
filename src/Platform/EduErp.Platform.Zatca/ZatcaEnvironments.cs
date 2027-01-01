namespace EduErp.Platform.Zatca;

/// <summary>بيئات فاتورة. stub: محوّل وهمي داخلي بشهادة تُولَّد محليًا، للتطوير وحتى تسجيل المدرسة لدى الهيئة.</summary>
internal static class ZatcaEnvironments
{
    public const string Stub = "stub";
    public const string Sandbox = "sandbox";
    public const string Simulation = "simulation";
    public const string Production = "production";

    public static readonly IReadOnlyList<string> All = [Stub, Sandbox, Simulation, Production];
}
