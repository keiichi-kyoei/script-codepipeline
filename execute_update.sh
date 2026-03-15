#!/bin/bash
# ============================================================
# execute_update.sh - 一括変更用：パイプライン更新実行
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
UPDATED_DIR="${PHASE_DIR}/updated"
LOG_FILE="${PHASE_DIR}/logs/execute_${WORK_DATE}.log"
RESULT_FILE="${PHASE_DIR}/logs/result_${WORK_DATE}.csv"

echo "pipeline_name,status,timestamp" > ${RESULT_FILE}
echo "=== 一括変更用 パイプライン更新開始: $(date) ===" | tee -a ${LOG_FILE}

for UPDATED_FILE in ${UPDATED_DIR}/*.json; do
    PIPELINE_NAME=$(basename ${UPDATED_FILE} .json)
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

    echo "更新中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    aws codepipeline update-pipeline \
        --cli-input-json file://${UPDATED_FILE} \
        >> ${LOG_FILE} 2>&1

    if [ $? -eq 0 ]; then
        echo "  成功: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        echo "${PIPELINE_NAME},SUCCESS,${TIMESTAMP}" >> ${RESULT_FILE}
    else
        echo "  失敗: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        echo "${PIPELINE_NAME},FAILED,${TIMESTAMP}" >> ${RESULT_FILE}
    fi

    sleep 1
done

echo "=== 一括変更用 パイプライン更新完了: $(date) ===" | tee -a ${LOG_FILE}

echo ""
echo "=== 結果サマリ ==="
echo "成功: $(grep -c SUCCESS ${RESULT_FILE})件"
echo "失敗: $(grep -c FAILED ${RESULT_FILE})件"
