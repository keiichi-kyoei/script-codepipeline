#!/bin/bash
# ============================================================
# execute_rollback.sh - 全体切り戻し実行
# ============================================================
# 切り戻し手順書 4.2.3 に対応
# 使い方: bash ~/scripts/rollback/execute_rollback.sh
# 前提: source rollback_setup.sh が実行済みであること
#       backup_current_state.sh が実行済みであること
# ============================================================

# 環境変数チェック
if [ -z "${ROLLBACK_DIR}" ] || [ -z "${TARGET_ENV}" ] || [ -z "${WORK_DIR}" ] || [ -z "${ROLLBACK_DATE}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

LOG_FILE="${ROLLBACK_DIR}/logs/rollback_${ROLLBACK_DATE}.log"
RESULT_FILE="${ROLLBACK_DIR}/logs/rollback_result_${ROLLBACK_DATE}.csv"

echo "pipeline_name,status,timestamp" > ${RESULT_FILE}
echo "=== 切り戻し開始: $(date) ===" | tee -a ${LOG_FILE}

SUCCESS_COUNT=0
FAIL_COUNT=0
SKIP_COUNT=0

for BACKUP_FILE in ${WORK_DIR}/backup/*.json; do
    PIPELINE_NAME=$(basename ${BACKUP_FILE} .json)
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

    # 対象環境のパイプラインのみ処理
    if ! grep -q "^${PIPELINE_NAME}$" ${WORK_DIR}/pipeline_list_${TARGET_ENV}.txt; then
        ((SKIP_COUNT++))
        continue
    fi

    echo "切り戻し中: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    # metadataを削除してからupdate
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

    # 一時ファイル削除
    rm -f /tmp/rollback_${PIPELINE_NAME}.json

    # API制限回避
    sleep 1
done

echo "" | tee -a ${LOG_FILE}
echo "=== 切り戻し完了: $(date) ===" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "=== 切り戻し結果サマリ ===" | tee -a ${LOG_FILE}
echo "成功: ${SUCCESS_COUNT}件" | tee -a ${LOG_FILE}
echo "失敗: ${FAIL_COUNT}件" | tee -a ${LOG_FILE}
echo "スキップ: ${SKIP_COUNT}件（対象環境外）" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "結果ファイル: ${RESULT_FILE}" | tee -a ${LOG_FILE}

if [ ${FAIL_COUNT} -gt 0 ]; then
    echo ""
    echo "警告: 一部のパイプラインの切り戻しに失敗しました。"
    echo "失敗一覧:"
    grep FAILED ${RESULT_FILE}
    echo ""
    echo "ログを確認してください: ${LOG_FILE}"
fi
