#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(pwd)"

rm -rf openwrt
git clone --branch openwrt-23.05 --depth 1 https://github.com/openwrt/openwrt.git openwrt
cd openwrt

mkdir -p package/qwairah-mndp
cp -f "$ROOT_DIR/package/qwairah-mndp/Makefile" package/qwairah-mndp/Makefile

./scripts/feeds update -a
./scripts/feeds install -a

CUSTOM_SRC="$ROOT_DIR/src_files/KT-KM08-708H"
if [ -f "$CUSTOM_SRC" ] && grep -qE "dts-v1|compatible\s*=|chosen|memory" "$CUSTOM_SRC" 2>/dev/null; then
    cp -f "$CUSTOM_SRC" target/linux/ramips/dts/mt7621_mercury_km08-708h.dts
else
    cat << 'DTSEOF' > target/linux/ramips/dts/mt7621_mercury_km08-708h.dts
// SPDX-License-Identifier: GPL-2.0-or-later OR MIT
#include "mt7621.dtsi"
#include <dt-bindings/gpio/gpio.h>
#include <dt-bindings/input/input.h>
#include <dt-bindings/leds/common.h>

/ {
compatible = "mercury,km08-708h", "mediatek,mt7621-soc";
model = "Mercury KM08-708H";

aliases {
label-mac-device = &wan;
led-boot = &led_wlan;
led-failsafe = &led_wlan;
led-upgrade = &led_wlan;
};

chosen {
bootargs = "console=ttyS0,115200";
bootargs-override = "console=ttyS0,115200";
};

leds {
compatible = "gpio-leds";

led_wlan: wlan {
gpios = <&gpio 13 GPIO_ACTIVE_LOW>;
function = LED_FUNCTION_WLAN;
color = <LED_COLOR_ID_GREEN>;
linux,default-trigger = "phy0tpt";
};

led_lan2: lan2 {
gpios = <&gpio 14 GPIO_ACTIVE_LOW>;
function = LED_FUNCTION_LAN;
color = <LED_COLOR_ID_GREEN>;
linux,default-trigger = "lan2";
};
};

keys {
compatible = "gpio-keys";

reset {
label = "reset";
gpios = <&gpio 3 GPIO_ACTIVE_LOW>;
linux,code = <KEY_RESTART>;
};

wps {
label = "wps";
gpios = <&gpio 18 GPIO_ACTIVE_LOW>;
linux,code = <KEY_WPS_BUTTON>;
};
};
};

&gpio {
usbpower-hog {
gpio-hog;
gpios = <15 GPIO_ACTIVE_LOW>;
output-high;
line-name = "usbpower";
};
};

&nand {
status = "okay";

partitions {
compatible = "fixed-partitions";
#address-cells = <1>;
#size-cells = <1>;

partition@0 {
label = "u-boot";
reg = <0x0 0x80000>;
read-only;
};

partition@80000 {
label = "u-boot-env";
reg = <0x80000 0x40000>;
};

partition@c0000 {
label = "factory";
reg = <0xc0000 0x80000>;
read-only;
};

partition@140000 {
label = "firmware";
reg = <0x140000 0x7100000>;
};

partition@7240000 {
label = "recoverk";
reg = <0x7240000 0x720000>;
read-only;
};

partition@7960000 {
label = "recoverr";
reg = <0x7960000 0xe0000>;
read-only;
};

partition@7a40000 {
label = "nvram";
reg = <0x7a40000 0xe0000>;
};

partition@7b20000 {
label = "log";
reg = <0x7b20000 0x4e0000>;
};
};
};

&pcie {
status = "okay";
};

&pcie0 {
wifi@0,0 {
compatible = "mediatek,mt76";
reg = <0x0000 0 0 0 0>;
};
};

&gmac0 {
mtd-mac-address = <&factory 0x4>;
};

&switch0 {
ports {
port@0 {
status = "okay";
label = "wan";
};

port@1 {
status = "okay";
label = "lan4";
};

port@2 {
status = "okay";
label = "lan3";
};

port@3 {
status = "okay";
label = "lan2";
};

port@4 {
status = "okay";
label = "lan1";
};
};
};
DTSEOF
fi

python3 - << 'PYEOF'
mk_path = "target/linux/ramips/image/mt7621.mk"
with open(mk_path, "r") as f:
    content = f.read()

for tag in ("define Device/mercury_km08-708h", "define Device/kt_km08-708h"):
    while tag in content:
        start = content.index(tag)
        end = content.find("\nendef", start)
        if end != -1:
            content = content[:start] + content[end+6:]
        else:
            break

content = content.replace("TARGET_DEVICES += mercury_km08-708h\n", "")
content = content.replace("TARGET_DEVICES += kt_km08-708h\n", "")

block = """
define Device/mercury_km08-708h
  $(Device/dsa-migration)
  $(Device/uimage-lzma-loader)
  DEVICE_VENDOR := Mercury
  DEVICE_MODEL := KM08-708H
  DEVICE_DTS := mt7621_mercury_km08-708h
  SUPPORTED_DEVICES += mercury,km08-708h kt,km08-708h
  DEVICE_PACKAGES := kmod-mt7603 kmod-mt76x2 kmod-mt7615-firmware kmod-mt7615e kmod-usb3 kmod-usb-ledtrig-usbport qwairah-mndp
  IMAGE/sysupgrade.bin := append-kernel | append-rootfs | pad-rootfs | append-metadata
endef
TARGET_DEVICES += mercury_km08-708h
"""

with open(mk_path, "w") as f:
    f.write(content + block)
PYEOF

cat << 'CONF' > .config
CONFIG_TARGET_ramips=y
CONFIG_TARGET_ramips_mt7621=y
CONFIG_TARGET_ramips_mt7621_DEVICE_mercury_km08-708h=y
CONFIG_TARGET_MULTI_PROFILE=n
CONFIG_PACKAGE_qwairah-mndp=y
CONFIG_PACKAGE_kmod-mt7603=y
CONFIG_PACKAGE_kmod-mt76x2=y
CONFIG_PACKAGE_kmod-mt7615-firmware=y
CONFIG_PACKAGE_kmod-mt7615e=y
CONFIG_PACKAGE_kmod-usb3=y
CONFIG_PACKAGE_luci=y
CONFIG_PACKAGE_luci-base=y
CONFIG_PACKAGE_luci-i18n-base-ar=y
CONFIG_PACKAGE_luci-theme-bootstrap=y
CONFIG_PACKAGE_dropbear=y
CONFIG_PACKAGE_iw=y
CONFIG_PACKAGE_iwinfo=y
CONF

# نسخ الملفات قبل defconfig حتى تبقى متاحة، ثم تثبيت .config بشكل نظيف
cp -rf "$ROOT_DIR/files/." files/
make defconfig
cp -rf "$ROOT_DIR/files/." files/

make -j"$(nproc)" || { make -j1 target/linux/install V=sc; exit 1; }

mkdir -p "$ROOT_DIR/artifacts_out"
cp -f bin/targets/ramips/mt7621/*km08-708h* "$ROOT_DIR/artifacts_out/" 2>/dev/null || true
ls -lh "$ROOT_DIR/artifacts_out/"
