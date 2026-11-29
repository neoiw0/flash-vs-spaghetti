#!/usr/bin/env bash
# 二分脚本：定位哪个测试制造了多余文件/状态
# 用法：./find-polluter.sh <要检查的文件或目录> <测试模式>
# 示例：./find-polluter.sh '.git' 'src/**/*.test.ts'

set -e

if [ $# -ne 2 ]; then
  echo "用法: $0 <要检查的文件> <测试模式>"
  echo "示例: $0 '.git' 'src/**/*.test.ts'"
  exit 1
fi

POLLUTION_CHECK="$1"
TEST_PATTERN="$2"

echo "🔍 正在寻找制造该文件的测试: $POLLUTION_CHECK"
echo "测试模式: $TEST_PATTERN"
echo ""

# 获取测试文件列表
TEST_FILES=$(find . -path "$TEST_PATTERN" | sort)
TOTAL=$(echo "$TEST_FILES" | wc -l | tr -d ' ')

echo "找到 $TOTAL 个测试文件"
echo ""

COUNT=0
for TEST_FILE in $TEST_FILES; do
  COUNT=$((COUNT + 1))

  # 脏文件已存在则跳过
  if [ -e "$POLLUTION_CHECK" ]; then
    echo "⚠️  脏文件在测试 $COUNT/$TOTAL 之前已存在"
    echo "   跳过: $TEST_FILE"
    continue
  fi

  echo "[$COUNT/$TOTAL] 测试: $TEST_FILE"

  # 运行测试
  npm test "$TEST_FILE" > /dev/null 2>&1 || true

  # 检查脏文件是否出现
  if [ -e "$POLLUTION_CHECK" ]; then
    echo ""
    echo "🎯 找到制造者！"
    echo "   测试: $TEST_FILE"
    echo "   创建了: $POLLUTION_CHECK"
    echo ""
    echo "脏文件详情:"
    ls -la "$POLLUTION_CHECK"
    echo ""
    echo "进一步排查:"
    echo "  npm test $TEST_FILE    # 单独跑这个测试"
    echo "  cat $TEST_FILE         # 查看测试代码"
    exit 1
  fi
done

echo ""
echo "✅ 未找到制造者——所有测试干净！"
exit 0
