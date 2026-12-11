# Dev layer on top of gem5's own util/dockerfiles/ubuntu-26.04_all-dependencies
# image (built by setup_docker.sh): adds the proxy settings and a non-root user
# matching the host UID/GID. All package dependencies come from the base image.
ARG BASE=gem5-ubuntu-26.04-all-dependencies
FROM ${BASE}

# --------------------------------------------------------
# Proxy ENV for build and runtime (same as MPC-Frameworks)
# --------------------------------------------------------
ENV ALL_PROXY=socks://proxy1.ece.umn.edu:3128/ \
    FTP_PROXY=ftp://proxy1.ece.umn.edu:3128/ \
    HTTPS_PROXY=http://proxy1.ece.umn.edu:3128/ \
    HTTP_PROXY=http://proxy1.ece.umn.edu:3128/ \
    all_proxy=socks://proxy1.ece.umn.edu:3128/ \
    ftp_proxy=ftp://proxy1.ece.umn.edu:3128/ \
    https_proxy=http://proxy1.ece.umn.edu:3128/ \
    http_proxy=http://proxy1.ece.umn.edu:3128/

# Ubuntu 26.04 ships sudo-rs, which ignores `sudo -E`, so `sudo apt-get ...`
# inside the container would lose the proxy ENV above. Give apt its own copy.
RUN printf 'Acquire::http::Proxy "http://proxy1.ece.umn.edu:3128/";\nAcquire::https::Proxy "http://proxy1.ece.umn.edu:3128/";\n' \
    > /etc/apt/apt.conf.d/99proxy

# --------------------------------------------------------
# Extra dependencies for the MPC-C emulator (ext/mpc-c), which expects spdlog
# from the system.
# --------------------------------------------------------
RUN apt-get update && apt-get install -y libspdlog-dev

# --------------------------------------------------------
# Non-root user matching the host UID/GID, so files created in the
# bind-mounted gem5 folder are owned by (and editable from) the host user.
# Ubuntu 24.04+ images ship an "ubuntu" user at UID/GID 1000; drop it first
# so the requested UID/GID is always free.
# --------------------------------------------------------
ARG HOST_UID=1000
ARG HOST_GID=1000

RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi && \
    if getent group ubuntu >/dev/null; then groupdel ubuntu; fi && \
    groupadd -g $HOST_GID hostgroup && \
    useradd -m -u $HOST_UID -g $HOST_GID -s /bin/bash hostuser && \
    echo "hostuser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/hostuser

USER hostuser
WORKDIR /workspace/gem5

CMD ["/bin/bash"]
