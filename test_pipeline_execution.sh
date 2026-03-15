#!/bin/bash
# ============================================================
# test_pipeline_execution.sh - 一括変更用：パイプライン実行テスト（サンプリング）
# ============================================================
# 代表的なパイプラインを選んで実行し、成功するか確認する
# ★ 実際の環境に合わせてTEST_PIPELINESを修正すること
# ============================================================

# テスト対象パイプライン（代表10本 - 全ロールをカバー）
TEST_PIPELINES=(
    # --- codepipeline-lambda-role ---
    "prod-function-a-pipeline"
    "prod-function-b-pipeline"
    "prod-function-c-pipeline"
    "prod-function-d-pipeline"
    "prod-function-e-pipeline"
    # --- codepipeline-website-role ---
    "prod-website-a-pipeline"
    "prod-website-b-pipeline"
    # --- codepipeline-app-role ---
    "prod-app-a-pipeline"
    "prod-app-b-pipeline"
    "prod-app-c-pipeline"
)

PHASE_DIR="${WORK_DIR}/bulk"
LOG_FILE="${PHASE_DIR}/logs/execution_test_${WORK_DATE}.log"

echo "=== 一括変更用 パイプライン実行テスト開始: $(date) ===" | tee -a ${LOG_FILE}

for PIPELINE_NAME in "${TEST_PIPELINES[@]}"; do
    echo "実行開始: ${PIPELINE_NAME}" | tee -a ${LOG_FILE}

    EXECUTION_ID=$(aws codepipeline start-pipeline-execution \
        --name "${PIPELINE_NAME}" \
        --query 'pipelineExecutionId' \
        --output text)

    echo "  ExecutionId: ${EXECUTION_ID}" | tee -a ${LOG_FILE}

    for i in {1..20}; do
        sleep 30
        STATUS=$(aws codepipeline get-pipeline-execution \
            --pipeline-name "${PIPELINE_NAME}" \
            --pipeline-execution-id "${EXECUTION_ID}" \
            --query 'pipelineExecution.status' \
            --output text)

        echo "  状態確認 (${i}/20): ${STATUS}" | tee -a ${LOG_FILE}

        if [ "${STATUS}" = "Succeeded" ]; then
            echo "  結果: 成功" | tee -a ${LOG_FILE}
            break
        elif [ "${STATUS}" = "Failed" ]; then
            echo "  結果: 失敗 - 詳細確認が必要" | tee -a ${LOG_FILE}
            break
        fi
    done
    echo "" | tee -a ${LOG_FILE}
done

echo "=== 一括変更用 パイプライン実行テスト完了: $(date) ===" | tee -a ${LOG_FILE}
