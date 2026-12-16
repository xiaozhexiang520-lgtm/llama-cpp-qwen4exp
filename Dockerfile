# llama.cpp CUDA 镜像（支持 qwen4exp / qwen4_moe 新架构）
# 用法：docker build -t <你的ACR地址>/llama-cpp-qwen4exp:cu124 .
# 目标架构：L20 / A10 均为 Ada (sm_89)，同时兼容 80 (A100)

FROM nvidia/cuda:12.4.1-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        git cmake build-essential libcurl4-openssl-dev ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# LLAMA_REF 可以指定分支或提交号：
#   master                                    -> 官方主线（若 PR #33626 已合并则可用）
#   qwen4exp/qwen3.8-flash-next               -> Unsloth 的适配分支（官方模型卡推荐）
ARG LLAMA_REF=master

RUN git clone https://github.com/ggml-org/llama.cpp /opt/llama.cpp \
    && cd /opt/llama.cpp \
    && (git checkout ${LLAMA_REF} || echo "checkout ${LLAMA_REF} failed, stay on default branch")

RUN cd /opt/llama.cpp \
    && cmake -B build \
        -DGGML_CUDA=ON \
        -DLLAMA_CURL=OFF \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_CUDA_ARCHITECTURES="89;80" \
    && cmake --build build --target llama-server llama-cli -j"$(nproc)"

ENV PATH=/opt/llama.cpp/build/bin:${PATH}

WORKDIR /workspace
EXPOSE 8000

# 具体模型路径与参数在 EAS 的「启动命令」里覆盖
CMD ["llama-server", "--host", "0.0.0.0", "--port", "8000"]
