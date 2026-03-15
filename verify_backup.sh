#!/bin/bash
# ============================================================
# verify_backup.sh - 一括変更用：バックアップ検証
# ============================================================

PHASE_DIR="${WORK_DIR}/bulk"
BACKUP_DIR="${PHASE_DIR}/backup"
PIPELINE_LIST="${PHASE_DIR}/pipeline_list_bulk.txt"

BACKUP_COUNT=$(ls -1 ${BACKUP_DIR}/*.json | wc -l)
TARGET_COUNT=$(wc -l < ${PIPELINE_LIST})

if [ "${BACKUP_COUNT}" -eq "${TARGET_COUNT}" ]; then
    echo "OK: バックアップ件数一致 (${BACKUP_COUNT}件)"
else
    echo "NG: バックアップ件数不一致 (バックアップ: ${BACKUP_COUNT}, 対象: ${TARGET_COUNT})"
    echo "作業を中断し、原因を調査してください"
    exit 1
fi
