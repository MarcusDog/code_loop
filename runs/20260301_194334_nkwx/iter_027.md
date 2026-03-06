# 迭代摘要 — 第 27 轮

**时间**: 2026-03-02 09:38:07
**引擎**: opencode
**模型**: nvidia/moonshotai/kimi-k2.5
**工作目录**: /home/tian/clawdbot/work/bigdata_env

---


> build · moonshotai/kimi-k2.5

$ cd /home/tian/clawdbot/work/bigdata_env && ls -la
total 56
drwxrwxr-x  7 tian tian 4096 Mar  2 08:01 .
drwxr-xr-x 13 tian tian 4096 Mar  1 16:22 ..
-rw-r--r--  1 tian tian 6175 Mar  2 08:50 README.md
-rw-r--r--  1 tian tian 7338 Mar  2 07:36 common.sh
drwxr-xr-x  2 tian tian 4096 Mar  1 20:14 config
-rwxr-xr-x  1 tian tian 9796 Mar  2 09:20 install.sh
drwxr-xr-x  2 tian tian 4096 Mar  2 09:21 logs
drwxr-xr-x  2 tian tian 4096 Mar  1 22:22 modules
drwxr-xr-x  2 tian tian 4096 Mar  1 23:28 scripts
drwxr-xr-x  2 tian tian 4096 Mar  2 09:20 tests

$ cd /home/tian/clawdbot/work/bigdata_env && cat README.md | head -80
# Big Data Components Auto-Installation Script

大数据组件自动安装脚本 - 支持 Hadoop、Spark、Hive、Kafka、ZooKeeper、HBase、Flink 等组件的一键式安装部署。

## 功能特性

- **单组件安装** - 支持单个大数据组件的独立安装
- **全量安装** - 一键安装所有组件
- **环境依赖检测** - 自动检测 Java、内存、磁盘空间等环境要求
- **配置文件模板化** - 自动生成各组件的配置文件
- **安装进度显示** - 实时显示安装进度和日志
- **失败自动回滚** - 安装失败时自动清理已安装文件
- **组件状态验证** - 验证组件安装是否成功

## 支持的组件

| 组件 | 版本 | 说明 | 依赖 |
|------|------|------|------|
| Java | 11 | OpenJDK 开发环境 | 无 |
| Hadoop | 3.3.6 | 分布式计算框架 | Java |
| Spark | 3.5.0 | 统一分析引擎 | Java, Hadoop(可选) |
| Hive | 3.1.3 | 数据仓库基础设施 | Java, Hadoop |
| Kafka | 3.6.1 | 分布式流处理平台 | Java, ZooKeeper |
| ZooKeeper | 3.8.3 | 分布式协调服务 | Java |
| HBase | 2.5.5 | 分布式 NoSQL 数据库 | Java, Hadoop, ZooKeeper |
| Flink | 1.18.0 | 流处理框架 | Java |

### 推荐安装顺序

对于首次安装，建议按以下顺序执行：

```bash
# 第一步：安装 Java（所有组件的基础依赖）
./install.sh java

# 第二步：安装 Hadoop 和 ZooKeeper（基础服务）
./install.sh hadoop
./install.sh zookeeper

# 第三步：安装其他组件
./install.sh spark
./install.sh hive
./install.sh kafka
./install.sh hbase
./install.sh flink
```

## 系统要求

- **操作系统**: CentOS 7+ / Ubuntu 18.04+
- **Shell**: Bash 4.0+
- **内存**: 建议 4GB+
- **磁盘**: 建议 50GB+ 可用空间
- **网络**: 能够访问 Apache 下载镜像

## 快速开始

### 1. 克隆/下载项目

```bash
cd /opt
git clone <repository-url> bigdata-env
cd bigdata-env
```

### 2. 环境检查

在安装之前，先运行环境检查：

```bash
./install.sh --check
```

### 3. 安装组件

**安装单个组件：**

```bash
# 安装 Java
./install.sh java

$ ls -la modules/ scripts/
ls: cannot access 'modules/': No such file or directory
ls: cannot access 'scripts/': No such file or directory

$ ./tests/run-tests.sh 2>&1 | tail -50
/bin/bash: line 1: ./tests/run-tests.sh: No such file or directory

$ ls -la /home/tian/clawdbot/work/bigdata_env/modules/ /home/tian/clawdbot/work/bigdata_env/scripts/
/home/tian/clawdbot/work/bigdata_env/modules/:
total 104
drwxr-xr-x 2 tian tian  4096 Mar  1 22:22 .
drwxrwxr-x 7 tian tian  4096 Mar  2 08:01 ..
-rwxr-xr-x 1 tian tian  9299 Mar  2 08:28 flink.sh
-rwxr-xr-x 1 tian tian  9009 Mar  2 07:17 hadoop.sh
-rwxr-xr-x 1 tian tian 12705 Mar  2 08:33 hbase.sh
-rwxr-xr-x 1 tian tian 11617 Mar  2 08:25 hive.sh
-rwxr-xr-x 1 tian tian  6935 Mar  2 08:45 java.sh
-rwxr-xr-x 1 tian tian  8723 Mar  2 07:50 kafka.sh
-rwxr-xr-x 1 tian tian 11728 Mar  2 07:29 spark.sh
-rwxr-xr-x 1 tian tian  8846 Mar  2 08:41 zookeeper.sh

/home/tian/clawdbot/work/bigdata_env/scripts/:
total 44
drwxr-xr-x 2 tian tian  4096 Mar  1 23:28 .
drwxrwxr-x 7 tian tian  4096 Mar  2 08:01 ..
-rwxr-xr-x 1 tian tian  1534 Mar  1 23:28 pre-check.sh
-rwxr-xr-x 1 tian tian 10914 Mar  1 23:24 rollback.sh
-rwxr-xr-x 1 tian tian 17869 Mar  1 21:30 status-check.sh

$ ls -la /home/tian/clawdbot/work/bigdata_env/tests/
total 60
drwxr-xr-x 2 tian tian  4096 Mar  2 09:20 .
drwxrwxr-x 7 tian tian  4096 Mar  2 08:01 ..
-rw-r--r-- 1 tian tian  1639 Mar  2 08:08 README.md
-rwxr-xr-x 1 tian tian 12768 Mar  2 09:04 run-tests.sh
-rw-r--r-- 1 tian tian   380 Mar  2 08:07 test_20260302_080718.log
-rw-r--r-- 1 tian tian   380 Mar  2 08:33 test_20260302_083358.log
-rw-r--r-- 1 tian tian   380 Mar  2 08:45 test_20260302_084548.log
-rw-r--r-- 1 tian tian   380 Mar  2 08:51 test_20260302_085120.log
-rw-r--r-- 1 tian tian   380 Mar  2 09:05 test_20260302_090505.log
-rw-r--r-- 1 tian tian   380 Mar  2 09:08 test_20260302_090801.log
-rw-r--r-- 1 tian tian   380 Mar  2 09:12 test_20260302_091251.log
-rw-r--r-- 1 tian tian   380 Mar  2 09:20 test_20260302_092056.log

$ cd /home/tian/clawdbot/work/bigdata_env && ./tests/run-tests.sh 2>&1
[TEST] ========================================
[TEST] Big Data Installer Test Suite
[TEST] Started: 2026-03-02 09:25:16
[TEST] ========================================
[TEST] Running: YAML Configuration Validation...
[PASS] YAML Configuration Validation
[TEST] Running: Common.sh Syntax & Functions...
[SUCCESS] Common.sh Syntax & Functions
[INFO] Running: Module Scripts Syntax...
[SUCCESS] Module Scripts Syntax
[INFO] Running: Install.sh Syntax & Features...
[SUCCESS] Install.sh Syntax & Features
[INFO] Running: Directory Structure...
[SUCCESS] Directory Structure
[INFO] Running: Module Function Naming...
[SUCCESS] Module Function Naming
[INFO] Running: Rollback Script Validation...
[SUCCESS] Rollback Script Validation
[INFO] Running: Status Check Script...
[SUCCESS] Status Check Script
[INFO] Running: Config Templates...
[SUCCESS] Config Templates
[INFO] Running: Get Config Value Function...
[SUCCESS] Get Config Value Function
[INFO] Running: Functional Dry-Run Validation...
[INFO] Testing functional dry-run for java installation...
[SUCCESS] Dry-run produces correct output markers
[INFO] Testing --check mode functionality...
[SUCCESS] Functional Dry-Run Validation
[INFO] ========================================
[INFO] Test Summary
[INFO] ========================================
[INFO] Total:  11
[SUCCESS] Passed: 11
[INFO] Failed: 0
[INFO] Log file: /home/tian/clawdbot/work/bigdata_env/tests/test_20260302_092516.log
[INFO] ========================================
[SUCCESS] All tests passed!

$ ./install.sh --help 2>&1 | head -30
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:

$ ./install.sh --check 2>&1 | head -50
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ ./install.sh --dry-run java 2>&1 | head -40
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ ./install.sh --help 2>&1
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ ./install.sh --check 2>&1
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ bash install.sh --help 2>&1 | head -60
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ bash install.sh --check 2>&1 | head -80
code-loop v2.0 - Installation
===============================

[INFO] Checking bash version...
[OK] bash 5.2.21(1)-release
[OK] jq found
[OK] timeout found
[OK] stat found

[INFO] Checking available engines...
[OK] opencode CLI found: 1.1.65
[OK] claude CLI found: 2.1.63 (Claude Code)

[INFO] Checking dashboard dependencies...
[OK] python3 found: Python 3.8.20
[OK] fastapi installed

[INFO] Setting permissions...
[OK] Permissions set

[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ /home/tian/clawdbot/work/bigdata_env/install.sh --help 2>&1 | head -60
[INFO] Big Data Components Installer v1.0.0
[INFO] Install directory: /opt/bigdata
Big Data Components Auto-Installation Script

Usage: install.sh [OPTIONS] [COMPONENT]

Options:
  -h, --help         Show this help message
  -c, --check        Run environment pre-check only
  -s, --status       Check component status after installation
  -a, --all          Install all components
  -d, --dir DIR      Set installation directory (default: /opt/bigdata)
  --dry-run          Simulate installation without making changes
  -v, --version      Show script version

Components:
    java                    Install OpenJDK
    hadoop                  Install Apache Hadoop
    spark                   Install Apache Spark
    hive                    Install Apache Hive
    kafka                   Install Apache Kafka
    zookeeper               Install Apache ZooKeeper
    hbase                   Install Apache HBase
    flink                   Install Apache Flink

Examples:
    install.sh --check                # Check environment
    install.sh hadoop                 # Install Hadoop only
    install.sh --all                  # Install all components
    install.sh -d /data/bigdata spark # Install Spark to custom dir
install.sh --dry-run java      # Dry run Java installation

→ Read ../bigdata_env/install.sh [limit=100]

$ /home/tian/clawdbot/work/bigdata_env/install.sh --check 2>&1
[INFO] Big Data Components Installer v1.0.0
[INFO] Install directory: /opt/bigdata
[INFO] Running environment pre-check...
[INFO] Detected OS: Ubuntu 24
[SUCCESS] Bash version: 5.2.21(1)-release
[SUCCESS] Java found: 1.8.0_472
[INFO] Total memory: 9GB
[WARN] Recommended minimum 50GB free disk space
[SUCCESS] wget is available
[SUCCESS] curl is available
[SUCCESS] tar is available
[SUCCESS] unzip is available
[SUCCESS] Pre-check completed

$ /home/tian/clawdbot/work/bigdata_env/install.sh --dry-run java 2>&1
[INFO] Big Data Components Installer v1.0.0
[INFO] Install directory: /opt/bigdata
[INFO] Running environment pre-check...
[INFO] Detected OS: Ubuntu 24
[SUCCESS] Bash version: 5.2.21(1)-release
[SUCCESS] Java found: 1.8.0_472
[INFO] Total memory: 9GB
[WARN] Recommended minimum 50GB free disk space
[SUCCESS] wget is available
[SUCCESS] curl is available
[SUCCESS] tar is available
[SUCCESS] unzip is available
[SUCCESS] Pre-check completed
[INFO] [DRY-RUN] Would create directory structure...
[INFO] [DRY-RUN] Would create: /opt/bigdata
[INFO] [DRY-RUN] Would create: /home/tian/clawdbot/work/bigdata_env/logs
[INFO] [DRY-RUN] Would create: /home/tian/clawdbot/work/bigdata_env/config
[SUCCESS] [DRY-RUN] Directory structure simulation completed
[INFO] Installing java...
[INFO] [DRY-RUN] Would install java...
[INFO] [DRY-RUN] Module found: /home/tian/clawdbot/work/bigdata_env/modules/java.sh
[INFO] [DRY-RUN] Would execute: install_java
[INFO] [DRY-RUN] Installation would use directory: /opt/bigdata/java
[SUCCESS] [DRY-RUN] java installation simulation completed
[SUCCESS] Installation completed!
[INFO] Log saved to: /home/tian/clawdbot/work/bigdata_env/logs/install_20260302_092943.log
[INFO] [DRY-RUN] Skipping post-installation status check

$ /home/tian/clawdbot/work/bigdata_env/install.sh --status 2>&1
[INFO] Big Data Components Installer v1.0.0
[INFO] Install directory: /opt/bigdata
[INFO] Running environment pre-check...
[INFO] Detected OS: Ubuntu 24
[SUCCESS] Bash version: 5.2.21(1)-release
[SUCCESS] Java found: 1.8.0_472
[INFO] Total memory: 9GB
[WARN] Recommended minimum 50GB free disk space
[SUCCESS] wget is available
[SUCCESS] curl is available
[SUCCESS] tar is available
[SUCCESS] unzip is available
[SUCCESS] Pre-check completed
[INFO] Creating directory structure...
mkdir: cannot create directory ‘/opt/bigdata’: Permission denied

→ Read ../bigdata_env/scripts/status-check.sh [limit=50]

← Write ../bigdata_env/QUICKSTART.md
Wrote file successfully.

$ ./install.sh -d /tmp/bigdata_test --dry-run java 2>&1 | tail -20
[INFO] Creating symlink...
[WARN] Cannot write to /usr/local/bin (run with sudo for system-wide install)
  Alternative: add to PATH:
    export PATH="/home/tian/clawdbot/work/code_loop:$PATH"
[OK] Runs directory ready

Installation complete!

Quick start:
  # Test connection
  code-loop -e claude --test-connection
  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

  # Run with Claude
  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard

  # Run with opencode
  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

$ ./scripts/status-check.sh --help 2>&1 | head -30
/bin/bash: line 1: ./scripts/status-check.sh: No such file or directory

$ /home/tian/clawdbot/work/bigdata_env/scripts/status-check.sh --help 2>&1 | head -40
Big Data Components Status Check Script

Usage: status-check.sh [OPTIONS] [COMPONENT]

Options:
  -h, --help          Show this help message
  -v, --verbose       Show detailed port/process status
  -d, --dir DIR       Specify installation directory (default: /opt/bigdata)
  -a, --all           Check all known components
  -j, --json          Output results in JSON format

Components:
  java       Check Java installation
  hadoop     Check Hadoop services
  spark      Check Spark services
  hive       Check Hive services
  kafka      Check Kafka services
  zookeeper  Check ZooKeeper services
  hbase      Check HBase services
  flink      Check Flink services

Examples:
  status-check.sh --all           # Check all components
  status-check.sh -v hadoop      # Check Hadoop with verbose output
  status-check.sh -d /data/bigdata spark  # Check Spark in custom directory
  status-check.sh --all --json   # Check all and output JSON

$ /home/tian/clawdbot/work/bigdata_env/install.sh -d /tmp/bigdata_test --dry-run java 2>&1 | tail -30
[INFO] Big Data Components Installer v1.0.0
[INFO] Install directory: /opt/bigdata
[INFO] Running environment pre-check...
[INFO] Detected OS: Ubuntu 24
[SUCCESS] Bash version: 5.2.21(1)-release
[SUCCESS] Java found: 1.8.0_472
[INFO] Total memory: 9GB
[WARN] Recommended minimum 50GB free disk space
[SUCCESS] wget is available
[SUCCESS] curl is available
[SUCCESS] tar is available
[SUCCESS] unzip is available
[SUCCESS] Pre-check completed
[INFO] [DRY-RUN] Would create directory structure...
[INFO] [DRY-RUN] Would create: /tmp/bigdata_test
[INFO] [DRY-RUN] Would create: /home/tian/clawdbot/work/bigdata_env/logs
[INFO] [DRY-RUN] Would create: /home/tian/clawdbot/work/bigdata_env/config
[SUCCESS] [DRY-RUN] Directory structure simulation completed
[INFO] Installing java...
[INFO] [DRY-RUN] Would install java...
[INFO] [DRY-RUN] Module found: /home/tian/clawdbot/work/bigdata_env/modules/java.sh
[INFO] [DRY-RUN] Would execute: install_java
[INFO] [DRY-RUN] Installation would use directory: /tmp/bigdata_test/java
[SUCCESS] [DRY-RUN] java installation simulation completed
[SUCCESS] Installation completed!
[INFO] Log saved to: /home/tian/clawdbot/work/bigdata_env/logs/install_20260302_093415.log
[INFO] [DRY-RUN] Skipping post-installation status check

$ ./tests/run-tests.sh 2>&1
/bin/bash: line 1: ./tests/run-tests.sh: No such file or directory

$ /home/tian/clawdbot/work/bigdata_env/tests/run-tests.sh 2>&1 | tail -40
[TEST] ========================================
[TEST] Big Data Installer Test Suite
[TEST] Started: 2026-03-02 09:36:35
[TEST] ========================================
[TEST] Running: YAML Configuration Validation...
[PASS] YAML Configuration Validation
[TEST] Running: Common.sh Syntax & Functions...
[SUCCESS] Common.sh Syntax & Functions
[INFO] Running: Module Scripts Syntax...
[SUCCESS] Module Scripts Syntax
[INFO] Running: Install.sh Syntax & Features...
[SUCCESS] Install.sh Syntax & Features
[INFO] Running: Directory Structure...
[SUCCESS] Directory Structure
[INFO] Running: Module Function Naming...
[SUCCESS] Module Function Naming
[INFO] Running: Rollback Script Validation...
[SUCCESS] Rollback Script Validation
[INFO] Running: Status Check Script...
[SUCCESS] Status Check Script
[INFO] Running: Config Templates...
[SUCCESS] Config Templates
[INFO] Running: Get Config Value Function...
[SUCCESS] Get Config Value Function
[INFO] Running: Functional Dry-Run Validation...
[INFO] Testing functional dry-run for java installation...
[SUCCESS] Dry-run produces correct output markers
[INFO] Testing --check mode functionality...
[SUCCESS] Functional Dry-Run Validation
[INFO] ========================================
[INFO] Test Summary
[INFO] ========================================
[INFO] Total:  11
[SUCCESS] Passed: 11
[INFO] Failed: 0
[INFO] Log file: /home/tian/clawdbot/work/bigdata_env/tests/test_20260302_093635.log
[INFO] ========================================
[SUCCESS] All tests passed!


---

*由 code-loop v2.0.0 自动生成*
