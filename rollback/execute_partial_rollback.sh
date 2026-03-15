#!/bin/bash
# ============================================================
# execute_partial_rollback.sh - 部分切り戻し実行（特定パイプラインのみ）
# ============================================================
# 切り戻し手順書 4.3 に対応
# 使い方: bash ~/scripts/rollback/execute_partial_rollback.sh
# 前提: source rollback_setup.sh が実行済みであること
# ============================================================

# 環境変数チェック
if [ -z "${ROLLBACK_DIR}" ] || [ -z "${WORK_DIR}" ] || [ -z "${ROLLBACK_DATE}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

# --------------------------------------------------
# ★ 切り戻し対象のパイプライン名を指定してください
# --------------------------------------------------
TARGET_PIPELINES=(
    "pipeline-stg-frontend-1"
    "pipeline-stg-backend-lambda-1"
    # ★ 必要に応じて追加
)

LOG_FILE="${ROLLBACK_DIR}/logs/partial_rollback_${ROLLBACK_DATE}.log"
RESULT_FILE="${ROLLBACK_DIR}/logs/partial_rollback_result_${ROLLBACK_DATE}.csv"

echo "pipeline_name,status,timestamp" > ${RESULT_FILE}
echo "=== 部分切り戻し開始: $(date) ===" | tee -a ${LOG_FILE}
echo "対象パイプライン数: ${#TARGET_PIPELINES[@]}" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}

SUCCESS_COUNT=0
FAIL_COUNT=0
SKIP_COUNT=0

for PIPELINE_NAME in "${TARGET_PIPELINES[@]}"; do
    BACKUP_FILE="${WORK_DIR}/backup/${PIPELINE_NAME}.json"
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

    if [ ! -f "${BACKUP_FILE}" ]; then
        echo "バックアップなし（スキップ）: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        echo "${PIPELINE_NAME},SKIPPED_NO_BACKUP,${TIMESTAMP}" >> ${RESULT_FILE}
        ((SKIP_COUNT++))
        continue
    fi

    echo "切り戻し中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    # metadataを削除
    jq 'del(.metadata)' "${BACKUP_FILE}" > /tmp/rollback_${PIPELINE_NAME}.json

    aws codepipeline update-pipeline \
        --cli-input-json file:///tmp/rollback_${PIPELINE_NAME}.json \
        >> ${LOG_FILE} 2>&1

    if [ $? -eq 0 ]; then
        echo "  成功: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        echo "${PIPELINE_NAME},SUCCESS,${TIMESTAMP}" >> ${RESULT_FILE}
        ((SUCCESS_COUNT++))
    else
        echo "  失敗: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        echo "${PIPELINE_NAME},FAILED,${TIMESTAMP}" >> ${RESULT_FILE}
        ((FAIL_COUNT++))
    fi

    rm -f /tmp/rollback_${PIPELINE_NAME}.json

    # API制限回避
    sleep 1
done

echo "" | tee -a ${LOG_FILE}
echo "=== 部分切り戻し完了: $(date) ===" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "=== 部分切り戻し結果サマリ ===" | tee -a ${LOG_FILE}
echo "成功:         ${SUCCESS_COUNT}件" | tee -a ${LOG_FILE}
echo "失敗:         ${FAIL_COUNT}件" | tee -a ${LOG_FILE}
echo "スキップ:     ${SKIP_COUNT}件（バックアップなし）" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "結果ファイル: ${RESULT_FILE}" | tee -a ${LOG_FILE}

if [ ${FAIL_COUNT} -gt 0 ]; then
    echo ""
    echo "警告: 一部のパイプラインの切り戻しに失敗しました。"
    echo "失敗一覧:"
    grep FAILED ${RESULT_FILE}
fi
