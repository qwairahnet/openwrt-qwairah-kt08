include $(TOPDIR)/rules.mk

PKG_NAME:=qwairah-mndp
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later

include $(INCLUDE_DIR)/package.mk

define Package/qwairah-mndp
  SECTION:=net
  CATEGORY:=Network
  TITLE:=QWAIRAH MNDP Discovery Broadcaster
endef

define Build/Prepare
mkdir -p $(PKG_BUILD_DIR)
$(CP) $(TOPDIR)/../src/qwairah_mndp.c $(PKG_BUILD_DIR)/
endef

define Build/Compile
$(TARGET_CC) $(TARGET_CFLAGS) -O2 $(PKG_BUILD_DIR)/qwairah_mndp.c -o $(PKG_BUILD_DIR)/qwairah_mndp $(TARGET_LDFLAGS)
endef

define Package/qwairah-mndp/install
$(INSTALL_DIR) $(1)/usr/bin $(1)/etc/init.d
$(INSTALL_BIN) $(PKG_BUILD_DIR)/qwairah_mndp $(1)/usr/bin/qwairah_mndp
$(INSTALL_BIN) $(TOPDIR)/../files/etc/init.d/qwairah-mndp $(1)/etc/init.d/qwairah-mndp
endef

$(eval $(call BuildPackage,qwairah-mndp))
