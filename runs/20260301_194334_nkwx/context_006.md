# Compact Context (Iteration 6)

## Project Path
/home/tian/clawdbot/work/bigdata_env

## Engine
opencode

## Original Goal
开发一套大数据组件自动安装脚本，实现 Hadoop、Spark、Hive、Kafka、ZooKeeper、HBase、Flink 等组件的一键式安装部署。支持：1) 单组件安装和全量安装 2) 环境依赖检测（Java、内存、磁盘）3) 配置文件模板化生成 4) 安装进度显示和日志记录 5) 安装失败自动回滚 6) 组件状态验证（进程/端口检测）7) README.md 完整使用说明。目标平台：CentOS 7+ / Ubuntu 18.04+，Shell Bash 4.0+

## SPEC (truncated)
# 大数据组件自动安装脚本 - 项目规格说明书 (SPEC)

---

## 1. 核心目标（Goals）

- **主要目标**: 开发一套自动化脚本工具，实现大数据生态组件（Hadoop、Spark、Hive、Kafka、ZooKeeper、HBase、Flink 等）的一键式安装部署，减少人工配置错误，提升部署效率。
- **次要目标**: 提供组件版本管理、依赖检测、配置文件模板化、安装日志记录和失败回滚功能。

---

## 2. 范围界定（Scope）

### 2.1 包含范围

**需要新建的文件/模块**:
- `install.sh` - 主安装入口脚本
- `config/` - 配置文件目录
  - `components.yaml` - 组件版本和下载地址配置
  - `env.template` - 环境变量模板
- `modules/` - 各组件安装模块
  - `common.sh` - 公共函数库（日志、检测、下载）
  - `java.sh` - JDK 安装模块
  - `hadoop.sh` - Hadoop 安装模块
  - `spark.sh` - Spark 安装模块
  - `hive.sh` - Hive 安装模块
  - `kafka.sh` - Kafka 安装模块
  - `zookeeper.sh` - ZooKeeper 安装模块
  - `hbase.sh` - HBase 安装模块
  - `flink.sh` - Flink 安装模块
- `scripts/`
  - `pre-check.sh` - 环境预检测脚本
  - `rollback.sh` - 失败回滚脚本
- `logs/` - 安装日志目录
- `README.md` - 使用说明文档

**需要实现的功能列表**:
1. 环境依赖检测（Java版本、操作系统、磁盘空间、内存）
2. 组件下载与解压
3. 环境变量自动配置（/etc/profile 或 ~/.bashrc）
4. 配置文件模板化生成（根据用户参数替换）
5. 单组件安装模式
6. 全量安装模式
7. 安装进度显示与日志记录
8. 安装失败回滚机制
9. 组件状态验证（进程检测、端口检测）
10. 版本兼容性检查

### 2.2 排除范围（Out of Scope）

- 集群多节点部署（仅支持单机/伪分布式模式）
- 容器化部署（Docker/K8s 方案不在本次范围）
- 安全认证配置（Kerberos、LDAP）
- 组件高可用（HA）配置
- 图形化安装界面
- Windows 操作系统支持
- 已运行服务的在线升级

---

## 3. 验收标准（Acceptance Criteria）

- [ ] 标准 1: 执行 `./install.sh --check` 能正确检测并报告环境依赖（Java、内存、磁盘）
- [ ] 标准 2: 执行 `./install.sh hadoop` 能成功安装 Hadoop，且 `hadoop version` 命令可用
- [ ] 标准 3: 执行 `./install.sh --all` 能完成全部组件安装，退出码为 0
- [ ] 标准 4: 安装失败时自动触发回滚，清理已安装文件和环境变量
- [ ] 标准 5: 配置文件通过模板生成，关键参数（如 JAVA_HOME、安装路径）可替换
- [ ] 标准 6: 安装过程日志完整记录到 `logs/install_YYYYMMDD_HHMMSS.log`
- [ ] 标准 7: 支持指定安装目录，默认为 `/opt/bigdata/`
- [ ] 标准 8: 组件安装后状态验证脚本可检测进程是否正常启动
- [ ] 标准 9: README.md 包含完整的使用说明、依赖要求和示例命令
- [ ] 标准 10: 脚本在 CentOS 7+ 和 Ubuntu 18.04+ 上测试通过

---

## 4. 技术约束与假设（Constraints & Assumptions）

### 4.1 技术约束

- **编程语言**: Shell (Bash 4.0+)

## Architecture (truncated)
# 系统架构文档

**生成时间**: 2026-03-01 20:01:22
**工作目录**: /home/tian/clawdbot/work/bigdata_env
**引擎**: opencode
**模型**: nvidia/moonshotai/kimi-k2.5
**调整轮次**: 0

---

## 原始需求

开发一套大数据组件自动安装脚本，实现 Hadoop、Spark、Hive、Kafka、ZooKeeper、HBase、Flink 等组件的一键式安装部署。支持：1) 单组件安装和全量安装 2) 环境依赖检测（Java、内存、磁盘）3) 配置文件模板化生成 4) 安装进度显示和日志记录 5) 安装失败自动回滚 6) 组件状态验证（进程/端口检测）7) README.md 完整使用说明。目标平台：CentOS 7+ / Ubuntu 18.04+，Shell Bash 4.0+

---

## 架构设计

（架构分析失败，使用最小文档）\n\n基于 SPEC 直接进入迭代实施。

---

*此文档在架构分析阶段冻结。后续迭代将按"分阶段实施计划"逐步推进。*

## Previous Iteration Summary (truncated)
# 迭代摘要 — 第 5 轮

**时间**: 2026-03-01 21:03:34
**引擎**: opencode
**模型**: nvidia/moonshotai/kimi-k2.5
**工作目录**: /home/tian/clawdbot/work/bigdata_env

---


> build · moonshotai/kimi-k2.5

$ ls -la /home/tian/clawdbot/work/bigdata_env/modules/
total 40
drwxr-xr-x 2 tian tian  4096 Mar  1 20:53 .
drwxrwxr-x 6 tian tian  4096 Mar  1 20:35 ..
-rw-r--r-- 1 tian tian  8708 Mar  1 20:33 hadoop.sh
-rw-r--r-- 1 tian tian  6567 Mar  1 20:22 java.sh
-rw-r--r-- 1 tian tian 11246 Mar  1 20:53 spark.sh

$ cat /home/tian/clawdbot/work/bigdata_env/config/components.yaml
# Big Data Components Configuration
# Component versions and download URLs

# Java
java:
  name: "OpenJDK"
  version: "11.0.21"
  description: "Java Development Kit"
  download:
    centos:
      package: "java-11-openjdk java-11-openjdk-devel"
    ubuntu:
      package: "openjdk-11-jdk"
  env:
    JAVA_HOME: "/usr/lib/jvm/java-11-openjdk"

# Hadoop
hadoop:
  name: "Apache Hadoop"
  version: "3.3.6"
  description: "Distributed computing framework"
  download:
    url: "https://archive.apache.org/dist/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz"
    mirror: "https://dlcdn.apache.org/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz"
  checksum: "md5:6a0a6f5f3e82f46ec8d568b500ba"
  install_dir: "hadoop-3.3.6"
  env:
    HADOOP_HOME: "{INSTALL_DIR}/hadoop"
    HADOOP_CONF_DIR: "{INSTALL_DIR}/hadoop/etc/hadoop"
  ports:
    - 9870   # NameNode HTTP
    - 8088   # ResourceManager
    - 9000   # NameNode RPC
  config_templates:
    - core-site.xml
    - hdfs-site.xml
    - yarn-site.xml
    - mapred-site.xml

# Spark
spark:
  name: "Apache Spark"
  version: "3.5.0"
  description: "Unified analytics engine"
  download:
    url: "https://archive.apache.org/dist/spark/spark-3.5.0/spark-3.5.0-bin-hadoop3.tgz"
    mirror: "https://dlcdn.apache.org/spark/spark-3.5.0/spark-3.5.0-bin-hadoop3.tgz"
  checksum: "sha256:ac705f1d3c958"
  install_dir: "spark-3.5.0-bin-hadoop3"
  env:
    SPARK_HOME: "{INSTALL_DIR}/spark"
    SPARK_CONF_DIR: "{INSTALL_DIR}/spark/conf"
  ports:
    - 8080   # Spark Master
    - 7077   # Spark Master RPC
    - 4040   # Spark UI

# Hive
hive:
  name: "Apache Hive"
  version: "3.1.3"
  description: "Data warehouse infrastructure"
  download:
    url: "https://archive.apache.org/dist/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz"
    mirror: "https://dlcdn.apache.org/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz"
  checksum: "md5:"
  install_dir: "apache-hive-3.1.3-bin"
  env:
    HIVE_HOME: "{INSTALL_DIR}/hive"
  ports:
    - 10000  # HiveServer2
    - 9083   # Hive Metastore

# Kafka
kafka:
  name: "Apache Kafka"
  version: "3.6.1"
  description: "Distributed streaming platform"
  download:
    url: "https://archive.apache.org/dist/kafka/3.6.1/kafka_2.13-3.6.1.tgz"
    mirror: "https://dlcdn.apache.org/kafka/3.6.1/kafka_2.13-3.6.1.tgz"
  checksum: "sha256:"
  install_dir: "kafka_2.13-3.6.1"
  env:
    KAFKA_HOME: "{INSTALL_DIR}/kafka"
  ports:
    - 9092   # Kafka broker
    - 2181   # ZooKeeper (embedded)

# ZooKeeper
zookeeper:
  name: "Apache ZooKeeper"
  version: "3.8.3"
  description: "Distributed coordination service"
  download:
    url: "https://archive.apache.org/dist/zookeeper/zookeeper-3.8.3/apache-zookeeper-3.8.3-bin.tar.gz"
    mirror: "https://dlcdn.apache.org/zookeeper/zookeeper-3.8.3/apache-zookeeper-3.8.3-bin.tar.gz"
  checksum: "sha256:"
  install_dir: "apache-zookeeper-3.8.3-bin"

## Project State Snapshot
# Project State Snapshot
Updated: 2026-03-01 21:03:34
Engine: opencode
Iteration: 5
Success: 3 | Fail: 1

## Latest Iteration Summary (truncated)
# 迭代摘要 — 第 5 轮

**时间**: 2026-03-01 21:03:34
**引擎**: opencode
**模型**: nvidia/moonshotai/kimi-k2.5
**工作目录**: /home/tian/clawdbot/work/bigdata_env

---


> build · moonshotai/kimi-k2.5

$ ls -la /home/tian/clawdbot/work/bigdata_env/modules/
total 40
drwxr-xr-x 2 tian tian  4096 Mar  1 20:53 .
drwxrwxr-x 6 tian tian  4096 Mar  1 20:35 ..
-rw-r--r-- 1 tian tian  8708 Mar  1 20:33 hadoop.sh
-rw-r--r-- 1 tian tian  6567 Mar  1 20:22 java.sh
-rw-r--r-- 1 tian tian 11246 Mar  1 20:53 spark.sh

$ cat /home/tian/clawdbot/work/bigdata_env/config/components.yaml
# Big Data Components Configuration
# Component versions and download URLs

# Java
java:
  name: "OpenJDK"
  version: "11.0.21"
  description: "Java Development Kit"
  download:
    centos:
      package: "java-11-openjdk java-11-openjdk-devel"
    ubuntu:
      package: "openjdk-11-jdk"
  env:
    JAVA_HOME: "/usr/lib/jvm/java-11-openjdk"

# Hadoop
hadoop:
  name: "Apache Hadoop"
  version: "3.3.6"
  description: "Distributed computing framework"
  download:
    url: "https://archive.apache.org/dist/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz"
    mirror: "https://dlcdn.apache.org/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz"
  checksum: "md5:6a0a6f5f3e82f46ec8d568b500ba"
  install_dir: "hadoop-3.3.6"
  env:
    HADOOP_HOME: "{INSTALL_DIR}/hadoop"
    HADOOP_CONF_DIR: "{INSTALL_DIR}/hadoop/etc/hadoop"
  ports:
    - 9870   # NameNode HTTP
    - 8088   # ResourceManager
    - 9000   # NameNode RPC
  config_templates:
    - core-site.xml
    - hdfs-site.xml
    - yarn-site.xml
    - mapred-site.xml

# Spark
spark:
  name: "Apache Spark"
  version: "3.5.0"
  description: "Unified analytics engine"
  download:
    url: "https://archive.apache.org/dist/spark/spark-3.5.0/spark-3.5.0-bin-hadoop3.tgz"
    mirror: "https://dlcdn.apache.org/spark/spark-3.5.0/spark-3.5.0-bin-hadoop3.tgz"
  checksum: "sha256:ac705f1d3c958"
  install_dir: "spark-3.5.0-bin-hadoop3"
  env:
    SPARK_HOME: "{INSTALL_DIR}/spark"
    SPARK_CONF_DIR: "{INSTALL_DIR}/spark/conf"
  ports:
    - 8080   # Spark Master
    - 7077   # Spark Master RPC
    - 4040   # Spark UI

# Hive
hive:
  name: "Apache Hive"
  version: "3.1.3"
  description: "Data warehouse infrastructure"
  download:
    url: "https://archive.apache.org/dist/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz"
    mirror: "https://dlcdn.apache.org/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz"
  checksum: "md5:"
  install_dir: "apache-hive-3.1.3-bin"
  env:
    HIVE_HOME: "{INSTALL_DIR}/hive"
  ports:
    - 10000  # HiveServer2
    - 9083   # Hive Metastore

# Kafka
kafka:
  name: "Apache Kafka"
  version: "3.6.1"
  description: "Distributed streaming platform"
  download:
    url: "https://archive.apache.org/dist/kafka/3.6.1/kafka_2.13-3.6.1.tgz"
    mirror: "https://dlcdn.apache.org/kafka/3.6.1/kafka_2.13-3.6.1.tgz"
  checksum: "sha256:"
  install_dir: "kafka_2.13-3.6.1"
  env:
    KAFKA_HOME: "{INSTALL_DIR}/kafka"
  ports:
    - 9092   # Kafka broker
    - 2181   # ZooKeeper (embedded)

# ZooKeeper
zookeeper:
  name: "Apache ZooKeeper"
