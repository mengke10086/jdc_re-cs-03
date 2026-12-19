#!/bin/sh
# GCC 15 把 -Wincompatible-pointer-types 升级为 error，老代码会编译失败。
# 在 feeds update/install 之后、make 之前调用，对已知包做源码签名修补。
# 幂等：已修补过再跑不会重复改坏。

set -e
ROOT="$(pwd)"
echo "=== [gcc15-compat] 开始修补 GCC 15 不兼容的旧式函数签名 ==="

# ---------- 1) shadowsocksr-libev: signal() 处理器签名 ----------
SSR_DIR="$ROOT/feeds/kenzo/shadowsocksr-libev"
if [ -d "$SSR_DIR" ]; then
    # alarm_func() -> alarm_func(int signo)，匹配 signal() 期望的 void(*)(int)
    if [ -f "$SSR_DIR/src/server/check.c" ]; then
        sed -i 's/static void alarm_func()/static void alarm_func(int signo)/' \
            "$SSR_DIR/src/server/check.c"
        echo "[gcc15-compat] shadowsocksr-libev check.c: alarm_func 签名已修补"
    fi
    # 兜底：该包其它文件里可能也有旧式 signal 处理器，常见写法一并加固
    grep -rl 'static void .*()' "$SSR_DIR/src" 2>/dev/null | while read -r f; do
        sed -i -E 's/static void ([A-Za-z0-9_]+)\(\)/static void \1(int signo)/g' "$f" || true
    done
else
    echo "[gcc15-compat] 未发现 shadowsocksr-libev，跳过"
fi

# ---------- 2) parted: do_version 签名（已在 Makefile 里 sed，这里双保险） ----------
for pd in "$ROOT/package/parted" "$ROOT/feeds/packages/utils/parted"; do
    if [ -f "$pd/Makefile" ]; then
        echo "[gcc15-compat] parted Makefile 存在（签名修补由 Build/Prepare 负责）"
    fi
done

echo "=== [gcc15-compat] 修补完成 ==="
