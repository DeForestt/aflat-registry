ARG SERVER_BASE=deforestt/aflat-server-base:latest
FROM deforestt/aflat-sandbox:latest AS toolchain
FROM ${SERVER_BASE}

ENV AFLAT_ROOT=/opt/aflat
ENV PATH=${AFLAT_ROOT}/bin:$PATH
ENV AFLAT_PORTABLE_OUTPUT=1
WORKDIR /project
COPY --from=toolchain /opt/aflat /opt/aflat
COPY . .
RUN mkdir -p bin && aflat build
EXPOSE 8080
CMD ["/project/bin/a.out"]
