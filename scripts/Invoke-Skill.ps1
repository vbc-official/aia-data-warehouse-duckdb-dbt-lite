<#
.SYNOPSIS
PowerShell runner for standalone skill repository aia-data-warehouse-duckdb-dbt-lite.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aia-data-warehouse-duckdb-dbt-lite'
)

$ErrorActionPreference = 'Stop'
$SkillId = '475'
$SkillSlug = 'aia-data-warehouse-duckdb-dbt-lite'
$RepoUrl = 'https://github.com/vbc-official/aia-data-warehouse-duckdb-dbt-lite.git'

$RequiredInputs = @(
    @{ Field = 'Danh sách nguồn dữ liệu & Tần suất đồng bộ'; Detail = 'Database (Postgres/MySQL), file CSV/Excel, API sàn TMĐT/Ads; nhu cầu cập nhật theo ngày hay mỗi giờ.' },
    @{ Field = 'Khối lượng dữ liệu ước tính'; Detail = 'Tổng dung lượng hiện tại và tốc độ tăng trưởng số dòng mỗi tháng.' },
    @{ Field = 'Công cụ BI & Người dùng cuối'; Detail = 'Metabase, Power BI, Apache Superset hoặc Jupyter/Python.' },
    @{ Field = 'Hạ tầng chạy pipeline'; Detail = 'VPS Linux, Docker container hoặc máy trạm nội bộ.' }
)
$Checklist = @(
    'Sơ đồ kiến trúc Medallion 3 tầng (Bronze - Silver - Gold) trên Parquet + DuckDB/Polars.',
    'Bộ script/SQL xây dựng các bảng `fct_*`, `dim_*` và `mart_*` chuẩn Star Schema.',
    'Bộ Data Quality Tests kiểm tra `unique`, `not_null` và đối soát tổng tiền trước khi publish Gold.',
    'Pipeline chạy tự động theo lịch kèm kết nối hoàn chỉnh tới công cụ BI.'
)

$WorkflowSteps = @(
    @{ Step = 'Thiết lập tầng Bronze (Raw Parquet) tách biệt khỏi hệ thống vận hành'; Actions = @('Trích xuất dữ liệu từ nguồn (Extract & Load) lưu thẳng xuống định dạng Parquet phân vùng theo ngày (`year=YYYY/month=MM`) để không đụng vào DB chính.', 'Giữ nguyên trạng thái thô ở tầng Bronze nhằm đảm bảo khả năng chạy lại (replay) bất cứ lúc nào nếu logic tính KPI thay đổi.') },
    @{ Step = 'Xây dựng tầng Silver (Làm sạch, Khử trùng & Ép kiểu)'; Actions = @('Dùng DuckDB SQL hoặc Polars để làm sạch dữ liệu từ Bronze: ép kiểu ngày giờ chuẩn UTC+7, chuẩn hóa SĐT/SKU, khử trùng lặp bản ghi theo khóa chính mới nhất (`ROW_NUMBER() OVER (PARTITION BY id ORDER BY updated_at DESC)`).', 'Tạo các bảng trung gian sạch sẽ, đặt tên cột thống nhất theo quy ước `snake_case`.') },
    @{ Step = 'Mô hình hóa tầng Gold (Star Schema: Fact & Dimension)'; Actions = @('Thiết kế các bảng Fact (ví dụ `fct_orders`, `fct_ad_spend`) và bảng Dimension (`dim_customers`, `dim_products`, `dim_date`) phục vụ truy vấn đa chiều.', 'Tạo các bảng tổng hợp sẵn (Data Marts như `mart_daily_kpi`, `mart_customer_rfm`) để công cụ BI (Metabase/Power BI) đọc trực tiếp dưới 1 giây.') },
    @{ Step = 'Cài đặt kiểm thử chất lượng dữ liệu tự động (Data Tests)'; Actions = @('Sau mỗi lượt build Silver/Gold, chạy các câu kiểm tra tự động: khóa chính không được trùng hoặc null, doanh thu không âm bất thường, khóa ngoại khớp bảng Dimension.', 'Nếu test quan trọng bị lỗi, chặn việc ghi đè bảng Gold cũ (hoặc gửi cảnh báo ngay) để Dashboard không bao giờ hiển thị số liệu hỏng.') },
    @{ Step = 'Lập lịch chạy tự động, sao lưu và kết nối BI'; Actions = @('Đóng gói pipeline vào script/cron hoặc orchestrator nhẹ, chạy định kỳ (ví dụ mỗi 1 giờ hoặc 06:00 sáng) kèm ghi log thời gian chạy và số dòng.', 'Kết nối Metabase/Superset/Power BI vào tầng Gold (hoặc file DuckDB read-only) và kiểm tra tốc độ tải Dashboard.') }
)
$Rules = @(
    'Quy tắc Tách biệt OLTP vs OLAP: Mọi truy vấn phân tích/BI chỉ được phép đọc từ Warehouse (DuckDB/Gold Parquet), tuyệt đối không chọc trực tiếp vào DB giao dịch chính.',
    'Nguyên tắc Atomic Swap / Blue-Green Build: Build xong bảng Gold tạm và chạy qua toàn bộ Data Tests mới thay thế bảng Gold chính thức.',
    'Giới hạn Single-node DuckDB: Với dữ liệu dưới 100GB (hàng trăm triệu dòng), DuckDB/Polars trên 1 VPS 8-16GB RAM xử lý mượt mà không cần cụm phân tán.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Xây dựng kho phân tích dữ liệu gọn nhẹ cho SME bằng DuckDB / Polars'
            Category = 'AI Agent, Tự động hóa & BI Dữ liệu'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
