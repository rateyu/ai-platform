# AI Platform (LiteLLM + PostgreSQL + Open WebUI)

基于 **LiteLLM 网关** 与 **Open WebUI** 打造的私有化 AI 中枢平台。底层无缝对接本地 Windows 原生 `llama-server`（RTX 4060 Ti 显卡加速）与各大主流云端模型。


配置文件

POSTGRES_PASSWORD=litellm123

LITELLM_MASTER_KEY=sk-123456

UI_USERNAME=admin

UI_PASSWORD=admin

DEEPSEEK_API_KEY=sk-111

OPENROUTER_API_KEY=sk-or-v1-111

---

## 一、 服务与访问地址

| 服务名称 | 容器名称 | 宿主机端口 | 内部端口 | 访问地址 | 说明 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Open WebUI** | `open-webui` | `13001` | `8080` | [http://localhost:13001](http://localhost:13001) | AI 对话、知识库 RAG、Agent 交互界面 |
| **LiteLLM Gateway** | `litellm` | `4001` | `4000` | [http://localhost:4001](http://localhost:4001) | 统一模型网关、鉴权、路由分流 |
| **PostgreSQL** | `litellm-postgres` | - | `5432` | 内网访问 | LiteLLM 密钥、用户配额及审计数据库 |

---

## 二、 模型列表及路由规则

### 1. 本地模型（Windows 原生 RTX 4060 Ti 加速）
* `qwythos-local` -> 本地个人助手（端口 8080）
* `qwen-coder` -> 本地 Qwen2.5 Coder 14B 编程架构师助手（端口 8080）
* `deepseek-coder` -> 本地 DeepSeek Coder V2 Lite（端口 8080）
* `nomic-embedding` -> 本地向量模型（端口 8081），专供 Open WebUI 知识库使用

> **智能降级保障**：当本地未启动 llama-server 或显存不足时，`qwen-coder` / `qwythos-local` 会自动无感降级调用云端 `coding-ai`（DeepSeek），保证业务永不断连。

### 2. 云端模型
* `architect-ai` -> DeepSeek Reasoner (R1) 深度思考模型
* `coding-ai` -> DeepSeek Chat (V3)
* `expert-ai-claude` -> Claude 3.5 Sonnet (OpenRouter)
* `coding-ai-chatgpt` -> GPT-4o-mini (OpenRouter)

---

## 三、 日常运维命令

### 1. 启动 / 更新服务
```bash
cd C:\Users\myu\ai-platform
docker compose up -d --remove-orphans
```

### 2. 查看服务状态与健康度
```bash
docker compose ps
```

### 3. 查看实时日志
```bash
# 查看 LiteLLM 日志
docker compose logs -f litellm

# 查看 Open WebUI 日志
docker compose logs -f open-webui
```

### 4. 停止所有服务
```bash
docker compose down
```

### 5. 备份数据库
```bash
# 在 WSL 或 Git Bash 中执行备份脚本
bash backup.sh
```
