#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="475"
SKILL_SLUG="aia-data-warehouse-duckdb-dbt-lite"
REPO_URL="https://github.com/vbc-official/aia-data-warehouse-duckdb-dbt-lite.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Danh sách nguồn dữ liệu & Tần suất đồng bộ" "Database (Postgres/MySQL), file CSV/Excel, API sàn TMĐT/Ads; nhu cầu cập nhật theo ngày hay mỗi giờ."
  printf '  - %s: %s\n' "Khối lượng dữ liệu ước tính" "Tổng dung lượng hiện tại và tốc độ tăng trưởng số dòng mỗi tháng."
  printf '  - %s: %s\n' "Công cụ BI & Người dùng cuối" "Metabase, Power BI, Apache Superset hoặc Jupyter/Python."
  printf '  - %s: %s\n' "Hạ tầng chạy pipeline" "VPS Linux, Docker container hoặc máy trạm nội bộ."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Sơ đồ kiến trúc Medallion 3 tầng (Bronze - Silver - Gold) trên Parquet + DuckDB/Polars."
  printf '%s\n' "2. [ ] Bộ script/SQL xây dựng các bảng `fct_*`, `dim_*` và `mart_*` chuẩn Star Schema."
  printf '%s\n' "3. [ ] Bộ Data Quality Tests kiểm tra `unique`, `not_null` và đối soát tổng tiền trước khi publish Gold."
  printf '%s\n' "4. [ ] Pipeline chạy tự động theo lịch kèm kết nối hoàn chỉnh tới công cụ BI."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
