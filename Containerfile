ARG BASE_IMG=quay.io/fedora-remix-atomic-desktops-preview/gnome:45
ARG BUILD_SH=build.sh

# Hold build scripts from the final image:
FROM scratch AS ctx
COPY build_files /
#COPY system_files /system_files

# Start from OCI image:
FROM ${BASE_IMG}

# Redeclare variables:
ARG BUILD_SH

# Make /opt immutable & usable by pkg manager:
#RUN rm /opt && mkdir /opt

# Modify using ephemeral temp & cache:
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    bash "/ctx/${BUILD_SH}"

# Verify final image:
RUN bootc container lint
