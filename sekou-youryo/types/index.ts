export interface WorkItem {
  id: string;
  label: string;
  checked: boolean;
}

export interface AttachedImage {
  id: string;
  name: string;
  dataUrl: string;
  caption: string;
}

export interface ConstructionData {
  projectName: string;
  location: string;
  startDate: string;
  endDate: string;
  company: string;
  manager: string;
  equipmentName: string;
  equipmentModel: string;
  equipmentQuantity: string;
  workItems: WorkItem[];
  tools: string;
  safetyMeasures: string;
  notes: string;
  images: AttachedImage[];
}

export const DEFAULT_WORK_ITEMS: WorkItem[] = [
  { id: "1", label: "機器の運搬・荷降ろし", checked: false },
  { id: "2", label: "仮置き・養生", checked: false },
  { id: "3", label: "据え付け位置の墨出し", checked: false },
  { id: "4", label: "機器の設置・アンカーボルト固定", checked: false },
  { id: "5", label: "芯出し（センタリング）", checked: false },
  { id: "6", label: "レベル調整", checked: false },
  { id: "7", label: "カップリング取り付け", checked: false },
  { id: "8", label: "配管接続", checked: false },
  { id: "9", label: "電気配線接続", checked: false },
  { id: "10", label: "試運転・調整", checked: false },
  { id: "11", label: "最終確認・清掃", checked: false },
];

export const EMPTY_CONSTRUCTION_DATA: ConstructionData = {
  projectName: "",
  location: "",
  startDate: "",
  endDate: "",
  company: "",
  manager: "",
  equipmentName: "",
  equipmentModel: "",
  equipmentQuantity: "",
  workItems: DEFAULT_WORK_ITEMS.map((item) => ({ ...item })),
  tools: "",
  safetyMeasures: "",
  notes: "",
  images: [],
};
