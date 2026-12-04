# 技术栈与数据接口

P00–P05 已验收。Python 3 管线锁定 PyArrow 25.0.1、NumPy 1.26.3、scikit-learn 1.6.1。P03 另验 CPython 3.12.7 / PyArrow 16.1.0，P04 另验 CPython 3.12.4 / PyArrow 22.0.0 / NumPy 2.2.6 / scikit-learn 1.6.1。P05-T01 以 CPython 3.12.14 / PySpark 4.0.1 / JDK 21 与课程 Spark 2 全量对账，T02/T03 正式回放环境为 Windows 11 / CPython 3.12.10。[计划](plan.md) · [依赖](requirements.txt) · [第三方声明](THIRD_PARTY_NOTICES.md)

## 按流程选型

| 任务 | 工具、处理与交付 |
|---|---|
| P01 输入 | unar 解 RAR，PyArrow 投影，`tarfile` 枚举成员建 attempt 索引。样本/全量通过。教师示例有 `iter_shards`、pandas `load_runs`、DuckDB `query`。 |
| P02 清洗 | Linux/JVM 以 `spark-submit` 提交 PySpark SQL/DataFrame 分布清洗、聚合，输出 Snappy Parquet。按执行器核节点，验主键、状态、UTC 后发布不可变批次。按负载分区，避免逐 run 建目录。[部署](https://spark.apache.org/docs/latest/cluster-overview.html) · [Parquet](https://spark.apache.org/docs/latest/sql-data-sources-parquet.html) |
| P02-T04 覆盖 | PyArrow 批读，`tarfile` 与 P01 逐键核成员大小、重数。SQLite 3.53.1 将唯一 run 左连同仓库非空 ZIP，按 UTC 创建月 × 原始 event 汇总，样本/全量共用入口。[清单与分母](reports/p02/p02_t04_coverage.json) |
| P03 四表 | PyArrow dataset/compute + NumPy 按仓库、精确路径排序扫描。165 原片或 36 清洗分片均含 4,112,526 个 run、11,396 个工作流、59 个 UTC 周，单进程约 1–2 分钟。含手算及 11 项对账。[实现](ghawtrace/features.py) |
| P03-T02 集群画像 | PySpark 2 RDD + Python 2.7 标准库读固定清洗表，以 UTC 整数微秒在三台 Worker 双跑。每轮 24 个 gzip 分区标明产出节点。PyArrow 按键比 106 列类型、空值、数值，浮点绝对/相对容差均为 1e-12。[复跑](reports/p03/p03_t02_repeat.json) |
| P04 聚类 | 集群 Python 2.7.5 缺 NumPy，Spark 2.0.0 的 `StandardScalerModel.transform(withMean=True)` 拒绝 `SparseVector`。经 Py4J 调 JVM MLlib 的 VectorAssembler、StandardScaler.fit 和 KMeans，Spark SQL 算标准化列。Python 3 复核距离、轮廓系数、跨种子及跨引擎 ARI，以原始单位解释质心、簇规模和代表样本。Spark ClusteringEvaluator 始于 2.3.0。[输入与输出](#p04-clustering) · [Evaluator](https://spark.apache.org/docs/latest/api/python/reference/api/pyspark.ml.evaluation.ClusteringEvaluator.html) |
| P05-T01 运行评分 | 按工作流重分区排序，以有界窗口算中位数、MAD、重试尾频。集群 Spark 2、本机 Spark 4 各双跑，跨版本逐键一致，独立复算 751 个目标。[接口](#p05-scoring) |
| P05-T02/T03 生命周期 | PyArrow 读表，Python 逐工作流扫描，NumPy 合成序列测延迟/误报，真实面板逐周回放。[接口与结果](#p05-lifecycle) |
| P06 日志指纹 | 按仓库 TAR 分工，Python `tarfile/zipfile/io/re` 逐 ZIP、成员读取，避免 driver 整包解压或收集全文。Parquet 记命中、有效行数、定位及解析状态，由 attempt 汇总到 run。 |
| P07 结构化与联合评分 | CPython 3.12.14、PyArrow 25.0.1、NumPy 1.26.3、scikit-learn 1.6.1 在开发机完成课程数据双模型、分组消融和盲包，Codex 的逐例判断、揭盲统计及新入榜回访均已归档。[本项目接口](#p07-model) · [IsolationForest](https://scikit-learn.org/stable/modules/generated/sklearn.ensemble.IsolationForest.html) |
| P08 基础查询与 P09 演示 | 独立分支 `codex/p08`（课程演示回执在 `9a63b25`）以 DuckDB 查询，Streamlit、Plotly.py 展示原型、每周时间线、运行评分及归档 attempt。已在真实课程批次核验联合排名、attempt 筛选和脱敏行。P09 演练和打包待办。Git 管理源码、文档。[权限](AGENTS.md) |

## 课程资料与查阅路径

页码从 1 起。《大数据分析技术项目-2026版》4–6 页为选题、集群、交付要求。`week1.1.大数据分析技术.pptx` 第 32 页对应清洗/画像/评分的离线分析与 P08 交互查询。

| 任务 | 课件与页码 | 项目应用 |
|---|---|---|
| P01/P02 列式存储 | `week7.3.parquet.pptx` 2–8、12–15 页 | HDFS 共享文件，Spark/PyArrow 计算。Parquet 按行组分列块、按页编码压缩。P01 投影/P02 转码取原片 Parquet 2.6/ZSTD 的 19 列中 13 列，转码写 Parquet 1.0/Snappy 供 Spark 2。[转码](ghawtrace/p02/convert_for_spark2.py) |
| P02 集群与存储 | `week1.2.Hadoop概述.pptx` 11–17，`week2.1.HDFS.pptx` 19–25、43、45–50、52–54，`week6.1.spark-general.pptx` 27–31 | Spark Standalone Master/Worker 调度，node5 HDFS 跨节点读写。按仓库保存日志 TAR，减少小文件与元数据开销。[部署](https://spark.apache.org/docs/latest/cluster-overview.html) |
| P02-T05、P03、P05-T01 分区 | `week2.2.Mapreduce.pptx` 16、20–29、44，`week6.2.spark原理.pptx` 14–21、26–27 | 同键归同分区。以宽依赖、Shuffle、Stage 解释 200/24 分区同一全量聚合耗时，用执行器记录核对节点。[实验](reports/p02/p02_t05_p24_report.json) · [Spark UI](https://spark.apache.org/docs/latest/web-ui.html) |
| P04 画像聚类 | `week3.2.Kmeans.pptx` 3–8，`week4.1.机器学习.pptx` 51–57，`week4.2.聚类.pptx` 4–10 | 分配到最近中心后重算质心。量纲、初始中心、离群点和非凸簇影响解释。对 10 维特征作 log1p/标准化，用多起点（5 次）、K=4–8 × 三种子及代表/边界样本核验 K=6。[实现](ghawtrace/p04/spark_cluster.py) · [K 选型](reports/p04/p04_k_selection.json) · [MLlib](https://spark.apache.org/docs/latest/ml-clustering.html) |
| P05-T01 历史窗口 | `week5.1_stream.pptx` 16、18–21 | Spark 批作业按工作流及最终更新时间使用 64-run 计数窗口，同刻完成共用此前窗口。[中位数与 MAD](ghawtrace/p05/score_runs.py) |
| P06/P07 文本备选 | `week3.1.tfidf.pptx` 2–7 | 区分单篇词频、全语料文档频率。若规则遗漏重复模式，试以日志模板作词、run 作文档，仅在训练集拟合 TF-IDF，保留规则证据定位。[MLlib](https://spark.apache.org/docs/latest/ml-features.html#tf-idf) |
| P05-T01/P08 查询 | `week7.1.交互式查询.pptx` 2–6、9–10，`week7.2.Dremel.pptx` 23、25、27 | P05 投影 Worker、状态、原因，逐批求和对账 Spark 清单。P08 基础页面按工作流或 run 查询，可看周序列并按键定位归档 attempt。正式课程演示已核按 attempt 定位脱敏行。[验收](ghawtrace/p05/verify_scores.py) |

## 表的粒度与分析口径

P01、P02 两路投影全量经 P03 对账，UTC 字符串、状态及空值保留。原件另有六列（含 `github_metadata_json`）。源 `log_archive_count/log_file_count/empty_archive_count` 与课程包实物分计。P01 定位 ZIP，P02-T04 核 TAR 成员，P06 解析目标步骤。[输出与命令](README.md#开发者第一次运行)

表键非空，路径保留原文及大小写。run/仓库 ID 为 int64，P01 `attempt` 为从 1 起的 int32，P05 `run_attempts` 为可空 long，`cutoff_id` 为字符串。UTC 周一起算。Spark 读 P02/P05-T01 时间为 timestamp，Spark 2 默认读 P03 五个 Parquet UTC 微秒字段为 bigint，由 [read_features](ghawtrace/p03/read_features.py) 恢复 timestamp。

| 产物 | 唯一键 | 字段、单位与空值 |
|---|---|---|
| run · `runs_clean` | `run_id` | 仓库、精确路径、可空 workflow ID。按 `created_at_utc` 归周，缺失/无效创建时间隔离。`updated_at_utc/event/status/conclusion/run_attempts` 可空。`elapsed_seconds` 为最终更新减创建，更新缺失/倒序记空并计质量指标。 |
| 工作流 · `workflow_profile` | `repo_id, workflow_path` | [106 列及类型](ghawtrace/features.py)。ID 取最小非负 workflow ID，记变体数/冲突。活动记 run 数、首末时间/周、跨度、活跃日数/率、活跃日日均和单日峰值。含六类结论及 other/unknown、跳过率、失败率、开放数。completed 计尝试已知数、总数、均值、最大值和重试数/率。耗时记已知/缺失/负/零数、均值、中位数、P90/P99/最大值。进行中和排队计活动、开放及耗时缺失。间隔记个数、均值、最小/中位/P90/最大。24 小时占比、峰时/占比、熵、UTC 0–5 时占比。18 类事件及 other/unknown 占比、schedule/dispatch/webhook 占比、首位事件及占比、种类数、熵。比例 0–1，失败/重试/耗时/间隔有 estimable 标记。 |
| 事件 · `workflow_event_mix` | `repo_id, workflow_path, event` | 原始事件 `run_count/run_share`，缺失记 unknown，可回查画像比例。 |
| 周 · `workflow_week` | `repo_id, workflow_path, week_start_utc` | 全输入首末周连续网格 11,396 × 59，每周七天半开。完整工作流出现前 `before_first_observation`/null，采集首末周已观测部分 `partial`，其余 `complete`（无 run 为 0）。非 cohort 锚点有观测周 `partial`，其余含出现前均 `unknown`/null。含 run 数、活跃日数、八类结论数、completed 重试数、有效耗时中位数/P90。 |
| 区间 · `lifecycle_intervals` | `repo_id, workflow_path, interval_type, start_week_utc` | 每段沉寂、恢复或突发一行，记录起止周、报警周、延迟、边界（closed/right_censored 或空）、阈值与节律、恢复关联的沉寂段、突发基线与峰值。`detection_status` 取 detected/below_threshold/low_support/spike，告警取 detected。 |
| 截点 · `workflow_asof` | `repo_id, workflow_path, cutoff_id` | 起算于最早可见 run，`prior_window_days` 记天数。`n_prior_runs` 计截点前创建的 run。活跃日、日频率、间隔仅依创建时间。结论须 completed、非 null、最终更新严格早于 cutoff。跳过率分母 `n_prior_outcomes` 计可见结论，失败率分母为可见 success + failure。重试率分母 `n_prior_known_attempts` 计截点前已更新、尝试数有效的 completed run，耗时另筛有效值。全局截点仅出已出现工作流，显式已知键可出冷启动行。不可估计记 null，标 `has_prior_runs/has_prior_outcomes`。 |
| 聚类 · `workflow_clusters` | `repo_id, workflow_path` | 覆盖全部 11,396 个工作流。`run_count=1`（1,186 行）单列 `cluster_status=isolated_single_run`、`cluster_id=-1`、`single_run_reason=run_count_eq_1_no_interval_or_rhythm`，距离字段 null。多运行（10,210 行）记 `cluster_status=clustered`、`cluster_id`（`0..K-1` 按簇规模降序重排）、`distance_to_center`、`second_nearest_cluster`、`second_nearest_distance`、`boundary_margin`、`distance_ratio` 与产出行节点 `worker`。 |
| attempt · `attempt_index`、`attempt_fingerprint`（P06 约定） | `run_id, attempt` | 现有索引含 `repo_id`、相对输入根的 `tar_path`、`tar_member`、`archive_bytes`。指纹记 `parse_status`（parsed/no_target_member/failed）、`eligible_lines`、信号计数。已解析零命中记 0，未解析特征记 null。 |
| 证据行 · `log_evidence`（P06 约定） | `run_id, attempt, member, line_no` | ZIP 成员原名及从 1 起的原行号。过滤保留定位，多命中共用标签列表，展示脱敏摘录。 |

run 以工作流键连画像，加 UTC 周键连周表，截点加 `cutoff_id`。P06/P07 保留归档、成员、run/attempt 定位，按 run 汇总 `run_fingerprint`（归档数、解析成功数、特征分母），左连清洗表。无归档特征为空，行数/唯一 run 数守恒。按批次存模型分数、参数和证据键。

P03 必读唯一 `run_id`、`repo_id`、`workflow_path`、`status` 和 `created_at_utc` 或 `created_at`。键和创建时间非 null，支持单文件/Hive 分片（如 `year=2026/month=01/part-00000.parquet`）。`--cutoffs` 以指定回测周或 run 时点替代默认网格。每行要求唯一非 null `cutoff_id` 与非 null 时间（`cutoff_utc/cutoff_at/cutoff` 其一），仓库和路径列成对，每行同空或同非空。

`output_root/p03-<sha256>` 含四表与 v3 manifest，记输入相对路径/字节/哈希、样本/截点参数、分步行数、11 项对账、产物行数/字节。样本清单显式指定或自动发现一次。冻结输入，发布前核分片成员、快照、样本清单有无及哈希、截点哈希。复用核状态、批次 ID、产物集合及大小。[交付与 Spark 2 读回](README.md#组员取用已验收的全量表)

P01 六类锚点各取最小 run ID，可重叠。单次工作流按全表计，多 attempt 需 ≥2 个已索引 ZIP。另按键选 ≤12 个有归档且含 20–150 次运行的完整工作流，去重输出 run。批次 ID 含输入相对路径、SHA-256、模式、接口版本、样本参数。隐藏目录写完再重命名，复用核状态、ID、产物集合及大小。

- **时间**　按 UTC 创建日归周一、UTC 小时解读。观测耗时可含等待与平台重跑，执行阶段须查日志。中间 attempt 状态不可还原时记未知，截点可见性见上表。
- **分母**　跳过率 = skipped / 全部 run，失败率 = failure / (success + failure)。重试率取 completed 中尝试数 ≥1 者，其中 >1 的比例。零分母记 null。平台重跑次数 = 尝试次数 − 1，日志内部重试另计。相邻创建间隔与耗时用精确线性插值分位数，单 run 无间隔。
- **活动与事件**　事件、UTC 小时占比的分母均为工作流全部 run。`schedule_share` 计 schedule，`dispatch_share` 计 workflow_dispatch、repository_dispatch，其余有效事件归 webhook，unknown 单列。UTC 活跃日去重，跨度含首尾。活跃日率 = 活跃日数 / 跨度，活跃日日均 = run 数 / 活跃日数，日峰值为单日最大 run 数。
- **覆盖**　11,396 个工作流中有 475 个有课程日志。分记无归档、无目标步骤、已解析零命中。联合实验取两种模型均可用的同一组 run。

<a name="p04-clustering"></a>

### P04-T01–T03 聚类特征与原型输出

- **输入与拟合范围**　读 P03 验收的 `workflow_profile.parquet`（11,396 × 106）。1,186 个单次运行工作流无法估计间隔和长期节律，单列为 −1 组。其余 10,210 个工作流参与距离拟合，输出与画像逐键对应。
- **十维特征**　`run_count`、`interval_median_seconds`、`elapsed_median_seconds` 取 `log1p(max(x, 0))`。原尺度保留 `active_day_rate`、`failure_rate`、`skipped_rate`、`hour_entropy_bits`、`night_share_utc`、`schedule_share`、`webhook_share`。仅在拟合集计算变换后的精确排序中位数填补缺失（全量仅 `failure_rate` 缺 890 个，填 1.0），再以样本标准差（`ddof=1`）缩放至零均值、单位方差。
- **拟合与验收**　集群按 `--partitions` 重分区并缓存。Spark 2 JVM KMeans 用 `initMode="k-means||"`、`initSteps=5`、`maxIter=100`、`tol=1e-4`，每组 K/种子独立初始化 5 次（`n_init=5`），簇按规模降序编号。K=4–8 分别取 42、102、202 三个种子，选 K=6、种子 42。Python 3 独立复算矩阵（绝对差 < 1e-9），scikit-learn 精确计算全网格欧氏轮廓系数、跨种子/跨引擎 ARI。主种子轮廓系数 0.2317、跨引擎 ARI 0.9948。[验收程序](ghawtrace/p04/verify_clusters.py) · [复跑与取表](README.md#p04-clustering)

<a name="p05-scoring"></a>

### P05-T01 评分与输出

- **目标与窗口**　`run_scores` 每目标一行，全量取全部清洗 run，样本取清单目标，均读同批工作流历史。目标/参照须 completed、结论非空且非 skipped、最终更新有效且不早于创建，允许 failure。按更新时间、run ID 排序，只取评分时点前最近 64 个合格 run，含目标运行期间已完成者。同刻完成共用此前窗口。记 `history_start_utc/history_end_utc/n_history`，各分项至少 5 个有效历史值。
- **耗时**　d 为目标秒数与历史精确中位数 m 的绝对差。`elapsed_score = d / (d + max(1 秒, 1.4826 × MAD))`，一秒下限处理零 MAD。保留 `n_elapsed/median_seconds/mad_seconds`。
- **重试**　n 为平台尝试次数 ≥1 的有效历史数，t 为其中次数 ≥ 目标次数的个数，`retry_score = (n−t)/(n+1)`，目标仅一次时为 0。保留 `n_attempts/tail_count`。
- **输出**　`score` 取可用分项最大值。2/1/0 项对应 `score_status=scored/partial/unscored`，0 项记 null。`reason` 记排除、支持不足、缺指标、零分 within_baseline，或主导项（耗时方向、重试、并列）。保留目标观测值与分母。unscored 可有有效更新时间，查询须看状态。阈值、误报归 T03。
- **发布**　批次回读核双向键集、行数、唯一数、时间类型，成功 manifest 记 P02 批次标识、分片与样本清单摘要、脚本 SHA-256、窗口、Spark 版本、应用 ID、节点实产行数。[复跑](README.md#p05-run-scores)

<a name="p05-lifecycle"></a>

### P05-T02/T03 生命周期与时间回放

T02 核 P03 周表 SHA-256、字节数，检测 `run_count`。仅完整周可开始/延续沉寂。含活动的 `partial` 可结束沉寂，观测历史计入部分周，未知、出现前或空计数打断连续性。正式批次 `43009afc…` 产 11,044 段。747-run 样本以无回执开发模式产 22 段。[T02 验收](reports/p05/p05_t02_acceptance.json)

T03 另核同批 `workflow_asof`、T01 同源 P02 的 `run_scores` 和 64 个十六进制字符的评分器 SHA-256。UTC 周左闭右开，2025-08-11、2026-03-30、06-29、09-21 划分基线/调参/评估（33/13/12 周），评估前冻结阈值。样本评估窗有 59 个 `unknown` workflow-week，覆盖不足。全量 `d6fe459c…` 逐周回放，9 项检查通过，沉寂/突发/恢复报警 1,095/339/127。盲判按 `sample_key` 回填，`pair_id` 仅见隐藏键。标记区间/等长对照判为变化 35/40、5/31，9 个槽无对照。高分/随机 run 判为异常 50/50、11/50。人工判读、敏感性、低支持与截尾见[回测](reports/p05/p05_t03_acceptance.json)及[参数比较](reports/p05/p05_t03_parameter_evidence.json)。

<a id="p07-model"></a>
### P07 归档候选、指纹输入及模型输出

**样本与时间。** 用 P02-T04 全量覆盖回执复核 P01 输入清单和 SHA-256，用 P03-T02 回执核 `workflow_asof`，用 P05-T01 集群回执核同一 P02 批次及 24 份 `run_scores` 分片摘要。按 `run_id` 拼接并校验仓库、工作流和创建时间，每个 `(repo_id, run_id)` 折叠多个有归档的 attempt。P03 取 `cutoff_utc ≤ created_at_utc` 的最后一个同仓同路径截点。按 P05 `score_at_utc` 划 UTC 三段：2026-08-01 前训练，8 月验证，9 月 1 日起评估。无归档单列全量分母；有归档的逐 run 清单记结构化及 P06 排除原因。[选样代码](ghawtrace/p07/cohort.py) · [真实批次与摘要](reports/p07/p07_structured_acceptance.json)

**P06 交接。** P07 的 `--fingerprints` 指向一个成功导出目录。`manifest.json` 提供 `status=success`、`batch_id`、`source_kind`（课程 `course` 或模拟 `fixture`）、`p01_batch`、`p02_batch`、`attempt_index_sha256`、`feature_groups`（信号组名映射至互不重叠的 `fp_*` 数值列清单）。在 `outputs` 按文件名登记 `bytes/rows/sha256`。导出目录应保留两个表：

- `run_fingerprint.parquet` 每个归档 run 至多一行，含 `repo_id/run_id/archive_count/parsed_attempts/eligible_lines/available_at_utc` 和指纹列。核归档数与仓库；无行、零解析、零有效行、评分时尚不可见分别排除；有有效行但零命中方可计 0。可用指纹必须为有限非负数，观测时间界于 run 创建与评分之间。
- `log_evidence.parquet` 用于 T03，键 `run_id/attempt/member/line_no`（行号从 1 起），如提供 `repo_id` 则交叉核对。判读者按键取 P06 脱敏摘录。证据用 `feature_groups` 或 `labels` 字符串列表标注对应组名或 `fp_*` 列名；缺标签仍可判读上下文，信号归因记为未决。P07 核同一 P06 manifest 与证据表字节数、行数和摘要，只投影定位与标签，标签留在协调人的分组对照表。正式全量同时重新读取指纹原表、与候选的逐列值及时点对账，再用训练段复算两套排名及各组消融。[适配与批次校验](ghawtrace/p07/pipeline.py) · [证据校验](ghawtrace/p07/review.py)

**模型与产物。** 结构化向量含 P05 的 `elapsed_score/retry_score/n_history` 和 P03 的 `n_prior_runs/prior_runs_per_day/prior_skip_rate/prior_failure_rate/prior_retry_rate/prior_elapsed_median_seconds`。只用训练段拟合中位数填补和缺失指示，移除训练段全空、常量及正/负仿射重复列（含指示列）；相同设计复用评分，所有列均无区分力时给相等分数并按 `run_id` 破同分。Isolation Forest 用种子 42、128 棵树、每树 `min(256,训练行数)` 条；`-score_samples` 越大越异常，各段分别排序，同分以 `run_id` 升序。联合实验在同一合格行集拟合结构化与加指纹的模型，按组移除指纹后重新拟合，再比较同一评估集排名。[训练实现](ghawtrace/p07/model.py)

| 批次文件 | 粒度与内容 |
|---|---|
| `candidates.parquet` | 每个入选归档 run 一行，含键、创建/评分/截点时间、段、归档数、特征、排除原因。 |
| `rankings.parquet` | 每个合格 run 一行，含 `run_id/repo_id/workflow_path/score_at_utc/split` 与 `structured_score/structured_rank/joint_score/joint_rank`。仅结构化实验的两列 `joint_*` 为空。 |
| `ablations.parquet` | 联合实验每个评估 run × 特征组一行，含 `run_id/repo_id/split/feature_group/ablated_score/ablated_rank`；仅结构化实验为 0 行。 |
| `manifest.json` | 输入批次及 SHA-256、环境、代码摘要、模式、模型参数、分段排除计数、每表字节/行数/摘要。`verify` 重读三表核键、顺序、切分与消融覆盖。 |

**集群复跑输入。** P07 默认核入库的覆盖、画像及回测回执。选用 `--replay-dir` 时，从同轮 P08 的 `coverage.json`、`p03-report.json`、`t03.json` 取成功状态、批次和文件摘要，核分片并把三份回执的 SHA-256 绑定到新模型批次。原课程批次和集群复跑批次分别核验。

**本次 T03 验收口径。** P07 阶段以 `completed_ai_evidence_review` 结项。先保存 24 例的 AI 判断和盲包摘要，再重建盲包核对，按原分组汇总。另对评估段中联合 Top-K 新入榜的 run 全数作揭盲后的描述性核查。历史参照只取同仓、同工作流精确路径、评分早于本例创建且具备两套模型输入的运行。原始日志行数、平台 attempt 数与平台最终结论分别计数。回执用 `report_author` 记录报告作者刘陈昱，用 `reviewer_kind=AI`、`human_review_performed=false` 记录判读方式。缺乏可判对照时保留误报率和有效新增异常数为未定。[实现](ghawtrace/p07/evidence_audit.py) · [复核回执](reports/p07/p07_t03_evidence_audit.json)

**原实名人工盲审协议。** 仅在 `evaluation` 比较 Top-20 交集、Jaccard、进出榜及每组消融。排名提升 = 结构化排名 − 联合排名；默认从提升 ≥10 位和提升 ≤0 位各抽至多 12 个，取两组可得的相同数量，种子 20261202，每例至多 12 个已排序的证据定位。判读者盲于分组、排名和消融，交回异常、正常或证据不足；前两类须引用定位。正式新增案例还须进入联合 Top-K，且移除判读者所引证据对应的信号组后排名回落。逐组公布有定位、有裁决和证据不足的例数。结论限于具备同期证据的评估段抽样。缺 P06 为 `waiting_for_p06`；已配对但抽样无证据定位为 `awaiting_p06_evidence`，无可配对样本为 `no_qualifying_pairs`。若回填时某组全为证据不足，结论为 `null`、状态 `insufficient_evidence`。抽样未覆盖新入榜者或其引用与消融仍未能归因时，也保留未决结果；已观测到有证据支持且消融回落的入榜案例可单独成立。正式课程全量须由实际判读者完成并署名；样本与模拟回填仅产生 `development_only`。[复跑与交接](README.md#p07-review) · [真实等待状态](reports/p07/p07_review_status.json)

## 环境定版与复现

教师指定 `root` 密码登录，组内地址见腾讯文档。本组已从 node1 读回正式 HDFS 批次。[登录](README.md#登录课程集群)

容量据万明浩 11 月 22 日巡检，角色据 P02-T02 验收。五机共用 CentOS 7 x86_64、内核 `3.10.0-327.el7.x86_64`、Oracle JDK `1.8.0_471`、Python `2.7.5`，另装 Spark 3.5.7。当时未见 Python 3、conda、NFS 工具或网络挂载。node1–4 计算用 `/opt/spark` 2.0.0、`/usr/bin/python`。

| 节点 / IP | 角色 | 核数，内存总/可用 G | 根/home 可用 G | 巡检记录 |
|---|---|---|---|---|
| node1 / 10.176.62.226 | Spark Master、client Driver（RPC 7077、UI 8080） | 4（Xeon E5649 2.53 GHz），7.6/2.0 | 39/48 | 初查无守护进程，后启 Master，有 /opt/hadoop |
| node2 / 10.176.62.227 | Spark Worker | 4，7.6/1.1 | 16/34 | NameNode、SecondaryNameNode、ResourceManager |
| node3 / 10.176.62.228 | Spark Worker | 8，15/14 | 30/6.1 | DataNode、NodeManager，SSH 已验 |
| node4 / 10.176.62.229 | Spark Worker | 4，7.6/1.3 | 29/6.1 | DataNode、NodeManager |
| node5 / 10.176.62.230 | Hadoop 2.7.7 HDFS | 4，7.6/5.7 | 41/48 | 本机 Spark 2.4.8 Master/Worker、NameNode、SecondaryNameNode、DataNode，另装 Spark 2.0.0 |

根分区 50G、home 48G，node3/4 的 home 已用 88%（巡检日）。共享 `hdfs://10.176.62.230:9000` 在 node5 单 DataNode 上，49.98 GB，可用 40.89 GB，已验 mkdir/put/cat/rm。默认 FS 因节点而异（node1 曾指 node1:9000），用完整 URI 或显式设 `spark.hadoop.fs.defaultFS`。清洗、聚合 JVM 用 UTC。

| 操作 | 所在节点与命令 |
|---|---|
| Master 启动 / 停止 | node1：`/opt/spark/sbin/start-master.sh` / `/opt/spark/sbin/stop-master.sh` |
| Worker 启动 / 停止 | 各 Worker：`/opt/spark/sbin/start-slave.sh spark://10.176.62.226:7077` / `/opt/spark/sbin/stop-slave.sh` |
| 清洗、压测、画像提交 | node1，实参、HDFS 路径及 Driver/Executor UTC 配置见 [README](README.md#p02-集群清洗与分区实验) |

原片转码记录输入/输出 SHA-256。P02 保留行中结论 null 或 trim 后为空计 unfinished，P05 按状态非 completed 计 `not_completed`。固定批次均命中同一批 257 行，计入活动。

三台 Worker、8 个执行器（各 2 核 / 1536m）做分区实验。`workers_with_completed_tasks` 计执行器，物理节点按 host 去重。200→24 分区均产 10,302 行且摘要相同，30.410→21.607 秒（−28.95%），输出分区 −88%，零溢写。P03 用 24 分区、最多 12 核。[200 分区](reports/p02/p02_t05_p200_report.json) · [24 分区](reports/p02/p02_t05_p24_report.json)

P03 全量 59 个周一中首个无可见工作流，输出 58 个截点、11,377 个工作流、206,141 行。747-run 样本通常耗时 1–3 秒，17 个工作流含 5 个非 cohort，before/complete/unknown/partial 各 432/264/290/17 周。P08 复跑记输入、代码版本、参数、时间范围及 Spark 应用 ID。[实验与版本](history.md#p03-cluster)
