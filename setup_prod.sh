#!/bin/bash
# ============================================================
# setup_prod.sh - prod環境：環境変数設定・作業ディレクトリ作成
# ============================================================
# 使い方: source ~/scripts/prod/setup_prod.sh
# ※ source で実行することで、環境変数が現在のシェルに反映されます
# ※ 01_preverify / 02_bulk_change 共通で使用
# ============================================================

echo "=== prod環境 事前準備開始 ==="

# --------------------------------------------------
# 1. 作業日付を変数に設定
# --------------------------------------------------
WORK_DATE=$(date +%Y%m%d)

# --------------------------------------------------
# 2. 作業ディレクトリの作成（事前検証用・一括変更用を分離）
# --------------------------------------------------
WORK_DIR=~/pipeline-migration/prod_${WORK_DATE}
mkdir -p ${WORK_DIR}/preverify/{backup,updated,logs,verify}
mkdir -p ${WORK_DIR}/bulk/{backup,updated,logs,verify}

echo "作業ディレクトリ作成完了: ${WORK_DIR}"
echo "  - preverify/ : 事前検証（除外対象3本）用"
echo "  - bulk/      : 一括変更（残り全パイプライン）用"

# --------------------------------------------------
# 3. 環境変数の設定
# --------------------------------------------------

# ★ prod環境の組織用Connection ARN（事前に確認・設定すること）
export NEW_CONNECTION_ARN="arn:aws:codeconnections:ap-northeast-1:123456789012:connection/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# 組織名
export NEW_ORG_NAME="new-org-name"

# 旧個人アカウント名
export OLD_ACCOUNT_NAME="old-account-name"

# 対象環境
export TARGET_ENV="prod"

export WORK_DATE=${WORK_DATE}
export WORK_DIR=${WORK_DIR}

echo ""
echo "=== 環境変数設定完了 ==="
echo "  NEW_CONNECTION_ARN : ${NEW_CONNECTION_ARN}"
echo "  NEW_ORG_NAME       : ${NEW_ORG_NAME}"
echo "  OLD_ACCOUNT_NAME   : ${OLD_ACCOUNT_NAME}"
echo "  TARGET_ENV         : ${TARGET_ENV}"
echo "  WORK_DATE          : ${WORK_DATE}"
echo "  WORK_DIR           : ${WORK_DIR}"
echo ""

cd ${WORK_DIR}
echo "作業ディレクトリに移動しました: $(pwd)"
