#!/bin/bash
# ============================================================
# verify_settings.sh - 一括変更用：設定変更の確認
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
VERIFY_DIR="${PHASE_DIR}/verify"
PIPELINE_LIST="${PHASE_DIR}/pipeline_list_bulk.txt"
LOG_FILE="${PHASE_DIR}/logs/verify_settings_${WORK_DATE}.log"

echo "=== 一括変更用 設定確認開始: $(date) ===" | tee -a ${LOG_FILE}

while read PIPELINE_NAME; do
    echo "確認中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    aws codepipeline get-pipeline --name "${PIPELINE_NAME}" \
        > "${VERIFY_DIR}/${PIPELINE_NAME}_current.json" 2>> ${LOG_FILE}

    CURRENT_CONN=$(jq -r '.pipeline.stages[0].actions[0].configuration.ConnectionArn' \
        "${VERIFY_DIR}/${PIPELINE_NAME}_current.json")

    if [ "${CURRENT_CONN}" = "${NEW_CONNECTION_ARN}" ]; then
        echo "  ConnectionArn: OK" | tee -a ${LOG_FILE}
    else
        echo "  ConnectionArn: NG (期待値と不一致)" | tee -a ${LOG_FILE}
    fi

    CURRENT_REPO=$(jq -r '.pipeline.stages[0].actions[0].configuration.FullRepositoryId' \
        "${VERIFY_DIR}/${PIPELINE_NAME}_current.json")

    if [[ "${CURRENT_REPO}" == "${NEW_ORG_NAME}/"* ]]; then
        echo "  FullRepositoryId: OK (${CURRENT_REPO})" | tee -a ${LOG_FILE}
    else
        echo "  FullRepositoryId: NG (${CURRENT_REPO})" | tee -a ${LOG_FILE}
    fi
done < ${PIPELINE_LIST}

echo "=== 一括変更用 設定確認完了: $(date) ===" | tee -a ${LOG_FILE}
