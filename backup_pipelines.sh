#!/bin/bash
# ============================================================
# backup_pipelines.sh - 一括変更用：パイプライン設定のバックアップ
# ============================================================
# 前提: setup_prod.sh を source で実行済み、get_pipeline_list.sh 実行済み
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
BACKUP_DIR="${PHASE_DIR}/backup"
PIPELINE_LIST="${PHASE_DIR}/pipeline_list_bulk.txt"
LOG_FILE="${PHASE_DIR}/logs/backup_${WORK_DATE}.log"

echo "=== 一括変更用バックアップ開始: $(date) ===" | tee -a ${LOG_FILE}

while read PIPELINE_NAME; do
    echo "バックアップ中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    aws codepipeline get-pipeline --name "${PIPELINE_NAME}" \
        > "${BACKUP_DIR}/${PIPELINE_NAME}.json" 2>> ${LOG_FILE}

    if [ $? -eq 0 ]; then
        echo "  成功: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
    else
        echo "  失敗: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
    fi
done < ${PIPELINE_LIST}

echo "=== 一括変更用バックアップ完了: $(date) ===" | tee -a ${LOG_FILE}
echo "バックアップファイル数: $(ls -1 ${BACKUP_DIR}/*.json 2>/dev/null | wc -l)"
