#!/bin/bash
# ============================================================
# create_summary.sh - 一括変更用：作業結果サマリ作成
# ============================================================
# prod環境全体（事前検証 + 一括変更）の結果をまとめる
# ============================================================

SUMMARY_FILE="${WORK_DIR}/logs_summary_${WORK_DATE}.md"

# 事前検証の結果
PREVERIFY_DIR="${WORK_DIR}/preverify"
PREVERIFY_RESULT="${PREVERIFY_DIR}/logs/result_${WORK_DATE}.csv"

# 一括変更の結果
BULK_DIR="${WORK_DIR}/bulk"
BULK_RESULT="${BULK_DIR}/logs/result_${WORK_DATE}.csv"

cat << EOF > ${SUMMARY_FILE}
# prod環境 移行作業結果サマリ

## 基本情報
- 作業日: ${WORK_DATE}
- 対象環境: ${TARGET_ENV}
- 作業者:

## Phase 1: 事前検証（除外対象パイプライン3本）
- 対象パイプライン数: $(wc -l < ${PREVERIFY_DIR}/pipeline_list_preverify.txt 2>/dev/null || echo "N/A")
- 変更成功: $(grep -c SUCCESS ${PREVERIFY_RESULT} 2>/dev/null || echo "N/A")
- 変更失敗: $(grep -c FAILED ${PREVERIFY_RESULT} 2>/dev/null || echo "N/A")

## Phase 2: 一括変更（残り全パイプライン）
- 対象パイプライン数: $(wc -l < ${BULK_DIR}/pipeline_list_bulk.txt 2>/dev/null || echo "N/A")
- 変更成功: $(grep -c SUCCESS ${BULK_RESULT} 2>/dev/null || echo "N/A")
- 変更失敗: $(grep -c FAILED ${BULK_RESULT} 2>/dev/null || echo "N/A")

## 動作検証
- 事前検証（3本）: 全件テスト実施
- 一括変更サンプリング検証:
  - 検証パイプライン数:
  - 検証成功:
  - 検証失敗:

## 特記事項


## 添付ファイル
- preverify/ : 事前検証用データ（バックアップ、変更JSON、ログ）
- bulk/      : 一括変更用データ（バックアップ、変更JSON、ログ）
EOF

echo "サマリファイル作成完了: ${SUMMARY_FILE}"
