# 本地 AI 环境与系统架构规则 (Local AI Environment Rules)

## 1. 硬件环境与模型存放路径
- **GPU**: NVIDIA GeForce RTX 4060 Ti (16GB VRAM)
- **RAM**: 96GB
- **模型存放根路径**: `E:\AI-Lab\01-ai\models\gguf` (本地 NVMe SSD 原生目录，禁止挂载到 WSL 虚拟文件系统运行)

## 2. 服务架构与端口拓扑
- **llama-server (Windows 原生运行)**:
  - 端口 `8080`: 主力大模型 (Qwen2.5 Coder 14B, Qwythos 9B, DeepSeek Coder)
  - 端口 `8081`: 向量嵌入模型 (Nomic Embedding v1.5)
  - 启动参数硬性规范:
    - 必须指定 `--host 0.0.0.0` (允许 WSL/Docker 跨网卡访问)
    - 必须开启 `-ngl 999` (全层 GPU 卸载)
    - 个人助手场景必须设置 `-np 1` (单并发插槽，避免显存碎片与调度开销)
    - 32k 上下文必须指定 `-ctk q8_0 -ctv q8_0` (KV Cache 8-bit 量化，节省 50% 显存)
    - 必须开启 `--flash-attn on`
- **LiteLLM Gateway (Docker 部署，位于 `C:\Users\myu\ai-platform`)**:
  - 宿主机端口: `4001` (宿主机 4000 端口已被 FoxitProtect 占用，禁止绑定 4000)
  - 容器内部端口: `4000`
  - 性能规范: 严禁在生产启动命令中添加 `--detailed_debug`；必须指定 `--num_workers 4`
  - 宿主机路由: 访问本地 llama-server 必须使用 `http://host.docker.internal:8080/v1`
  - 容灾规范: 本地模型离线时必须通过 `fallbacks` 降级至云端 DeepSeek (`coding-ai`)
- **Open WebUI (Docker 部署，位于 `C:\Users\myu\ai-platform`)**:
  - 宿主机端口: `13001` (容器内部端口 `8080`，避开 13000 和 8080 冲突)
  - 对接地址: `http://litellm:4000/v1`

## 3. Windows PowerShell 脚本编码铁律
- Windows PowerShell 5.1 解析无 BOM 的 UTF-8 脚本时会强制使用系统 GBK/ANSI 解码，导致汉字出现 `鐢ㄩ...` 乱码甚至截断语法。
- **强制规约**: 凡是包含中文的 `.ps1` 脚本，必须以 **带 BOM 的 UTF-8 (UTF-8 with BOM, `0xEF 0xBB 0xBF`)** 格式保存。
- 后台模式规范: 使用 `Start-Process -WindowStyle Hidden` 并独立重定向标准输出与错误日志至 `logs/`，启动后必须轮询 `http://127.0.0.1:<port>/health` 确认 `status: ok` 再释放终端。

## 4. 常用管理脚本
- 启动模型: `.\start-models.ps1 -Model <name> -Bg` (或运行 `start-models.bat`)
- 停止释放显存: `.\stop-models.ps1` (或运行 `stop-models.bat`)
- 状态探活: `.\start-models.ps1 -Status`
- 平台运维: 位于 `C:\Users\myu\ai-platform`，使用 `docker compose up -d` / `docker compose ps`
