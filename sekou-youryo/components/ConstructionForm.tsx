"use client";

import { ConstructionData, WorkItem } from "@/types";
import ImageUpload from "./ImageUpload";

interface Props {
  data: ConstructionData;
  onChange: (data: ConstructionData) => void;
}

function Field({
  label,
  children,
}: {
  label: string;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-1">
      <label className="block text-sm font-medium text-gray-700">{label}</label>
      {children}
    </div>
  );
}

const inputClass =
  "w-full border border-gray-300 rounded-md px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-400";
const textareaClass = inputClass + " resize-y";

export default function ConstructionForm({ data, onChange }: Props) {
  const set = (key: keyof ConstructionData, value: unknown) =>
    onChange({ ...data, [key]: value });

  const toggleWorkItem = (id: string) => {
    const updated: WorkItem[] = data.workItems.map((item) =>
      item.id === id ? { ...item, checked: !item.checked } : item
    );
    set("workItems", updated);
  };

  return (
    <div className="space-y-8">
      {/* 基本情報 */}
      <section>
        <h2 className="text-base font-semibold text-gray-800 mb-4 pb-1 border-b">
          工事基本情報
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="工事名">
            <input
              type="text"
              className={inputClass}
              placeholder="例：〇〇設備 ポンプ設置工事"
              value={data.projectName}
              onChange={(e) => set("projectName", e.target.value)}
            />
          </Field>
          <Field label="工事場所">
            <input
              type="text"
              className={inputClass}
              placeholder="例：〇〇工場 第1機械室"
              value={data.location}
              onChange={(e) => set("location", e.target.value)}
            />
          </Field>
          <Field label="工期（開始）">
            <input
              type="date"
              className={inputClass}
              value={data.startDate}
              onChange={(e) => set("startDate", e.target.value)}
            />
          </Field>
          <Field label="工期（終了）">
            <input
              type="date"
              className={inputClass}
              value={data.endDate}
              onChange={(e) => set("endDate", e.target.value)}
            />
          </Field>
          <Field label="施工会社">
            <input
              type="text"
              className={inputClass}
              value={data.company}
              onChange={(e) => set("company", e.target.value)}
            />
          </Field>
          <Field label="担当者">
            <input
              type="text"
              className={inputClass}
              value={data.manager}
              onChange={(e) => set("manager", e.target.value)}
            />
          </Field>
        </div>
      </section>

      {/* 対象機器 */}
      <section>
        <h2 className="text-base font-semibold text-gray-800 mb-4 pb-1 border-b">
          対象機器
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <Field label="機器名">
            <input
              type="text"
              className={inputClass}
              placeholder="例：渦巻ポンプ"
              value={data.equipmentName}
              onChange={(e) => set("equipmentName", e.target.value)}
            />
          </Field>
          <Field label="型番・型式">
            <input
              type="text"
              className={inputClass}
              placeholder="例：XYZ-100A"
              value={data.equipmentModel}
              onChange={(e) => set("equipmentModel", e.target.value)}
            />
          </Field>
          <Field label="数量">
            <input
              type="text"
              className={inputClass}
              placeholder="例：2台"
              value={data.equipmentQuantity}
              onChange={(e) => set("equipmentQuantity", e.target.value)}
            />
          </Field>
        </div>
      </section>

      {/* 作業内容 */}
      <section>
        <h2 className="text-base font-semibold text-gray-800 mb-4 pb-1 border-b">
          作業内容
        </h2>
        <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
          {data.workItems.map((item) => (
            <label
              key={item.id}
              className="flex items-center gap-2 cursor-pointer"
            >
              <input
                type="checkbox"
                checked={item.checked}
                onChange={() => toggleWorkItem(item.id)}
                className="w-4 h-4 rounded border-gray-300 text-blue-600 focus:ring-blue-400"
              />
              <span className="text-sm text-gray-700">{item.label}</span>
            </label>
          ))}
        </div>
      </section>

      {/* 詳細 */}
      <section>
        <h2 className="text-base font-semibold text-gray-800 mb-4 pb-1 border-b">
          詳細情報
        </h2>
        <div className="space-y-4">
          <Field label="使用機材・工具">
            <textarea
              className={textareaClass}
              rows={3}
              placeholder="例：チェーンブロック（3t）、レベル、ダイヤルゲージ、スパナ各種..."
              value={data.tools}
              onChange={(e) => set("tools", e.target.value)}
            />
          </Field>
          <Field label="安全管理事項">
            <textarea
              className={textareaClass}
              rows={3}
              placeholder="例：重量物取り扱い時は複数人で作業、保護具着用を徹底..."
              value={data.safetyMeasures}
              onChange={(e) => set("safetyMeasures", e.target.value)}
            />
          </Field>
          <Field label="特記事項">
            <textarea
              className={textareaClass}
              rows={3}
              placeholder="例：既設配管との接続時に注意が必要..."
              value={data.notes}
              onChange={(e) => set("notes", e.target.value)}
            />
          </Field>
        </div>
      </section>

      {/* 画像添付 */}
      <section>
        <h2 className="text-base font-semibold text-gray-800 mb-4 pb-1 border-b">
          図面・写真
        </h2>
        <ImageUpload
          images={data.images}
          onChange={(images) => set("images", images)}
        />
      </section>
    </div>
  );
}
