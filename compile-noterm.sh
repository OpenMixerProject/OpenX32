#!/bin/bash
echo "                               =#%@@@@@###%@@@@%-                                                "
echo "                           =*###+               :#@*                                             "
echo "                        +****.                      :%-                                          "
echo "                      #++++             ############  :%-          @@@@@@@@@@@@                  "
echo "                    .+===             ###======++==*##  *+       @@@*#%%#****#@@@                "
echo "                   -=-+               #+======+=.*===*#         @@#**@.*@******%@                "
echo "                  -=-+                ##======*  #====+#.      @@****@  @******@@                "
echo "                  +:-                  ##+====#  #***==+#+   =@@**@@@@  @****%@@                 "
echo "                 =*=*                   -#*===#  ## #===+## @@@***@ @@  @@#*@@@                  "
echo "      @@@@@@       ..                     ##+*#- ## #***==#= @@@@@@ @@   +@@@   @@@@@@@  @@@@@   "
echo "    @@@    @@@             @@@@            ##= + ## ## #+==#- @@ @@ @@ = @@@    @@  @@  @@   @@  "
echo "    @@      .@@#@@@@@@@  @@@ @@@ @@@@@@@@   .# # ## .= #-#++#= @ @  @@ * @*       @@*        @@  "
echo "    @@       @@ @@    @@ @@@@@@@  @@   @@      # =#  = + *::=#   @  @+ *           -@@@   @@@=   "
echo "    @@@    @@@  @@:   @@ @@       @@   @@      #  : .- : *::-#   @  +  #             @@ @@    @@ "
echo "      @@@@@@    @@@@@@@   @@@@@@  @@   @@@  =# # ## :+ #-#++#+ @ @  @@.* @@     @@@@@@  @@@@@@@@ "
echo "                @@                         ##+ * ## ## #+==#+ @@@@@ @@ = @@@                     "
echo "                @@                        ##+= = ## #***==#+ @@***@ @@   #@@@                    "
echo "                   :                    :#*==+#: ## #===+## @@@***@ @@  @@#*@@#                  "
echo "                  .%+                  ##+====#  #***==+#=   +@@**@@@@  @****%@@                 "
echo "                    %.                ##======*  #====*#  .*-  @@****@  @******@@                "
echo "                     %=               #*======+: *===*#   +-=+  @@#**@ -@******@@                "
echo "                      -@-             +##+=====+++=*##  ==-=-    @@@#%@@#****%@@@                "
echo "                        *@*             =###########  -===*        @@@@@@@@@@@@                  "
echo "                           @@%.                   .::=++*                                        "
echo "                             .#@@%%*-.    .:=+**##***+.                                          "
echo "                                  .-+%%%%%%#***=-.                                               "
echo ""
echo "Compiling OpenX32 Operating System for the Behringer X32 Audio-Mixing Console"


# ================ CHECK SCRIPT-PARAMETERS ================
# Standardmäßig werden alle Schritte ausgeführt
COMPILE_UBOOT=true
COMPILE_LINUX=true
COMPILE_BUSYBOX=true
COMPILE_SOFTWARE=true
COMPILE_MUSL=true
USE_LZMA=false
USE_ENCRYPTION=false
CREATE_SSHKEY=false

# Argumente verarbeiten
while [[ $# -gt 0 ]]; do
  case $1 in
    --skip-uboot)
      COMPILE_UBOOT=false
      shift # Nächstes Argument prüfen
      ;;
    --skip-linux)
      COMPILE_LINUX=false
      shift
      ;;
    --skip-busybox)
      COMPILE_BUSYBOX=false
      shift
      ;;
    --skip-software)
      COMPILE_SOFTWARE=false
      shift
      ;;
    --glibc)
      COMPILE_MUSL=false
      shift
      ;;
    --lzma)
      USE_LZMA=true
      shift
      ;;
    --encrypted)
      USE_ENCRYPTION=true
      shift
      ;;
    --create-sshkey)
      CREATE_SSHKEY=true
      shift
      ;;
    --just-x32ctrl)
      export COPTS="-mcpu=arm926ej-s -Os -fno-caller-saves -pipe -funit-at-a-time -msoft-float -fno-plt -fno-unwind-tables -fno-asynchronous-unwind-tables"
      if [ "$COMPILE_MUSL" = true ]; then
          export PATH=${BUILD_DIR}/opt/cross/bin:$PATH
      else
          export PATH=/usr/bin:$PATH
      fi
      cd software/omc
      ./compile.sh
      cd ../..
      exit 1;
      ;;
    *)
      echo "Unknown Parameter: $1"
      exit 1
      ;;
  esac
done

# Create directories
echo "#########################################"
echo "Create directories / copy initramfs_root"
echo "#########################################"
mkdir -p ${BUILD_DIR}/initramfs_root
cd ${BUILD_DIR}/initramfs_root
cp -rP ${ROOT_DIR}/initramfs_root/ ${BUILD_DIR}/initramfs_root/
mkdir -p dev proc sys etc mnt home usr openx32 lib


# we are patching some files in the submodules to mitigate a full fork
# configuration-files
# u-boot-configuration
if ! diff -q ${ROOT_DIR}/files/config_uboot ${ROOT_DIR}/u-boot/.config >/dev/null 2>&1; then
	cp ${ROOT_DIR}/files/config_uboot ${ROOT_DIR}/u-boot/.config
	echo "Update u-boot/.config (changed content)"
else
	echo "u-boot-config is up to date."
fi

# linux-configuration
if ! diff -q ${ROOT_DIR}/files/config_linux ${ROOT_DIR}linux/.config >/dev/null 2>&1; then
	cp ${ROOT_DIR}/files/config_linux ${ROOT_DIR}/linux/.config
	echo "Update linux/.config (changed content)"
else
	echo "linux-config is up to date."
fi

# busybox-configuration
if ! diff -q ${ROOT_DIR}/files/config_busybox ${ROOT_DIR}/software/busybox/.config >/dev/null 2>&1; then
	cp ${ROOT_DIR}/files/config_busybox ${ROOT_DIR}/software/busybox/.config
	echo "Update software/busybox/.config (changed content)"
else
	echo "busybox-config is up to date."
fi

# patched source-files
cp ${ROOT_DIR}/files/imximage.cfg ${ROOT_DIR}/u-boot/board/freescale/mx25pdk/imximage.cfg
cp ${ROOT_DIR}/files/mx25pdk.c ${ROOT_DIR}/u-boot/board/freescale/mx25pdk/mx25pdk.c
cp ${ROOT_DIR}/files/mx25pdk.h ${ROOT_DIR}/u-boot/include/configs/mx25pdk.h
cp ${ROOT_DIR}/files/imx25-pdk.dts ${ROOT_DIR}/linux/arch/arm/boot/dts/nxp/imx/imx25-pdk.dts
cp ${ROOT_DIR}/files/libartnet_network.c ${ROOT_DIR}/software/libartnet/artnet/network.c
# custom boot logo - fullscreen -> console has only 1 line!
# cp files/linux-boot-logo_final.ppm linux/drivers/video/logo/logo_linux_clut224.ppm




export COPTS="-mcpu=arm926ej-s -Os -fno-caller-saves -pipe -funit-at-a-time -msoft-float -fno-plt -fno-unwind-tables -fno-asynchronous-unwind-tables"
if [ "$COMPILE_MUSL" = true ]; then
	export PATH=${BUILD_DIR}/opt/cross/bin:$PATH
else
	export PATH=/usr/bin:$PATH
fi

# =================== Loader =======================
echo "#########################################"
echo "Compile Loader"
echo "#########################################"

cd ${ROOT_DIR}/miniloader
make

if [ "$COMPILE_UBOOT" = true ]; then

	echo "#########################################"
	echo "Compile u-boot"
	echo "#########################################"
	
	cd ${ROOT_DIR}/u-boot
	ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- make -j$(nproc)
fi

# =================== Linux =======================
if [ "$COMPILE_LINUX" = true ]; then
	
	echo "#########################################"
	echo "Compile Linux"
	echo "#########################################"

	cd ${ROOT_DIR}/linux
	ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- make -j$(nproc) zImage
	ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- make -j$(nproc) dtbs
	mkimage -A ARM -O linux -T kernel -C none -a 0x80060000 -e 0x80060000 -n "Linux kernel (OpenX32)" -d arch/arm/boot/zImage ${BUILD_DIR}/uImage
fi

# =================== Busybox =======================
if [ "$COMPILE_BUSYBOX" = true ]; then

	echo "#########################################"
	echo "Compile Busybox"
	echo "#########################################"
	
	cd ${ROOT_DIR}/software/busybox

    #ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- make oldconfig

	ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- make -j$(nproc) \
		CFLAGS="-flto=auto -fwhole-program -flto-partition=none $COPTS" \
		AR=arm-linux-gnueabi-gcc-ar \
		RANLIB=arm-linux-gnueabi-gcc-ranlib

	ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- CONFIG_PREFIX=${BUILD_DIR}/initramfs_root make -j$(nproc) install \
		CFLAGS="-flto=auto -fwhole-program -flto-partition=none $COPTS" \
		AR=arm-linux-gnueabi-gcc-ar \
		RANLIB=arm-linux-gnueabi-gcc-ranlib

	# cd ../..
	# cp -rP /tmp/busybox_install/bin ${BUILD_DIR}/initramfs_root/
	# cp -rP /tmp/busybox_install/sbin ${BUILD_DIR}/initramfs_root/
	# cp -rP /tmp/busybox_install/linuxrc ${BUILD_DIR}/initramfs_root/
fi

# =============== Software-Tools ===================

if [ "$COMPILE_SOFTWARE" = true ]; then

	echo "#########################################"
	echo "Compile Software-Tools"
	echo "#########################################"


	if [ ! -f ${BUILD_DIR}/opt/cross/lib/libartnet.so ]; then

		echo "#########################################"
		echo "Compile Libartnet"
		echo "#########################################"
		
		cd ${ROOT_DIR}/software/libartnet
		autoreconf -fi

                ./configure \
                        --host=arm-linux-gnueabi \
                        --prefix=${BUILD_DIR}/opt/cross \
			ac_cv_func_malloc_0_nonnull=yes \
			ac_cv_func_realloc_0_nonnull=yes \
                        CC=arm-linux-gnueabi-gcc \
                        CXX=arm-linux-gnueabi-g++ \
                        AR=arm-linux-gnueabi-ar \
                        RANLIB=arm-linux-gnueabi-ranlib \
                        LDFLAGS="-L${BUILD_DIR}/opt/cross/lib" \
                        CFLAGS="-U_TIME_BITS -Wno-error"

                env "PATH=$PATH" make install

		cd ..
	fi

	echo "#########################################"
	echo "Compile x32sdconfig"
	echo "#########################################"

	cd ${ROOT_DIR}/software/x32sdconfig
	./compile.sh

	echo "#########################################"
	echo "Compile OpenMixerControl"
	echo "#########################################"

	cd ${ROOT_DIR}/software/omc
	git pull
	./compile.sh TARGET_XM32

	echo "#########################################"
	echo "Compile dropbear"
	echo "#########################################"

	cd ${ROOT_DIR}/software/dropbear
	./configure	\
		--disable-pam \
		--disable-harden \
		--disable-lastlog \
		--disable-utmp \
		--disable-zlib \
		--disable-utmpx \
		--disable-wtmp \
		--disable-wtmpx \
		--enable-bundled-libtom \
		--disable-pututxline \
		--host=arm-linux-gnueabi \
		--disable-zlib \
		--disable-syslog \
		host_alias=arm-linux ac_cv_func_getpass=yes \
		LTM_CFLAGS="-flto -fwhole-program -flto-partition=none $COPTS" \
		CFLAGS="-g0 -flto -fwhole-program -flto-partition=none $COPTS -DDISABLE_X11FWD -DARGTYPE=3" \
		AR=arm-linux-gnueabi-gcc-ar \
		RANLIB=arm-linux-gnueabi-gcc-ranlib

	make PROGRAMS="dropbear dbclient dropbearkey dropbearconvert scp" MULTI=1 SCPPROGRESS=1
	cp dropbearmulti ../bin/

	echo "#########################################"
	echo "Compile libvncserver"
	echo "#########################################"
	
        cd ${ROOT_DIR}/software/libvncserver
        rm -r build
        mkdir build && cd build
	if [ "$COMPILE_MUSL" = true ]; then
	        cmake .. -DCMAKE_TOOLCHAIN_FILE=${ROOT_DIR}/files/libvncserver_musl_toolchain.cmake \
        	        -DCMAKE_C_FLAGS="-s $COPTS -D_GNU_SOURCE"
	else
       		cmake .. -DCMAKE_TOOLCHAIN_FILE=${ROOT_DIR}/files/libvncserver_toolchain.cmake \
	               -DCMAKE_C_FLAGS="-s $COPTS -D_GNU_SOURCE"
	fi
        cmake --build .
        make -j$(nproc)

	echo "#########################################"
	echo "Compile framebuffer-vncserver"
	echo "#########################################"

        cd ${ROOT_DIR}/software/framebuffer-vncserver
        rm -r build
        mkdir -p build && cd build
	VNC_LIB_ROOT=${ROOT_DIR}/software/libvncserver
	if [ "$COMPILE_MUSL" = true ]; then
	        ZLIB_LIB_PATH=${BUILD_DIR}/opt/cross/arm-openwrt-linux-muslgnueabi/lib
	        cmake .. -DCMAKE_TOOLCHAIN_FILE=${ROOT_DIR}/files/framebuffer-vncserver_musl.cmake \
		    -DLIBVNC=$VNC_LIB_ROOT/build/libvncserver.so.1 \
	            -DCMAKE_INSTALL_PREFIX={$VNC_LIB_ROOT}/build \
	            -DCMAKE_BUILD_TYPE=Release \
	            -DCMAKE_C_FLAGS="$COPTS -I${VNC_LIB_ROOT}/include -I${VNC_LIB_ROOT}/build/include" \
	            -DCMAKE_PREFIX_PATH="${VNC_LIB_ROOT}/include" \
	            -DCMAKE_FIND_ROOT_PATH="${VNC_LIB_ROOT}/include" \
	            -DCMAKE_EXE_LINKER_FLAGS="-L${VNC_LIB_ROOT}/build -L${ZLIB_LIB_PATH} -lvncserver -lpthread -ldl" \
				-DCROSS_COMPILE_PREFIX="${BUILD_DIR}/opt/cross/bin/arm-openwrt-linux-muslgnueabi-" \
				-DCMAKE_SYSROOT="${BUILD_DIR}/opt/cross/arm-openwrt-linux-muslgnueabi"
	else
	        ZLIB_LIB_PATH=/usr/lib/arm-linux-gnueabi
	        cmake .. -DCMAKE_TOOLCHAIN_FILE=${ROOT_DIR}/files/framebuffer-vncserver.cmake \
		    -DLIBVNC=$VNC_LIB_ROOT/build/libvncserver.so.1 \
	            -DCMAKE_INSTALL_PREFIX={$VNC_LIB_ROOT}/build \
	            -DCMAKE_BUILD_TYPE=Release \
	            -DCMAKE_C_FLAGS="$COPTS -I${VNC_LIB_ROOT}/include -I${VNC_LIB_ROOT}/build/include" \
	            -DCMAKE_PREFIX_PATH="${VNC_LIB_ROOT}/include" \
	            -DCMAKE_FIND_ROOT_PATH="${VNC_LIB_ROOT}/include" \
	            -DCMAKE_EXE_LINKER_FLAGS="-L${VNC_LIB_ROOT}/build -L${ZLIB_LIB_PATH} -lvncserver -lpthread -ldl"
	fi
        make -j$(nproc)
fi


echo "#########################################"
echo "copy binaries and default-configuration to initramFS"
echo "#########################################"

cp ${ROOT_DIR}/software/omc/build/xm32/omc ${BUILD_DIR}/initramfs_root/openx32/
cp ${ROOT_DIR}/software/dropbear/dropbearmulti ${BUILD_DIR}/initramfs_root/openx32/
cd ${BUILD_DIR}/initramfs_root/openx32/ && ln -sf dropbearmulti dropbear
cd ${BUILD_DIR}/initramfs_root/openx32/ && ln -sf dropbearmulti dbclient
cd ${BUILD_DIR}/initramfs_root/openx32/ && ln -sf dropbearmulti dropbearconvert
cd ${BUILD_DIR}/initramfs_root/openx32/ && ln -sf dropbearmulti dropbearkey
cd ${BUILD_DIR}/initramfs_root/openx32/ && ln -sf dropbearmulti scp
cp ${ROOT_DIR}/software/framebuffer-vncserver/build/framebuffer-vncserver ${BUILD_DIR}/initramfs_root/openx32/

# copy general libraries
cp ${ROOT_DIR}/software/libvncserver/build/libvncserver.so.1 ${BUILD_DIR}/initramfs_root/lib/libvncserver.so.1

if [ "$COMPILE_MUSL" = true ]; then
	# copy specific libraries for musl
	cp $(arm-linux-gnueabi-gcc -print-file-name=libc.so) ${BUILD_DIR}/initramfs_root/lib/libc.so
	cp $(arm-linux-gnueabi-gcc -print-file-name=libstdc++.so.6) ${BUILD_DIR}/initramfs_root/lib/libstdc++.so.6
	cp $(arm-linux-gnueabi-gcc -print-file-name=libgcc_s.so.1) ${BUILD_DIR}/initramfs_root/lib/libgcc_s.so.1
	cp $(arm-linux-gnueabi-gcc -print-file-name=libartnet.so.1) ${BUILD_DIR}/initramfs_root/lib/libartnet.so.1
	cd ${BUILD_DIR}/initramfs_root/lib/ && ln -sf libc.so ld-musl-arm.so.1
else
	# copy specific libraries for glibc
	cp $(arm-linux-gnueabi-gcc -print-file-name=libc.so.6) ${BUILD_DIR}/initramfs_root/lib/libc.so.6
	cp $(arm-linux-gnueabi-gcc -print-file-name=ld-linux.so.3) ${BUILD_DIR}/initramfs_root/lib/ld-linux.so.3
	cp $(arm-linux-gnueabi-gcc -print-file-name=libgcc_s.so.1) ${BUILD_DIR}/initramfs_root/lib/libgcc_s.so.1
	cp $(arm-linux-gnueabi-gcc -print-file-name=libstdc++.so.6) ${BUILD_DIR}/initramfs_root/lib/libstdc++.so.6
	cp $(arm-linux-gnueabi-gcc -print-file-name=libm.so.6) ${BUILD_DIR}/initramfs_root/lib/libm.so.6
	cp $(arm-linux-gnueabi-gcc -print-file-name=libresolv.so.2) ${BUILD_DIR}/initramfs_root/lib/libresolv.so.2
	cp $(arm-linux-gnueabi-gcc -print-file-name=libcrypt.so.1) ${BUILD_DIR}/initramfs_root/lib/libcrypt.so.1
	cp $(arm-linux-gnueabi-gcc -print-file-name=libartnet.so.1) ${BUILD_DIR}/initramfs_root/lib/libartnet.so.1
fi


echo "#########################################"
echo "Optimize binaries"
echo "#########################################"

arm-linux-gnueabi-strip ${BUILD_DIR}/initramfs_root/lib/*
arm-linux-gnueabi-strip ${BUILD_DIR}/initramfs_root/openx32/*
arm-linux-gnueabi-strip ${BUILD_DIR}/initramfs_root/bin/*
arm-linux-gnueabi-strip ${BUILD_DIR}/initramfs_root/sbin/*


echo "#########################################"
echo "Create MOTD"
echo "#########################################"

GITREV=$(git describe --tags --always --dirty --long)
DATE=$(date +%d.%m.%Y)

echo "  ____                  __   ______ ____" > ${BUILD_DIR}/initramfs_root/etc/motd
echo " / __ \\                 \\ \\ / /___ \\__  \\" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "| |  | |_ __   ___ _ __  \\ V /  __) | ) |" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "| |  | | '_ \\ / _ \\ '_ \\  > <  |__ < / /" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "| |__| | |_) |  __/ | | |/ . \\ ___) / /_ " >> ${BUILD_DIR}/initramfs_root/etc/motd
echo " \\____/| .__/ \\___|_| |_/_/ \\_\\____/____|" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "       | |    https://www.openx32.com" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "       |_|    " >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "---------------------------------------------------"  >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "OpenX32 ${GITREV} ${DATE}" >> ${BUILD_DIR}/initramfs_root/etc/motd
echo "---------------------------------------------------"  >> ${BUILD_DIR}/initramfs_root/etc/motd


# =================== Create SSH-KEY =======================
if [ "$CREATE_SSHKEY" = true ]; then
	echo "#########################################"
	echo "Create SSH-KEY"
	echo "#########################################"
	dropbearkey -t ed25519 -f ${BUILD_DIR}/initramfs_root/etc/dropbear/openx32_key
fi

# =================== Create InitramFS =======================
echo "#########################################"
echo "Create InitramFS"
echo "#########################################"

rm ${BUILD_DIR}/uramdisk.bin
cd ${BUILD_DIR}/initramfs_root
fakeroot sh -c "find . -print0 | cpio --null -ov --format=newc > ${BUILD_DIR}/initramfs.cpio"

if [ "$USE_LZMA" = true ]; then
	# LZMA is compressing much better, but the startup will be much slower
	rm ${BUILD_DIR}/initramfs.cpio.lzma
	xz --format=lzma -9 -e --lzma1=dict=1MiB ${BUILD_DIR}/initramfs.cpio
	mkimage -A ARM -O linux -T ramdisk -C lzma -a 0 -e 0 -n "Ramdisk Image" -d ${BUILD_DIR}/initramfs.cpio.lzma ${BUILD_DIR}/uramdisk.bin
else
	# GZIP compression
	rm ${BUILD_DIR}/initramfs.cpio.gz
	gzip -9 ${BUILD_DIR}/initramfs.cpio
	mkimage -A ARM -O linux -T ramdisk -C none -a 0 -e 0 -n "Ramdisk Image" -d ${BUILD_DIR}/initramfs.cpio.gz ${BUILD_DIR}/uramdisk.bin
fi
cd ..

# =================== Binary-Blob =======================
echo "#########################################"
echo "Create Binary-Blob"
echo "#########################################"

rm ${BUILD_DIR}/openx32.bin
# Miniloader at offset 0x000000: will be started by i.MX Serial Download Program

dd if=${ROOT_DIR}/miniloader/miniloader.bin of=${BUILD_DIR}/openx32.bin conv=notrunc
# U-Boot at offset 0x0000C0: will be started by Miniloader

dd if=${ROOT_DIR}/u-boot/u-boot.bin of=${BUILD_DIR}/openx32.bin bs=8 seek=$((0x18)) conv=notrunc
# Linux-Kernel at offset 0x060000 (384 kiB for Miniloader + U-Boot): will be started by U-Boot

dd if=${BUILD_DIR}/uImage of=${BUILD_DIR}/openx32.bin bs=512 seek=$((0x300)) conv=notrunc
# DeviceTreeBlob at offset 0x300000 (~3 MiB for Kernel)

dd if=${ROOT_DIR}/linux/arch/arm/boot/dts/nxp/imx/imx25-pdk.dtb of=${BUILD_DIR}/openx32.bin bs=512 seek=$((0x1980)) conv=notrunc
# InitramFS at offset 0x310000 (~64kiB for DeviceTreeBlob)

dd if=${BUILD_DIR}/uramdisk.bin of=${BUILD_DIR}/openx32.bin bs=512 seek=$((0x1A00)) conv=notrunc

dd if=/dev/zero of=${BUILD_DIR}/openx32.bin bs=1 count=100 oflag=append conv=notrunc

# =================== DCP-Loader-File =======================
echo "#########################################"
echo "Create DCP-Loader-File"
echo "#########################################"


if [ "$USE_ENCRYPTION" = true ]; then
	# creating encrypted OpenX32 DCP-Image
	mkdir -p ${BUILD_DIR}/openx32/binary
	cp ${BUILD_DIR}/openx32.bin ${BUILD_DIR}/openx32/binary/dcpapp.bin
	/opt/dcp-tool/dcp-tool -c ${BUILD_DIR}/dcp_corefs_openx32.run "OpenX32 ${GITREV} ${DATE} - https://www.OpenX32.com" ${BUILD_DIR}/openx32/
else
	# creating unencrypted test-application
	perl ${ROOT_DIR}/software/dcpapp/dcp_compiler.pl ${BUILD_DIR}/openx32.bin:binary/dcpapp.bin ${BUILD_DIR}/dcp_corefs_openx32.run
fi


echo "  ____                  __   ______ ____"
echo " / __ \\                 \\ \\ / /___ \\__  \\"
echo "| |  | |_ __   ___ _ __  \\ V /  __) | ) |"
echo "| |  | | '_ \\ / _ \\ '_ \\  > <  |__ < / /"
echo "| |__| | |_) |  __/ | | |/ . \\ ___) / /_ "
echo " \\____/| .__/ \\___|_| |_/_/ \\_\\____/____|"
echo "       | |    https://www.openx32.com"
echo "       |_|    "
echo "OpenX32 ${GITREV} ${DATE} - https://www.OpenX32.com"
echo ""
echo "Your version of OpenX32 is ready and it smells like fresh bread rolls. Yummie."
echo "The image with Miniloader, u-Boot, Linux Kernel, Ramdisk and DeviceTreeBlob is stored as ${BUILD_DIR}/dcp_corefs_openx32.run"

echo ""
