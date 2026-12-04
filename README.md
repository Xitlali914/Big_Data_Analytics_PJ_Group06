# Agent 运行行为画像与异常发现

大数据分析技术期末项目 · 第 6 组 · 选题 5

在课程集群分析 GitHub Agent 工作流画像、运行异常和节律，用日志追查遗漏案例，演示从工作流回溯到 run 和日志行。

## 当前可用内容

P00–P06 已在主仓验收。P01 提供共用样本；P02 完成五节点盘点、清洗、分区实验与日志覆盖审计。P03 三台 Worker 双跑 11,396 × 106 画像并独立对账，59 个 UTC 周的四表已发布 HDFS。P04 三台 Worker 将同批工作流分为 6+1 类。P05 运行评分经集群双跑与本机 Spark 4 逐键对账，生命周期检测与回测在开发机全量复现。[P04 聚类与取表](#p04-clustering) · [T01 评分](#p05-run-scores) · [T02/T03 回测](#p05-replay)

P07 在真实课程指纹上完成同样本双模型、分组消融和 24 例盲包。正式共同样本为 15,605 个 run。P07-T03 已由 Codex 署名完成证据复核，原定真人盲审未执行。24 个盲样均证据不足；另核 14 个新入榜 run 的日志、消融和平台结果。集群演示与查询由 `codex/p08` 交付。[复核方法与结果](#p07-ai-review) · [正式对照回执](reports/p07/p07_course_paired.json)

代码、文档入 Git；课程群或组内共享的原件与批次另存。

| 材料 | 内容 |
|---|---|
| `大数据分析技术项目-2026版.pptx` | 第 4 页选题，第 5–6 页集群、汇报与提交要求 |
| `GHAWTrace_ref/runs.rar` | 165 片 Parquet 2.6（19 列，ZSTD），4,112,526 个唯一 run，2,969 个仓库、11,396 个有记录的工作流 |
| `GHAWTrace_ref/logs.rar` | 92 个仓库 TAR、30,427 个非空 attempt ZIP，对应 30,393 个 run、475 个工作流，均能关联运行表 |
| `GHAWTrace_ref/2611.06866v1.pdf` | 采集、日志留存与案例；核验的 25,014 个工作流中 13,618 个未观测到运行 |
| `GHAWTrace_ref/read_runs.py` | 教师整表、逐片、DuckDB SQL 示例，默认 Windows 路径 |

## 开发者第一次运行

可直接取共享批次。自行生成用 Python 3.12（实测 3.12.14）和 `unar`。已解包时将 `P01_INPUT` 指向 `runs/*.parquet`、`logs/*.tar` 的共同父目录，跳过解包。

```sh
python3.12 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt

P01_INPUT="$PWD/.local/ghawtrace"
mkdir -p "$P01_INPUT"
unar -q -D -o "$P01_INPUT" GHAWTrace_ref/runs.rar
unar -q -D -o "$P01_INPUT" GHAWTrace_ref/logs.rar

mkdir -p .local
python -m ghawtrace.pipeline --input-root "$P01_INPUT" --output-root .local/p01 --mode sample > .local/p01-result.json
BATCH=$(python -c 'import json; print(json.load(open(".local/p01-result.json"))["batch_dir"])')
python -m unittest discover -s tests -v
```

- `sample/full` 均扫描原片和 TAR，返回 `batch_dir/reused`。可复用批次含 `manifest.json`、运行投影 `runs_input.parquet`、按 `tar_path/tar_member` 定位 ZIP 的 `attempt_index.parquet`。
- 样本 747 个 run、294 条 attempt 索引。`sample_manifest.json` 列 run ID、六类锚点与 12 个完整工作流（cohort）。按周或工作流统计取完整 cohort，合成边界例见测试。[批次约定](technology_stack.md#表的粒度与分析口径)
- 缺 PySpark 跳过 4 项。完整回归需 JDK 21、`pip install pyspark==4.0.1` 和以下配置。

```sh
TZ=UTC SPARK_LOCAL_IP=127.0.0.1 PYTHONPATH="$PWD/ghawtrace/p02:$PWD" PYSPARK_PYTHON="$(command -v python)" \
  PYSPARK_SUBMIT_ARGS='--py-files ghawtrace/p02/clean_runs.py --conf spark.ui.enabled=false --conf spark.sql.ansi.enabled=false --conf spark.sql.shuffle.partitions=4 --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC pyspark-shell' \
  python -m unittest discover -s tests -v
```

### 登录课程集群

课程网内 `ssh root@10.176.62.226`，输入课程群口令，`hostname` 应为 `node1`。IP 见腾讯文档第 6 组行；失败向教师报节点、错误。[节点分工](technology_stack.md#环境定版与复现)

### P02 集群清洗与分区实验

HDFS 已有全量输入。自行转码用 `python ghawtrace/p02/convert_for_spark2.py "$P01_INPUT/runs" .local/runs_snappy`（Python 3，13 列，Parquet 1.0/Snappy）。输入输出目录互不包含，附正整数取前几片，`--clean-output` 清空旧输出。

node1 仓库根目录用 Bash 新建输出，36 个 Shuffle 分区清洗，同批对照 24/200 分区。

```bash
NN=hdfs://10.176.62.230:9000
DATA="$NN/data/ghawtrace"
WORK=$(mktemp -d)
OUT="$DATA/p02_$(basename "$WORK")"
P02=ghawtrace/p02
submit() {
  /opt/spark/bin/spark-submit --master spark://10.176.62.226:7077 --deploy-mode client \
    --executor-cores 2 --executor-memory 1536m --conf "spark.hadoop.fs.defaultFS=$NN" \
    --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
    --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC "$@"
}
submit --conf spark.sql.shuffle.partitions=36 "$P02/clean_runs.py" \
  "$DATA/runs_snappy" "$OUT/clean" "$WORK/clean.json"
TOKEN=$(python -c 'import json,sys; print(json.load(open(sys.argv[1]))["batch_token"])' "$WORK/clean.json")
for n in 24 200; do
  submit --conf "spark.sql.shuffle.partitions=$n" "$P02/partition_bench.py" \
    "partition-p$n" "$OUT/clean/batches/$TOKEN/runs_clean" "$OUT/p$n" "$WORK/p$n.json"
done
```

冒烟作业按组计数求和，输入无表头 TSV（组键、整数）。三个合成边界脚本应均输出 `ALL PASS`。

```bash
printf 'alpha\t1\nalpha\t2\nbeta\t3\nbeta\t5\ngamma\t4\n' | hdfs dfs -put - "$OUT/sample.tsv"
submit "$P02/p02_t02_smoke.py" "$OUT/sample.tsv" "$OUT/smoke"
for test in verify_nullable_fields inject_failure verify_time_precision; do
  /opt/spark/bin/spark-submit --master 'local[1]' --py-files "$P02/clean_runs.py" \
    --conf spark.pyspark.python=python --conf spark.pyspark.driver.python=python \
    --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
    --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC "$P02/$test.py"
done
```

[边界案例与批次差异](history.md#p02-revisions) · [集群启停](technology_stack.md#环境定版与复现)

### P02 日志覆盖审计

开发机 Python 3 沿用 P01 的 `BATCH`、`P01_INPUT`，样本/全量通用。

```sh
python -m ghawtrace.p02.coverage --batch "$BATCH" --tar-dir "$P01_INPUT/logs" --output .local/coverage.json
```

核各 TAR 的 ZIP、唯一 run、工作流数；按 UTC 创建月 × 原始 event 报覆盖分子、分母。多 attempt 按唯一 run 计，供 P06 对账。[全量报告](reports/p02/p02_t04_coverage.json)

### P03 工作流画像与周特征

输入支持 P01 批次（优先读 `runs_input.parquet`）、P02 `runs_clean`、单个 Parquet 或 Hive 嵌套分区。[必需列](technology_stack.md#表的粒度与分析口径)

```sh
python -m ghawtrace.feature_pipeline --runs-input "$BATCH" --output-root .local/p03
```

画像、事件、周面板、截点四表与 manifest 同批，记录输入摘要及 11 项对账。同输入可复用；样本约 1–3 秒，全量约 1–2 分钟。自动发现样本清单或用 `--sample-manifest` 指定。完整 cohort 可判零运行周，其余未观测周记 `unknown`。`--cutoffs` 指定截点表；`--cutoff-grid none` 关闭默认网格，保留空表结构。[字段](technology_stack.md#表的粒度与分析口径) · [手算例](tests/test_p03.py)

### 组员取用已验收的全量表

P04 用 `workflow_profile`，P05 用周表与截点表，P07 用截点特征，事件明细见 `workflow_event_mix`。四表共用成功 manifest；共享根目录提供 P06 用的 P02-T04 覆盖报告。node1 用 Spark 2 核行数与 UTC 范围。

```sh
HDFS=hdfs://10.176.62.230:9000/data/ghawtrace
SHARED="$HDFS/group06_accept_xrxGyscu"
FEATURES="$SHARED/p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2"
/opt/spark/bin/spark-submit --master 'local[1]' --py-files ghawtrace/p02/clean_runs.py \
  --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
  --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC \
  ghawtrace/p03/read_features.py "$FEATURES"
```

下游沿用 UTC 配置及 `--py-files ghawtrace/p03/read_features.py,ghawtrace/p02/clean_runs.py`，通过 `from read_features import read_features`、`df = read_features(spark, batch_uri, "workflow_profile")` 读取。Python 3 / PyArrow 可直接读下载的 Parquet。

### 复跑 P03-T02 集群验收

node1 沿用 P02 的 `submit`、`DATA`。Worker 按工作流聚合，gzip JSON 行含分区、节点及应用 ID。

```sh
CLEAN_BATCH="$DATA/p02_t03_run1/batches/app-20261125190005-0027_8644c332"
WORK=$(mktemp -d)
SPARK_OUT="$DATA/p03_$(basename "$WORK")"
submit --conf spark.cores.max=12 --conf spark.sql.shuffle.partitions=24 \
  ghawtrace/p03/spark_profile.py "$CLEAN_BATCH" "$SPARK_OUT"
CLEAN="$WORK/${CLEAN_BATCH##*/}"
hdfs dfs -get "$CLEAN_BATCH" "$CLEAN"
hdfs dfs -get "$SPARK_OUT" "$WORK/spark-out"
(cd "$CLEAN/runs_clean" && sha256sum *.parquet) > "$WORK/clean.sha256"
echo "$WORK"
```

复制整个 `WORK` 到 Python 3 开发机并重设路径。仓库根目录重建四表，核输入摘要、多机证据、画像键值及空值，预期 `mismatches: 0`。

```sh
CLEAN="$WORK/app-20261125190005-0027_8644c332"
python -m ghawtrace.feature_pipeline --runs-input "$CLEAN/runs_clean" --output-root "$WORK/reference"
python -m ghawtrace.p03.verify_cluster --reference "$WORK"/reference/p03-* \
  --spark-output "$WORK/spark-out" --p02-marker "$CLEAN/_SUCCESS" \
  --clean-sha256 "$WORK/clean.sha256" --report "$WORK/acceptance.json"
```

<a name="p04-clustering"></a>

### P04 无监督聚类与行为原型

在 Python 3 开发机仓库根目录安装 `requirements.txt`（含 `scikit-learn==1.6.1`）。正式输入为已验收的 P03 画像（11,396 × 106），`P03_LOCAL` 可指定本地批次目录或其中的 `workflow_profile.parquet`。先运行全量，保留返回的批次路径供跨引擎复核。

```bash
P03_ID=$(python -c 'import json; print(json.load(open("reports/p03/p03_t02_acceptance.json"))["p03_batch"])')
P03_LOCAL=${P03_LOCAL:-.local/p03/$P03_ID}
P04_OUT=${P04_OUT:-.local/p04}
SKLEARN_LOCAL=$(python -m ghawtrace.p04.cluster_pipeline --profile-input "$P03_LOCAL" --output-root "$P04_OUT" --mode full |
  python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
```

样本冒烟时，用 P01 样本 `BATCH` 生成 P03 画像，再用同一聚类入口。此样本结果不参与下方全量对照。

```bash
P03_SAMPLE=$(python -m ghawtrace.feature_pipeline --runs-input "$BATCH" --output-root .local/p03-sample |
  python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
python -m ghawtrace.p04.cluster_pipeline --profile-input "$P03_SAMPLE" --output-root "$P04_OUT" --mode sample
```

输出不可变批次含 `workflow_clusters.parquet`、`k_selection.json`、`prototypes.json` 和 `manifest.json`。1,186 个单次运行工作流（`run_count == 1`）单独归入 `cluster_id=-1`（`isolated_single_run`），10,210 个多运行工作流以 10 维特征聚类。[口径与特征](technology_stack.md#p04-clustering)

**组内取表。** 在 node1 用 PySpark 2 读取已发布的正式 HDFS 聚类结果。

```python
batch = "hdfs://10.176.62.230:9000/data/ghawtrace/group06-p04-20261128/full/p04-app-20261128094503-0046-04d83a2a84d4"
clusters = spark.read.parquet(batch + "/workflow_clusters")
print(clusters.count(), clusters.select("repo_id", "workflow_path").distinct().count())  # 均为 11396
```

**课程集群复跑。** 在 node1 的仓库根目录打包 Python 源文件供执行器导入，两轮均读 HDFS 上同一 P03 批次。`spark.locality.wait=0s` 关闭数据本地性等待，实际参与的 Worker 及行数由验收程序核对。

```bash
NN=hdfs://10.176.62.230:9000
FEATURES="$NN/data/ghawtrace/group06_accept_xrxGyscu/p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2"
WORK=$(mktemp -d)
BUNDLE="$WORK/p04_bundle.zip"
OUT="$NN/data/ghawtrace/p04_$(basename "$WORK")"
python -c "import os,sys,zipfile; z=zipfile.ZipFile(sys.argv[1],'w'); [z.write(os.path.join(r,f)) for r,_,fs in os.walk('ghawtrace') for f in fs if f.endswith('.py')]; z.close()" "$BUNDLE"
submit_p04() {
  /opt/spark/bin/spark-submit --master spark://10.176.62.226:7077 --deploy-mode client \
    --executor-cores 2 --executor-memory 1536m --conf spark.cores.max=12 \
    --conf spark.locality.wait=0s --conf "spark.hadoop.fs.defaultFS=$NN" \
    --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
    --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC \
    --py-files "$BUNDLE,ghawtrace/p03/read_features.py,ghawtrace/p02/clean_runs.py" "$@"
}
submit_p04 --conf spark.sql.shuffle.partitions=24 ghawtrace/p04/spark_cluster.py \
  "$FEATURES" "$OUT/full" --k-values 4,5,6,7,8 --seeds 42,102,202 --selected-k 6 --primary-seed 42 --n-init 5 --partitions 24
submit_p04 --conf spark.sql.shuffle.partitions=17 ghawtrace/p04/spark_cluster.py \
  "$FEATURES" "$OUT/repeat" --k-values 6 --seeds 42 --selected-k 6 --primary-seed 42 --n-init 5 --partitions 17
```

**开发机验收。** 对刚复跑的批次，在 node1 用 `hdfs dfs -get` 导出两次作业各自打印的 `P04_SUCCESS` 地址，复制到开发机，并把 `FULL_LOCAL`、`REPEAT_LOCAL` 设为各自含 `manifest.json` 的目录。也可直接从课程网下载已验收的两批；以下命令在开发机运行，地址来自入库回执。

```bash
NODE=root@10.176.62.226
P04_RECEIPT=reports/p04/p04_cluster_acceptance.json
FULL_URI=$(python -c 'import json,sys; print(json.load(open(sys.argv[1]))["output_uri"])' "$P04_RECEIPT")
REPEAT_URI=$(python -c 'import json,sys; print(json.load(open(sys.argv[1]))["repeat_run"]["output_uri"])' "$P04_RECEIPT")
REMOTE_DIR=$(ssh "$NODE" mktemp -d)
P04_INPUTS=$(mktemp -d "$P04_OUT/inputs.XXXXXXXX")
ssh "$NODE" hdfs dfs -get "$FULL_URI" "$REPEAT_URI" "$REMOTE_DIR" &&
  scp -r "$NODE:$REMOTE_DIR/${FULL_URI##*/}" "$NODE:$REMOTE_DIR/${REPEAT_URI##*/}" "$P04_INPUTS/"
FULL_LOCAL="$P04_INPUTS/${FULL_URI##*/}"
REPEAT_LOCAL="$P04_INPUTS/${REPEAT_URI##*/}"
```

用全量画像、两次 Spark 批次和本机全量聚类核键集、标准化精度、网格、Worker 行数及跨引擎结果，报告写入本地输出目录。[集群验收](reports/p04/p04_cluster_acceptance.json) · [K 选型](reports/p04/p04_k_selection.json) · [原型与边界](reports/p04/p04_prototypes.json) · [HDFS 读回](reports/p04/p04_hdfs_readback.json)

```bash
python -m ghawtrace.p04.verify_clusters --profile-input "$P03_LOCAL" \
  --spark-batch "$FULL_LOCAL" --repeat-batch "$REPEAT_LOCAL" \
  --local-batch "$SKLEARN_LOCAL" --report-dir "$P04_OUT/verification"
```

<a name="p05-run-scores"></a>

### P05-T01 单次运行评分

T01 核 P02 不可变批次的 JSON `_SUCCESS` 及 `runs_clean/` 逐片 SHA-256。样本筛目标，同工作流历史仍用全量。开发机 Bash 沿用完整回归环境、P03 的 `WORK` 和 P01 样本 `BATCH`；也可另取 `CLEAN_BATCH`，指定 `CLEAN`、`SAMPLE`。

```bash
CLEAN="$WORK/app-20261125190005-0027_8644c332"
SAMPLE="$BATCH/sample_manifest.json"

OUT=$(mktemp -d "$PWD/.local/p05-rerun.XXXXXXXX")
export SPARK_LOCAL_IP=127.0.0.1
export PYSPARK_PYTHON="$(command -v python)"
score_runs() {
  spark-submit --master 'local[4]' --driver-memory 3g \
    --conf spark.sql.shuffle.partitions=24 \
    --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
    --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC \
    ghawtrace/p05/score_runs.py "$CLEAN" "$@"
}
score_runs "$OUT/sample" --sample-manifest "$SAMPLE"
score_runs "$OUT/full"
score_runs "$OUT/repeat" --partitions 17
python -m ghawtrace.p05.verify_scores --clean-batch "$CLEAN" --sample-manifest "$SAMPLE" \
  --sample-batch "$OUT"/sample/p05-* --full-batch "$OUT"/full/p05-* \
  --repeat-batch "$OUT"/repeat/p05-* > "$OUT/acceptance.json"
```

作业返回批次路径。P07/P08 核清单 `status=success` 后按 `run_id` 连接。全量 4,112,526 个唯一 run、样本 747 个，逐键对账业务列，从清洗记录独立复算样本与具名案例。[评分口径](technology_stack.md#p05-scoring) · [本机报告](reports/p05/p05_t01_acceptance.json)

**组内取表。** node1 用 PySpark 读正式全量。

```python
batch = "hdfs://10.176.62.230:9000/data/ghawtrace/group06-p05-FIx6sUOQ/full/p05-app-20261127011053-0038-9a9bf37e4593"
scores = spark.read.parquet(batch + "/run_scores")
print(scores.count(), scores.select("run_id").distinct().count())  # 均为 4112526
```

**集群复跑。** node1 沿用 `submit`、`DATA`、`CLEAN_BATCH`，`SAMPLE` 指向本节点 P01 样本清单。三次各返回 HDFS 批次地址。

```bash
WORK=$(mktemp -d)
OUT="$DATA/p05_$(basename "$WORK")"
score() {
  submit --conf spark.cores.max=12 --conf spark.sql.shuffle.partitions=24 \
    ghawtrace/p05/score_runs.py "$CLEAN_BATCH" "$@"
}
score "$OUT/sample" --sample-manifest "$SAMPLE"
score "$OUT/full"
score "$OUT/repeat" --partitions 17
```

开发机用 `verify_scores` 读 `hdfs dfs -get` 导出的三批，加 `--compare-local-full 本机全量批次目录`，逐键比跨版本业务字段，按 Worker、状态、原因核落盘行数。[集群验收](reports/p05/p05_t01_cluster_acceptance.json) · [HDFS 读回](reports/p05/p05_t01_hdfs_readback.json)

<a name="p05-replay"></a>

### P05-T02/T03 生命周期区间与回放

在开发机仓库根目录用 Bash、Python 3 运行。T02 读 `workflow_week` 检测沉寂、恢复、突发。连续完整周可判沉寂或突发，正计数的 `partial` 提供活动证据；`unknown`、`before_first_observation` 中断连续性。T03 再读同批 `workflow_asof` 和同源 T01 评分。

```bash
P05_OUT=${P05_OUT:-.local/p05-replay}
mkdir -p "$P05_OUT"
batch_dir() { python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])'; }
```

**样本。** 沿用 P01 样本 `BATCH`。P03 清单仅记行数、字节数，取周表独跑 T02 得 22 段（`verified=false`）。评估窗含 59 个 `unknown` 工作流周，T03 预期报 `The evaluation period is not fully observed through its last complete week` 后退出。

```bash
P03_SAMPLE=$(python -m ghawtrace.feature_pipeline --runs-input "$BATCH" --output-root .local/p03-sample | batch_dir)
WEEK_ONLY=$(mktemp -d "$P05_OUT/sample-week.XXXXXXXX")
cp "$P03_SAMPLE/workflow_week.parquet" "$WEEK_ONLY/"
T02_SAMPLE=$(python -m ghawtrace.p05.lifecycle_pipeline --p03-batch "$WEEK_ONLY" --output-root "$P05_OUT/lifecycle" | batch_dir)
python -m ghawtrace.p05.backtest --p03-batch "$P03_SAMPLE" --lifecycle-batch "$T02_SAMPLE" --output-root "$P05_OUT/backtest"
```

**正式输入。** 本机使用默认路径；其他副本设 `P03`、`P05_SCORES`。T01 取集群原批次（Spark 4 复算值相同，分片摘要不同）。

```bash
P03_REF=reports/p03/p03_t02_acceptance.json
P03_ID=$(python -c 'import json,sys; print(json.load(open(sys.argv[1]))["p03_batch"])' "$P03_REF")
P03=${P03:-.local/p03/$P03_ID}
P05_SCORES=${P05_SCORES:-.local/group06-p05-FIx6sUOQ/full}
```

缺批次时，在课程网从 node1 取回。

```bash
NODE=root@10.176.62.226
SHARED=hdfs://10.176.62.230:9000/data/ghawtrace/group06_accept_xrxGyscu
T01_URI=$(python -c 'import json; print(json.load(open("reports/p05/p05_t01_hdfs_readback.json"))["hdfs_batch"])')
REMOTE_DIR=$(ssh "$NODE" mktemp -d)
INPUTS=$(mktemp -d "$P05_OUT/inputs.XXXXXXXX")
ssh "$NODE" hdfs dfs -get "$SHARED/$P03_ID" "$T01_URI" "$REMOTE_DIR" &&
  scp -r "$NODE:$REMOTE_DIR/$P03_ID" "$NODE:$REMOTE_DIR/${T01_URI##*/}" "$INPUTS/"
P03="$INPUTS/$P03_ID"
P05_SCORES="$INPUTS/${T01_URI##*/}"
```

**全量复跑。** P03 回执核周表、截点表，T01 清单核 P02 来源与评分器 SHA-256。 `lifecycle_intervals.parquet` 每区间一行，批次 `43009afc…` 共 11,044 段。先生成 `review_intervals.csv`、`review_runs.csv`，再用入库裁决复现报告。`sample_key` 对齐裁决并隐藏组别，`pair_id` 只存独立键表。

```bash
T02=$(python -m ghawtrace.p05.lifecycle_pipeline --p03-batch "$P03" --output-root "$P05_OUT/lifecycle" \
  --expect-p03 "$P03_REF" --report "$P05_OUT/p05_t02_acceptance.json" | batch_dir)
replay() {
  python -m ghawtrace.p05.backtest --p03-batch "$P03" --lifecycle-batch "$T02" --run-scores "$P05_SCORES" \
    --expect-p03 "$P03_REF" --expect-p02-batch app-20261125190005-0027_8644c332 --output-root "$P05_OUT/backtest" "$@"
}
R=reports/p05
replay --report "$P05_OUT/bootstrap.json"
replay --previous-interval-review "$R/p05_t03_interval_verdicts_v1.csv" --previous-interval-key "$R/p05_t03_interval_review_key.json" \
  --interval-verdicts "$R/p05_t03_interval_verdicts.csv" --run-verdicts "$R/p05_t03_run_verdicts.csv" --report "$P05_OUT/p05_t03_acceptance.json"
python -m ghawtrace.p05.parameter_evidence --p03-batch "$P03" --output "$P05_OUT/p05_t03_parameter_evidence.json"
```

T03 批次 `d6fe459c…`，12 周内报警 1,095 沉寂、339 突发、127 恢复。区间标记/对照人工阳性 35/40 对 5/31，run 高分 50/50 对随机 11/50。初始 `awaiting_review`、部分判读 `partial`，两类齐全为 `success`。逐周回放、低支持及截尾见 T03 回执，阈值敏感性见参数报告。[T02](reports/p05/p05_t02_acceptance.json) · [T03](reports/p05/p05_t03_acceptance.json) · [参数实验](reports/p05/p05_t03_parameter_evidence.json)

<a id="p07-review"></a>
### P07 归档候选、评分与盲审

用已验收的 P01 全量索引、P03 历史截点和 P05-T01 集群全量评分，在 Python 3 开发机复跑。`DATA_ROOT` 指向组内取得的批次根目录。在独立 worktree 执行下列命令时，默认取主工作树的 `.local`；若三份输入另存，分别设置 `P01`、`P03`、`P05`。两个模式都从同一批全量输入选 run。[依赖](requirements.txt) · [输入摘要与环境](reports/p07/p07_structured_acceptance.json)

```sh
export DATA_ROOT="${DATA_ROOT:-$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/.local}"
P01="${P01:-$DATA_ROOT/p01/full-7ad7075ddaffa6b22dbc62527fef47fd39aec7373769c1ea70be6c2ce1b76ceb}"
P03="${P03:-$DATA_ROOT/p03/p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2}"
P05="${P05:-$DATA_ROOT/group06-p05-FIx6sUOQ/full}"
OUT="$DATA_ROOT/p07/course-joint"
mkdir -p "$OUT"
batch_path() { python -c 'import json,sys; print(json.load(open(sys.argv[1]))["batch_dir"])' "$1"; }
run_baseline() {
  python -m ghawtrace.p07.pipeline --mode "$1" --p01 "$P01" --p03 "$P03" --p05 "$P05" \
    --output-root "$OUT/batches" > "$OUT/$1.json" &&
  python -m ghawtrace.p07.verify "$(batch_path "$OUT/$1.json")" --output "$OUT/$1-verified.json"
}
run_baseline sample && run_baseline full &&
  python -m ghawtrace.p07.review prepare --batch-dir "$(batch_path "$OUT/full.json")" --output-root "$OUT/reviews"
```

| 模式 | 归档候选 run | 训练 | 验证 | 评估 | 结构化排名合计 |
|---|---:|---:|---:|---:|---:|
| `sample`（`run_id % 10 == 0`） | 3,127 | 754 | 1,197 | 1,136 | 3,087 |
| `full`（全部归档） | 30,393 | 7,419 | 11,790 | 10,624 | 29,833 |

每行按评分时间划段，只有训练段参与拟合。全量 4,112,526 个 run 中，30,427 个非空 attempt ZIP 对应 30,393 个 run；另有 4,082,133 个 run 无归档。归档候选中 87 个缺历史截点、473 个 P05 历史不足。`candidates.parquet` 留下排除原因，`rankings.parquet` 的联合分数和排名为空。12 月 2 日仅含结构化特征的两次盲审准备均返回 `waiting_for_p06`。[真实回执](reports/p07/p07_review_status.json)

使用张锦稷已验收的 P06 全量指纹和脱敏证据，将 `P06` 设为同时含 `manifest.json`、`run_fingerprint.parquet`、`log_evidence.parquet` 的目录。用同一行集重拟合两套模型并制作盲审包。[P06 交接字段与消融口径](technology_stack.md#p07-model)

```sh
P06="${P06:-$DATA_ROOT/p06/full/p06-53580c30f981fc0b9af18c9d04cf02a7bd223bae5ce3d2c18699df31a9d3e72e}"
python -m ghawtrace.p07.pipeline --mode full --p01 "$P01" --p03 "$P03" --p05 "$P05" \
  --fingerprints "$P06" --output-root "$OUT/batches" > "$OUT/paired.json"
PAIRED=$(batch_path "$OUT/paired.json")
python -m ghawtrace.p07.verify "$PAIRED" --output "$OUT/paired-verified.json"
python -m ghawtrace.p07.review prepare --batch-dir "$PAIRED" --evidence-dir "$P06" \
  --output-root "$OUT/reviews" > "$OUT/packet.json"
REVIEW=$(batch_path "$OUT/packet.json")
python -m ghawtrace.p07.blind_handoff --review-dir "$REVIEW" --evidence-dir "$P06" --output "$OUT/P07-独立盲审.zip"
```

2026-12-04 课程运行生成了可直接交给判读者的 `P07-独立盲审.zip`，内含案例、46 条脱敏摘录、空白 JSONL 回填表及说明。协调人留存原批次和分组键。正式可比样本与逐 run 排名分别在 `$PAIRED/candidates.parquet`、`$PAIRED/rankings.parquet`；等量盲样覆盖 14 个有定位案例与 10 个无定位案例。[正式对照回执](reports/p07/p07_course_paired.json)

**可选的实名人工盲审。** 原盲包的准备状态为 `awaiting_blind_review`。若后续另行收集人工裁决，协调人只交 `blind/` 和抽中案例的 P06 脱敏证据给判读者，自己保存 `private/key.jsonl` 和带排名的 `manifest.json`。收到正式课程指纹时，`prepare` 先重接 P06、复训双模型和消融，逐行核对三表。若抽中的案例均无证据定位，则保留 `awaiting_p06_evidence`。判读者按案例填写 `verdicts.template.jsonl`，用从 1 起的定位序号引用证据。将 `FILLED` 设为回填文件、`REVIEWER` 设为实际判读者姓名，经本人确认已盲判后运行下列命令。输出按组列出证据支持异常、正常上下文和证据不足的数量，另列新入榜、引用的信号组移除后排名回落的受支持案例。两组任一组均无可裁决案例时列为 `insufficient_evidence`；有入榜变化但抽样未覆盖或归因未决时，新增案例结论可为空。[盲审实现](ghawtrace/p07/review.py) · [独立模拟边界回执](reports/p07/p07_fixture_checks.json)

```sh
python -m ghawtrace.p07.review finalize --review-dir "$REVIEW" --verdicts "$FILLED" \
  --reviewer "$REVIEWER" --attest-blind-review --output-root "$OUT/verdicts"
```

<a id="p07-ai-review"></a>

### P07-T03 的 AI 证据复核

刘陈昱委托 Codex 完成判读。输入为原 24 例盲包，逐例判读已先固定在本地提交 `f3d0f4e`。当时已知组级统计和一个盲样外案例。上升组和对照组各有 12 例，分别有 10 例和 4 例有定位。46 行脱敏摘录都只显示内部重试，余下 10 例没有可定位摘录。两个组的 24 例均记录为证据不足。运行异常数与误报数均未确定。[冻结的逐例判断](reports/p07/p07_t03_codex_blind.json)

固定样本没有涵盖新入榜 run。揭盲后另查全部 14 个新入榜 run，逐例核对平台最终结论、同仓同工作流的既往可比记录、原归档定位和按组消融。14 个 run 共产生 597 行重试证据，平台最终记录 9 次失败、5 次成功，每个 run 都只有 1 次平台 attempt。移除内部重试特征后全部排名回落，13 个退出联合 Top-20。该回访揭示重试行为及其对排名的影响，无法据此估计异常检出率。[复核回执与逐例定位](reports/p07/p07_t03_evidence_audit.json)

沿用本节已定义的 `PAIRED`、`P01`、`P06`、`REVIEW` 和 `OUT`。在 P07 分支运行下例，会从原始模型批次重建排名对照和盲包、核验冻结判断与定位、复算新入榜案例，并输出 AI 复核回执。本次未执行实名人工盲审，`review finalize` 仍供实际人工判读后使用。

```sh
python -m ghawtrace.p07.evidence_audit --frozen reports/p07/p07_t03_codex_blind.json \
  --model "$PAIRED" --p06 "$P06" --p01 "$P01" --packet "$REVIEW" --output "$OUT/evidence-audit.json"
cmp "$OUT/evidence-audit.json" reports/p07/p07_t03_evidence_audit.json
```

### 教师脚本双分片抽查（可选）

macOS/Linux 需 `pyarrow`、`pandas`、`unar`、教师脚本与 `runs.rar`。

```sh
export PJ_SAMPLE_DIR="$(mktemp -d)"
unar -q -D -o "$PJ_SAMPLE_DIR" GHAWTrace_ref/runs.rar \
  runs/part-00000.parquet runs/part-00001.parquet
python3 - <<'PY'
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path("GHAWTrace_ref").resolve()))
import read_runs

read_runs.RUNS_DIR = str(Path(os.environ["PJ_SAMPLE_DIR"]) / "runs")
columns = ["run_id", "event", "conclusion", "created_at", "run_attempts"]
shard_sizes = [len(frame) for frame in read_runs.iter_shards(columns)]
assert shard_sizes == [25_000, 25_000], shard_sizes
print(f"{len(shard_sizes)} 个分片，共 {sum(shard_sizes):,} 行")
PY
```

预期 `2 个分片，共 50,000 行`。全量抽查将 `RUNS_DIR` 指向 165 片目录，安装 `duckdb`，`read_runs.query("SELECT count(*) AS n FROM runs")` 应得 4,112,526。

## 系统设计与开发顺序

万明浩负责集群清洗与分区实验，黄志成主责画像，刘陈昱交付日志覆盖与运行评分、协作画像集群复算；季雨昊完成聚类，龙启波完成生命周期检测与回测。张锦稷负责 P06 日志指纹与定位，P07 已在真实可比样本完成联合评分。P08 由刘陈昱集成和演示、黄志成独立复核，两人互相复跑代表案例。P08 正式课程演示见其阶段分支。UTC 创建期 2025-08-14 至 2026-09-21，最终更新评分延至 2026-10-17。[分工](plan.md) · [课程索引](technology_stack.md#课程资料与查阅路径) · [Git 规则](AGENTS.md)

## 课程交付

总评平时 20%、PJ 80%（`week1.1.大数据分析技术.pptx` 第 36 页）。每组至多六人，集群搭建环境，报告与系统演示共 20–30 分钟。PPT 列成果、过程、数据集、经验、分工，每人展示实现与证据。提交**源代码及使用说明、PPT、项目文档**，期限与入口依教师通知。
