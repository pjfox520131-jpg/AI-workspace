"use client";

import { useState } from "react";
import { ConstructionData } from "@/types";
import { generatePrompt } from "@/lib/promptGenerator";

interface Props {
  data: ConstructionData;
}

export default function PromptPreview({ data }: Props) {
  const [copied, setCopied] = useState(false);
  const prompt = generatePrompt(data);

  const handleCopy = async () => {
    await navigator.clipboard.writeText(prompt);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="space-y-3">
      <div className="flex items-center justify-between">
        <h2 className="text-base font-semibold text-gray-700">
          NotebookLM 用プロンプト
        </h2>
        <button
          onClick={handleCopy}
          className={`px-4 py-1.5 rounded text-sm font-medium transition-colors ${
            copied
              ? "bg-green-500 text-white"
              : "bg-blue-600 text-white hover:bg-blue-700"
          }`}
        >
          {copied ? "コピーしました！" : "コピー"}
        </button>
      </div>
      <pre className="bg-gray-50 border rounded-lg p-4 text-sm text-gray-700 whitespace-pre-wrap leading-relaxed font-sans max-h-96 overflow-y-auto">
        {prompt}
      </pre>
      <p className="text-xs text-gray-400">
        このテキストをコピーして NotebookLM に貼り付けてください。
      </p>
    </div>
  );
}
