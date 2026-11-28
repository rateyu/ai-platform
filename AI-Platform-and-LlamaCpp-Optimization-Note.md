# 本地 AI 全栈优化与架构备忘录

> **记录时间**：2026-11-21  
> **硬件环境**：NVIDIA GeForce RTX 4060 Ti 16GB / 96GB RAM / NVMe SSD  
> **软件环境**：Windows 11 + WSL2 + Docker Desktop  

---

## 一、 系统架构总览

```mermaid
flowchart TD
    User["用户 / 浏览器"] -->|"http://localhost:13001"| WebUI["Open WebUI (Docker)"]
    WebUI -->|"http://litellm:4000/v1"| Gateway["LiteLLM Gateway (Docker)"]
    
    subgraph WindowsHost ["Windows 宿主机 (算力层 - 零虚拟化损耗)"]
        direction TB
        LlamaLLM["llama-server (Qwen / Qwythos / DeepSeek)<br/>端口: 8080 | RTX 4060 Ti 加速"]
        LlamaEmbed["llama-server (Nomic Embedding)<br/>端口: 8081 | 向量检索底座"]
    end
    
    subgraph CloudAPI ["云端算力 (备用容灾)"]
        DeepSeek["DeepSeek API (R1 / V3)"]
        OpenRouter["OpenRouter (Claude / GPT)"]
    end

    Gateway -->|"http://host.docker.internal:8080"| LlamaLLM
    Gateway -->|"http://host.docker.internal:8081"| LlamaEmbed
    Gateway -.->|"本地未启动或 OOM 时自动降级"| DeepSeek
    Gateway --> OpenRouter
```

---

## 二、 关键问题排查与优化纪要

### 1. llama.cpp 算力层优化
* **跨分区 I/O 陷阱**：模型权重统一置于原生 NVMe 硬盘（`E:\AI-Lab\01-ai\models\gguf`），8.5GB GGUF 模型加载时间从 WSL 跨盘的 40+ 秒缩减至 **6.1 秒**。
* **单人助手并发优化 (`-np 1`)**：显式限制单插槽，杜绝多槽位对显存和 CPU 调度的无谓浪费。
* **KV Cache 8-bit 量化 (`-ctk q8_0 -ctv q8_0`)**：在 32k (`32768`) 上下文下，显存开销从近 4GB 压缩到 **1.7GB**，无精度损失，彻底告别 OOM。
* **PowerShell 5.1 乱码根治**：脚本采用 **UTF-8 with BOM** 编码，彻底解决 Windows 本地 GBK 代码页将多字节 UTF-8 解析成 `鐢ㄩ...` 的历史包袱。
* **后台静默守护与健康探活**：实现 `-Background` 模式，分离 stdout 与 stderr 日志到 `logs/`，启动时自动轮询 `GET /health`，直到 `status: ok` 再脱离终端。

### 2. ai-platform (LiteLLM + Open WebUI) 性能治理
* **清除致命日志瓶颈**：移除 `docker-compose.yml` 中 LiteLLM 的 `--detailed_debug` 参数，消除每次推理的请求/响应磁盘全量序列化开销，大幅降低流式首字延迟（TTFT）。
* **端口冲突调优**：将 Open WebUI 端口由冲突的 `13000` / `8080` 调整至 **`13001`**。
* **并发吞吐提升**：LiteLLM 启动参数增加 `--num_workers 4`。
* **Docker 日志防爆盘**：所有容器统一配置 `max-size: 50m` 和 `max-file: 3`，限制单个容器日志最大 150MB。
* **智能故障转移 (Fallbacks)**：在 LiteLLM 中配置本地模型离线时自动无缝降级到云端 DeepSeek (`coding-ai`)。

---

## 三、 端口与服务速查表

| 服务 | 宿主访问地址 | 内部端口 | 作用与定位 |
| :--- | :--- | :--- | :--- |
| **Open WebUI** | `http://localhost:13001` | `8080` | Web 对话、知识库 RAG、Agent 交互界面 |
| **LiteLLM Gateway** | `http://localhost:4001` | `4000` | 统一模型网关、鉴权、路由分流 |
| **llama-server (LLM)** | `http://localhost:8080` | `8080` | 本地大模型推理（Qwen2.5 14B / Qwythos 9B 等） |
| **llama-server (Embed)** | `http://localhost:8081` | `8081` | 本地向量嵌入模型（Nomic Embed v1.5） |
| **PostgreSQL** | 内网访问 | `5432` | LiteLLM 密钥、配额及调用审计数据库 |

---

## 四、 常用运维命令手册

### 1. 本地大模型管理（`C:\Users\myu\llama.cpp`）
```powershell
# 后台启动 Qwen2.5 Coder 14B
.\start-models.ps1 -Model qwen -Bg

# 后台启动 Nomic Embedding (8081 向量端口)
.\start-models.ps1 -Model embedding -Bg

# 查看当前运行状态与端口健康度
.\start-models.ps1 -Status

# 实时查看日志 (相当于 tail -f)
Get-Content .\logs\qwen-coder.log -Wait -Tail 30

# 一键停止所有本地模型并释放显存
.\stop-models.ps1
```

### 2. 平台服务管理（`C:\Users\myu\ai-platform`）
```bash
# 重启 / 更新服务
docker compose up -d --remove-orphans

# 查看服务运行状态
docker compose ps

# 查看服务实时日志
docker compose logs -f litellm
docker compose logs -f open-webui

# 备份数据库
bash backup.sh
```
