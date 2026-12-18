#!/usr/bin/env python3
"""Python runner and input validator for aia-data-warehouse-duckdb-dbt-lite."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
