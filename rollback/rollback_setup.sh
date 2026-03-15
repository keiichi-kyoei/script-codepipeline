#!/bin/bash
# ============================================================
# rollback_setup.sh - 切り戻し用：環境変数設定
# ============================================================
# 使い方: source ~/scripts/rollback/rollback_setup.sh
# ※ source で実行することで、環境変数が現在のシェルに反映されます
# ============================================================

echo "=== 切り戻し事前準備開始 ==="

# --------------------------------------------------
# 1. 移行作業日の日付を指定（★移行作業日に変更すること）
# --------------------------------------------------
export WORK_DATE=20260203

# --------------------------------------------------
# 2. 作業ディレクトリの確認
# --------------------------------------------------
export WORK_DIR=~/pipeline-migration/${WORK_DATE}

if [ ! -d "${WORK_DIR}" ]; then
    echo "エラー: 作業ディレクトリが存在しません: ${WORK_DIR}"
    echo "WORK_DATE の値を移行作業時の日付に修正してください。"
    return 1 2>/dev/null || exit 1
fi

if [ ! -d "${WORK_DIR}/backup" ]; then
    echo "エラー: バックアップディレクトリが存在しません: ${WORK_DIR}/backup"
    return 1 2>/dev/null || exit 1
fi

# --------------------------------------------------
# 3. 対象環境の設定
# --------------------------------------------------
export TARGET_ENV="stg"  # ★ stg または prod に変更すること

# --------------------------------------------------
# 4. 切り戻し用タイムスタンプ・ディレクトリの作成
# --------------------------------------------------
export ROLLBACK_DATE=$(date +%Y%m%d_%H%M%S)
export ROLLBACK_DIR=${WORK_DIR}/rollback_${ROLLBACK_DATE}

mkdir -p ${ROLLBACK_DIR}/{current,logs}

echo "切り戻し用ディレクトリ作成完了: ${ROLLBACK_DIR}"
echo "  - current/   : 切り戻し前の現在設定を保存"
echo "  - logs/      : 切り戻しログを保存"

# --------------------------------------------------
# 5. 旧Connection ARNの取得（バックアップから自動取得）
# --------------------------------------------------
FIRST_BACKUP=$(ls ${WORK_DIR}/backup/*.json 2>/dev/null | head -1)

if [ -z "${FIRST_BACKUP}" ]; then
    echo "エラー: バックアップファイルが見つかりません: ${WORK_DIR}/backup/"
    return 1 2>/dev/null || exit 1
fi

export OLD_CONNECTION_ARN=$(jq -r '.pipeline.stages[0].actions[0].configuration.ConnectionArn' "${FIRST_BACKUP}")

# --------------------------------------------------
# 6. 設定内容の表示
# --------------------------------------------------
echo ""
echo "=== 切り戻し環境変数設定完了 ==="
echo "  WORK_DATE          : ${WORK_DATE}"
echo "  WORK_DIR           : ${WORK_DIR}"
echo "  TARGET_ENV         : ${TARGET_ENV}"
echo "  ROLLBACK_DATE      : ${ROLLBACK_DATE}"
echo "  ROLLBACK_DIR       : ${ROLLBACK_DIR}"
echo "  OLD_CONNECTION_ARN : ${OLD_CONNECTION_ARN}"
echo ""
echo "バックアップファイル数: $(ls -1 ${WORK_DIR}/backup/*.json 2>/dev/null | wc -l)"
echo "対象パイプライン数:    $(wc -l < ${WORK_DIR}/pipeline_list_${TARGET_ENV}.txt 2>/dev/null || echo '不明')"
echo ""
