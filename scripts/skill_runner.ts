import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
  "id": "475",
  "slug": "aia-data-warehouse-duckdb-dbt-lite",
  "title": "Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars",
  "description": "Thiết kế kiến trúc Data Warehouse chi phí thấp nhưng hiệu năng cao cho SME theo mô hình Lakehouse gọn nhẹ: lưu dữ liệu chuẩn Parquet, xử lý bằng Polars/DuckDB và tổ chức mô hình dữ liệu 3 tầng (Bronze - Silver - Gold) theo tư duy dbt để phục vụ BI và AI.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách nguồn dữ liệu & Tần suất đồng bộ",
      "detail": "Database (Postgres/MySQL), file CSV/Excel, API sàn TMĐT/Ads; nhu cầu cập nhật theo ngày hay mỗi giờ."
    },
    {
      "field": "Khối lượng dữ liệu ước tính",
      "detail": "Tổng dung lượng hiện tại và tốc độ tăng trưởng số dòng mỗi tháng."
    },
    {
      "field": "Công cụ BI & Người dùng cuối",
      "detail": "Metabase, Power BI, Apache Superset hoặc Jupyter/Python."
    },
    {
      "field": "Hạ tầng chạy pipeline",
      "detail": "VPS Linux, Docker container hoặc máy trạm nội bộ."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Thiết lập tầng Bronze (Raw Parquet) tách biệt khỏi hệ thống vận hành",
      "actions": [
        "Trích xuất dữ liệu từ nguồn (Extract & Load) lưu thẳng xuống định dạng Parquet phân vùng theo ngày (`year=YYYY/month=MM`) để không đụng vào DB chính.",
        "Giữ nguyên trạng thái thô ở tầng Bronze nhằm đảm bảo khả năng chạy lại (replay) bất cứ lúc nào nếu logic tính KPI thay đổi."
      ]
    },
    {
      "stepTitle": "Xây dựng tầng Silver (Làm sạch, Khử trùng & Ép kiểu)",
      "actions": [
        "Dùng DuckDB SQL hoặc Polars để làm sạch dữ liệu từ Bronze: ép kiểu ngày giờ chuẩn UTC+7, chuẩn hóa SĐT/SKU, khử trùng lặp bản ghi theo khóa chính mới nhất (`ROW_NUMBER() OVER (PARTITION BY id ORDER BY updated_at DESC)`).",
        "Tạo các bảng trung gian sạch sẽ, đặt tên cột thống nhất theo quy ước `snake_case`."
      ]
    },
    {
      "stepTitle": "Mô hình hóa tầng Gold (Star Schema: Fact & Dimension)",
      "actions": [
        "Thiết kế các bảng Fact (ví dụ `fct_orders`, `fct_ad_spend`) và bảng Dimension (`dim_customers`, `dim_products`, `dim_date`) phục vụ truy vấn đa chiều.",
        "Tạo các bảng tổng hợp sẵn (Data Marts như `mart_daily_kpi`, `mart_customer_rfm`) để công cụ BI (Metabase/Power BI) đọc trực tiếp dưới 1 giây."
      ]
    },
    {
      "stepTitle": "Cài đặt kiểm thử chất lượng dữ liệu tự động (Data Tests)",
      "actions": [
        "Sau mỗi lượt build Silver/Gold, chạy các câu kiểm tra tự động: khóa chính không được trùng hoặc null, doanh thu không âm bất thường, khóa ngoại khớp bảng Dimension.",
        "Nếu test quan trọng bị lỗi, chặn việc ghi đè bảng Gold cũ (hoặc gửi cảnh báo ngay) để Dashboard không bao giờ hiển thị số liệu hỏng."
      ]
    },
    {
      "stepTitle": "Lập lịch chạy tự động, sao lưu và kết nối BI",
      "actions": [
        "Đóng gói pipeline vào script/cron hoặc orchestrator nhẹ, chạy định kỳ (ví dụ mỗi 1 giờ hoặc 06:00 sáng) kèm ghi log thời gian chạy và số dòng.",
        "Kết nối Metabase/Superset/Power BI vào tầng Gold (hoặc file DuckDB read-only) và kiểm tra tốc độ tải Dashboard."
      ]
    }
  ],
  "rules": [
    "Quy tắc Tách biệt OLTP vs OLAP: Mọi truy vấn phân tích/BI chỉ được phép đọc từ Warehouse (DuckDB/Gold Parquet), tuyệt đối không chọc trực tiếp vào DB giao dịch chính.",
    "Nguyên tắc Atomic Swap / Blue-Green Build: Build xong bảng Gold tạm và chạy qua toàn bộ Data Tests mới thay thế bảng Gold chính thức.",
    "Giới hạn Single-node DuckDB: Với dữ liệu dưới 100GB (hàng trăm triệu dòng), DuckDB/Polars trên 1 VPS 8-16GB RAM xử lý mượt mà không cần cụm phân tán."
  ],
  "pitfalls": [
    "Lưu toàn bộ dữ liệu lịch sử dạng CSV khổng lồ khiến mỗi lần chạy phân tích phải đọc lại toàn bộ text rất chậm và tốn dung lượng.",
    "Không có bước kiểm thử dữ liệu (Data Tests) khiến một lỗi trùng khóa ở bảng Dimension làm doanh thu trên toàn bộ Dashboard bị nhân đôi âm thầm.",
    "Cho công cụ BI truy vấn thẳng vào tầng Bronze thô với hàng chục phép JOIN phức tạp thay vì chuẩn bị sẵn bảng Gold."
  ],
  "checklist": [
    "Sơ đồ kiến trúc Medallion 3 tầng (Bronze - Silver - Gold) trên Parquet + DuckDB/Polars.",
    "Bộ script/SQL xây dựng các bảng `fct_*`, `dim_*` và `mart_*` chuẩn Star Schema.",
    "Bộ Data Quality Tests kiểm tra `unique`, `not_null` và đối soát tổng tiền trước khi publish Gold.",
    "Pipeline chạy tự động theo lịch kèm kết nối hoàn chỉnh tới công cụ BI."
  ]
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
