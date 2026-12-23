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
