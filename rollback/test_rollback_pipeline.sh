#!/bin/bash
# ============================================================
# test_rollback_pipeline.sh - 切り戻し後のパイプライン動作確認
# ============================================================
# 切り戻し手順書 4.4.1 に対応
# 使い方: bash ~/scripts/rollback/test_rollback_pipeline.sh
# 前提: source rollback_setup.sh が実行済みであること
#       切り戻し（全体 or 部分）が実行済みであること
# ============================================================

# 環境変数チェック
if [ -z "${ROLLBACK_DIR}" ] || [ -z "${ROLLBACK_DATE}" ]; then
    echo "エラー: 環境変数が設定されていません。"
    echo "先に source ~/scripts/rollback/rollback_setup.sh を実行してください。"
    exit 1
fi

# --------------------------------------------------
# ★ テスト対象パイプラインを指定してください
# --------------------------------------------------
TEST_PIPELINES=(
    "pipeline-stg-frontend-1"
    "pipeline-stg-backend-lambda-1"
    # ★ 必要に応じて追加（代表的なパイプラインを選択）
)

LOG_FILE="${ROLLBACK_DIR}/logs/test_rollback_${ROLLBACK_DATE}.log"
RESULT_FILE="${ROLLBACK_DIR}/logs/test_rollback_result_${ROLLBACK_DATE}.csv"

# ポーリング設定
MAX_WAIT=20       # 最大待機回数
WAIT_INTERVAL=30  # 待機間隔（秒）

echo "pipeline_name,execution_id,status,timestamp" > ${RESULT_FILE}
echo "=== 切り戻し後パイプラインテスト開始: $(date) ===" | tee -a ${LOG_FILE}
echo "テスト対象: ${#TEST_PIPELINES[@]}本" | tee -a ${LOG_FILE}
echo "最大待機時間: $((MAX_WAIT * WAIT_INTERVAL / 60))分/本" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}

SUCCEEDED_COUNT=0
FAILED_COUNT=0

for TEST_PIPELINE in "${TEST_PIPELINES[@]}"; do
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    echo "---" | tee -a ${LOG_FILE}
    echo "テスト実行: ${TEST_PIPELINE}" | tee -a ${LOG_FILE}

    # パイプライン実行
    EXECUTION_ID=$(aws codepipeline start-pipeline-execution \
        --name "${TEST_PIPELINE}" \
        --query 'pipelineExecutionId' \
        --output text 2>> ${LOG_FILE})

    if [ -z "${EXECUTION_ID}" ] || [ "${EXECUTION_ID}" = "None" ]; then
        echo "  エラー: パイプライン実行開始に失敗しました" | tee -a ${LOG_FILE}
        echo "${TEST_PIPELINE},N/A,START_FAILED,${TIMESTAMP}" >> ${RESULT_FILE}
        ((FAILED_COUNT++))
        continue
    fi

    echo "  ExecutionId: ${EXECUTION_ID}" | tee -a ${LOG_FILE}

    # 状態監視
    FINAL_STATUS="TIMEOUT"
    for i in $(seq 1 ${MAX_WAIT}); do
        sleep ${WAIT_INTERVAL}
        STATUS=$(aws codepipeline get-pipeline-execution \
            --pipeline-name "${TEST_PIPELINE}" \
            --pipeline-execution-id "${EXECUTION_ID}" \
            --query 'pipelineExecution.status' \
            --output text 2>/dev/null)

        echo "  状態 (${i}/${MAX_WAIT}): ${STATUS}" | tee -a ${LOG_FILE}

        if [ "${STATUS}" = "Succeeded" ] || [ "${STATUS}" = "Failed" ] || [ "${STATUS}" = "Stopped" ]; then
            FINAL_STATUS="${STATUS}"
            break
        fi
    done

    if [ "${FINAL_STATUS}" = "TIMEOUT" ]; then
        echo "  タイムアウト: ${TEST_PIPELINE}" | tee -a ${LOG_FILE}
    fi

    echo "  最終結果: ${FINAL_STATUS}" | tee -a ${LOG_FILE}
    echo "${TEST_PIPELINE},${EXECUTION_ID},${FINAL_STATUS},${TIMESTAMP}" >> ${RESULT_FILE}

    if [ "${FINAL_STATUS}" = "Succeeded" ]; then
        ((SUCCEEDED_COUNT++))
    else
        ((FAILED_COUNT++))
    fi
done

echo "" | tee -a ${LOG_FILE}
echo "=== テスト結果サマリ ===" | tee -a ${LOG_FILE}
echo "成功: ${SUCCEEDED_COUNT}件" | tee -a ${LOG_FILE}
echo "失敗/タイムアウト: ${FAILED_COUNT}件" | tee -a ${LOG_FILE}
echo "" | tee -a ${LOG_FILE}
echo "結果ファイル: ${RESULT_FILE}" | tee -a ${LOG_FILE}

if [ ${FAILED_COUNT} -gt 0 ]; then
    echo ""
    echo "警告: 一部のパイプラインテストが失敗しました。"
    echo "詳細はログを確認してください: ${LOG_FILE}"
fi
