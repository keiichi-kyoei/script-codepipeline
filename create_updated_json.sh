#!/bin/bash
# ============================================================
# create_updated_json.sh - 一括変更用：変更用JSONファイルの作成
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
BACKUP_DIR="${PHASE_DIR}/backup"
UPDATED_DIR="${PHASE_DIR}/updated"
LOG_FILE="${PHASE_DIR}/logs/update_${WORK_DATE}.log"

echo "=== 一括変更用 変更用JSON作成開始: $(date) ===" | tee -a ${LOG_FILE}

for BACKUP_FILE in ${BACKUP_DIR}/*.json; do
    PIPELINE_NAME=$(basename ${BACKUP_FILE} .json)
    OUTPUT_FILE="${UPDATED_DIR}/${PIPELINE_NAME}.json"

    echo "処理中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    jq --arg new_conn "${NEW_CONNECTION_ARN}" \
       --arg new_org "${NEW_ORG_NAME}" \
       --arg old_account "${OLD_ACCOUNT_NAME}" \
       'del(.metadata) |
        .pipeline.stages[0].actions[0].configuration.ConnectionArn = $new_conn |
        .pipeline.stages[0].actions[0].configuration.FullRepositoryId =
            (.pipeline.stages[0].actions[0].configuration.FullRepositoryId |
             sub($old_account; $new_org))' \
       "${BACKUP_FILE}" > "${OUTPUT_FILE}"

    if [ $? -eq 0 ]; then
        echo "  成功: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
    else
        echo "  失敗: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
    fi
done

echo "=== 一括変更用 変更用JSON作成完了: $(date) ===" | tee -a ${LOG_FILE}
