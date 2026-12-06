-- P08-T03 独立复算案例（黄志成）· DuckDB SQL
--
-- 目标 run：29189310525（repo 1059472549，.github/workflows/pr-review-panel.lock.yml）
--
-- 本轮输入批次（首轮集群验收，同 [p08_t01_base_acceptance.json] / [p08_course_demo.json]）：
--   P01 full-7ad7075ddaffa6b22dbc62527fef47fd39aec7373769c1ea70be6c2ce1b76ceb
--   P02 app-20261202010901-0048_7fbbdb78
--   P03 p03-0655cad6398456fffb1dfb655e7f7cf4594936488710292e65b19ab427928280
--   P04 app-20261202012513-0051（主跑）
--   P05 app-20261202012132-0050
--
-- 输入表行数（读回即核，与本轮批次一致）：
--   scores/run_scores 4,112,526 行、clean/runs_clean 4,112,526 行、
--   features/workflow_profile 11,396 行、clusters-full/workflow_clusters 11,396 行。
--
-- 数据目录布局（指向首轮 P08 基础复跑导出目录，例如 node1 的 /tmp/group06-p08.HK716TkU）：
--   <data_root>/clean/runs_clean/*.parquet
--   <data_root>/scores/run_scores/*.parquet
--   <data_root>/features/workflow_profile.parquet
--   <data_root>/clusters-full/workflow_clusters/*.parquet
--
-- 运行命令（先按你的机器改好 data_root，再执行）：
--   duckdb < reports/p08/p08_t03_duckdb_case.sql
--
-- 预期（原始精度，供逐值比对）：
--   Q1 评分  0.9980805075747837（scored，longer_elapsed，elapsed 256188，median 1788，mad 330，n_history 64，attempts 4）
--   Q2 分母  可评分 run 1,655,639；score <= 该分 1,631,387；降序第 24,253；百分位 98.53519%
--   Q3 工作流 run 数 1,102；有归档的唯一 run 135；归档 attempt 142（135 的单位是“唯一 run”，142 的单位是“attempt”）
--   Q4 原型  簇 4（规模 1,183）

SET VARIABLE data_root = '/path/to/p08-base-replay';
SET TimeZone = 'UTC';

-- Q1. P05 评分分项。
SELECT run_id, score, score_status, reason,
       elapsed_seconds, median_seconds, mad_seconds, n_history, run_attempts,
       strftime(created_at_utc, '%Y-%m-%d %H:%M:%S') AS created_at_utc,
       strftime(score_at_utc, '%Y-%m-%d %H:%M:%S') AS score_at_utc
FROM read_parquet(getvariable('data_root') || '/scores/run_scores/*.parquet')
WHERE run_id = 29189310525;

-- Q2. 全局评分分母与降序名次/百分位（保留原始精度）。
WITH r AS (
    SELECT score FROM read_parquet(getvariable('data_root') || '/scores/run_scores/*.parquet')
    WHERE run_id = 29189310525
), g AS (
    SELECT count(*) AS scored_runs,
           count(*) FILTER (WHERE score <= (SELECT score FROM r)) AS score_le
    FROM read_parquet(getvariable('data_root') || '/scores/run_scores/*.parquet')
    WHERE score_status = 'scored'
)
SELECT scored_runs, score_le,
       scored_runs - score_le + 1 AS descending_rank,
       100.0 * score_le / scored_runs AS percentile_pct
FROM g;

-- Q3. 工作流分母：run 数、有归档的唯一 run 数与归档 attempt 数。
SELECT count(*) AS workflow_runs,
       count(*) FILTER (WHERE log_archive_count > 0) AS unique_archived_runs,
       sum(log_archive_count) AS archived_attempts
FROM read_parquet(getvariable('data_root') || '/clean/runs_clean/*.parquet')
WHERE repo_id = 1059472549
  AND workflow_path = '.github/workflows/pr-review-panel.lock.yml';

-- Q4. P04 原型及其规模（原型口径的分母）。
SELECT c.cluster_id, c.cluster_status, c.run_count, s.cluster_size
FROM read_parquet(getvariable('data_root') || '/clusters-full/workflow_clusters/*.parquet') c
JOIN (SELECT cluster_id, count(*) AS cluster_size
      FROM read_parquet(getvariable('data_root') || '/clusters-full/workflow_clusters/*.parquet')
      GROUP BY cluster_id) s USING (cluster_id)
WHERE c.repo_id = 1059472549
  AND c.workflow_path = '.github/workflows/pr-review-panel.lock.yml';
