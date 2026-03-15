#!/bin/bash
# ============================================================
# verify_changes.sh - 一括変更用：変更内容の事前確認（差分チェック）
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
BACKUP_DIR="${PHASE_DIR}/backup"
UPDATED_DIR="${PHASE_DIR}/updated"

echo "=== 一括変更用 変更内容確認 ==="

for UPDATED_FILE in ${UPDATED_DIR}/*.json; do
    PIPELINE_NAME=$(basename ${UPDATED_FILE} .json)
    BACKUP_FILE="${BACKUP_DIR}/${PIPELINE_NAME}.json"

    echo "--- ${PIPELINE_NAME} ---"

    OLD_CONN=$(jq -r '.pipeline.stages[0].actions[0].configuration.ConnectionArn' ${BACKUP_FILE})
    NEW_CONN=$(jq -r '.pipeline.stages[0].actions[0].configuration.ConnectionArn' ${UPDATED_FILE})
    echo "ConnectionArn: ${OLD_CONN} -> ${NEW_CONN}"

    OLD_REPO=$(jq -r '.pipeline.stages[0].actions[0].configuration.FullRepositoryId' ${BACKUP_FILE})
    NEW_REPO=$(jq -r '.pipeline.stages[0].actions[0].configuration.FullRepositoryId' ${UPDATED_FILE})
    echo "FullRepositoryId: ${OLD_REPO} -> ${NEW_REPO}"
    echo ""
done | tee ${PHASE_DIR}/logs/diff_check_${WORK_DATE}.log
