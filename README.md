# Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Kho độc lập:** `vbc-official/aia-data-warehouse-duckdb-dbt-lite` | **Giấy phép:** MIT

Thiết kế kiến trúc Data Warehouse chi phí thấp nhưng hiệu năng cao cho SME theo mô hình Lakehouse gọn nhẹ: lưu dữ liệu chuẩn Parquet, xử lý bằng Polars/DuckDB và tổ chức mô hình dữ liệu 3 tầng (Bronze - Silver - Gold) theo tư duy dbt để phục vụ BI và AI.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Doanh nghiệp SME có dữ liệu từ vài triệu đến vài chục triệu dòng (quá lớn cho Excel/Google Sheets) nhưng chưa đủ ngân sách hoặc nhân sự để vận hành Snowflake/BigQuery/Spark phức tạp.
- Dashboard BI đang truy vấn trực tiếp vào Database sản xuất (OLTP) gây chậm hệ thống bán hàng mỗi khi nhân viên mở báo cáo.
- Cần một hạ tầng phân tích chạy nhanh trên một máy chủ đơn (single-node VPS hoặc máy nội bộ) với chi phí vận hành gần như bằng 0.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `aia-data-warehouse-duckdb-dbt-lite` để thực hiện: Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Kiến trúc Medallion 3 tầng (Bronze: Raw bất biến -> Silver: Làm sạch & Chuẩn hóa -> Gold: Bảng Fact/Dim & KPI sẵn sàng cho BI).
- Chuẩn lưu trữ cột nén Parquet kết hợp công cụ xử lý Vectorized OLAP (DuckDB / Polars) cho tốc độ truy vấn phân tích nhanh hơn hàng chục lần so với CSV/SQL truyền thống.
- Nguyên tắc Data Testing (dbt-style tests): kiểm tra `unique`, `not_null`, `accepted_values` và `relationships` tự động sau mỗi lần build tầng Silver/Gold.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách nguồn dữ liệu & Tần suất đồng bộ** | Database (Postgres/MySQL), file CSV/Excel, API sàn TMĐT/Ads; nhu cầu cập nhật theo ngày hay mỗi giờ. |
| **Khối lượng dữ liệu ước tính** | Tổng dung lượng hiện tại và tốc độ tăng trưởng số dòng mỗi tháng. |
| **Công cụ BI & Người dùng cuối** | Metabase, Power BI, Apache Superset hoặc Jupyter/Python. |
| **Hạ tầng chạy pipeline** | VPS Linux, Docker container hoặc máy trạm nội bộ. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Danh sách nguồn dữ liệu & Tần suất đồng bộ": "<Database (Postgres/MySQL), file CSV/Excel, API s>",
  "Khối lượng dữ liệu ước tính": "<Tổng dung lượng hiện tại và tốc độ tăng trưởng s>",
  "Công cụ BI & Người dùng cuối": "<Metabase, Power BI, Apache Superset hoặc Jupyter>",
  "Hạ tầng chạy pipeline": "<VPS Linux, Docker container hoặc máy trạm nội bộ>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Thiết lập tầng Bronze (Raw Parquet) tách biệt khỏi hệ thống vận hành
  - Trích xuất dữ liệu từ nguồn (Extract & Load) lưu thẳng xuống định dạng Parquet phân vùng theo ngày (`year=YYYY/month=MM`) để không đụng vào DB chính.
  - Giữ nguyên trạng thái thô ở tầng Bronze nhằm đảm bảo khả năng chạy lại (replay) bất cứ lúc nào nếu logic tính KPI thay đổi.

### Bước 2: Xây dựng tầng Silver (Làm sạch, Khử trùng & Ép kiểu)
  - Dùng DuckDB SQL hoặc Polars để làm sạch dữ liệu từ Bronze: ép kiểu ngày giờ chuẩn UTC+7, chuẩn hóa SĐT/SKU, khử trùng lặp bản ghi theo khóa chính mới nhất (`ROW_NUMBER() OVER (PARTITION BY id ORDER BY updated_at DESC)`).
  - Tạo các bảng trung gian sạch sẽ, đặt tên cột thống nhất theo quy ước `snake_case`.

### Bước 3: Mô hình hóa tầng Gold (Star Schema: Fact & Dimension)
  - Thiết kế các bảng Fact (ví dụ `fct_orders`, `fct_ad_spend`) và bảng Dimension (`dim_customers`, `dim_products`, `dim_date`) phục vụ truy vấn đa chiều.
  - Tạo các bảng tổng hợp sẵn (Data Marts như `mart_daily_kpi`, `mart_customer_rfm`) để công cụ BI (Metabase/Power BI) đọc trực tiếp dưới 1 giây.

### Bước 4: Cài đặt kiểm thử chất lượng dữ liệu tự động (Data Tests)
  - Sau mỗi lượt build Silver/Gold, chạy các câu kiểm tra tự động: khóa chính không được trùng hoặc null, doanh thu không âm bất thường, khóa ngoại khớp bảng Dimension.
  - Nếu test quan trọng bị lỗi, chặn việc ghi đè bảng Gold cũ (hoặc gửi cảnh báo ngay) để Dashboard không bao giờ hiển thị số liệu hỏng.

### Bước 5: Lập lịch chạy tự động, sao lưu và kết nối BI
  - Đóng gói pipeline vào script/cron hoặc orchestrator nhẹ, chạy định kỳ (ví dụ mỗi 1 giờ hoặc 06:00 sáng) kèm ghi log thời gian chạy và số dòng.
  - Kết nối Metabase/Superset/Power BI vào tầng Gold (hoặc file DuckDB read-only) và kiểm tra tốc độ tải Dashboard.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Quy tắc Tách biệt OLTP vs OLAP: Mọi truy vấn phân tích/BI chỉ được phép đọc từ Warehouse (DuckDB/Gold Parquet), tuyệt đối không chọc trực tiếp vào DB giao dịch chính.
- Nguyên tắc Atomic Swap / Blue-Green Build: Build xong bảng Gold tạm và chạy qua toàn bộ Data Tests mới thay thế bảng Gold chính thức.
- Giới hạn Single-node DuckDB: Với dữ liệu dưới 100GB (hàng trăm triệu dòng), DuckDB/Polars trên 1 VPS 8-16GB RAM xử lý mượt mà không cần cụm phân tán.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Lưu toàn bộ dữ liệu lịch sử dạng CSV khổng lồ khiến mỗi lần chạy phân tích phải đọc lại toàn bộ text rất chậm và tốn dung lượng.
- [!] Không có bước kiểm thử dữ liệu (Data Tests) khiến một lỗi trùng khóa ở bảng Dimension làm doanh thu trên toàn bộ Dashboard bị nhân đôi âm thầm.
- [!] Cho công cụ BI truy vấn thẳng vào tầng Bronze thô với hàng chục phép JOIN phức tạp thay vì chuẩn bị sẵn bảng Gold.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ kiến trúc Medallion 3 tầng (Bronze - Silver - Gold) trên Parquet + DuckDB/Polars.
- [ ] Bộ script/SQL xây dựng các bảng `fct_*`, `dim_*` và `mart_*` chuẩn Star Schema.
- [ ] Bộ Data Quality Tests kiểm tra `unique`, `not_null` và đối soát tổng tiền trước khi publish Gold.
- [ ] Pipeline chạy tự động theo lịch kèm kết nối hoàn chỉnh tới công cụ BI.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/aia-data-warehouse-duckdb-dbt-lite.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\aia-data-warehouse-duckdb-dbt-lite` (Windows) hoặc `~/.gemini/config/plugins/aia-data-warehouse-duckdb-dbt-lite` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/aia-data-warehouse-duckdb-dbt-lite/` vào `.agents/skills/aia-data-warehouse-duckdb-dbt-lite` hoặc `.claude/skills/aia-data-warehouse-duckdb-dbt-lite`.

### Cấu trúc tệp trong Repository
```text
aia-data-warehouse-duckdb-dbt-lite/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/aia-data-warehouse-duckdb-dbt-lite/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
