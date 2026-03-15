#!/bin/bash
# ============================================================
# verify_rollback.sh - 切り戻し結果の確認
# ============================================================
# 切り戻し手順書 4.2.4 に対応
# 使い方: bash ~/scripts/rollback/verify_rollback.sh
# 前提: source rollback_setup.sh が実行済みであること
#       execute_rollback.sh が実行済みであること
# ============================================================

# 環境変数チェック
if [ -z "${ROLLBACK_DIR}" ] || [ -z "${TARGET_ENV}" ] || [ -z "${WORK_DIR}" ] || [ -z "${ROLLBACK_DATE}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

LOG_FILE="${ROLLBACK_DIR}/logs/verify_rollback_${ROLLBACK_DATE}.log"

echo "=== 切り戻し確認開始: $(date) ===" | tee -a ${LOG_FILE}

VERIFY_OK=0
VERIFY_NG=0

while read PIPELINE_NAME; do
    # 現在の設定を取得
    CURRENT_CONN=$(aws codepipeline get-pipeline --name "${PIPELINE_NAME}" \
        --query 'pipeline.stages[0].actions[0].configuration.ConnectionArn' \
        --output text 2>/dev/null)

    CURRENT_REPO=$(aws codepipeline get-pipeline --name "${PIPELINE_NAME}" \
        --query 'pipeline.stages[0].actions[0].configuration.FullRepositoryId' \
        --output text 2>/dev/null)

    # バックアップの設定を取得
    BACKUP_CONN=$(jq -r '.pipeline.stages[0].actions[0].configuration.ConnectionArn' \
        "${WORK_DIR}/backup/${PIPELINE_NAME}.json" 2>/dev/null)

    BACKUP_REPO=$(jq -r '.pipeline.stages[0].actions[0].configuration.FullRepositoryId' \
        "${WORK_DIR}/backup/${PIPELINE_NAME}.json" 2>/dev/null)

    # ConnectionArn の比較
    CONN_OK=true
    REPO_OK=true

    if [ "${CURRENT_CONN}" != "${BACKUP_CONN}" ]; then
        CONN_OK=false
    fi

    if [ "${CURRENT_REPO}" != "${BACKUP_REPO}" ]; then
        REPO_OK=false
    fi

    if [ "${CONN_OK}" = true ] && [ "${REPO_OK}" = true ]; then
        echo "OK: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        ((VERIFY_OK++))
    else
        echo "NG: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}
        if [ "${CONN_OK}" = false ]; then
            echo "  ConnectionArn:" | tee -a ${LOG_FILE}
            echo "    現在: ${CURRENT_CONN}" | tee -a ${LOG_FILE}
            echo "    期待: ${BACKUP_CONN}" | tee -a ${LOG_FILE}
        fi
        if [ "${REPO_OK}" = false ]; then
            echo "  FullRepositoryId:" | tee -a ${LOG_FILE}
            echo "    現在: ${CURRENT_REPO}" | tee -a ${LOG_FILE}
            echo "    期待: ${BACKUP_REPO}" | tee -a ${LOG_FILE}
        fi
        ((VERIFY_NG++))
    fi

    # API制限回避
    sleep 1
done < ${WORK_DIR}/pipeline_list_${TARGET_ENV}.txt

echo "" | tee -a ${LOG_FILE}
echo "=== 確認結果 ===" | tee -a ${LOG_FILE}
echo "正常: ${VERIFY_OK}件" | tee -a ${LOG_FILE}
echo "異常: ${VERIFY_NG}件" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}

if [ ${VERIFY_NG} -gt 0 ]; then
    echo "警告: 一部のパイプラインで切り戻しが正しく反映されていません。"
    echo "ログを確認してください: ${LOG_FILE}"
    exit 1
else
    echo "全パイプラインの切り戻しが正常に完了しました。"
fi
