FROM alpine:edge

RUN apk add --no-cache \
    alpine-sdk \
    build-base \
    abuild \
    apk-tools \
    alpine-conf \
    busybox \
    syslinux \
    xorriso \
    squashfs-tools \
    mtools \
    dosfstools \
    grub \
    grub-efi \
    efibootmgr

RUN abuild-keygen -a -n && \
    mkdir -p /etc/apk/keys && \
    cp /root/.abuild/*.rsa.pub /etc/apk/keys/ && \
    chmod 644 /etc/apk/keys/*.rsa.pub

RUN git clone --depth=1 https://gitlab.alpinelinux.org/alpine/aports.git /aports

COPY src/genapkovl-secuboot.sh /aports/scripts/

COPY src/mkimg.secuboot.sh /aports/scripts/

RUN mkdir -p /etc/secuboot

COPY src/apkovl/config.sh /etc/secuboot/

COPY src/apkovl/init.secuboot /etc/secuboot/
COPY . /tmp/build/

#Patches for docker, may change with aports updates
RUN sed -i 's/--no-chown//g' /aports/scripts/mkimage.sh \
 && sed -i 's/ --usermode//g; s/--usermode //g' /aports/scripts/mkimage.sh \
 && sed -i 's/fakeroot "\$_script" "\$_host"/"\$_script" "\$_host"/' /aports/scripts/mkimg.base.sh


WORKDIR /aports/scripts

RUN chmod +x mkimg.secuboot.sh
RUN chmod +x genapkovl-secuboot.sh
RUN chmod +x /etc/secuboot/init.secuboot
RUN chmod +x /etc/secuboot/config.sh

RUN mkdir -p /output

CMD ["sh", "-c", "\
  . /etc/secuboot/config.sh && \
  echo '==================================================' && \
  echo \"SecuBoot ISO Build Starting ($SB_TITLE v$SB_VERSION)...\" && \
  echo '==================================================' && \
  ./mkimage.sh \
    --profile secuboot \
    --arch x86_64 \
    --outdir /output \
    --repository https://dl-cdn.alpinelinux.org/alpine/edge/main \
    --repository https://dl-cdn.alpinelinux.org/alpine/edge/community && \
  echo '==================================================' && \
  ISO_FILE=$(ls /output/*.iso | head -1) && \
  if [ -n \"$ISO_FILE\" ] && [ -f \"/tmp/build/$SB_EMBEDDED\" ]; then \
    DIRNAME=\"$SB_ISO_NAME.$SB_HOSTNAME.apkovl.tar.gz\" && \
    echo \"Injecting $SB_EMBEDDED and organizing ISO...\" && \
    xorriso -dev \"$ISO_FILE\" \
      -mkdir \"/$DIRNAME\" \
      -map \"/tmp/build/$SB_EMBEDDED\" \"/$DIRNAME/$SB_EMBEDDED\" \
      -cp \"/$SB_HOSTNAME.apkovl.tar.gz\" \"/$DIRNAME/$SB_HOSTNAME.apkovl.tar.gz\" \
      -- -commit; \
  fi && \
  echo 'Build complete. Check /output for ISO file.' && \
  echo '==================================================' && \
  ls -lh /output/*.iso 2>/dev/null || echo 'Warning: No ISO file found in output' \
"]