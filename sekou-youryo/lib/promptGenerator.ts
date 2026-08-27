import { ConstructionData } from "@/types";

export function generatePrompt(data: ConstructionData): string {
  const checkedItems = data.workItems.filter((item) => item.checked);

  const lines: string[] = [
    "以下の情報をもとに、機械器具設置工事の施工要領書を作成してください。",
    "",
    "## 工事基本情報",
    `- 工事名：${data.projectName || "（未入力）"}`,
    `- 工事場所：${data.location || "（未入力）"}`,
    `- 工期：${data.startDate || "（未入力）"} ～ ${data.endDate || "（未入力）"}`,
    `- 施工会社：${data.company || "（未入力）"}`,
    `- 担当者：${data.manager || "（未入力）"}`,
    "",
    "## 対象機器",
    `- 機器名：${data.equipmentName || "（未入力）"}`,
    `- 型番・型式：${data.equipmentModel || "（未入力）"}`,
    `- 数量：${data.equipmentQuantity || "（未入力）"}`,
    "",
  ];

  if (checkedItems.length > 0) {
    lines.push("## 作業内容");
    checkedItems.forEach((item) => {
      lines.push(`- ${item.label}`);
    });
    lines.push("");
  }

  if (data.tools) {
    lines.push("## 使用機材・工具");
    lines.push(data.tools);
    lines.push("");
  }

  if (data.safetyMeasures) {
    lines.push("## 安全管理事項");
    lines.push(data.safetyMeasures);
    lines.push("");
  }

  if (data.notes) {
    lines.push("## 特記事項");
    lines.push(data.notes);
    lines.push("");
  }

  if (data.images.length > 0) {
    lines.push("## 添付図面・写真");
    data.images.forEach((img, i) => {
      lines.push(`- 図${i + 1}：${img.caption || img.name}`);
    });
    lines.push("");
  }

  lines.push(
    "上記の情報をもとに、各作業手順の詳細・注意事項・品質管理項目を含む施工要領書を作成してください。"
  );

  return lines.join("\n");
}
