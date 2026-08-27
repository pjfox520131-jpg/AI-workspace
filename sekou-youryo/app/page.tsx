"use client";

import { useState } from "react";
import { ConstructionData, EMPTY_CONSTRUCTION_DATA } from "@/types";
import ConstructionForm from "@/components/ConstructionForm";
import PromptPreview from "@/components/PromptPreview";

export default function Home() {
  const [data, setData] = useState<ConstructionData>({
    ...EMPTY_CONSTRUCTION_DATA,
    workItems: EMPTY_CONSTRUCTION_DATA.workItems.map((item) => ({ ...item })),
  });
  const [tab, setTab] = useState<"form" | "prompt">("form");

  const handleReset = () => {
    if (!confirm("入力内容をすべてリセットしますか？")) return;
    setData({
      ...EMPTY_CONSTRUCTION_DATA,
      workItems: EMPTY_CONSTRUCTION_DATA.workItems.map((item) => ({
        ...item,
      })),
    });
    setTab("form");
  };

  return (
    <div className="min-h-screen bg-gray-50">
      <header className="bg-white border-b shadow-sm sticky top-0 z-10">
        <div className="max-w-3xl mx-auto px-4 py-3 flex items-center justify-between">
          <h1 className="text-lg font-bold text-gray-800">施工要領作成ツール</h1>
          <button
            onClick={handleReset}
            className="text-sm text-gray-500 hover:text-red-500 transition-colors"
          >
            リセット
          </button>
        </div>
        <div className="max-w-3xl mx-auto px-4">
          <div className="flex gap-0">
            <button
              onClick={() => setTab("form")}
              className={`px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
                tab === "form"
                  ? "border-blue-600 text-blue-600"
                  : "border-transparent text-gray-500 hover:text-gray-700"
              }`}
            >
              入力
            </button>
            <button
              onClick={() => setTab("prompt")}
              className={`px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
                tab === "prompt"
                  ? "border-blue-600 text-blue-600"
                  : "border-transparent text-gray-500 hover:text-gray-700"
              }`}
            >
              プロンプト生成
            </button>
          </div>
        </div>
      </header>

      <main className="max-w-3xl mx-auto px-4 py-6">
        {tab === "form" ? (
          <>
            <ConstructionForm data={data} onChange={setData} />
            <div className="mt-8 pt-4 border-t">
              <button
                onClick={() => setTab("prompt")}
                className="w-full bg-blue-600 text-white py-3 rounded-lg font-medium hover:bg-blue-700 transition-colors"
              >
                プロンプトを生成する →
              </button>
            </div>
          </>
        ) : (
          <PromptPreview data={data} />
        )}
      </main>
    </div>
  );
}
