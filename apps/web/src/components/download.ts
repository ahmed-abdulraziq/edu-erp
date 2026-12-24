/** يحفظ ملفًا جاء من الواجهة (قالب أو تقرير) باسمه. */
export function saveFile(blob: Blob, name: string) {
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = name;
  link.click();
  URL.revokeObjectURL(url);
}

/** يفتح ملفًا في تبويب جديد للطباعة. التبويب يُفتح مع الضغطة نفسها فلا يمنعه المتصفح، وإن مُنع حُفظ الملف. */
export async function openFile(load: Promise<Blob>, name: string) {
  const tab = window.open('', '_blank');
  try {
    const blob = await load;
    if (tab) tab.location.href = URL.createObjectURL(blob);
    else saveFile(blob, name);
  } catch (e) {
    tab?.close();
    throw e;
  }
}

/** يفتح ملفًا برابطه المؤقت من الخادم في تبويب جديد. المسار من الأصل نفسه خلف /api/sis. */
export async function openLink(load: Promise<{ path: string }>) {
  const tab = window.open('', '_blank');
  try {
    const url = `/api/sis/${(await load).path}`;
    if (tab) tab.location.href = url;
    else window.location.assign(url);
  } catch (e) {
    tab?.close();
    throw e;
  }
}
