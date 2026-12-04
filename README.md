# Agent 运行行为画像与异常发现

大数据分析技术期末项目 · 第 6 组 · 选题 5

在课程集群分析 GitHub Agent 工作流的画像、异常和节律，从工作流、run 追至日志行，查找结构化指标遗漏的案例。

## 当前可用内容

P00–P06 已验收。P01 提供共用样本，P02 核五节点、清洗、分区及日志覆盖。P03 三台 Worker 双跑 11,396 × 106 画像，四表独立对账后发布 HDFS，覆盖 59 个 UTC 周。P04 三台 Worker 聚为 6+1 类。P05 集群评分双跑并与本机 Spark 4 逐键对账，生命周期检测与回放已在开发机全量复现。[P04 聚类](#p04-clustering) · [运行评分](#p05-run-scores) · [生命周期回测](#p05-replay)

P06 全量批次含 30,393 个归档 run、49,476 行脱敏证据。P07 已验课程结构化基线。刘陈昱可用该批次复跑正式联合评分并交独立盲审。[P06 全量](#p06-full) · [P07 复跑与盲审](#p07-review)

P08 已从教师原件双跑基础链路，能从工作流查至 run、归档 attempt 和同批结构化排名。PR #7 已用真实 P06 查证据。双模型排名已有模拟联调，正式排名与两人复核待办。[基础查询](#p08-replay) · [日志与排名](#p08-advanced)

Git 保存代码、文档，课程群或组内另存原件、批次。

| 材料 | 内容 |
|---|---|
| `大数据分析技术项目-2026版.pptx` | 第 4 页选题，第 5–6 页集群、汇报与提交要求 |
| `GHAWTrace_ref/runs.rar` | 165 片 Parquet 2.6（19 列，ZSTD），4,112,526 个唯一 run，2,969 个仓库、11,396 个有记录的工作流 |
| `GHAWTrace_ref/logs.rar` | 92 个仓库 TAR、30,427 个非空 attempt ZIP，对应 30,393 个 run、475 个工作流，均能关联运行表 |
| `GHAWTrace_ref/2611.06866v1.pdf` | 采集、日志留存与案例；核验的 25,014 个工作流中 13,618 个未观测到运行 |
| `GHAWTrace_ref/read_runs.py` | 教师整表、逐片、DuckDB SQL 示例，默认 Windows 路径 |

## 开发者第一次运行

可取共享批次，或用 Python 3.12（实测 3.12.14）和 `unar` 自建。已解包则将 `P01_INPUT` 设为 `runs/*.parquet` 与 `logs/*.tar` 的共同父目录。macOS 测试直接调用解析器时需物理临时路径，先执行 `export TMPDIR="$(cd "${TMPDIR:-/tmp}" && pwd -P)"`。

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

- `sample/full` 扫描原片和 TAR，返回 `batch_dir/reused`。批次含 `manifest.json`、运行投影 `runs_input.parquet`、记录 ZIP 的 `tar_path/tar_member` 的 `attempt_index.parquet`。
- 样本 747 个 run、294 个 attempt。`sample_manifest.json` 列 run ID、六类锚点及 12 个完整工作流（cohort）。按周或工作流统计用完整 cohort，测试含合成边界例。[批次约定](technology_stack.md#表的粒度与分析口径)
- 缺 PySpark 跳过 4 项，缺 P08 查询依赖时跳过相应测试。完整回归需 JDK 21、`python -m pip install -r requirements-p08.txt pyspark==4.0.1` 和以下配置。

```sh
TZ=UTC SPARK_LOCAL_IP=127.0.0.1 PYTHONPATH="$PWD/ghawtrace/p02:$PWD" PYSPARK_PYTHON="$(command -v python)" \
  PYSPARK_SUBMIT_ARGS='--py-files ghawtrace/p02/clean_runs.py --conf spark.ui.enabled=false --conf spark.sql.ansi.enabled=false --conf spark.sql.shuffle.partitions=4 --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC pyspark-shell' \
  python -m unittest discover -s tests -v
```

### 登录课程集群

课程网内 `ssh root@10.176.62.226`，输入课程群口令，`hostname` 应为 `node1`。IP 见腾讯文档第 6 组行；失败向教师报节点、错误。[节点分工](technology_stack.md#环境定版与复现)

### P02 集群清洗与分区实验

HDFS 已有全量输入。开发机自转码用 `python ghawtrace/p02/convert_for_spark2.py "$P01_INPUT/runs" .local/runs_snappy`（Python 3、13 列、Parquet 1.0/Snappy）。输入输出目录须互不包含。可追加正整数限制片数，`--clean-output` 清空旧输出。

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

开发机 Python 3，样本/全量沿用 P01 的 `BATCH`、`P01_INPUT`。

```sh
python -m ghawtrace.p02.coverage --batch "$BATCH" --tar-dir "$P01_INPUT/logs" --output .local/coverage.json
```

按 TAR 核 ZIP、唯一 run、工作流数，按 UTC 创建月 × 原始 event 报分子、分母。多 attempt 折为一个 run，供 P06 对账。[全量报告](reports/p02/p02_t04_coverage.json)

### P03 工作流画像与周特征

输入支持 P01 批次（优先读 `runs_input.parquet`）、P02 `runs_clean`、单个 Parquet 或 Hive 嵌套分区。[必需列](technology_stack.md#表的粒度与分析口径)

```sh
python -m ghawtrace.feature_pipeline --runs-input "$BATCH" --output-root .local/p03
```

画像、事件、周面板、截点四表共用 manifest，记输入摘要和 11 项对账。同输入可复用。样本约 1–3 秒，全量约 1–2 分钟。自动发现样本清单或用 `--sample-manifest` 指定。完整 cohort 可判零运行周，其余未观测周为 `unknown`。`--cutoffs` 指定截点表，`--cutoff-grid none` 关闭默认网格并保留空表结构。[字段](technology_stack.md#表的粒度与分析口径) · [手算例](tests/test_p03.py)

### 组员取用已验收的全量表

P04 用 `workflow_profile`，P05 用周表与截点，P07 用截点，事件明细在 `workflow_event_mix`。四表共用成功 manifest。共享根目录另存 P06 所需的 P02-T04 覆盖报告。node1 用 Spark 2 核行数与 UTC 范围。

```sh
HDFS=hdfs://10.176.62.230:9000/data/ghawtrace
SHARED="$HDFS/group06_accept_xrxGyscu"
FEATURES="$SHARED/p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2"
/opt/spark/bin/spark-submit --master 'local[1]' --py-files ghawtrace/p02/clean_runs.py \
  --conf spark.driver.extraJavaOptions=-Duser.timezone=UTC \
  --conf spark.executor.extraJavaOptions=-Duser.timezone=UTC \
  ghawtrace/p03/read_features.py "$FEATURES"
```

下游沿用 UTC 配置及 `--py-files ghawtrace/p03/read_features.py,ghawtrace/p02/clean_runs.py`，以 `from read_features import read_features`、`df = read_features(spark, batch_uri, "workflow_profile")` 读取；下载后可用 Python 3 / PyArrow 直接读。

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

开发机 Python 3 安装 `requirements.txt`（含 `scikit-learn==1.6.1`）。令 `P03_LOCAL` 指向验收的 11,396 × 106 画像批次或 `workflow_profile.parquet`。保留全量输出路径供跨引擎复核。

```bash
P03_ID=$(python -c 'import json; print(json.load(open("reports/p03/p03_t02_acceptance.json"))["p03_batch"])')
P03_LOCAL=${P03_LOCAL:-.local/p03/$P03_ID}
P04_OUT=${P04_OUT:-.local/p04}
SKLEARN_LOCAL=$(python -m ghawtrace.p04.cluster_pipeline --profile-input "$P03_LOCAL" --output-root "$P04_OUT" --mode full |
  python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
```

样本冒烟从 P01 样本 `BATCH` 生成画像并聚类，跨引擎对照使用全量。

```bash
P03_SAMPLE=$(python -m ghawtrace.feature_pipeline --runs-input "$BATCH" --output-root .local/p03-sample |
  python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
P04_SAMPLE=$(python -m ghawtrace.p04.cluster_pipeline --profile-input "$P03_SAMPLE" --output-root "$P04_OUT" --mode sample |
  python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
```

不可变批次含 `workflow_clusters.parquet`、`k_selection.json`、`prototypes.json`、`manifest.json`。1,186 个单次运行工作流（`run_count == 1`）归为 `cluster_id=-1`（`isolated_single_run`），10,210 个多运行工作流按 10 维特征聚类。[口径与特征](technology_stack.md#p04-clustering)

**组内取表。** node1 用 PySpark 2 读取 HDFS 正式批次。

```python
batch = "hdfs://10.176.62.230:9000/data/ghawtrace/group06-p04-20261128/full/p04-app-20261128094503-0046-04d83a2a84d4"
clusters = spark.read.parquet(batch + "/workflow_clusters")
print(clusters.count(), clusters.select("repo_id", "workflow_path").distinct().count())  # 均为 11396
```

**课程集群复跑。** node1 在仓库根目录打包源文件供执行器导入。两轮读同一 HDFS 画像批次，`spark.locality.wait=0s` 关闭本地性等待；验收程序核实际 Worker 和行数。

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

**开发机验收。** 自行复跑时，在 node1 用 `hdfs dfs -get` 取两轮 `P04_SUCCESS` 地址，复制到开发机，分别以 `FULL_LOCAL`、`REPEAT_LOCAL` 指向含 `manifest.json` 的目录。开发机也可按课程网回执直接取已验收批次。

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

用全量画像、两轮 Spark 和本机全量聚类核键集、标准化精度、网格、Worker 行数及跨引擎结果，报告写入本机。[集群验收](reports/p04/p04_cluster_acceptance.json) · [K 选型](reports/p04/p04_k_selection.json) · [原型与边界](reports/p04/p04_prototypes.json) · [HDFS 读回](reports/p04/p04_hdfs_readback.json)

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

开发机用 Bash、Python 3。T02 读 `workflow_week` 检测沉寂、恢复、突发。完整周可判沉寂或突发，有活动的 `partial` 可结束沉寂；`unknown`、`before_first_observation` 中断连续性。T03 另读同批 `workflow_asof` 和同源 T01 评分。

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

**正式输入。** 其他副本可设 `P03`、`P05_SCORES`。T01 用集群原批次，Spark 4 复算值相同但分片摘要不同。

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

**全量复跑。** P03 回执核周/截点表，T01 清单核 P02 来源及评分器 SHA-256。`43009afc…` 的 `lifecycle_intervals.parquet` 含 11,044 段，每段一行。先生成 `review_intervals.csv`、`review_runs.csv`，再按 `sample_key` 对齐入库裁决。判读表隐去分组，`pair_id` 仅在独立键表。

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

<a id="p06-parse"></a>
### P06-T01 执行日志解析

在仓库根目录使用 P01 成功批次及其解包根目录（含 `logs/*.tar`）。

```sh
python -m ghawtrace.p06.parse_logs \
  --attempt-index "$BATCH/attempt_index.parquet" \
  --input-root "$P01_INPUT" \
  --output .local/p06/attempt_parse.parquet
python -m unittest discover -s tests -p test_p06.py -v
```

`attempt_parse.parquet` 每个 attempt 一行，保留解析状态、成员、有效行数和错误类别。在内存解析原文并提供成员名、原行号，状态表只存定位与计数等元数据。T01–T03 均支持 `--max-line-bytes`、`--max-attempt-bytes`、`--max-members`。样本 294 条，115 成功、179 无目标、0 失败。[解析口径](technology_stack.md#p06-parser)

<a id="p06-fingerprint"></a>
### P06-T02 样本日志指纹与脱敏证据

沿用 T01 输入，每次导出指定新目录。

```sh
python -m ghawtrace.p06.fingerprint \
  --attempt-index "$BATCH/attempt_index.parquet" \
  --input-root "$P01_INPUT" \
  --output-dir .local/p06/t02-sample
python -m unittest discover -s tests -p test_p06.py -v
```

`attempt_fingerprint.parquet` 逐 attempt 记指纹，`log_evidence.parquet` 逐命中行记证据，manifest 记索引、规则版本和产物摘要。样本 115 个已解析 attempt 中，64 个有信号，共 694 行证据。T03 负责按 run 归并。[规则与限制](technology_stack.md#p06-fingerprint-contract)

<a id="p06-full"></a>
### P06-T03 课程全量日志指纹

使用 P02-T04 覆盖报告和 P07 结构化基线对应的 P01 全量批次。沿用解包根目录 `P01_INPUT`，下例从入库回执取 P01 `--mode full` 批次号。

```sh
P01_FULL=${P01_FULL:-.local/p01/$(python -c 'import json; print(json.load(open("reports/p06/p06_t03_acceptance.json"))["p01_batch"])')}
P06=$(python -m ghawtrace.p06.full_pipeline --batch "$P01_FULL" --input-root "$P01_INPUT" \
  --output-root .local/p06/full --workers 4 | python -c 'import json,sys; print(json.load(sys.stdin)["batch_dir"])')
python -m unittest discover -s tests -p 'test_p06*.py' -v
```

成功目录 `P06` 可直接传给 P07 的 `--fingerprints`。其中含逐 attempt 状态与指纹、逐 run 指纹、带行号的脱敏证据及 manifest。原包、全文及批次留在实验目录或组内存储。[全量验收](reports/p06/p06_t03_acceptance.json) · [归并与可见时间](technology_stack.md#p06-full-contract)

<a id="p07-review"></a>
### P07 归档候选、评分与盲审

用已验收的 P01 全量索引、P03 历史截点和 P05-T01 集群全量评分，在 Python 3 开发机复跑。`DATA_ROOT` 指向组内取得的批次根目录。在独立 worktree 执行下列命令时，默认取主工作树的 `.local`；若三份输入另存，分别设置 `P01`、`P03`、`P05`。两个模式都从同一批全量输入选 run。[依赖](requirements.txt) · [输入摘要与环境](reports/p07/p07_structured_acceptance.json)

```sh
export DATA_ROOT="${DATA_ROOT:-$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/.local}"
P01="${P01:-$DATA_ROOT/p01/full-7ad7075ddaffa6b22dbc62527fef47fd39aec7373769c1ea70be6c2ce1b76ceb}"
P03="${P03:-$DATA_ROOT/p03/p03-76f186f28bf8fb2208a4b1af2faab4df8011073df778eab7bd3f995dee9063b2}"
P05="${P05:-$DATA_ROOT/group06-p05-FIx6sUOQ/full}"
OUT=.local/p07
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

按评分时间切分，仅训练段拟合。4,112,526 个 run 中，4,082,133 个无归档；30,427 个非空 ZIP 对应其余 30,393 个 run，其中 87 个缺历史截点、473 个缺 P05 历史。候选表保留排除原因。仅结构化基线的联合排名列为空，样本、全量盲审回执均为 `waiting_for_p06`。[结构化基线回执](reports/p07/p07_review_status.json)

沿用 [T03](#p06-full) 返回的 `P06`，或指定组内同批目录（含 `manifest.json`、`run_fingerprint.parquet`、`log_evidence.parquet`）。在共同样本重训两套模型并制作盲审包。[指纹与消融口径](technology_stack.md#p07-model)

```sh
python -m ghawtrace.p07.pipeline --mode full --p01 "$P01" --p03 "$P03" --p05 "$P05" \
  --fingerprints "$P06" --output-root "$OUT/batches" > "$OUT/paired.json"
PAIRED=$(batch_path "$OUT/paired.json")
python -m ghawtrace.p07.verify "$PAIRED" --output "$OUT/paired-verified.json"
python -m ghawtrace.p07.review prepare --batch-dir "$PAIRED" --evidence-dir "$P06" \
  --output-root "$OUT/reviews" > "$OUT/packet.json"
REVIEW=$(batch_path "$OUT/packet.json")
```

课程全量联合批次的 `prepare` 重接 P06、重训双模型与消融，逐行核三表。抽样均无证据定位时返回 `awaiting_p06_evidence`。若为 `awaiting_blind_review`，协调人留存 `private/key.jsonl` 和带排名的 `manifest.json`，仅交 `blind/` 及抽中案例的脱敏证据。判读者填写 `verdicts.template.jsonl`，按从 1 起的定位序号引用证据。将 `FILLED`、`REVIEWER` 设为回填文件和实际姓名，经本人确认盲判后运行下例。结果按组列证据支持异常、正常上下文、证据不足数，另列新入榜且移除所引信号组后排名回落的受支持案例。任一组无可裁决例为 `insufficient_evidence`。抽样未覆盖入榜变化或归因未决时，新增案例结论可为空。[盲审实现](ghawtrace/p07/review.py) · [模拟边界](reports/p07/p07_fixture_checks.json)

```sh
python -m ghawtrace.p07.review finalize --review-dir "$REVIEW" --verdicts "$FILLED" \
  --reviewer "$REVIEWER" --attest-blind-review --output-root "$OUT/verdicts"
```

<a name="p08-replay"></a>

### P08 从教师原件复跑并打开查询

开发机须能 SSH 到 node1。在仓库根目录用 Bash，激活 Python 3.12 环境，执行 `python -m pip install -r requirements-p08.txt`。全量复跑读解包的 `runs/*.parquet`、`logs/*.tar`，由 node1 提交 Spark 2 作业，node5 HDFS 单建目录，结果导回本机。已有导出可从配置开始。本机样本和集群全量配置分别为 `.local/p08/sample.json`、`.local/p08/basic/query.json`。

```bash
P08_SOURCE=${P01_INPUT:-"$PWD/.local/ghawtrace"}
mkdir -p .local
P08_RUN=$(mktemp -d "$PWD/.local/p08-run.XXXXXXXX")
NODE=root@10.176.62.226
python -m ghawtrace.p08.replay --source "$P08_SOURCE" --output "$P08_RUN" --node "$NODE"
python -m ghawtrace.p08.verify_replay "$P08_RUN" --raw-runs "$P08_SOURCE/runs" \
  --supplement "$P08_RUN/supplement" --output "$P08_RUN/checked.json"
```

每轮用空目录。密码登录可先执行 `P08_CTL=$(mktemp -d)/node1`、`ssh -MNf -S "$P08_CTL" -o ControlPersist=30m "$NODE"`，给 `replay` 加 `--control "$P08_CTL"` 复用 SSH。阶段、版本、代码摘要、耗时见 `replay.json`，失败查同名日志。脚本自动做同批 24/200 分区实验、Spark 2 读回 P05 四个 UTC 时间字段，并生成 `checked.json`；上例第二条命令可单独复核。T03 在新批次重算回放与抽样，按键复用原有单人裁决。

`P08_RUN`、`P08_REPEAT` 指向同原件的两次输出。下例核各轮 Spark 应用，逐键比画像、评分及区间，报告聚类一致率与调整兰德指数（ARI）。[首轮全量回执](reports/p08/p08_t01_base_acceptance.json) · [双批次比较](reports/p08/p08_t01_replay_comparison.json)

```bash
python -m ghawtrace.p08.compare_runs "$P08_RUN" "$P08_REPEAT" --raw-runs "$P08_SOURCE/runs" \
  --output .local/p08-replay-comparison.json
```

**全量查询。** `P08_RUN` 指向成功输出。用同轮 P01、P03、P04 Spark 主跑、P05-T01/T02 和回执生成本机配置；访问终端给出的地址，选工作流或输入 run ID。

```bash
python -m ghawtrace.p08.configure --mode full --p01 "$P08_RUN"/p01/full-* --coverage-report "$P08_RUN/coverage.json" --p03 "$P08_RUN"/p03/p03-* \
  --p03-report "$P08_RUN/p03-report.json" --p04 "$P08_RUN/clusters-full" --spark-prototypes "$P08_RUN/p04-reports/p04_prototypes.json" \
  --scores "$P08_RUN/scores" --lifecycle "$P08_RUN"/lifecycle/p05-lifecycle-* --output "$P08_RUN/query.json"
python -m ghawtrace.p08.query --config "$P08_RUN/query.json" --run-id 29189310525 --run-id 16963156550
python -m streamlit run ghawtrace/p08/app.py --server.address 127.0.0.1 -- --config "$P08_RUN/query.json"
```

**样本查询。** 沿用 P01 的 `BATCH`、P03/P04 的 `P03_SAMPLE`、`P04_SAMPLE` 和 P05 的 `T02_SAMPLE`。`SCORES_SAMPLE` 用 T01 样本批次（含 `manifest.json` 和 `run_scores/`），默认取本机导出。可从集群回执的 `cluster_handoff.batches.sample.hdfs_batch` 取地址，在 node1 执行 `hdfs dfs -get` 后用 `scp -r` 下载。[T01 集群回执](reports/p05/p05_t01_cluster_acceptance.json)

```bash
SCORES_SAMPLE=${SCORES_SAMPLE:-.local/group06-p05-FIx6sUOQ/sample}
python -m ghawtrace.p08.configure --mode sample --p01 "$BATCH" --p03 "$P03_SAMPLE" --p04 "$P04_SAMPLE" \
  --scores "$SCORES_SAMPLE" --lifecycle "$T02_SAMPLE" --output .local/p08/sample.json
python -m streamlit run ghawtrace/p08/app.py --server.address 127.0.0.1 -- --config .local/p08/sample.json
```

**现场示例。** 全量 `29189310525` 由耗时分项主导，得分 0.99808，有 4 个归档 attempt；`16963156550` 已跳过、无分数及归档，工作流有 1 个区间告警；`17621116514` 的工作流仅运行 1 次，区间历史支持不足。前两例在 747-run 样本均无候选区间。这里的基础查询配置尚未加载 P06，当前可定位至 TAR 内 ZIP。全量使用当轮 Spark 2 主跑聚类，样本使用本机 scikit-learn 聚类。[样本查询](reports/p08/p08_t02_sample.json) · [全量查询](reports/p08/p08_t02_full.json)

P08 定向回归运行 `python -m unittest discover -s tests -p 'test_p08*.py' -v`，包括跨仓库同名路径、重复键、错误原型批次和界面导航。

<a id="p08-advanced"></a>
### P08 日志证据和模型排名

`configure --from-config` 复用配置，保存前校验来源与产物。可分别或同时加 `--p07`、`--p06` 查排名、日志。P07 的全量与取模样本均读固定全量 P01/P03/P05。本机匹配 `.local/p08/full.json`，两轮新集群复跑的 P02 批次不同。新检出可沿用 [P07](#p07-review) 的 `P01/P03/P05`、[P04](#p04-clustering) 的本机全量 `SKLEARN_LOCAL` 及 [P05](#p05-replay) 的正式 `T02`，从同批产物生成基础配置。

```bash
BASE=${BASE:-.local/p08/full.json}
if [ ! -f "$BASE" ]; then
  python -m ghawtrace.p08.configure --mode full --p01 "$P01" --p03 "$P03" --p04 "$SKLEARN_LOCAL" \
    --scores "$P05" --lifecycle "$T02" --output "$BASE"
fi
P07_TREE=${P07_TREE:-"$PWD"}
if [ -z "${STRUCTURED:-}" ]; then
  P07_RECEIPT="$P07_TREE/.local/p07/full.json"
  if [ ! -f "$P07_RECEIPT" ]; then P07_RECEIPT="$PWD/.local/worktrees/p07/.local/p07/full.json"; fi
  STRUCTURED=$(python -c 'import json,sys; from pathlib import Path; f=Path(sys.argv[1]); print(f.parent/"batches"/Path(json.loads(f.read_text())["batch_dir"]).name)' "$P07_RECEIPT")
fi
python -m ghawtrace.p08.configure --from-config "$BASE" --p07 "$STRUCTURED" --output .local/p08/structured-query.json
python -m ghawtrace.p08.query --config .local/p08/structured-query.json --run-id 34007523552
```

P07 默认用当前仓库，兼容旧工作树的模型。若另有源码检出，设 `P07_TREE`。已有全量基线，设 `STRUCTURED` 为 `run_baseline full` 的批次。课程批次 `p07-1c10316016c73b9e50eb11162eae172b5dc469dc9ff9e0c0bbd052a321d2245f` 中，上例排名 948 / 10,624，联合排名为空。在 P07 联合排名交付前，也可只加 `--p06 "$P06"` 生成查询配置，用 `--run-id 33147073690 --attempt 1` 查到 3 行证据。下例再接入同源联合批次 `PAIRED`。「证据 attempt」显示成员、原始行号、标签与脱敏摘录。CLI 用 `--attempt` 筛选、`--evidence-offset` 从 0 分页。

```bash
python -m ghawtrace.p08.configure --from-config "$BASE" --p06 "$P06" --p07 "$PAIRED" --output .local/p08/paired-query.json
python -m ghawtrace.p08.query --config .local/p08/paired-query.json --run-id 34007523552 --attempt 3 --evidence-limit 25
python -m streamlit run ghawtrace/p08/app.py --server.address 127.0.0.1 -- --config .local/p08/paired-query.json
```

**复现模拟联调。** 本机配置在 `.local/p08/advanced-checks/verified/{paired,structured}.json`。在仓库根目录激活环境并沿用上述变量。`OTHER` 应指向另一轮成功的全量基础配置（不同 P02 批次），用于实测错批拒绝。用课程候选、归档索引及模拟指纹与文本测试。页面标「模拟指纹联调」，示例 run 在模拟评估段 13 条中结构化第 1、联合第 2。[七种日志状态与排名回执](reports/p08/p08_t02_advanced_checks.json)

```bash
OTHER=${OTHER:-.local/p08/basic/query.json}
OUT=$(mktemp -d "$PWD/.local/p08-demo.XXXXXXXX")
PY=$(python -c 'import sys; print(sys.executable)')
base_path() { "$PY" -c 'import json,sys; from pathlib import Path; f=Path(sys.argv[1]); print((f.parent/json.loads(f.read_text())[sys.argv[2]]).resolve())' "$BASE" "$1"; }
P01=$(base_path p01)
P03=$(base_path p03)
SCORES=$(base_path scores)
"$PY" -m ghawtrace.p08.fixture_demo --config "$BASE" --baseline "$STRUCTURED" --output "$OUT/fixture"
(cd "$P07_TREE" && "$PY" -m ghawtrace.p07.pipeline --mode full --p01 "$P01" --p03 "$P03" --p05 "$SCORES" \
  --fingerprints "$OUT/fixture" --output-root "$OUT/models") > "$OUT/model.json"
PAIRED=$("$PY" -c 'import json,sys; print(json.load(open(sys.argv[1]))["batch_dir"])' "$OUT/model.json")
"$PY" -m ghawtrace.p08.configure --from-config "$BASE" --p06 "$OUT/fixture" --p07 "$PAIRED" --output "$OUT/paired.json"
"$PY" -m ghawtrace.p08.configure --from-config "$BASE" --p07 "$STRUCTURED" --output "$OUT/structured.json"
"$PY" -m tests.test_p08_advanced_demo --paired "$OUT/paired.json" --structured "$OUT/structured.json" \
  --other "$OTHER" --output "$OUT/checked.json"
```

**P08-T03 交叉复核。** 黄志成在自己环境用同轮全量输出核[三例复核单](history.md#p08-personal)，记批次、日期、预期与实测差异，另交 T01 独立复算一例，列 SQL 或命令、分母、结果与局限。刘陈昱按原命令复现，分别记名。

```bash
python -m ghawtrace.p08.query --config "$P08_RUN/query.json" \
  --run-id 29189310525 --run-id 16963156550 --run-id 17621116514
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

万明浩主责 P02 集群清洗与分区实验，黄志成 P03 画像，季雨昊 P04 聚类原型，龙启波 P05 生命周期与回测，张锦稷 P06 日志指纹与脱敏行。刘陈昱负责日志覆盖、运行评分、P07 双模型对照，协作画像集群复算。UTC 创建期 2025-08-14 至 2026-09-21，评分更新时间截至 2026-10-17。[全组分工](plan.md) · [课程索引](technology_stack.md#课程资料与查阅路径)

P08 由刘陈昱集成、维护查询并演示。黄志成独立核集群与页面、复跑三例，刘陈昱复现黄志成的一项独立复算。[分工](plan.md#p08-team) · [三例](history.md#p08-personal) · [Git 规则](AGENTS.md)

## 课程交付

总评平时 20%、PJ 80%（`week1.1.大数据分析技术.pptx` 第 36 页）。每组至多六人，集群搭建环境，报告与系统演示共 20–30 分钟。PPT 列成果、过程、数据集、经验、分工，每人展示实现与证据。提交**源代码及使用说明、PPT、项目文档**，期限与入口依教师通知。
