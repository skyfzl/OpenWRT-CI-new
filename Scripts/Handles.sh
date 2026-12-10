#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

FEEDS_PATH="./feeds"
PACKAGE_PATH="./package"

#修补命令统一入口：FIX <名称> <守卫目录> <命令...>
#守卫目录不存在时直接跳过，保证在 bash -e 下不中断
FIX() {
	local NAME=$1
	local GUARD=$2
	shift 2

	[ -d "$GUARD" ] || [ -f "$GUARD" ] || return 0

	echo " "
	if "$@"; then
		echo "$NAME has been fixed!"
	else
		echo "$NAME fix failed; continuing!"
	fi
}

#关闭GnuTLS的TPM2自动探测，避免引入未声明的TSS2依赖
GNUTLS_FILE="$FEEDS_PATH/packages/libs/gnutls/Makefile"
FIX "gnutls" "$GNUTLS_FILE" sed -i '/package.mk/a CONFIGURE_ARGS += --without-tpm2' "$GNUTLS_FILE"

#修改argon主题字体和颜色
ARGON_FILE="$PACKAGE_PATH/luci-theme-argon/luci-app-argon-config/root/etc/config/argon"
FIX "theme-argon" "$ARGON_FILE" sed -i "s/primary '.*'/primary '#31a1a1'/g; s/'0.2'/'0.5'/g; s/'none'/'bing'/g; s/'600'/'normal'/g" "$ARGON_FILE"

#修改aurora菜单式样
AURORA_PATH="$PACKAGE_PATH/luci-app-aurora-config/root/usr/share/aurora"
FIX "theme-aurora" "$AURORA_PATH" find "$AURORA_PATH" -type f -name '*.template' -exec sed -i \
	"s/nav_type '.*'/nav_type 'dropdown'/g; s/struct_radius_base '.*'/struct_radius_base '0.125rem'/g" {} +

#修改natmapt菜单位置
NATMAPT_FILE="$PACKAGE_PATH/luci-app-natmapt/root/usr/share/luci/menu.d/luci-app-natmap.json"
FIX "natmapt" "$NATMAPT_FILE" sed -i "s/network/services/g" "$NATMAPT_FILE"

#修改mini-diskmanager菜单位置
MINI_FILE="$PACKAGE_PATH/luci-app-mini-diskmanager/luci-app-mini-diskmanager/root/usr/share/luci/menu.d/luci-app-mini-diskmanager.json"
FIX "mini-diskmanager" "$MINI_FILE" sed -i "s/services/system/g" "$MINI_FILE"

#给LuCI的IPv6 RA设置页加上ra_dns开关（上游LuCI没有这个选项）
LUCI_IFACE_FILE="$FEEDS_PATH/luci/modules/luci-mod-network/htdocs/luci-static/resources/view/network/interfaces.js"
FIX "luci-ra-dns" "$LUCI_IFACE_FILE" python3 - "$LUCI_IFACE_FILE" <<'PYEOF'
import sys
path = sys.argv[1]
src = open(path, encoding='utf-8').read()
if "'ra_dns'" in src:
    sys.exit(0)
anchor = "\t\t\t\t\tso = ss.taboption('ipv6-ra', form.ListValue, 'ra_preference'"
block = (
    "\t\t\t\t\tso = ss.taboption('ipv6-ra', form.Flag, 'ra_dns', _('RA 通告 DNS'),\n"
    "\t\t\t\t\t\t_('在 RA 消息中通告 DNS 服务器（RDNSS）。取消勾选后，客户端不会再通过 RA 拿到 IPv6 DNS。'));\n"
    "\t\t\t\t\tso.default = so.enabled;\n"
    "\t\t\t\t\tso.depends('ra', 'server');\n"
    "\t\t\t\t\tso.depends({ ra: 'hybrid', master: '0' });\n"
    "\n"
)
if anchor not in src:
    sys.exit(1)
open(path, 'w', encoding='utf-8').write(src.replace(anchor, block + anchor, 1))
PYEOF
