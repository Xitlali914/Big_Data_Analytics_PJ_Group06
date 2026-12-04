# 项目开发历史

按日期、任务号记实现与复核人、版本、命令、输入、结果、限制及历次参数取舍。[验收清单](plan.md)

## 2026-11-20 · P00-T01 · 课件与分组核对

开发助手据腾讯文档截图核六人五机（实机见 P02），据课件第 4–6 页核选题、集群、汇报与提交。教师按个人分工及完成情况评分。[成员与分配](README.md#系统设计与开发顺序) · [课程交付](README.md#课程交付)

## 2026-11-20 · P00-T02 · 运行表、论文和日志核数

开发助手解两份 RAR，用 PyArrow 核键、路径、日期、事件、结论，枚举 TAR 内 ZIP 并按 run ID 回查仓库。立项数由 P02-T04 于 11 月 27 日独立复核。

| 检查 | 结果与口径 |
|---|---|
| 运行表 | 165 个 Parquet、19 列，4,112,526 行，run ID 全唯一 |
| 工作流 | 2,969 仓库、11,396 个仓库与精确路径组合，其中 1,186 个仅运行一次 |
| 时间与结论 | 创建时间 2025-08-14 10:53:05 至 2026-09-21 20:38:02 UTC。skipped 2,410,478（58.6%）、success 797,274、failure 526,740，另有其他结论 |
| 日志结构 | 92 个按仓库 ID 命名的 TAR，内含 `<run_id>/attempt-<n>.zip`。30,427 个 ZIP 均非空，run/attempt 键全唯一 |
| 跨表关联 | 30,393 个 run、475 个工作流，全部匹配运行表及所属仓库 |
| 尝试编号 | 编号 1/2/3/4 各有 30,290/128/7/2 个 ZIP。逐次计，留存归档可缺早期尝试 |
| 文本抽查 | run `28217390395` 的 attempt 1 含 `3_agent.txt`（3,603 行，有时间戳和步骤分组）。归档、成员、行号可定位，此例仅核格式 |

论文全库 562,877 个非空归档对应 561,367 个 run，受采集时点与留存限制；课程子集见上表。教师脚本默认读 17 列，可加 `head_sha`、`github_metadata_json`，本地导入后覆盖 Windows 路径。[课程材料与命令](README.md)

## 2026-11-20 · P00-T03 · 文档与六人开发分工

建六文档、个人交付及[Git 权限](AGENTS.md)约定；按接口、并行产表建模、集成推进，依示例记依赖版本、用途、许可。开发助手用 CPython 3.12.14、PyArrow 25.0.1、pandas 2.2.3 运行教师 `iter_shards`，前两片 50,000 行。全项目集群复现归 P08。

## 2026-11-20 · P05 / P07 · 异常检测分工与验收口径

刘陈昱负责运行级 Spark 检测与同批日志评分，龙启波负责生命周期区间及时间回测。约定按 run 核分、按区间核警、在共同样本比较排名并回查证据，当时待 P05/P07 实现。

## 2026-11-21 · P00-T04 · 协作规则与课程资料索引

建立 A00 永久编号与影响项关联，固定每个 P 阶段和 A00 小项的分支。按原名和页码核对 HDFS、MapReduce、Spark、K-means、聚类和 TF-IDF。P02 增加 Stage/Shuffle 观测指标，TF-IDF 用作日志备选实验。[课程索引](technology_stack.md#课程资料与查阅路径)

初始化独立仓库，`main` 首次提交 `3b961e2` 包含六份文档和 `.gitignore`。课件与教师原件按 README 获取。

<a name="p01-acceptance"></a>

## 2026-11-21 · P01 · 数据接口、共用样本与批次入口验收

刘陈昱主责，开发助手本地实现验收。CPython 3.12.14、PyArrow 25.0.1 读 165 片、92 个 TAR，样本存 `.local/p01/`。[复跑](README.md#开发者第一次运行) · [入口](ghawtrace/pipeline.py) · [测试](tests/test_p01.py)

| 项目 | 核验步骤与实测结果 |
|---|---|
| P01-T01 · 连接 | 747 个 run 连 17 个工作流或 202 个工作流周，各得 747 行。直接左连 attempt 得 750 行，先汇总保留 747 个唯一键。合成例含一 run 两 attempt、三行证据及无归档 run。[接口](technology_stack.md#表的粒度与分析口径) |
| P01-T02 · 样本 | 六类锚点为单次、跳过、失败、有/无归档、多 attempt；跳过与无归档重叠。747 个 run、294 个唯一 attempt，12 个完整工作流与全量逐一对账。换目录重建清单和两表字节一致。 |
| P01-T03 · 恢复 | 全量 4,112,526 个 run、30,427 个 attempt。manifest 记相对路径、SHA-256、模式、参数、分步行数。两模式重跑均 `reused: true`；两表写完、清单前强退仅留隐藏目录，重试成功；双进程仅发布一批。 |

本地输入准备通过 `python -m unittest discover -s tests -v` 5 项；Spark 多机与质量审计归 P02。

## 2026-11-21 · P01 · 文档复核

六文档核代码、依赖、测试、Git 范围，保留 34 条验收原文及课程原件路径。重建样本和全量，核表结构、行数、复用；样本清单与两表字节一致。教师脚本两片 50,000 行，5 项测试通过。

## 2026-11-22｜P02-T01 五节点环境与共享存储摸底

万明浩在 `codex/p02` 巡检 node1–5（10.176.62.226–230）的软硬件、挂载、进程，在 node5 核跨节点 SSH、`hdfs dfsadmin -report` 与配置。node3 为 8 核/15G（可用约 14G），node3/4 的 home 各余 6.1G。node5 可用内存约 5.7G，已有 localhost HDFS，当时 `/opt/spark` 指 2.4.8。逐机 OS、JDK/Python、缺失工具、守护进程与 Spark 版本见[快照](technology_stack.md#环境定版与复现)。

## 2026-11-22｜P02-T01 存储路径验证与部署定版

万明浩在 `codex/p02` 检查 node5 的 `nfs-server/rpcbind/exportfs/showmount/mount.nfs`，五机均无 NFS 服务或客户端。node5 用 `/opt/hadoop/bin/hdfs dfs` 建 `/tmp/p02_test`，写入并用 `-cat` 读回 `hello_p02_1795359151`，用 `-rm -r -f` 清理。

## 2026-11-22 · P03 · 工作流画像、连续周面板与按历史截点特征

黄志成主责，开发助手实现并本地验收。以 `python -m ghawtrace.feature_pipeline --runs-input <P01 批次> --output-root .local/p03` 跑 P01 全量（源自 165 片，4,112,526 个 run）和 747-run 样本，另用原片复跑。`.local/p03/` 中全量 `p03-885865…`、样本 `p03-607d48…`，原片对照 `.local/p03-py25/p03-87c047…`，均由 `.gitignore` 排除。

| 项目 | 实现与实测结果 |
|---|---|
| 入口 | [features.py](ghawtrace/features.py) 生成画像、事件、周、截点四表并对账，[feature_pipeline.py](ghawtrace/feature_pipeline.py) 按 manifest 原子发布、复用。[命令](README.md#p03-工作流画像与周特征) |
| 初版口径 | 事件/小时/跳过占全部 run；失败率分母为 success+failure，重试率为已知次数中 >1 的比例。耗时为更新减创建，缺失、倒序或零分母记 null。间隔按相邻创建时间，分位数精确线性插值。UTC 周一对齐，出现前 before、首末周 partial、其余 complete。截点见 T04 与[现行接口](technology_stack.md#表的粒度与分析口径)。 |
| P03-T01 · 手算 | [测试](tests/test_p03.py) 覆盖单 run、零分母、缺更新时间、负耗时、跨年周界、事件/小时熵。4-run 例的事件比例 0.75/0.25、小时占比 0.5/0.25/0.25、活跃日率 3/8、失败率 1/3、重试率 0.25、耗时中位 150.5 s、P90 510 s、间隔中位 147,600 s，均与手算一致。 |
| P03-T02 · 画像 | `workflow_profile.parquet` 11,396 行，run 数合计 4,112,526。`workflow_event_mix.parquet` 15,332 行、18 种原始事件。1,186 个工作流仅一次运行，最大 335,985 次，中位 26 次。1,007 个失败率无 success/failure 分母，1,186 个间隔不可估计，均有标记；同键 workflow ID 无冲突。 |
| P03-T03 · 周面板 | `workflow_week.parquet` 672,364 行（11,396 × 59，UTC 周一 2025-08-11 至 2026-09-21）。before_first_observation 454,827 行计数 null，首末周 partial 11,398，complete 206,139（含零运行 103,433）。逐工作流周计数与画像一致。稳定例 51 个活跃周合计 56,172 次；稀疏例 11 个沉寂周、合计 2 次；间歇例 18 个活跃周、13 段间隔、合计 65 次。 |
| P03-T04 · 截点 | `workflow_asof.parquet` 672,364 行、59 个周一截点，`--cutoffs` 可指定截点与工作流。追加未来 run 后旧截点逐字段不变。初版计入此前创建、更新时间早于截点且耗时非负的记录，更新缺失者排除。11 月 23 日结果分母另加 completed、结论非 null 条件。 |
| 全量性能 | P01 输入 83.6 MB。读取/规范化、画像、周、截点、对账各 12.3/3.8/7.6/20.1/2.3 s，CLI 44.8 s；四表各 2.1/0.2/1.2/6.4 MB。747-run、17 工作流样本约 3 s。 |
| 测试与环境 | Windows 11、CPython 3.12.7、PyArrow 16.1.0 与 25.0.1、NumPy 1.26.3，目标集群 Linux，代码无平台专用路径或 shell 调用。`python -m unittest discover -s tests -v` 全过（P01 5、P03 25）。P01 与 165 原片各跑全量，四表相同。 |
| 限制与选择 | 当时 P02 未就绪，P01 全量 4.1M 行单机约 45 s，用 PyArrow + NumPy 产下游 Parquet。正式清洗、多机逐键复算与 Spark 2 时间适配见 11 月 27 日。小时限 UTC，耗时以创建至最后更新代理。 |
| 修正 | 可见结果缺 success/failure 时，失败率 NaN 改记 null，增 `no_unmasked_nan` 对账。 |

## 2026-11-23｜P02-T02 多节点 `spark-submit` 验证闭环与节点角色安排

原拟 node5 兼 Master/存储、node3 作 Driver、node1/2/4 作 Worker。node3 的 Spark 2.0.0 连 2.4.8 Master 报 `java.io.EOFException`；改在 node3 起 Master 又因 `/opt/spark/conf/spark-env.sh` 固定 `SPARK_MASTER_HOST='10.176.62.226'` 报 `java.net.BindException: Cannot assign requested address`。定版 node1 兼 2.0.0 Master/Driver，node5 供 HDFS。

烟雾 `app-20261122202423-0003` 由 node1 用 `spark-submit --master spark://10.176.62.226:7077 --deploy-mode client` 提交 `/tmp/p02_t02_smoke.py`，node3/4 执行。令 `NN=hdfs://10.176.62.230:9000`，读 `$NN/tmp/p02_t02_in/sample.tsv`；按 grp_key 计行/求和得 alpha 2/3、beta 2/8、gamma 1/4。`$NN/tmp/p02_t02_out` 有 _SUCCESS 及两个 Snappy Parquet。此前 `hdfs:///` 默认连 node1:9000 报 `Connection refused`，Worker 报 `UnknownHostException: node1`；完整 URI 配 `--conf spark.hadoop.fs.defaultFS=$NN` 解决。随后同版 node2 注册，三 Worker 就绪。

## 2026-11-23 · P02-T03/T05 首轮实验（旧清洗口径）

原始 ZSTD 分片在 Spark 2.0 报 `Required field 'codec' was not present`。转码器将 13 个项目字段写成 Parquet 1.0 + Snappy，165 片共 83.7 MB，单片 25,000 行试跑成功。[当前转码器](ghawtrace/p02/convert_for_spark2.py)

三台 Worker、每执行器 2 核/1536m、36 分区、JVM UTC。`app-20261123191035-0006`、`app-20261123192550-0007` 分写 `p02_t03_run1`、`p02_t03_run2`。两轮各读 4,112,526 个唯一 run，留 4,112,269（99.994%），隔离 257 个空结论（0.006%，queued/pending/in_progress 各 176/73/8）。非法键、重复键、非法创建时间、倒序、空 status 均为 0。规范化报告一致，保留 ID 16963156550–35652296872，耗时合计 71,829,545,485 秒。11 月 25 日起保留上述 257 行。

用同一旧表按仓库、事件、结论聚合，8 个执行器、18 个输入分区、3 个 stage，均零溢写。两档输出 10,246 行、561,366 个源表标记的非空日志 run，逐行摘要 `b9f0191f90f927ed87145432569e258c60678f62939069c74e5b55c9161ead3f`。

| 分区 / 应用 | 墙钟秒 / 执行器累计毫秒 | 任务 | Shuffle 每向字节 / 记录 |
|---|---:|---:|---:|
| 200 · `app-20261123195405-0008` | 33.029 / 107,660 | 219 | 3,894,637 / 89,631 |
| 24 · `app-20261123195451-0009` | 23.906 / 68,385 | 43 | 3,132,793 / 89,631 |

旧口径墙钟/执行器时间、任务数、Shuffle 字节分别降约 27.6%/36.5%/80.4%/19.6%，输出文件少 88%。全量保留后的结果见下文。[首轮实验版本](https://github.com/lcy0121/Big_Data_Analytics_PJ_Group06/tree/619c407bf50c85c70b661af11f837d7a74861fec/reports/p02)

## 2026-11-23 · P03 · 审核意见修复与回归

黄志成主责，开发助手据组内意见修复并交回复核。T01 手算、T02 的 P01 全量已验，正式清洗与多机仍待验。六项修复涉及 T03 观测范围、T04 可见性。

| 审核问题 | 修复与实测结果 |
|---|---|
| 样本假沉寂 | 自动发现或指定 `sample_manifest.json` 区分完整 cohort。5 个非 cohort 的假零 complete 周 63→0，有采样记 partial，无观测计数 null。12 个 cohort 与全量逐周一致。此版 before/complete/unknown/partial 为 529/264/193/17，锚点前状态见复审。 |
| 未来工作流 | 全局 cutoff 仅出已创建工作流，显式指定可出冷启动（has_prior_runs=false）。全量 672,364→206,141 行，59 个周一中 58 个有行，覆盖 11,377 个工作流。2025-08-11 无行，全局零先验行数 0。增添工作流不改旧截点键值。 |
| 可见结果 | 结果须 completed、结论非 null、更新早于截点。耗时与尝试仅用可见 completed。进行中/排队计活动、开放、耗时缺失。全量 attempts_known_count/total_attempts/retried_run_count 为 4,112,269/4,207,325/93,891，elapsed_known_count/missing 为 4,112,269/257。末截点 n_prior_outcomes 4,069,017，与独立复算一致。completed/skipped、in_progress、queued 三行例得活动 3、结果 1、跳过率 1.0，仅 completed 贡献耗时。 |
| 截点范围 | `load_cutoffs/build_asof` 要求仓库与路径逐行同空或同非空。两种部分为空均测试为 ValueError。 |
| 嵌套输入 | `resolve_input` 递归发现 Parquet，Hive 读取保留分区列。实测 `runs_clean/year=2026/month=01/part-00000.parquet`，P01 仍优先读 runs_input.parquet。 |
| 批次冻结 | 实读冻结清单，发布前复核目录成员、输入快照、样本清单与截点哈希。运行中新增分片或改写截点文件均拒绝发布，不留 p03-* 目录。 |

| 项目 | 此轮结果 |
|---|---|
| 回归 | 38 项通过（P01 5、P03 33），涵盖六项与手算例。 |
| 全量 | P01 全量 4,112,526 行，四表依次 11,396/15,332/672,364/206,141，11 项对账通过，CLI 56.6 秒。全量周状态与初版一致（含零运行 103,433，无 unknown）。 |
| 样本 | 747 个 run、17 个工作流，前三表 17/25/1,003 行，截点按可见工作流缩行。虚假零周已消除，锚点之前仍有周误记 before。 |
| 兼容与范围 | 接口版本升 2，隔开 v1 批次，依赖仍为 PyArrow 25.0.1、NumPy 1.26.3。样本用于冒烟；当时仍待正式清洗表与集群全量。 |

## 2026-11-23 · P03 · 复审三项边界修复

黄志成主责，开发助手修复。复查关闭未来工作流、两种半空截点键及仅 Hive 路径含主键的问题。

| 复审问题 | 修复与实测结果 |
|---|---|
| 锚点前状态 | `build_week_panel` 将非 cohort 有采样周记 partial，其余含锚点前均 unknown/null。对照全量，活跃周误标 before 由 11→0（含 108/123 次运行的周），假零周仍为 0。before/complete/unknown/partial 为 432/264/290/17，12 个 cohort 逐周一致。回归覆盖中段单锚点而全量此前有活动。 |
| 缺 status 列 | `read_runs/normalize_runs` 缺列即 ValueError，单元格空按 unknown。有结论、次数和更新时间的测试行在空 status 下得到已知结果 0、n_prior_known_attempts=0、耗时 null（旧值 300 秒）。 |
| 清单竞争 | 入口仅发现一次清单，读取层置 `auto_detect_manifest=False`。v3 参数 coverage 无清单为 null，有则记路径、字节、SHA-256，生成不同 ID。运行中清单出现、消失或改写均拒发。新增运行中创建清单测试，无 p03-* 残留。 |

| 项目 | 复审结果 |
|---|---|
| 回归 | 41 项通过（P01 5、P03 36），含三类边界及手算。 |
| 全量 | 四表逐表与 `291aa19` 相同（画像 11,396、周面板 672,364、截点 206,141），11 项对账通过。CLI 113.7 秒，前轮 56.6 秒，磁盘/负载不同。 |
| 样本 | 四表 17/25/1,003/457 行，清单覆盖已入批次。非 cohort 未观测周均 unknown，锚点前误标消除。样本约 1.4 秒。 |
| 范围 | 当轮仅用 P01 输入，UTC 小时结论与冒烟范围同上。[正式清洗表与多机验收](#p03-cluster) |

## 2026-11-25 · P02 中间版复跑（应用 0016–0019）

- 本机 `tests/test_p02_regression.py` 验转码路径隔离/同径拒绝、limit=1、源 SHA-256 不变、跨秒亚秒精度/时间反转及遥测失败标空。桩环境通过可运行项，4 个真实 PySpark 用例跳过，节点补测见下节。
- Spark 2.0.0 用 8 个执行器（各 2 核 / 1536m）读 `hdfs://10.176.62.230:9000/data/ghawtrace/runs_snappy`。清洗 0016/0017 均对回输入，保留 4,112,526、隔离 0。未完成 257（queued 176、pending 73、in_progress 8），sum_duration_sec/sum_elapsed_seconds 分别为 71835442134、71835442134.0。
- 同读 `p02_t03_run1/runs_clean`。cfgA_p200（0018）26.678 秒、219 任务、106,392 执行器毫秒、Shuffle 每向 3,751,208 字节；cfgB_p24（0019）21.387 秒、43 任务、66,126 毫秒、2,948,664 字节。均 10,302 行，哈希 `c9dfdb710b81664a2c3176aa118eb5d4db4035c3de6763df75813f3754acf2d8`。24 分区墙钟/执行器时间约降 19.8%/37.8%。[转码、集群提交和烟雾入口](README.md)

<a name="p02-revisions"></a>

## 2026-11-26 至 27 · P02 清洗、发布与遥测复审

- **字段与时间。** 仅按 run 主键、重复键、仓库、工作流路径、创建时间隔离；移除未定义变量，保留空 workflow_id/status。用整数微秒构造 UTC TimestampType 取代字符串，run3 的 18 个清洗分片过 P03 的 11 项检查。Spark INT96 在 Arrow 显示无时区 timestamp[ns]，按 UTC 解读；抽查真记录无亚秒，用合成例补验。
- **节点回归。** `verify_nullable_fields.py` 输入 4 行，保留 3、隔离 1（INVALID_WORKFLOW_PATH），unfinished 中空 status 1，空 status/结论各 1，10 项全过。`verify_time_precision.py` 读回落盘两列，跨秒 900001→100002 微秒得 0.200001 秒，同秒倒序 500000→200000 得 null，6 项全过。两脚本默认读同目录 clean_runs，CLEAN_RUNS_PATH 可覆盖。
- **不可变发布。** 回读 `batches/<token>` 的清洗与隔离表核数，写成功标记，再重写两表至 staging、写标记、重命名提升至 current；切换失败时由 backup 恢复。`inject_failure.py` 在 after_batch_clean_write、after_batch_success、after_stage_success、after_rename_current_to_backup 注入故障，核对 InjectedFault/阶段名、旧表可读及成功 token。input_corrupted、quarantine_missing、clean_shrunk 均被识别，quarantine_zero_ok 实读隔离表为 0，检查报告路径与两表行数。四故障与四对照均通过。[节点命令](README.md#p02-集群清洗与分区实验)
- **测试修复。** 按报告两表路径读回，暂缓被测 main 内 spark.stop，整列空 workflow_id 显式指定 StructType。清洗标记写 bytes，兼容 Python 2/3。测试从 ghawtrace/p02 加载，补齐类型桩，真实 import 探测 PySpark。本轮 58 项，54 过，4 项因需 PySpark 跳过。
- **遥测。** `evaluate_t05_evidence` 要求 Stage/Executor 接口均返回，有已完成 Stage、已完成任务数 > 0，至少一个非 driver 执行器完成任务。5 例涵盖空列表、HTTP 错误、无任务、无执行器、正例；evidence_breakdown 与内容摘要可分别复核。
- **最终入库报告。** 清洗应用 `0027`、`0028` 均保留 4,112,526 个唯一 run、隔离 0，257 个未完成 run 分布在 149 个工作流。耗时和 71,835,442,134 秒。压测 `0031`（200 分区）与 `0029`（24 分区）均产出 10,302 行、源表非空日志 run 数 561,367，结果摘要 `c9dfdb710b81664a2c3176aa118eb5d4db4035c3de6763df75813f3754acf2d8`。耗时 30.410/21.607 秒、累计执行器 95,252/68,074 毫秒、Shuffle 每向 3,752,768/2,948,985 字节，均无溢写。[清洗一](reports/p02/p02_t03_run1_report.json) · [清洗二](reports/p02/p02_t03_run2_report.json) · [200 分区](reports/p02/p02_t05_p200_report.json) · [24 分区](reports/p02/p02_t05_p24_report.json)

## 2026-11-27 · P02-T04 全量日志覆盖验收

万明浩交付 P02-T01/T02/T03/T05。P02-T04 改由刘陈昱交付 `ghawtrace/p02/coverage.py`、故障样例及[全量报告](reports/p02/p02_t04_coverage.json)。P03-T02 黄志成主责，刘陈昱协作集群实现与清洗表对账。P06 日志解析、指纹由张锦稷承接。

流读成功 P01 批次的 run，核 TAR SHA-256，按成员头对账 ZIP 键、仓库、大小和重数。SQLite 将全体 run 左连去重覆盖 run，按 UTC 创建月 × 原始 event 汇总，保留零覆盖组。ZIP 正文归 P06。[复跑](README.md#p02-日志覆盖审计)

| 模式 | TAR | ZIP | 带日志 run / 全部 run | 覆盖仓库 / 总仓库 | 覆盖工作流 / 总工作流 | 月 × 事件组 |
|---|---:|---:|---:|---:|---:|---:|
| full | 92 | 30,427 | 30,393 / 4,112,526（0.7390%） | 92 / 2,969 | 475 / 11,396 | 188 |
| sample | 92 | 294 | 291 / 747（38.9558%） | 11 / 14 | 14 / 17 | 27 |

两种模式的重复键、孤立 ZIP、错仓、空/非法成员、索引多出/缺失均为 0。样本含归档锚点，覆盖率仅描述样本。合成测试另验多 attempt、无日志组、重复键、孤立和错仓的计数及失败状态。

<a name="p03-cluster"></a>

## 2026-11-27 · P03-T02 正式清洗批次与集群画像验收

黄志成主责画像定义、四表、样本边界与截点可见性；刘陈昱协作 Spark 2 画像、逐列对账、集群复跑和时间列读取。读取万明浩 P02-T03 固定批次 `app-20261125190005-0027_8644c332` 的 `_SUCCESS` 与 36 个清洗分片；节点与独立 Python 3 参考输入的分片 SHA-256 相同，共 4,112,526 个唯一 run。

| Spark 应用 | node2 / node3 / node4 实际聚合工作流数 | 全量对账 |
|---|---|---|
| `app-20261126233940-0035` | 3,293 / 5,627 / 2,476 | 24 分区，11,396 × 106 = 1,207,976 个单元格，差异 0。[首跑](reports/p03/p03_t02_acceptance.json) |
| `app-20261126234418-0036` | 2,422 / 5,203 / 3,771 | 相同固定输入；以整秒和小数部分拼出整数微秒再聚合，逐列差异 0。[复跑](reports/p03/p03_t02_repeat.json) |

按仓库、路径核键集和空值；整数、布尔、字符串、UTC 日期与时间精确比，浮点绝对/相对容差各 1e-12。用 Worker 分区及工作流数验多机；合成例覆盖单节点、重复键、null 换零、摘要不符和微秒边界。

PyArrow 四表依次 11,396/15,332/672,364（59 周）/206,141 行，11 项对账通过，重跑复用。四表、manifest 与审计报告发布 HDFS，四表及 manifest 下载比对逐字节一致。[地址与复跑](README.md#组员取用已验收的全量表)

Spark 2.0.0 把 Arrow 五列 TIMESTAMP_MICROS 读为 bigint，入口复用 P02 整数微秒转换，在 UTC 下恢复 timestamp。实机四表行数和五列极值均与 PyArrow 一致，精度与空值边界脚本通过。[HDFS 读回](reports/p03/p03_t02_hdfs_readback.json)

以 P01 全量重建四表，对比 P02 固定输入。周面板、截点表逐字节一致，事件明细按仓库、路径、事件排序后逐列一致。画像 105 列逐值相同，101 个工作流的事件熵受求和顺序影响，最大绝对差 ≤ 4.45 × 10⁻¹⁶，容差 10⁻¹²。跨物理分片按业务键比对。

本机 Python 3 共 65 项，61 过、4 项因缺 PySpark 跳过。课程 Spark 2.0.0 实跑 `verify_nullable_fields.py` 10 条、`verify_time_precision.py` 6 条断言，全过。

## 2026-11-27 · P03 交付后的全仓文档复核

原稿 `git show 71e2173:文件名`。在 P03 分支保留验收、实验、归属及课程索引，区分三轮 P02 压测，修正周状态优先级、Spark 2 读表及 P04 轮廓系数版本。

当轮查 37 个跟踪文件（8 份 JSON），34 项编号、状态、验收原文相同。重建样本（747 run、294 attempt）的清单与两表、全量覆盖及集群第二轮本地对账报告均与旧产物逐字节相同。65 项测试 61 过、4 项需 PySpark 跳过，多机证据取已保存产物。

## 2026-11-27 · P05-T01 运行级异常评分与全量复算

刘陈昱主责，Codex 协助实现验收。`codex/p05` 基于已验 P03 的 `bcbc6e9`。交付[评分作业](ghawtrace/p05/score_runs.py)、[独立 Python 复算](ghawtrace/p05/verify_scores.py)、[边界测试](tests/test_p05.py)与[验收报告](reports/p05/p05_t01_acceptance.json)。[复跑](README.md#p05-run-scores)

P02 不可变批次 `app-20261125190005-0027_8644c332` 的 36 片清单 SHA-256 为 `9336296a13f20f345c351f2b27d2d0499c8a98d8529be20ca17f2bc5b1620a91`，与 P03 一致。按工作流重分区、分区内按最终更新时间和 run ID 排序，缓存最近 64 个历史值及并列时刻候选。每项需 5 个有效值，耗时精确中位数/MAD 配一秒下限，重试用平滑尾频。[公式](technology_stack.md#p05-scoring)

| 作业 | 模式与实测结果 |
|---|---|
| `local-1795764252267` | 747 个共用目标使用完整工作流历史，683 个可评分、63 个历史不足、1 个跳过。 |
| `local-1795764260209` | 24 分区，全量输出 4,112,526 个唯一 run。1,655,639 个可评分，2,410,478 个跳过，46,152 个历史不足，257 个未完成。输入与落盘输出双向键差均为 0。 |
| `local-1795764284001` | 17 分区，全量键、计数及原因分布一致。按 run ID 排序读回两次输出，比较 4,112,526 行 × 20 个业务字段（含键与时间列），差异 0。 |

本机正式表在 `.local/p05-work/accepted/full/p05-local-1795764260209-ea5ef212ce78/run_scores/`，manifest 在该表的上一级批次目录。

从同工作流清洗记录独立筛截点前已完成的 run，用标准库中位数复算 747 个样本加下表 4 例。751 个目标的分项、分母、时间边界、原因及总分均一致，浮点绝对/相对容差各 1e-12。例名描述无真值数据的评分分布。

| 案例 | run ID | 可复算结果 |
|---|---:|---|
| 正常对照 | 17163501121 | 已知耗时 10 条，目标和历史中位数均 104 秒，MAD 40 秒，两项得分均为 0。 |
| 耗时突增 | 17217234886 | 12 条历史中位数 48 秒，MAD 17.5 秒，本次 467 秒、1 次 attempt，耗时及综合分 0.941688。 |
| 零 MAD | 17250060936 | 5 条历史中位数及 MAD 均为 0，本次 384 秒，使用一秒下限得 384/385 = 0.997403。 |
| 平台重试 | 17597895427 | 16 条历史均少于本次 2 个 attempt，重试分 16/17 = 0.941176，高于耗时分 0.699144。 |

Spark 4.0.1 `local[4]`、CPython 3.12.14、JDK 21 下 69 项全过，覆盖同微秒、追加未来数据、工作流隔离、超窗、跳过、缺分项。4 个旧 P02 用例初因执行器无法导入 clean_runs 失败，在 `PYSPARK_SUBMIT_ARGS` 加 `--py-files ghawtrace/p02/clean_runs.py` 后通过。当时 node1 可达、公钥登录失败，后用密码实机验收。P08 整体复跑见 12 月 2 日记录。

## 2026-11-27 · P05-T01 课程集群复核与交付

刘陈昱据教师群通知确认腾讯文档分组 IP 与密码登录方式，Codex 协助 SSH 登录第 6 组 `root@node1`，实测 Spark 2.0.0、Python 2.7.5。[登录入口](README.md#登录课程集群)

评分脚本沿用 `1a2e3cd`，SHA-256 为 `b9431a1d00ea5ac6aea7e14eeaffb17749e3794ea8c761298fe5c6f538315d41`。36 片 HDFS 固定输入摘要同上，样本读完整相关历史。样本成功后旧 Bash 在 nounset 下展开空数组退出；修正提交命令后，同脚本、同输入完成全量及复跑。

| 集群作业 | 分区 | node2 行数 | node3 行数 | node4 行数 | 最终行数 |
|---|---:|---:|---:|---:|---:|
| 样本 `app-20261127010935-0037` | 24 | 262 | 432 | 53 | 747 |
| 全量 `app-20261127011053-0038` | 24 | 1,077,823 | 1,943,744 | 1,090,959 | 4,112,526 |
| 复跑 `app-20261127011249-0039` | 17 | 907,805 | 2,209,018 | 995,703 | 4,112,526 |

Worker 落盘行数与清单相符，两次全量的输入/输出双向 run ID 差均为空。集群双跑及跨本机比较 4,112,526 行 × 20 个业务字段，另独立复算 747 + 4 个目标，差异均为 0。本机报告重建字节一致，69 项回归通过。三个合成反例检出虚报节点、单机冒充多机、跨环境改分。[命令与 HDFS 取表](README.md#p05-run-scores) · [集群报告](reports/p05/p05_t01_cluster_acceptance.json)

node1 的独立 Spark 2.0.0 `local[1]` 实读正式 HDFS 表，4,112,526 行且 run 均唯一，四列 UTC timestamp 极值与 PyArrow 一致。最后创建于 9 月 21 日，有 3,729 个 run 的 `score_at_utc` 晚于此创建时刻（3,710 个 scored、19 个 unscored），最晚 10 月 17 日 04:33:42 UTC。时间回放以该列判断时点，再按评分状态取可用分数。[HDFS 读回](reports/p05/p05_t01_hdfs_readback.json)

## 2026-11-27 · P05-T01 交付后的全仓文档复核

沿用 `codex/p05` 核 43 个跟踪文件、11 份报告，压缩六文档。原稿 `git show bd7aeea:文件名`。34 项验收原文、状态均保留。修正 T01 固定输入、创建/评分时点、Spark 时间类型、本机环境与清洗报告路径。两轮入库清洗 JSON 的表路径指 current；现行 clean_path/quarantine_path 指不可变批次，另列 current_*。

本机 69 项全过。重建 P01 样本（747 run、294 attempt），清单及两表字节一致；重建 P03 样本和全量，11 项对账均过，全量四表字节一致。重算 P02 全量覆盖，并以已存多机输出复算 P03 第二轮、P05 集群双跑与跨版本验收，三份报告字节一致。固定批次 P05 样本实跑 747 行 × 20 个业务字段，与本机验收样本逐键一致。

## 2026-11-27 · P05-T01 节点分组复核与课程索引

Codex 核 20 份周课件（17 PPTX、3 PPT、727 页）及项目课件第 4–6 页，按原页码对照列投影、计数窗口和交互查询；当时 P04 聚类、P08 查询待做。165 原片页脚均为 19 列、Parquet 2.6、ZSTD，合计 4,112,526 行。[课程索引](technology_stack.md#课程资料与查阅路径)

P05-T01 原验收只核 Worker 总数，两节点互换状态、原因仍可通过。改为分批按 Worker、状态、原因计数并与清单对账，新增等总数错配回归。70 项测试通过。以保存的三节点样本、全量、复跑分别核 12/21/21 组；两次全量各 4,112,526 行，跨版本 20 个业务字段、751 个独立目标均一致，重建报告逐字节相同。[验收命令](README.md#p05-run-scores) · [集群报告](reports/p05/p05_t01_cluster_acceptance.json)

## 2026-11-27 · P05-T01 分组验收后的全仓复核

Codex 在 `codex/p05` 核 43 个跟踪文件。六文档原稿见 `git show d5c508a:文件名`。34 项验收及状态逐行保留（17 项完成）。补明 P03 必需列、截点时间别名及初版可见性，区分四表生成与集群画像复算。固定输入中 P02 空结论与 P05 非 completed 各 257 行，逐行差异 0。

本机 70 项测试通过。由课程原件重建 P01 样本，清单及两表逐字节一致；从固定清洗批次重建 P03 全量，11 项对账通过，四表逐字节一致。P02 全量覆盖、P03 集群两轮、P05 本机及跨版本验收共五份报告重建后与入库文件逐字节一致。另核对 P03/P05 两份 HDFS 读回报告的行数与时间极值。多机对照取已保存的课程集群产物。

<a name="p04-clustering"></a>

## 2026-11-28 · P04 无监督聚类、课程集群全量验收与原型核验

季雨昊完成 P04-T01–T03。P03 正式 HDFS 批次 `p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2` 的 `workflow_profile.parquet` 有 11,396 行 × 106 列，2,053,815 字节，SHA-256 `885f0a652cce6c5effe25ff4f7b91e5ed141a3a127d215f09df0a1ea9d33231e`。

**样本与特征。** 1,186 个 `run_count == 1` 工作流（10.41%）在输出中记 `cluster_id = -1`、`isolated_single_run`、`run_count_eq_1_no_interval_or_rhythm`，保全 11,396 个键。10,210 个多运行工作流取 10 维特征。对 `run_count`、`interval_median_seconds`、`elapsed_median_seconds` 做 `log1p`；`active_day_rate`、`failure_rate`、`skipped_rate`、`hour_entropy_bits`、`night_share_utc`、`schedule_share`、`webhook_share` 用原尺度。15 维方案含稀疏 `retry_rate`，最大标准化绝对值 15.57；10 维稳定，最大值 5.52。仅 `failure_rate` 缺 890 个值，用变换后精确排序中位数 1.0 填补，按 `ddof=1` 标准化。

**集群适配。** node1–4 的 Python 2.7.5 均缺 NumPy，导入 `pyspark.ml` 报 `No module named numpy`。Spark 2.0.0 的 `StandardScalerModel.transform(withMean=True)` 不支持 `VectorAssembler` 的 `SparseVector` 行。[spark_cluster.py](ghawtrace/p04/spark_cluster.py) 经 Py4J 调 JVM MLlib 的 `VectorAssembler`、`StandardScaler.fit`、`KMeans`；在 Spark SQL 中生成标量 `z_<feature>` 再组装 `scaled_features`。按 `--partitions` 重分区、缓存，设 `spark.locality.wait=0s`。每个 `(k, seed)` 用 `seed * 1000 + r` 确定性启动 `n_init=5` 次，取最小 WSSE。

**K 与跨引擎比较。** 网格 `K ∈ {4,5,6,7,8} × seeds ∈ {42,102,202}`。对 Spark 2 的 `grid_assignments`，用 scikit-learn 1.6.1 精确算欧氏轮廓系数、跨种子 ARI，与本机 scikit-learn（`n_init=10`）对照。

| K | Spark 2 轮廓均值 | Spark 2 跨种子 ARI 均值（最小） | Spark 2 平均 WSSE | sklearn 轮廓均值 | sklearn 跨种子 ARI 均值 | 最小簇规模（Spark2 / sklearn） |
|---:|---:|---:|---:|---:|---:|---:|
| 4 | 0.2072 | 0.8048 (0.7072) | 59,227.2 | 0.2307 | 0.9352 | 1,343 / 1,138 |
| 5 | 0.2041 | 0.5644 (0.3876) | 53,592.7 | 0.1998 | 0.9355 | 1,136 / 1,137 |
| **6** | **0.2230** | **0.6557 (0.4847)** | **48,914.2** | **0.2316** | **0.9964** | **711 / 1,041** |
| 7 | 0.2305 | 0.7717 (0.6575) | 45,084.9 | 0.2380 | 0.9896 | 710 / 710 |
| 8 | 0.2472 | 0.9139 (0.8736) | 42,001.6 | 0.2457 | 0.9140 | 384 / 385 |

Spark 2 三组 `K=6` 结果中，`seed=42` 的 WSSE 最低（48,738.1，轮廓 0.2317），102 接近（48,738.2，0.2316），202 落入较高局部极小值 49,266.3。主种子 42 与 scikit-learn 跨引擎 ARI 0.9948，三 Worker 产出六簇，每簇 1,043–3,272 个工作流。K=8 最小簇 384，K=6 主种子各簇均占全体 >9% 且原型清晰，故取 `K=6, seed=42`。[选型报告](reports/p04/p04_k_selection.json)

**三 Worker 与跨引擎验收。**

| 集群作业 | 分区 | node2 行数 | node3 行数 | node4 行数 | 最终行数 | 与主运行 ARI / 一致率 |
|---|---:|---:|---:|---:|---:|---|
| 全量 `app-20261128094503-0046` | 24 | 1,838 | 6,853 | 2,705 | 11,396 | 主基准（`K=6, seed=42`） |
| 复跑 `app-20261128095355-0047` | 17 | 2,023 | 6,434 | 2,939 | 11,396 | ARI `0.9896`（`10,165/10,210 = 99.56%`） |

`verify_clusters.py` 核 11,396 个 `(repo_id, workflow_path)`，双向键差 0，单次运行集合相同，标准化矩阵最大绝对误差 1.84e-11（< 1e-9）。Spark 2 与本机 scikit-learn 的 ARI 为 0.9948。node1 的 Spark 2 `local[1]` 从 HDFS 正式批次 `hdfs://10.176.62.230:9000/data/ghawtrace/group06-p04-20261128/full/p04-app-20261128094503-0046-04d83a2a84d4` 实读 11,396 行，检查全过。[集群验收](reports/p04/p04_cluster_acceptance.json) · [HDFS 读回](reports/p04/p04_hdfs_readback.json)

**行为原型核验（`K=6` + 单次运行隔离组）。**

| 簇 | 数量（占比） | 原型名称 | 核心原始单位中位数 | 代表工作流（`repo_id` / 路径） |
|---|---:|---|---|---|
| 0 | 3,272 (28.71%) | 日常定时高失败短任务 | `runs=45, adr=1.0, int=86,387s, elap=45s, fail=1.0, sched=1.0, night_utc=0.0` | `126535134` `.github/workflows/code-simplifier.lock.yml` |
| 1 | 1,720 (15.09%) | Webhook事件驱动常规耗时低失败任务 | `runs=14, adr=0.5, int=2,143.5s, elap=248.8s, fail=0.176, web=1.0` | `1166198353` `.github/workflows/build-failure-analysis.lock.yml` |
| 2 | 1,618 (14.20%) | 高频日常定时较长耗时混合结果任务 | `runs=145, adr=1.0, int=86,342s, elap=298s, fail=0.379, sched=0.996` | `1306645800` `.github/workflows/docs-sync.lock.yml` |
| 3 | 1,374 (12.06%) | 低频周期性定时高失败任务 | `runs=10, adr=0.158, int=604,819s, elap=95.3s, fail=1.0, sched=1.0` | `1223582292` `.github/workflows/stale-issues-investigator.lock.yml` |
| 4 | 1,183 (10.38%) | Webhook高频触发且高跳过短任务 | `runs=146, int=626.5s, elap=2.0s, skip=0.912, web=1.0` | `1077889760` `.github/workflows/smoke-playwright-docker-sbx.lock.yml` |
| 5 | 1,043 (9.15%) | UTC深夜定时高失败任务 | `runs=14, int=86,463s, elap=87s, fail=1.0, night_utc=1.0 (UTC 00–05), sched=1.0` | `1351814865` `.github/workflows/smoke-github-claude.lock.yml` |
| -1 | 1,186 (10.41%) | 单次运行（观测期仅见1次） | `2025-08-14 to 2026-09-21 UTC` 观测窗口内仅见 1 次，无间隔统计 | `14648766` `.github/workflows/flaky-fix-verifier.lock.yml` |

边界例 `818331198 .github/workflows/pydantic-ai-ui-security-review.lock.yml` 属簇 4（`d1=4.3418`），次近簇 1（`d2=4.4397`、`distance_ratio=0.9779`、`silhouette_sample=-1.69e-5`）。高频 Webhook（`runs=7592, elap=23s`）、`skipped_rate=0`、`failure_rate=0.026` 使其位于两簇交界。[原型报告](reports/p04/p04_prototypes.json)

本机验 `cluster_pipeline.py --mode sample`（30 条，15 条单次运行）。[test_p04.py](tests/test_p04.py) 新增 5 项全过，含合成多簇、单次隔离、缺值/零方差、边界样本、篡改。全仓 `unittest discover -s tests -v` 共 75 项，69 过，4 项缺 `pyspark` 跳过，2 项 `test_p02_coverage` 因 Windows 缺 `D:\Downloads\tzdata` 报错；P02 代码未改。

## 2026-11-30 · P04 PR 审查修订

刘陈昱委托 Codex 复核 `de60d5c`、`da63d82`，随后修订、复验六项。

1. **T01/T03 数值。** [verify_clusters.py](ghawtrace/p04/verify_clusters.py) 验 `standardized_features`、中心与距离非空且 `math.isfinite`；用参考标准化向量及 `canonical_centers_scaled` 独立复算最近/次近中心和距离、`boundary_margin`、`distance_ratio`，拒绝负距离及 `NaN/Inf`。
2. **T01/T02 键与参数。** `_validate_cluster_rows` 在建映射前核主跑、复跑、本机对照的总行数、唯一键集及单次运行集合，三者须有相同 `selected_k`、`primary_seed`。
3. **T01 复用。** [cluster_pipeline.py](ghawtrace/p04/cluster_pipeline.py) 在复用及并发异常时核 `status=success`、`batch_id`、全部输出清单和字节数，缺 `workflow_clusters.parquet` 或大小不符报错。
4. **T03 命名。** [spec.py](ghawtrace/p04/spec.py) 用中位门限支撑触发源、频率、耗时、失败率命名。`cluster_pipeline.py` 从 `first_seen_utc`、`last_seen_utc` 推导 `observation_window_utc`，全量为 `2025-08-14 to 2026-09-21 UTC`。
5. **共享节点。** [README](README.md#p04-clustering) 改用 `mktemp -d` 建私有 `$BUNDLE` 避免共享 `/tmp` 冲突，同步[计划](plan.md)及[历史](history.md#p04-clustering)最低 WSSE 表述。
6. **复审。** [本机程序](ghawtrace/p04/cluster_pipeline.py) 纳 `LOCAL_FORMAT_VERSION=2` 入 `batch_id`，在旧 `.local/p04_local` 根另发 `p04-local-63379827388a`，二跑 `reused=true`，保留 `p04-local-88627a238c88`。[核验程序](ghawtrace/p04/verify_clusters.py) 要求主跑与复跑的路径、`application_id`、`output_uri` 均不同；正式 `mode=full` 主网格至少 3 个 K，各至少 3 个种子，`grid_assignments` 列全覆盖。

重跑 `cluster_pipeline.py`、`verify_clusters.py` 更新全量报告。正式批次过全部新校验（`max_distance_diff=1.58e-11`、`max_margin_diff=1.44e-11`、`max_ratio_diff=6.66e-12`、`local_batch_id=p04-local-63379827388a`）。[test_p04.py](tests/test_p04.py) 7 项全过，覆盖 `NaN/Inf`、`-5` 距离、`margin/ratio` 篡改、复跑/对照重复键、同作业冒充复跑、主网格不足、就地升级复用、残缺批次、原型命名反例与动态观测期。

<a name="p05-lifecycle-acceptance"></a>

## 2026-11-30 至 12-02 · P05-T02 生命周期检测与 T03 时间回测

龙启波主责、开发助手实现，刘陈昱与 Codex 复审。开发机用 PyArrow 跑 T02/T03 全量，取 P02 清洗 `app-20261125190005-0027_8644c332`、P03 `p03-76f186f2…` 的 `workflow_week`/`workflow_asof` 及刘陈昱 T01 的 4,112,526 条评分。T01 三 Worker 验收见上节。[复跑命令](README.md#p05-t02t03-生命周期区间与回放) · [T02 报告](reports/p05/p05_t02_acceptance.json) · [T03 报告](reports/p05/p05_t03_acceptance.json)

### 验收经过

表列摘要前八位，完整批次前缀为 `p05-lifecycle-`（T02）、`p05-backtest-`（T03）。用 `git show <代码提交>:reports/p05/p05_t03_acceptance.json` 查旧版。

| 日期 / 提交 | T02 / T03 / T03 检查数 | 该轮发现、修订与验收 |
|---|---|---|
| 11-30 · `d585cf3` | `c8d5f68d / 5c1ae266 / 7` | 经两轮审查，比较 P03 清单与回执的成功状态、批次、周表行数/字节及可用摘要。批次不符、失败清单、缺必要摘要均有反例。按 T01 清单和 P02 token 检查实际评分行数与唯一 run ID。评估窗延伸至最后完整周，强制 as-of 的存在、唯一键、期望键集与计数。T03 逐个记录并在复用时核对输出 SHA-256。 |
| 11-30 · 同轮判读 | 同上 | 盲审表加 `sample_key`，分组与 `pair_id` 只存独立 key。区间按类型、长度逐槽匹配，旧标记须仍在本轮报警集内，移动窗口有回归。旧版 40 个标记、13 个对照可用，18 个曾暴露分组的旧裁决被弃用，新抽 18 个对照。100 个 run 裁决按 `run_id` 迁移。重复 ID、重复样本均拒绝。首次输出写本地，正式命令用 `--previous-interval-review`、`--previous-interval-key`、`--interval-verdicts`、`--run-verdicts`。`.gitattributes` 为 `*.py`、P05 的 CSV/JSON 固定 LF。 |
| 12-01 · `9446c28`、`7773708` | `c8d5f68d / 49b6540d → 7cb83885 / 8` | `read_verdicts` 从可见的仓库、路径、类型、窗口重建区间键，运行键须等于 `run:<run_id>`。迁移时核 CSV/key 的身份及 review ID 集合。T03 要求 T02 已核验、P03 批次相同。`--expect-p03` 核周表和 as-of 的 SHA-256、字节，`asof_check` 与清单已有的 as-of 摘要须与回执相符。新检查为 P03 上游链。 |
| 12-01 · 同轮窗口与对照 | 同上 | 逐工作流核评估周。前版拒绝全部 partial；后版实比面板首末周，允许 complete、before_first_observation，以及有正运行数的 partial，拒绝缺行、unknown 和零/空 partial。已配对旧对照保留原配对，原标记消失记 `pinned_pair_replaced` 并重抽，旧工作流消失也重抽。逐对检查同工作流窗口交叠（含嵌套）、长度与未匹配槽。状态依判读进度分 awaiting_review、partial、success，正式报告要求完整判读且有评分。 |
| 12-01 · `9d6a0a1` | `616d6ac1 / 416d6348 / 9` | T02 纳 P02 来源入上游记录、指纹与复用检查，T03 交叉核 P03 回执、T02 清单和 T01 评分来源。P03=A/T01=B 失败，探索批次补回执后另建批次。旧对照 `control_source` 按最终配对双方仓库、工作流重算。P03 回执原 CRLF 摘要 `9126e121…`，规范化 LF 为 `5cbbfb19…`，修复跨平台批次差异。P03 CSV/JSON 和 Markdown 约定 LF。 |
| 12-01 · `a0cf223` | `43009afc / 8fb6ad6e / 9` | T02 的 `upstream_evidence` 使用清单或回执时强制非空 `p02_batch`，无二者可作 `verified=false` 探索。补清单/回执缺 P02、篡改 T02 复用批次上游、T03 缺 P02 的回归。新 T02 校验改变代码摘要，区间、报警及当轮判读一致。整理 `.gitignore`、`requirements.txt` 和 5 份 P02 报告的 CRLF 差异，按 LF 检出。 |
| 12-01 · `8208fd6` | `43009afc / 2eb51117 / 9` | 同步复跑的区间 v2 key（修正 7 个以前误标为同工作流的对照，SHA `a8e5513a…`）和参数报告的 `lifecycle_pipeline.py` 摘要（`8f09ab30…` → `c4fe91c3…`）。T03 指纹和复用检查纳入评分文件摘要与清单，分数相同而评分器版本变化时另建批次。P01 的 747-run 样本经 P03 生成的清单无 SHA，单独复制周表运行 T02 得 22 段、`verified=false`，T03 以原样本目录运行因 59 个 unknown 工作流周在出表前退出。正式验收用完整批次与 `--expect-p03`。 |
| 12-02 · `a57a4f4` | `43009afc / 891405d3 / 9` | 原正式 T01 清单只删 `scorer_sha256`，同一全量及已填判读仍签出成功且摘要为 null。先补缺失/空值拒绝和有效版本切换回归。 |
| 12-02 · `99d31f5`、`65dc3b6` | `43009afc / bf48b388 → 2c292f6e / 9` | 按下节重判，CSV 写入 CRLF 后的摘要不适用于 LF 检出。用 LF 正式判读表重跑得后一个批次，统计相同。 |
| 12-02 · `b002d28` | `43009afc / d6fe459c / 9` | 上轮只验非空，三个空格的正式清单仍可通过，600 行样例还接受 JSON 布尔值。按 T01 输出改验 64 位十六进制字符串，覆盖缺失、空白、非字符串、过短/过长和非法字符，用两个有效摘要验证版本切换。 |

正式 P03 周表、as-of 摘要分别为 `d4310669…`、`a63224e0…`。评估起点对照 7,161 个有历史的工作流，缺/多/重复/不符均为 0。11,396 个工作流 × 12 个评估周的 136,752 格都有记录，最后一周 11,377 个为 complete，19 个为首次观测前。

### 盲审沿革与最终结果

修正配对和输入校验后，原 71 个区间身份相同。40 个标记含沉寂、突发各 20 个；突发全配上，沉寂匹配 11、缺 9。31 个对照来自 29 个工作流（2 个重复），重叠和配对长度不符均为 0，15 个证据不足。主比较取可判断子集，全体另计。早期阳性为标记 35/40（87.5%）、对照 6/31（19.35%，差 0.6815）；可判断对照 6/16（37.5%，差 0.5）。纠正配对来源后为同工作流 3/8、跨工作流 3/23。

- **首轮混评。** 预填旧裁决后，18 个新对照全空。与各自配对的 18 个标记混排，36 行空裁决送审，据独立 key 仅回填 18 个对照。首次重判为真实变化 3、正常节律 6、证据不足 9，与原正式表一致。送审/原回填/key 摘要为 `debb46cb…`/`f205b3c0…`/`d2c6b9a4…`。Excel 日期如 `2026/7/6`，按样本键恢复 ISO 日期，36 行身份均相符。[首轮送审表](reports/p05/p05_t03_interval_rereview.csv) · [首轮 key](reports/p05/p05_t03_interval_rereview_key.json)
- **恢复观测列并重判。** Excel 将 X0001、X0007、X0008、X0022、X0023、X0035 六个干扰项的 10 个周序列改写为千分位大数，36 行布尔值转大写。按 `review_id` 从原表恢复观测列，仅回收裁决、备注，回填摘要为 `bcfea273…`。12 月 2 日判读者确认六项在界面显示为 `1,523,274,921,…` 一类大数，18 个对照正常，改用全列文本的本机 `.local/review_intervals_rereview2.xlsx` 重做 36 行混评。新送审/回填/key SHA 为 `6c1e8fcf…`/`2a1a8a88…`/`acdd1551…`，观测列全同。18 个计分对照为真实变化 2、正常节律 7、证据不足 9。71 行仅 I0059（仓库 `1012578964` 的 `.github/workflows/knowledge-graph-validation.lock.yml`，2026-06-29 至 08-10 的突发窗口）从真实变化改为正常节律；另 17 个重判对照和沿用的 53 行裁决不变。[首轮重建回填](reports/p05/p05_t03_interval_rereview_filled.csv) · [重新送审](reports/p05/p05_t03_interval_rereview2.csv) · [重新回填](reports/p05/p05_t03_interval_rereview2_filled.csv) · [独立 key](reports/p05/p05_t03_interval_rereview2_key.json)
- **最终比较。** 区间标记阳性 35/40，对照 5/31（16.13%，差 0.7137），同/跨工作流各 3/8、2/23；可判断对照 5/16（31.25%，差 0.5625）。评估窗 801,897 个可评分 run 中取高分 50 个、随机 50 个，阳性各 50/50、11/50（差 0.78）。判读限单人小样本，恢复报警另计回放次数；run 级未扫描 T01 得分阈值。[正式区间判读](reports/p05/p05_t03_interval_verdicts.csv) · [区间键](reports/p05/p05_t03_interval_review_key_v2.json) · [运行判读](reports/p05/p05_t03_run_verdicts.csv) · [运行键](reports/p05/p05_t03_run_review_key_v2.json)

### 检测、参数与运行环境

T02 正式 11,044 段，检出沉寂 2,515、突发 594、恢复 202，其余含低支持、未达阈值及单周尖峰。合成例沉寂起点检出 200/200（延迟中位 3 周）、恢复 100/100（0 周）、突发 94/100（1 周）。稳定序列误报每工作流年 217/800 = 0.27125；实际工作流另有持续中、已关闭和观察边界三类案例。[基准程序](ghawtrace/p05/lifecycle_benchmark.py) · [逐类结果](reports/p05/p05_t02_acceptance.json)

T03 依次以 2025-08-11、2026-03-30、2026-06-29、2026-09-21 定义左闭右开的基线、调参、评估窗（33/13/12 周）。调参表 15 行，无配置同时满足沉寂延迟中位数与稳定误报目标，保留冻结参数。评估期逐周复现 1,095 个沉寂、339 个突发和 127 个恢复报警；截至最后完整周，1,020 个报警沉寂段、79 个突发段仍为右截尾。原 `silences_low_support_at_evaluation_start` 混入全期计数。拆开统计后，低支持沉寂段全期共 4,951 个，评估起点当周新开始 101 个，覆盖该周 2,200 个。独立参数证据检验 36 个单参数候选、15 类合成场景各 400 个种子，无严格占优者。最坏种子误报从误用的最小值 `stable_min` 改取最大值 `stable_max`。冻结值与 `baseline_active_weeks=20` 同为 1.1071，`all` 升至 1.3571，两者整体误报均升高而被淘汰。评估窗报警用于描述。[回测代码](ghawtrace/p05/backtest.py) · [参数证据](reports/p05/p05_t03_parameter_evidence.json)

开发机 Windows 11、CPython 3.12.10、PyArrow 25.0.1，命令 `python -m unittest discover -s tests`。各版默认缺 tzdata、PySpark，18 个时区错误、4 个 PySpark 跳过。在本地忽略目录安装 tzdata 2026.6 后，时区用例全过，项目依赖不变。

| 版本 | P05 三模块通过数 / 全仓用例数 | 全仓完成情况 |
|---|---|---|
| `d585cf3`、`7773708`、`9d6a0a1` | 分别 57/127、65/135、69/139 | Windows 默认结果如上。审查环境对 `7773708` 全量复跑，131 过、4 跳。 |
| `a0cf223` | 72/142 | Windows 默认 120 过、18 错、4 跳。审查环境 138 过、4 跳。旧记录曾误写审查仅做静态编译，实际跑了全量回测与全仓测试。 |
| `8208fd6` | 73/143 | Windows 默认 121 过、18 错、4 跳。用 `.local/audit-2026-12-01/deps` 的 tzdata 复测及审查环境均为 139 过、4 跳。 |
| `a57a4f4` 至 `b002d28` | 74/144 | Windows 默认 122 过、18 错、4 跳。隔离 tzdata 下 140 过、4 跳。历史 Windows 全仓输出位于开发机 `.local/full-tests-2026-12-01.txt`。 |

### 2026-12-02 · P05 阶段交付

北京时间 14:55，PR #6 将龙启波的 `b002d28` 合入 `codex/p05`（`9ce9518`）。刘陈昱负责 T01 与交叉复核，龙启波负责 T02/T03。该轮六文档原稿见 `git show 9ce9518:history.md`。P04 交付与验收记录经 PR #3 入主仓，固定于 `main` 合并提交 `d651928`。[P05 合并记录](https://github.com/lcy0121/Big_Data_Analytics_PJ_Group06/pull/6) · [P04 交付记录](https://github.com/lcy0121/Big_Data_Analytics_PJ_Group06/blob/d6519283343c161f3f9b757dc8ba1f6153d6bb1c/history.md)

本轮 Codex 受刘陈昱委托逐项核对 P05 的 68 个受控文件、34 个计划小项及 P04 主仓证据。macOS、CPython 3.12.14、PySpark 4.0.1、Java 21 首轮有 4 个 Spark 用例在 Worker 导入 `clean_runs` 时失败。按 README 将 `ghawtrace/p02` 和仓库根目录加入 `PYTHONPATH` 后，144 项全过。按固定全量输入复跑 T02、T03 与参数实验，三份报告除运行环境字段外均与入库结果相同。教师原材目录及其同名 ZIP 均由 Git 忽略。

### 2026-12-02 · P04 与 P05 主仓合并复核

Codex 受刘陈昱委托在 `d651928` 与 `754d18f` 的合并工作树实跑本机 151 项，全过。由固定 P03 画像重建 P04 全量本机批次 `p04-local-63379827388a`，11,396 行聚类表、K 选型、原型、清单四文件与同批存档字节一致。课程集群核已保存 Worker 产物与 HDFS 读回。

### 2026-12-02 · P07-T01–T03 · 归档候选与结构化基线

在开发机 CPython 3.12.14 读取同一正式 P01 全量批次、P03 截点与 P05 课程集群应用 `app-20261127011053-0038` 的 24 份评分分片，用 P02-T04 覆盖审计约束分母。92 份 TAR 的 30,427 个非空 attempt ZIP 对应 475 个工作流中的 30,393 个 run，占全部 4,112,526 个 run 的 0.7390%；归档存在只证明有文件。全量按评分时间选出 7,419 条训练、11,790 条验证、10,624 条评估，共 29,833 条结构化排名。另有 87 条缺先前截点、473 条 P05 历史不足。固定取模样本的 3,127 条归档候选形成 3,087 条排名。两次独立全量运行模型批次 ID 和三份 Parquet 的 SHA-256 均一致，manifest 仅 `completed_at_utc` 有别。[固定输入、参数与结果](reports/p07/p07_structured_acceptance.json) · [双跑与样本回执](reports/p07/p07_review_status.json)

`cohort/pipeline/model/verify` 实现输入来源核验、时间切分、模型与读回；`review` 比较评估段、生成分组键隔离的盲包并核验回填。真实样本和全量均返回 `waiting_for_p06`，尚无联合排名、人工裁决或新增案例结论。开发演练向 1,800 条真实候选附加模拟指纹，训练、验证、评估各 600 条。两套模型只用训练段拟合，对评估段形成两组共 1,200 条消融；9 条虚构排名与模拟定位的独立测试用脚本完成 2+2 例回填。两项均无正式判读。初版全仓 168 项通过。复核发现增加常量指纹会扰动随机森林排名，空证据表也可误入盲审。修订后按训练段去除常量/仿射重复列，正式盲审重接指纹、复训及核三表；证据不足或消融组无法对应时保留未决。修订版 P07 的 10 项管线、14 项盲审测试通过。首轮全仓因沙箱阻止本机回环，4 项 PySpark 网关启动失败；允许访问本机回环后，全仓 175 项通过。[复跑与交接](README.md#p07-review) · [模拟回执与生成方法](reports/p07/p07_fixture_checks.json) · [模型测试](tests/test_p07_pipeline.py) · [盲审测试](tests/test_p07_review.py)

刘陈昱为 P07 主责，本轮由 Codex 受其委托实现与复跑。等待张锦稷交付含同批指纹与脱敏证据的 P06 全量导出；刘陈昱核对来件、重训同一可比样本的两套模型、组织独立盲判，实际判读者署名并引用证据后由主责登记结论。

<a id="p08-first-run"></a>
### 2026-12-02 · P08-T01 · 首轮课程集群全量复跑

本节记首轮分工，现行验收见[两人分工](#p08-two-person)。

刘陈昱主责、Codex 受托实跑。教师 165 片 Parquet、92 个 TAR 经 node1 提交 Spark 2.0.0，node2–4 实产，node5 HDFS 存批次 `group06-p08.HK716TkU`。开发机 CPython 3.12.14、PyArrow 25.0.1、NumPy 1.26.3、scikit-learn 1.6.1。`.local/p08/basic/replay.json` 记分步耗时、代码摘要、应用号；清洗、画像、运行评分、两次聚类所在阶段各用 630.523、136.403、182.640、925.899 秒。[入口与复跑](README.md#p08-replay) · [调度程序](ghawtrace/p08/replay.py)

| 核对对象 | 首轮测得 |
|---|---|
| 输入、清洗及覆盖 | 重哈希 165 片原始运行表。P02 批次 `app-20261202010901-0048_7fbbdb78` 保留 4,112,526 个 run；30,427 个非空 attempt ZIP 归并为 30,393 个有归档 run。 |
| 画像、聚类与评分 | P03 `p03-0655cad6…` 的画像、事件表、周表、截点表分别为 11,396、15,332、672,364、206,141 行；三台 Worker 画像各 3,824、4,171、3,401 行。Spark P04 主跑/复跑应用尾号 `0051/0052` 各覆盖 11,396 个工作流，包含 6 类与 1,186 个单次运行工作流。P05 评分应用 `app-20261202012132-0050` 写 24 分片，三台 Worker 依次写 1,457,696、1,647,070、1,007,760 行。 |
| 生命周期与评估 | P05-T02 共 11,044 个区间，评估窗的沉寂、突发、恢复报警各 1,095、339、127 个。回放重新生成抽样，按键复用原有单人裁决，记录仍归原判读者。 |

首轮独立核验缺 `features-source.json` 中止。补取同批 HDFS 清单及四表摘要，Spark 2 实读行数与 UTC 时间极值。重跑同批 P02 的 24/200 分区实验，均为 10,302 组、4,112,526 个 run，内容摘要相同。Spark 2 `local[1]` 另读 P05 HDFS 评分，核 4,112,526 个唯一 run、四列 UTC 时间类型及极值，最晚评分 2026-10-17 04:33:42 UTC。开发机 DuckDB 2.0.1 独立核验 `success`，`.local/p08/basic/checked.json` SHA-256 为 `edf70da4a2c0dea3b417ac0d4794d754961cfcc75e4027155be342be0f9b4245`。当时拟由万明浩核执行器与分区实验、黄志成独立复算，均未签收。[核验程序](ghawtrace/p08/verify_replay.py) · [补测](ghawtrace/p08/supplementary.sh)

<a id="p08-personal"></a>
### 2026-12-02 · P08-T02/T03 · 刘陈昱个人交付与三例复核单

三例供刘陈昱、黄志成交叉复核。下述原分工由[两人交接](#p08-two-person)取代。

刘陈昱主责查询演示，Codex 实现 DuckDB 查询、Streamlit 页面、Plotly 周图。全量取本轮 Spark MLlib 聚类，747-run 样本取样本 scikit-learn 聚类；均可由仓库、工作流路径查到 run、评分与归档 attempt。当时待接 P06 脱敏行与 P07 正式联合分。P07 结构化基线见 `codex/p07` 的 `0753f0d`，课程盲审待 P06。[命令与配置](README.md#p08-replay) · [查询](ghawtrace/p08/query.py) · [界面](ghawtrace/p08/app.py)

开发机仓库根目录激活查询环境后，运行 `python -m ghawtrace.p08.query --config .local/p08/basic/query.json --run-id 29189310525 --run-id 16963156550 --run-id 17621116514`；按 README 重建全量配置时改用自己的 `query.json`。[全量案例回执](reports/p08/p08_t02_full.json)

| run ID | 全量复核时应见到的结果 | 能回答的范围 |
|---|---|---|
| `29189310525` | 原型 4，工作流 1 个检出区间；该 run 的耗时分项主导，得分 0.99808，索引列出 attempt 1–4。 | 可以定位同一 TAR 的四个 ZIP，脱敏证据行仍为 `awaiting_p06`。 |
| `16963156550` | 原型 2，工作流 1 个检出区间；该 run 为 `skipped`、无分数、无归档。 | 工作流的区间告警与单次运行的跳过可以同时成立。 |
| `17621116514` | 单次运行原型 −1，59 周面板，检出告警 0；`low_support` 区间 1 个，该 run 为 `insufficient_history`、无分数、无归档。 | 历史支持不足限制评分，未检出告警不能证明运行正常。 |

用 `.local/p08/sample.json` 查前两例，运行评分/归档状态相同，样本内各 0 告警、均属单次运行原型。对比全量须保留各自面板及聚类分母。[样本案例回执](reports/p08/p08_t02_sample.json)

原安排为黄志成异机复跑三例，核批次、键、分母并记姓名、日期、实测与差异；季雨昊确认原型，龙启波确认告警及低支持区间，张锦稷交解析覆盖与脱敏定位，刘陈昱汇总。个人交叉签收由实跑者登记。

### 2026-12-02 · P08-T01 · 单命令全量复现与两轮对账

Codex 受刘陈昱委托，以相同原件、全新工作目录及独立 HDFS 目录二跑。25 步直接成功，累计 1,459.594 秒；清洗、画像、评分、聚类各 283.977、56.767、113.559、754.063 秒。两轮应用尾号各为 0048–0054、0055–0061，均在 node1 用 Spark 2 读回 HDFS 画像四表及评分四个 UTC 时间字段。第二轮 node2/3/4 各写评分 1,250,933 / 1,682,760 / 1,178,833 行。两轮 24/200 分区结果相同，首轮各 21.505/24.978 秒、次轮 20.256/24.179 秒。[首轮实测](reports/p08/p08_t01_base_acceptance.json) · [第二轮实测](reports/p08/p08_t01_repeat_acceptance.json)

按 README 用 `compare_runs` 对两轮落盘文件逐键比较。P03 四表相同，P05 的 4,112,526 条评分（19 个非键业务字段）、11,044 个区间（16 个非键字段）零差异；71 项区间与 100 项 run 的盲审键及既有裁决一致。P04 两轮主跑 10,210 个多运行工作流赋类相同（ARI 1），1,186 个单运行也相同；各轮 24 改 17 分区均有相同 45 个工作流改类（ARI 0.98963）。四份模型导出均按各自中心重算归属、距离，主跑对账 HDFS 各类距离极值。[双批次结果、应用与分步耗时](reports/p08/p08_t01_replay_comparison.json)

本机 macOS、Python 3.12.14、PySpark 4.0.1、Java 21 按 README 的回归入口运行 185 项，全部通过，其中 P08 专项 34 项。浏览器实际打开全量页面，显示 11,396 个工作流与 4,112,526 次运行。

<a id="p08-two-person"></a>
### 2026-12-02 · P08 调整为两人交付

刘陈昱主责集群复跑、查询、演示，并接入上游交付的原型、周告警、日志证据与联合排名。黄志成在 DuckDB 独立复算之外，接手核各 Worker 实产、HDFS 读回，并据上游结果独立核对三例的原型、时间线和日志定位。刘陈昱复现其复算案例，双方据实署名。万明浩的 P02 集群、季雨昊的 P04 原型、龙启波的 P05 检测与回测、张锦稷的 P06 指纹和脱敏定位各归原阶段。P08 两人验收，P09 六人按各自贡献汇报。[当前分工与待办](plan.md#p08-team)

### 2026-12-02 · P08-T02/T03 · 结构化排名、日志查询与个人交接

Codex 受刘陈昱委托，在 `codex/p08` 将 P06 证据与 P07 排名接入查询页和 CLI。保存配置前核上游批次与文件摘要。课程结构化基线源自 P02 尾号 0027、P05 尾号 0038；新集群两轮 P02 为 0048、0055。异批配置加载旧模型会被拒，原配置仍可查。[配置与复跑命令](README.md#p08-advanced) · [日志读取](ghawtrace/p08/log_evidence.py) · [排名读取](ghawtrace/p08/model_rankings.py)

| 输入与分母 | 对 run `34007523552` 的实测 |
|---|---|
| 课程结构化基线，三个时间段共 29,833 条排名 | 评估段第 948 / 10,624，联合排名为空。 |
| 模拟指纹 45 条、脱敏示例 111 行，P07 实际训练双模型，训练、验证、评估各 13 条 | 同一评估段由结构化第 1 变为联合第 2。筛选 attempt 3 可定位 `fixture/job.txt` 第 2 行，筛选 attempt 1 则无证据行。 |

CLI 核七类日志状态：无归档、未解析、缺指纹、无合格行、未命中、命中无证据行、命中有证据行。Streamlit 实测切换 attempt、对照排名，界面标明模拟来源。默认样本、全量基础回执与原文件字节一致。全仓 207 项全过（P08 56 项）。回执含批次、摘要、筛选结果及排名分母。[联调回执](reports/p08/p08_t02_advanced_checks.json) · [查询与页面复验](tests/test_p08_advanced_demo.py)

刘陈昱已备三例复核单与命令。待黄志成独立复跑并交一项 DuckDB 复算案例，由刘陈昱照原命令复现。收到正式日志与联合模型后，两人以同批课程数据核证据行、排名变化，各记实测。[三例预期与局限](#p08-personal) · [分工与验收](plan.md#p08-team)

### 2026-12-02 · P08 交付后的六文档复核

Codex 受刘陈昱委托，以 `4e0a506` 的六文档为原稿，和 `463158a` 的 P07 实现、报告逐项对照。34 个任务的勾选和验收正文均保留。用本机原件、集群导出与课程课件复核 P00–P05，重算 P07 结构化排名、P08 两轮全量对账和进阶查询，三份回执均与入库文件逐字节一致。P08 分支 207 项测试和 P07 专项 24 项均通过。P06 正式指纹、P07 真实联合判读与 P08 的两人交叉验收仍待完成。[计划](plan.md) · [双批次对账](reports/p08/p08_t01_replay_comparison.json)

在 `27e2c7e` 与 `463158a` 的合并工作树核对 121 个受控路径。全套 231 项测试通过。用同一工作树从固定课程输入重建 P07 样本和全量，分别得到 3,087、29,833 条结构化排名，全量验收报告逐字节复现，两种模式的盲审均返回 `waiting_for_p06`。[模型验收](reports/p07/p07_structured_acceptance.json) · [盲审状态](reports/p07/p07_review_status.json)


### 2026-12-02 · P06-T01 · 张锦稷的本地课程样本

张锦稷主责，Codex 实现 [T01 解析器](ghawtrace/p06/parse_logs.py)。用课程原件在 WSL Ubuntu、Python 3.12.3、PyArrow 25.0.1 生成 P01 样本 `sample-e466dc7bcf8b7e93f942e5a31934cded20a57bc14df25eba0940d3234a37bed5`，索引 SHA-256 `cc9a5065f71aaf436d1c9e33f0478924ebf3a3d6ac2f52b16563ff2e88e9630f`。

样本期望逐 attempt 对齐索引（294 行），两次复跑 Parquet 逐字节一致。实测 `parsed=115`、`no_target_member=179`、`failed=0`，共 770,472 个非空行。`28202445687/1` 独立核验 `3_agent.txt` 内 3,535 个原始行号，专项测试覆盖重复、单步骤回退、编码异常、损坏 ZIP、缺成员和空白行。T02 信号与 T03 全量仍待处理。[入口与命令](README.md#p06-parse)

### 2026-12-02 · P06-T02 · 张锦稷的样本指纹和证据

基于同一 P01 样本和索引，张锦稷主责，Codex 实现 [T02 指纹导出](ghawtrace/p06/fingerprint.py) 并复跑。294 行 attempt 与 T01 逐键一致，其中 115 条解析成功，64 条至少命中一类，51 条解析成功且零命中。四类信号合计 694 行证据：内部重试 432，提供方错误 251，未完成报告或未产出 Agent 输出 10，工具阻断 1。两次运行的两张 Parquet 和 manifest 均逐字节一致，证据逐 attempt 汇总与全部计数、频率一致。

定位抽查：`33147073690/1` 的 `4_agent.txt` 第 932、934 行为内部重试，第 1284 行为未产出输出，第 2908 行转述报错、第 2958 行表头及第 3019 行配置均排除。`32315335403/1` 的 `3_agent.txt` 第 8414 行是 HTTP 429，第 5563 行 HTTP 200 排除。`29070061776/1` 的 `4_agent.txt` 第 1333 行为工具阻断。规则对未知写法可能漏检，计数按命中行而非独立故障数，T03 待全量归并与对账。[复跑入口](README.md#p06-fingerprint)

### 2026-12-02 · P06-T03 · 张锦稷的课程全量交接

张锦稷主责，Codex 实现并本地复跑 T03。WSL Ubuntu、Python 3.12.3、PyArrow 25.0.1 用 8 个本地进程读取 92 个仓库 TAR。全量批次 `p06-4beb7c7360253071fccfff524abfdf987e151347d3156b13748f492b5ccb4260` 沿用 P02-T04 的 P01 输入摘要，以及 P07 结构化基线的 P02 批次 `app-20261125190005-0027_8644c332`。

30,427 个 attempt 逐键对账，成功解析 15,972 条，无目标日志 14,455 条，失败 0 条。输出 30,393 个唯一归档 run，15,943 个 run 有有效行，6,667 个 run 有信号，49,476 行脱敏证据。有效日志覆盖率为归档 run 的 52.46%、全量 4,112,526 个 run 的 0.388%。

独立读回校验三份产物摘要、归档键、run 的加权频率、时间和证据键，用 P07 读取器核对来源并连接全部 run。按 P01 更新时点核可见性，15,943 个有效指纹可见，14,450 个 run 无已解析目标日志。P07 正式双模型训练与盲判待复跑。[命令](README.md#p06-full) · [验收回执](reports/p06/p06_t03_acceptance.json)

### 2026-12-04 · P06-T01–T03 · PR #7 审查修订

张锦稷主责，Codex 修订审核所指的四项问题。围栏用开启标记的字符与长度识别结束，切换成员重置。五行反例的内部重试计数仍为 1，证据由第 3 行改为第 5 行。全量入口重算 P01 批次身份，拒绝输入清单重复路径。复用前复核三表摘要、行数与字节数，等尺寸损坏与行数失配的回归均能拒绝。T01–T03 按配置限制单行、单尝试的实际解压字节和所选成员数，超限尝试单独记录。

重跑 294 条课程样本与 92 个 TAR 的 30,427 条全量尝试。新批次 `p06-dfb17204399ba90d4b2064ea0c0a3bb78cd75792f37d057b5217985ef044cb97` 的三张 Parquet 与旧全量批次的 SHA-256 一致。样本 694 行、全量 49,476 行证据逐键核对，新增、移除和同位置变化均为 0，四类信号计数及解析状态无变化，未触发预算上限。P07 读取与新批次复用已核。全仓 238 项通过、4 项 PySpark 测试跳过。[修订回执](reports/p06/p06_t03_acceptance.json)

### 2026-12-04 · P06-T03 · PR #7 复审后修复零可用覆盖

复审所指的默认预算（4 个无目标、1 个空白）和单行 1 字节预算（3 个超限、1 个无目标、1 个空白）均在完整 `prepare` 入口复现 `KeyError`。修复后两例各发布 5 条 attempt、3 条 run 和 0 行证据；`usable_runs`、两种可用覆盖率均为 0。run 表保留未解析与已解析零有效行的区分。

另重跑 92 个课程 TAR，生成 `p06-53580c30f981fc0b9af18c9d04cf02a7bd223bae5ce3d2c18699df31a9d3e72e`。与上一版的三张 Parquet 字节数、行数和 SHA-256 一致，覆盖与信号计数一致。新批次通过 P07 读取与复用校验。全仓 239 项通过、4 项 PySpark 测试跳过。[验收回执](reports/p06/p06_t03_acceptance.json)
