#!/bin/bash
# ============================================================
# get_pipeline_list.sh - 一括変更用：対象パイプライン一覧の取得
# ============================================================
# 全パイプラインから事前検証済みの除外対象3本を除いた一覧を取得
# 前提: setup_prod.sh を source で実行済みであること
# ============================================================

echo "=== 一括変更用パイプライン一覧取得開始 ==="

PHASE_DIR="${WORK_DIR}/bulk"

# --------------------------------------------------
# 1. 全パイプライン一覧取得
# --------------------------------------------------
aws codepipeline list-pipelines --query 'pipelines[*].name' --output text | tr '\t' '\n' > ${PHASE_DIR}/pipeline_list_all.txt

echo "全パイプライン数: $(wc -l < ${PHASE_DIR}/pipeline_list_all.txt)"

# --------------------------------------------------
# 2. 除外対象（事前検証済みの3本）を除いてフィルタ
# --------------------------------------------------
EXCLUDE_PIPELINES=(
    "prod-s3-event-service-a-website-pipeline"
    "prod-s3-event-service-b-website-pipeline"
    "prod-s3-event-service-c-website-pipeline"
)

EXCLUDE_PATTERN=$(printf "|%s" "${EXCLUDE_PIPELINES[@]}")
EXCLUDE_PATTERN="${EXCLUDE_PATTERN:1}"

grep -vE "^(${EXCLUDE_PATTERN})$" ${PHASE_DIR}/pipeline_list_all.txt > ${PHASE_DIR}/pipeline_list_bulk.txt

echo ""
echo "=== 除外パイプライン（事前検証済み） ==="
for p in "${EXCLUDE_PIPELINES[@]}"; do
    echo "  - ${p}"
done

# --------------------------------------------------
# 3. 件数確認
# --------------------------------------------------
echo ""
echo "一括変更対象パイプライン数: $(wc -l < ${PHASE_DIR}/pipeline_list_bulk.txt)"
echo ""
echo "=== パイプライン一覧 ==="
cat ${PHASE_DIR}/pipeline_list_bulk.txt
echo ""
echo "=== 一括変更用パイプライン一覧取得完了 ==="
