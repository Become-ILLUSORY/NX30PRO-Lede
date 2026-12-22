FROM myflavor/immortalwrt-build

ENV TZ=Asia/Shanghai \
    FORCE_UNSAFE_CONFIGURE=1

# Ubuntu 20.04 自带 make 4.2.1，25.12 部分包（如 lm-sensors）需要 make >= 4.3
RUN cd /tmp \
    && curl -fsSL https://mirrors.tuna.tsinghua.edu.cn/gnu/make/make-4.3.tar.gz -o make.tar.gz \
    && tar xzf make.tar.gz && cd make-4.3 \
    && ./configure --prefix=/usr/local >/dev/null \
    && make -j"$(nproc)" >/dev/null \
    && make install >/dev/null \
    && rm -rf /tmp/make-4.3 /tmp/make.tar.gz

ARG USER_ID=1000
ARG GROUP_ID=1000
RUN groupadd -g ${GROUP_ID} builder 2>/dev/null || true; \
    useradd -m -u ${USER_ID} -g ${GROUP_ID} -s /bin/bash builder \
    && mkdir -p /home/builder/.ccache \
    && chown -R ${USER_ID}:${GROUP_ID} /home/builder

USER builder
WORKDIR /home/builder/immortalwrt

CMD ["sleep", "infinity"]
