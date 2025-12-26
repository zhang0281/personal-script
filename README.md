# 🛠️ Linux 实用脚本集合

一个精选的 Linux 系统管理和 Docker 工具脚本集合，旨在简化日常运维任务和提高工作效率。

## ✨ 特性

- 🐳 **Docker 工具**：安装、多架构镜像管理、批量导出
- 🖥️ **系统管理**：音频服务控制、触摸板开关
- 🚀 **开箱即用**：无需复杂配置，直接运行
- 📦 **依赖清晰**：明确标注所需工具和安装方法
- 🔒 **安全可靠**：经过测试的生产级脚本

## 📋 脚本列表

### 🐳 Docker 工具

#### 1. get-docker.sh - Docker 官方安装脚本

Docker 官方提供的一键安装脚本，支持主流 Linux 发行版。

**功能**：
- 自动检测系统类型并安装 Docker
- 支持指定 Docker 版本
- 支持国内镜像源（阿里云、Azure 中国云）
- 支持 Ubuntu、Debian、CentOS、Fedora、RHEL 等发行版

**用法**：

```bash
# 使用默认配置安装最新版本
sudo bash get-docker.sh

# 指定版本安装
sudo bash get-docker.sh --version 24.0

# 使用阿里云镜像源（中国大陆推荐）
sudo bash get-docker.sh --mirror Aliyun

# 使用 Azure 中国云镜像源
sudo bash get-docker.sh --mirror AzureChinaCloud
```

**参数说明**：
- `--version <版本号>`：指定安装的 Docker 版本（如 24.0、23.0）
- `--mirror <镜像源>`：选择下载镜像源
  - `Aliyun`：阿里云镜像
  - `AzureChinaCloud`：Azure 中国云镜像

**依赖**：
- curl 或 wget
- sudo 权限

---

#### 2. docker-get-all-archs.sh - 查询镜像架构信息

查询本地所有 Docker 镜像的架构信息，以清晰的表格形式展示。

**功能**：
- 列出所有本地镜像的架构（amd64、arm64 等）
- 以表格形式输出（REPOSITORY:TAG | IMAGE ID | ARCHITECTURE）
- 自动跳过未打标签的镜像（`<none>`）

**用法**：

```bash
bash docker-get-all-archs.sh
```

**输出示例**：

```
------------------------------------------------------------
REPOSITORY:TAG                                     IMAGE ID             ARCHITECTURE
------------------------------------------------------------
nginx:latest                                       abc123def456         amd64
nginx:latest-arm64                                 def456ghi789         arm64
redis:7.0                                          ghi789jkl012         amd64
------------------------------------------------------------
```

**依赖**：
- docker

---

#### 3. docker-pull-all-archs.sh - 拉取多架构镜像

自动拉取指定 Docker 镜像的 amd64 和 arm64 两个架构版本。

**功能**：
- 拉取 amd64 架构（使用原标签，如 `latest`）
- 拉取 arm64 架构（使用 `-arm64` 后缀标签，如 `latest-arm64`）
- 自动检测镜像是否支持指定架构
- 智能跳过不支持的架构

**用法**：

```bash
# 拉取 nginx:latest 的双架构版本
bash docker-pull-all-archs.sh nginx:latest

# 拉取指定版本的双架构镜像
bash docker-pull-all-archs.sh redis:7.0

# 拉取私有仓库镜像
bash docker-pull-all-archs.sh myregistry.com/myapp:v1.0
```

**结果**：
- `nginx:latest`（amd64）
- `nginx:latest-arm64`（arm64）

**依赖**：
- docker
- jq

---

#### 4. export_compose_images.sh - 批量导出 Docker Compose 镜像

从 `docker-compose.yml` 文件解析服务镜像并批量导出为 tar.gz 文件。

**功能**：
- 自动解析 docker-compose.yml 文件
- 支持按服务标签过滤导出（通过 `FILTER_LABEL` 配置）
- 智能选择压缩工具（pigz 多核并行 > gzip 单核）
- 自动创建导出目录（`exported_docker_images/`）
- 规范化文件命名（`/` → `_`，`:` → `-`）

**用法**：

```bash
# 导出当前目录下 docker-compose.yml 的所有镜像
bash export_compose_images.sh

# 导出指定 compose 文件的镜像
COMPOSE_FILE=/path/to/docker-compose.yml bash export_compose_images.sh
```

**配置选项**（脚本内修改）：

```bash
# Docker Compose 文件路径
COMPOSE_FILE="docker-compose.yml"

# 导出目录
EXPORT_DIR="exported_docker_images"

# 过滤标签（留空则导出所有镜像）
FILTER_LABEL=""

# 示例：仅导出标记为 export=true 的服务
FILTER_LABEL="export=true"
```

**输出示例**：

```
exported_docker_images/
├── nginx-latest.tar.gz
├── redis-7.0.tar.gz
└── postgres-15-alpine.tar.gz
```

**导入镜像**：

```bash
# 导入单个镜像
docker load -i exported_docker_images/nginx-latest.tar.gz

# 批量导入所有镜像
for f in exported_docker_images/*.tar.gz; do docker load -i "$f"; done
```

**依赖**：
- docker
- yq（YAML 解析工具）
- jq（JSON 解析工具）
- pigz（可选，用于多核并行压缩）

---

### 🖥️ 系统管理工具

#### 5. restart_audio.sh - 重启音频服务

重启 PipeWire 音频系统，解决常见的音频故障（无声、杂音、设备识别失败等）。

**功能**：
- 依次重启 pipewire-pulse、pipewire、wireplumber 服务
- 适用于使用 PipeWire 的现代 Linux 系统

**用法**：

```bash
bash restart_audio.sh
```

**适用场景**：
- 音频设备无法识别
- 播放声音出现卡顿或杂音
- 蓝牙音频连接异常
- 切换音频设备后无声音

**依赖**：
- systemd（用户服务）
- PipeWire 音频系统

**支持的发行版**：
- Ubuntu 22.04+
- Fedora 34+
- Arch Linux（PipeWire 作为默认音频系统）

---

#### 6. toggle-touchpad.sh - 触摸板开关控制

控制笔记本电脑触摸板的启用/禁用状态，方便打字时避免误触。

**功能**：
- 启用触摸板（enable）
- 禁用触摸板（disable）
- 切换触摸板状态（toggle，默认）

**用法**：

```bash
# 切换触摸板状态（启用↔禁用）
bash toggle-touchpad.sh

# 或
bash toggle-touchpad.sh toggle

# 启用触摸板
bash toggle-touchpad.sh enable

# 禁用触摸板
bash toggle-touchpad.sh disable
```

**设备配置**：

脚本默认控制设备 ID 13 和 14。如需修改，编辑脚本中的设备 ID：

```bash
# 查看触摸板设备 ID
xinput list

# 修改脚本中的设备 ID
TOUCHPAD_MOUSE_ID=13
TOUCHPAD_ID=14
```

**依赖**：
- xinput
- X11 显示服务器

**推荐配置**：

绑定到快捷键以便快速切换（以 GNOME 为例）：

1. 打开"设置" → "键盘快捷键"
2. 点击"添加自定义快捷键"
3. 名称：Toggle Touchpad
4. 命令：`/home/zhang/scripts/toggle-touchpad.sh`
5. 快捷键：F9（或其他空闲按键）

---

## 🔧 依赖工具安装

### Docker 相关工具

#### jq - JSON 解析工具

```bash
# Ubuntu/Debian
sudo apt install jq

# Fedora/RHEL
sudo dnf install jq

# Arch Linux
sudo pacman -S jq
```

#### yq - YAML 解析工具

```bash
# 方法 1：二进制安装（推荐）
sudo wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
sudo chmod +x /usr/local/bin/yq

# 方法 2：包管理器安装
# Fedora/RHEL
sudo dnf install yq

# Arch Linux
sudo pacman -S yq
```

#### pigz - 多核压缩工具（可选）

```bash
# Ubuntu/Debian
sudo apt install pigz

# Fedora/RHEL
sudo dnf install pigz

# Arch Linux
sudo pacman -S pigz
```

### 系统管理工具

#### xinput - X11 输入设备管理

```bash
# Ubuntu/Debian
sudo apt install xinput

# Fedora/RHEL
sudo dnf install xinput

# Arch Linux
sudo pacman -S xorg-xinput
```

---

## 🚀 使用建议

### 1. 添加到 PATH

将脚本目录添加到系统 PATH，方便全局调用：

```bash
# 编辑 ~/.bashrc 或 ~/.zshrc
echo 'export PATH="$HOME/scripts:$PATH"' >> ~/.bashrc

# 重新加载配置
source ~/.bashrc

# 赋予执行权限
chmod +x ~/scripts/*.sh
```

然后可以直接运行：

```bash
restart_audio.sh
toggle-touchpad.sh
docker-get-all-archs.sh
```

### 2. 创建别名

为常用脚本创建简短别名：

```bash
# 编辑 ~/.bashrc 或 ~/.zshrc
cat >> ~/.bashrc << 'EOF'
# 音频服务重启
alias audio-restart='bash ~/scripts/restart_audio.sh'

# 触摸板切换
alias touchpad='bash ~/scripts/toggle-touchpad.sh'

# Docker 镜像架构查询
alias docker-arch='bash ~/scripts/docker-get-all-archs.sh'

# Docker 多架构拉取
alias docker-pull-multi='bash ~/scripts/docker-pull-all-archs.sh'

# 导出 Compose 镜像
alias export-images='bash ~/scripts/export_compose_images.sh'
EOF

# 重新加载配置
source ~/.bashrc
```

---

## ⚠️ 安全提示

1. **仔细审查脚本内容**：在运行任何脚本之前，请先阅读脚本内容，确保理解其功能
2. **注意 sudo 权限**：`get-docker.sh` 需要 root 权限，请确认脚本来源可信
3. **备份重要数据**：在批量导出镜像或修改系统配置前，建议备份重要数据
4. **测试环境验证**：对于生产环境，建议先在测试环境验证脚本功能
5. **设备 ID 确认**：使用 `toggle-touchpad.sh` 前，请确认触摸板设备 ID 是否正确（运行 `xinput list` 查看）

---

## 📝 许可证

本项目采用 [MIT 许可证](LICENSE)。

您可以自由地使用、修改和分发这些脚本，但需保留原作者信息和许可证声明。

---

## 🤝 贡献指南

欢迎提交问题报告和功能建议！

### 贡献步骤

1. Fork 本项目
2. 创建功能分支（`git checkout -b feature/AmazingFeature`）
3. 提交更改（`git commit -m 'feat: 添加某个功能'`）
4. 推送到分支（`git push origin feature/AmazingFeature`）
5. 提交 Pull Request

### 提交信息规范

使用简体中文编写提交信息，格式如下：

```
<类型>: <简短描述>

[可选的详细描述]
```

**类型**：
- `feat`：新功能
- `fix`：修复问题
- `docs`：文档更新
- `refactor`：代码重构
- `test`：测试相关
- `chore`：构建或辅助工具变动

**示例**：

```bash
git commit -m "feat: 添加镜像清理脚本"
git commit -m "fix: 修复触摸板设备 ID 检测问题"
git commit -m "docs: 更新 README 安装说明"
```

---

## 📧 联系方式

如有问题或建议，请通过以下方式联系：

- 提交 [Issue](../../issues)
- 发起 [Pull Request](../../pulls)

---

## 📚 相关资源

- [Docker 官方文档](https://docs.docker.com/)
- [Docker Compose 文档](https://docs.docker.com/compose/)
- [PipeWire 官网](https://pipewire.org/)
- [xinput 使用指南](https://wiki.archlinux.org/title/Xinput)
- [jq 手册](https://stedolan.github.io/jq/manual/)
- [yq 文档](https://mikefarah.gitbook.io/yq/)

---

**最后更新**：2025-12-26
