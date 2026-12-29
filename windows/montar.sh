#!/bin/bash
# Monta a libmpv-2.dll do V-Player (Windows x64), so com partes LGPL ou permissivas.
# Filtros desligados porque usam arquivos so GPL mesmo com --disable-gpl: codecview, perlin, interlace_vulkan.
# Precisa de: mingw-w64 (posix), meson, cmake, ninja, nasm, ccache, pkg-config, python3 com jinja2.
# Uso: montar.sh [etapa...]   As fontes ficam nas pastas ao lado deste arquivo (veja FONTES.txt).
set -e
R=$(cd "$(dirname "$0")" && pwd); P=$R/prefixo; B=$R/obra; T=x86_64-w64-mingw32
mkdir -p $P/lib/pkgconfig $P/include $B
export PKG_CONFIG_LIBDIR=$P/lib/pkgconfig PKG_CONFIG_SYSROOT_DIR= PKG_CONFIG_PATH=
CF="-O2 -pipe -ffunction-sections -fdata-sections"
cat > $B/cruz.ini <<X
[built-in options]
buildtype = 'release'
default_library = 'static'
wrap_mode = 'nodownload'
c_args = ['-ffunction-sections','-fdata-sections','-I$P/include']
cpp_args = ['-ffunction-sections','-fdata-sections','-I$P/include']
c_link_args = ['-L$P/lib','-static','-static-libgcc']
cpp_link_args = ['-L$P/lib','-static','-static-libgcc','-static-libstdc++']
[binaries]
c = ['ccache','$T-gcc-posix']
cpp = ['ccache','$T-g++-posix']
ar = '$T-gcc-ar-posix'
nm = '$T-nm'
strip = '$T-strip'
pkg-config = ['pkg-config','--static']
windres = '$T-windres'
dlltool = '$T-dlltool'
nasm = 'nasm'
[host_machine]
system = 'windows'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
X
cat > $B/cruz.cmake <<X
set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_SYSTEM_PROCESSOR x86_64)
set(CMAKE_C_COMPILER $T-gcc-posix)
set(CMAKE_CXX_COMPILER $T-g++-posix)
set(CMAKE_ASM_COMPILER $T-gcc-posix)
set(CMAKE_RC_COMPILER $T-windres)
set(CMAKE_FIND_ROOT_PATH $P)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
X
me(){ local n=$1; shift; rm -rf $B/$n; meson setup $B/$n $R/$n --cross-file $B/cruz.ini --prefix $P --libdir lib "$@"; ninja -C $B/$n install; }
cm(){ local n=$1 s=${2}; shift 2; rm -rf $B/$n; cmake -Wno-dev -GNinja -S $R/$s -B $B/$n -DCMAKE_TOOLCHAIN_FILE=$B/cruz.cmake -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=$P -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=OFF -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache "$@"; ninja -C $B/$n; ninja -C $B/$n install; }
e_iconv(){ cm win-iconv win-iconv -DBUILD_EXECUTABLE=OFF; }
e_zlib(){ cm zlib-ng zlib-ng -DZLIB_COMPAT=ON -DBUILD_TESTING=OFF -DZLIB_ENABLE_TESTS=OFF; [ -e $P/lib/libz.a ] || cp $P/lib/libz*.a $P/lib/libz.a; sed -i 's/-lz[a-z-]*$/-lz/' $P/lib/pkgconfig/zlib.pc; }
e_dav1d(){ me dav1d -Denable_tools=false -Denable_tests=false; }
e_lcms(){ me lcms2 -Dtests=disabled -Dutils=false; }
e_cab(){ mkdir -p $P/include/AMF; cp -r $R/amf/amf/public/include/* $P/include/AMF/; make -C $R/nvh PREFIX=$P install; cm vkh vkh; 
  # vulkan-1.dll e do Windows: so e procurada quando usada (delay load)
  (echo "LIBRARY vulkan-1.dll"; echo EXPORTS; sed -n 's/^ *\(vk[A-Za-z0-9]*\).*/\1/p' $R/vkl/loader/vulkan-1.def) > $B/vulkan-1.def
  $T-dlltool -d $B/vulkan-1.def -D vulkan-1.dll -y $P/lib/libvulkan-1.a
  V=$(sed -n 's/^#define VK_HEADER_VERSION \([0-9]*\)/\1/p' $P/include/vulkan/vulkan_core.h)
  printf 'prefix=%s\nName: vulkan\nDescription: vulkan-1.dll do sistema\nVersion: 1.4.%s\nLibs: -L${prefix}/lib -lvulkan-1\nCflags: -I${prefix}/include\n' $P $V > $P/lib/pkgconfig/vulkan.pc; }
e_vpl(){ cm libvpl libvpl -DBUILD_TESTS=OFF -DBUILD_EXAMPLES=OFF -DINSTALL_EXAMPLES=OFF -DBUILD_EXPERIMENTAL=OFF; }
e_shaderc(){ cm shaderc shaderc -DSHADERC_SKIP_TESTS=ON -DSHADERC_SKIP_EXAMPLES=ON -DSPIRV_SKIP_EXECUTABLES=ON -DSPIRV_SKIP_TESTS=ON -DENABLE_GLSLANG_BINARIES=OFF -DSHADERC_ENABLE_SHARED_CRT=OFF;
  cp $B/shaderc/libshaderc/libshaderc_combined.a $P/lib/; cp $P/lib/pkgconfig/shaderc_combined.pc $P/lib/pkgconfig/shaderc.pc; sed -i 's/^Libs:.*/& -lstdc++/' $P/lib/pkgconfig/shaderc.pc; }
e_spvc(){ cm spvc spvc -DSPIRV_CROSS_SHARED=OFF -DSPIRV_CROSS_STATIC=ON -DSPIRV_CROSS_CLI=OFF -DSPIRV_CROSS_ENABLE_TESTS=OFF;
  V=$(sed -n 's/^Version: //p' $P/lib/pkgconfig/spirv-cross-c.pc); printf 'prefix=%s\nName: spirv-cross-c-shared\nDescription: SPIRV-Cross\nVersion: %s\nLibs: -L${prefix}/lib -lspirv-cross-c -lspirv-cross-hlsl -lspirv-cross-glsl -lspirv-cross-msl -lspirv-cross-cpp -lspirv-cross-reflect -lspirv-cross-util -lspirv-cross-core -lstdc++\nCflags: -I${prefix}/include/spirv_cross\n' $P ${V:-0.68.0} > $P/lib/pkgconfig/spirv-cross-c-shared.pc; }
e_placebo(){ me libplacebo -Ddemos=false -Dtests=false -Dopengl=disabled -Dd3d11=enabled -Dvulkan=enabled -Dshaderc=enabled -Dglslang=disabled -Dlcms=enabled -Dvulkan-registry=$R/vkh/registry/vk.xml; }
e_texto(){ me freetype -Dbrotli=disabled -Dbzip2=disabled -Dpng=disabled -Dharfbuzz=disabled -Dzlib=enabled; me fribidi -Dtests=false -Ddocs=false -Dbin=false
  me harfbuzz -Dtests=disabled -Ddocs=disabled -Dutilities=disabled -Dglib=disabled -Dicu=disabled -Dcairo=disabled -Dfreetype=enabled
  me libass -Dfontconfig=disabled -Ddirectwrite=enabled -Dasm=enabled; cm uchardet uchardet -DBUILD_BINARY=OFF -DBUILD_STATIC=ON; }
e_jpeg(){ cm jpeg jpeg -DENABLE_SHARED=OFF -DENABLE_STATIC=ON -DWITH_TURBOJPEG=OFF -DWITH_TESTS=OFF -DWITH_TOOLS=OFF; }
e_curl(){ cm curl curl -DCURL_USE_SCHANNEL=ON -DCURL_ZLIB=ON -DCURL_DISABLE_LDAP=ON -DCURL_USE_LIBPSL=OFF -DUSE_NGHTTP2=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF -DBUILD_CURL_EXE=OFF -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF -DENABLE_CURL_MANUAL=OFF -DBUILD_TESTING=OFF -DCURL_USE_LIBSSH2=OFF -DUSE_LIBIDN2=OFF -DHTTP_ONLY=ON -DUSE_WIN32_IDN=ON; }
e_glslc(){ rm -rf $B/glslc; cmake -Wno-dev -GNinja -S $R/shaderc -B $B/glslc -DCMAKE_BUILD_TYPE=Release -DSHADERC_SKIP_TESTS=ON -DSPIRV_SKIP_TESTS=ON -DSPIRV_SKIP_EXECUTABLES=ON -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache; ninja -C $B/glslc glslc_exe; $B/glslc/glslc/glslc --version; }
e_ffmpeg(){ export PATH=$B/glslc/glslc:$PATH; rm -rf $B/ffmpeg; mkdir -p $B/ffmpeg; cd $B/ffmpeg
  $R/ffmpeg/configure --prefix=$P --target-os=mingw32 --arch=x86_64 --enable-cross-compile --cross-prefix=$T- --cc="ccache $T-gcc-posix" --cxx="ccache $T-g++-posix" \
   --pkg-config=pkg-config --pkg-config-flags=--static --extra-cflags="-I$P/include" --extra-ldflags="-L$P/lib -static" --extra-libs="-lstdc++" \
   --disable-gpl --disable-nonfree --disable-version3 --enable-static --disable-shared --disable-programs --disable-doc --disable-debug --enable-runtime-cpudetect \
   --enable-schannel --enable-zlib --enable-iconv --enable-libdav1d --enable-lcms2 --enable-libplacebo --enable-vulkan --enable-libvpl \
   --enable-amf --enable-nvenc --enable-nvdec --enable-cuvid --enable-ffnvcodec --enable-d3d11va --enable-dxva2 --enable-mediafoundation --disable-filter=codecview,perlin,interlace_vulkan --disable-indev=dshow,gdigrab,vfwcap
  grep -q 'CONFIG_FRUC_VULKAN_FILTER 1' config_components.h; make -j$(nproc); make install; }
e_mpv(){ rm -f $P/lib/libiconv.dll.a; printf "[built-in options]\nc_link_args=['-L$P/lib','-static','-static-libgcc','-liconv']\ncpp_link_args=['-L$P/lib','-static','-static-libgcc','-static-libstdc++','-liconv']\n" > $B/mpv.ini; V=$P/lib/pkgconfig; cp $R/vs/include/*.h $P/include/ 2>/dev/null || true; mkdir -p $P/include/vapoursynth; cp $R/vs/include/*.h $P/include/vapoursynth/
  for n in vapoursynth vapoursynth-script; do printf 'prefix=%s\nName: %s\nDescription: so os cabecalhos\nVersion: 73\nCflags: -I${prefix}/include/vapoursynth\n' $P $n > $V/$n.pc; done
  me mpv --cross-file $B/mpv.ini -Dgpl=false -Dcplayer=false -Dlibmpv=true -Ddefault_library=shared -Dprefer_static=true -Db_ndebug=true -Dlua=disabled -Djavascript=disabled -Dlibarchive=disabled \
   -Dlibbluray=disabled -Ddvdnav=disabled -Drubberband=disabled -Dopenal=disabled -Dlibcurl=enabled -Dgl=disabled -Dzimg=disabled -Djpeg=enabled \
   -Duchardet=enabled -Diconv=enabled -Dlcms2=enabled -Dspirv-cross=enabled -Dshaderc=enabled -Dvulkan=enabled -Dd3d11=enabled -Dvapoursynth=enabled -Dmanpage-build=disabled -Dwin32-subsystem=auto "$@"; }
[ $# = 0 ] && set -- iconv zlib dav1d lcms cab vpl shaderc spvc placebo texto jpeg curl glslc ffmpeg mpv
for e in "$@"; do [ -e $B/$e.ok ] && continue; echo "== $e"; set +e; (set -e; e_$e) > $B/$e.log 2>&1; r=$?; set -e; [ $r = 0 ] && touch $B/$e.ok || { echo "FALHOU $e"; tail -25 $B/$e.log; exit 1; }; done; python3 -I $R/gpl.py | tee $B/gpl.txt; grep -q 'obra/ffmpeg.*SO GPL' $B/gpl.txt && { echo 'HA ARQUIVO SO GPL'; exit 1; }; echo PRONTO
