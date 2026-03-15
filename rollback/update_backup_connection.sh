#!/bin/bash
# ============================================================
# update_backup_connection.sh - 旧Connection無効時のバックアップ修正
# ============================================================
# 切り戻し手順書 6.3 に対応
# 旧CodeStar Connectionが削除/無効化されている場合に、
# バックアップファイルのConnection ARNを復旧用ARNに差し替える
# 使い方: bash ~/scripts/rollback/update_backup_connection.sh
# 前提: source rollback_setup.sh が実行済みであること
#       復旧用Connectionが作成・承認済みであること
# ============================================================

# 環境変数チェック
if [ -z "${WORK_DIR}" ] || [ -z "${TARGET_ENV}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

# --------------------------------------------------
# ★ 復旧用Connection ARNを指定してください
# --------------------------------------------------
NEW_RECOVERY_CONNECTION_ARN="arn:aws:codestar-connections:ap-northeast-1:123456789012:connection/復旧用ID"

echo "=== バックアップファイルのConnection ARN修正開始 ==="
echo "復旧用Connection ARN: ${NEW_RECOVERY_CONNECTION_ARN}"
echo ""

# 確認プロンプト
read -p "バックアップファイルを修正します。よろしいですか？ (yes/no): " CONFIRM
if [ "${CONFIRM}" != "yes" ]; then
    echo "中断しました。"
    exit 0
fi

echo ""

SUCCESS_COUNT=0
FAIL_COUNT=0

while read PIPELINE_NAME; do
    BACKUP_FILE="${WORK_DIR}/backup/${PIPELINE_NAME}.json"

    if [ ! -f "${BACKUP_FILE}" ]; then
        echo "スキップ（ファイルなし）: ${PIPELINE_NAME}"
        continue
    fi

    # Connection ARNを新しいものに置換
    jq --arg new_conn "${NEW_RECOVERY_CONNECTION_ARN}" \
       '.pipeline.stages[0].actions[0].configuration.ConnectionArn = $new_conn' \
       "${BACKUP_FILE}" > "${BACKUP_FILE}.modified"

    if [ $? -eq 0 ]; then
        mv "${BACKUP_FILE}.modified" "${BACKUP_FILE}"
        echo "修正完了: ${PIPELINE_NAME}"
        ((SUCCESS_COUNT++))
    else
        echo "修正失敗: ${PIPELINE_NAME}"
        rm -f "${BACKUP_FILE}.modified"
        ((FAIL_COUNT++))
    fi
done < ${WORK_DIR}/pipeline_list_${TARGET_ENV}.txt

echo ""
echo "=== 修正結果サマリ ==="
echo "成功: ${SUCCESS_COUNT}件"
echo "失敗: ${FAIL_COUNT}件"
echo ""

if [ ${FAIL_COUNT} -eq 0 ]; then
    echo "全ファイルの修正が完了しました。"
    echo "この後、execute_rollback.sh または execute_partial_rollback.sh を実行して切り戻しを行ってください。"
else
    echo "警告: 一部のファイル修正に失敗しました。手動で確認してください。"
fi
