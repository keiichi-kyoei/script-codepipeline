#!/bin/bash
# ============================================================
# backup_current_state.sh - 切り戻し前の現在設定をバックアップ
# ============================================================
# 切り戻し手順書 4.2.2 に対応
# 使い方: bash ~/scripts/rollback/backup_current_state.sh
# 前提: source rollback_setup.sh が実行済みであること
# ============================================================

# 環境変数チェック
if [ -z "${ROLLBACK_DIR}" ] || [ -z "${TARGET_ENV}" ] || [ -z "${WORK_DIR}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

LOG_FILE="${ROLLBACK_DIR}/logs/backup_current_${ROLLBACK_DATE}.log"

echo "=== 現在の設定バックアップ開始: $(date) ===" | tee -a ${LOG_FILE}

SUCCESS_COUNT=0
FAIL_COUNT=0

while read PIPELINE_NAME; do
    echo "取得中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    aws codepipeline get-pipeline --name "${PIPELINE_NAME}" \
        > "${ROLLBACK_DIR}/current/${PIPELINE_NAME}.json" 2>> ${LOG_FILE}

    if [ $? -eq 0 ]; then
        echo "  成功: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        ((SUCCESS_COUNT++))
    else
        echo "  失敗: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        ((FAIL_COUNT++))
    fi

    # API制限回避
    sleep 1
done < ${WORK_DIR}/pipeline_list_${TARGET_ENV}.txt

echo "" | tee -a ${LOG_FILE}
echo "=== 現在の設定バックアップ完了: $(date) ===" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "=== 結果サマリ ===" | tee -a ${LOG_FILE}
echo "成功: ${SUCCESS_COUNT}件" | tee -a ${LOG_FILE}
echo "失敗: ${FAIL_COUNT}件" | tee -a ${LOG_FILE}
echo "保存先: ${ROLLBACK_DIR}/current/" | tee -a ${LOG_FILE}

if [ ${FAIL_COUNT} -gt 0 ]; then
    echo ""
    echo "警告: 一部のパイプラインのバックアップに失敗しました。"
    echo "ログを確認してください: ${LOG_FILE}"
    exit 1
fi
